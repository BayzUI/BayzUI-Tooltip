local _, ns = ...
local type, pairs, ipairs, tostring, tonumber, pcall, select = type, pairs, ipairs, tostring, tonumber, pcall, select
local Kit = ns.Kit
local addon = _G.BayzUI_Tooltip

local Providers = {}
ns.Providers = Providers

Providers.API = 1
Providers.PENDING = setmetatable({}, { __tostring = function() return "BayzUI-Tooltip:PENDING" end })
Providers.MAX_ROWS = 40
Providers.CACHE_MAX = 192
Providers.ERRORS_OFF = 3
Providers.DEFAULT_BUDGET = 2
Providers.STRIKE_FACTOR = 1.5
Providers.STRIKES_IN_A_ROW = 2
Providers.SPIKE_FACTOR = 4
Providers.FAST_TO_RETURN = 5

Providers.SLOTS = {
    item = { "title", "ilvl", "collection", "seen", "gear", "sources", "recipe", "reagents", "tokens",
             "dungeon", "usedin", "fish", "counts", "sell", "buy", "auction", "craftcost", "storage", "quickaction", "id" },
    unit = { "card", "target", "targetby", "talent", "ilvl", "mount", "pvp", "speed", "cast", "threat",
             "npc", "drops", "quests", "dungeon", "rare", "skinning", "id" },
    spell = { "recipe", "reagents", "craftcost", "learn", "id" },
    aura = { "caster", "mount", "id" },
    quest = { "source", "status", "id" },
    object = { "gather", "quests", "id" },
    minimap = { "gather", "quests" },
}

local list = {}
local byId = {}
local byKind = {}
local serial = 0
local loggedIn = false
local asyncQueue, asyncHead, asyncTail = {}, 1, 0

local function slotIndex(kind, slot)
    if type(slot) == "number" then return slot end
    local order = Providers.SLOTS[kind]
    if order and type(slot) == "string" then
        for i, name in ipairs(order) do
            if name == slot then return i end
        end
    end
    return 1000
end

local function kindsOf(v)
    local set = {}
    if type(v) == "string" then
        set[v] = true
    elseif type(v) == "table" then
        for k, x in pairs(v) do
            if type(k) == "string" and x then set[k] = true end
            if type(k) == "number" and type(x) == "string" then set[x] = true end
        end
    end
    return next(set) and set or nil
end

local function rebuild()
    byKind = {}
    for _, e in ipairs(list) do
        for kind in pairs(e.kinds) do
            local l = byKind[kind]
            if not l then
                l = {}
                byKind[kind] = l
            end
            l[#l + 1] = e
        end
    end
    for kind, l in pairs(byKind) do
        table.sort(l, function(a, b)
            local ia, ib = slotIndex(kind, a.slot), slotIndex(kind, b.slot)
            if ia ~= ib then return ia < ib end
            if (a.order or 0) ~= (b.order or 0) then return (a.order or 0) < (b.order or 0) end
            return a.serial < b.serial
        end)
    end
end

local function field(spec, key)
    local ok, v = pcall(function() return spec[key] end)
    if ok then return v end
    return nil
end

local function startPrepare(e)
    local prep = field(e.spec, "prepare")
    if type(prep) ~= "function" or e.preparing or e.prepared then return end
    e.preparing = true
    Kit.Job("BayzUI-Tooltip:prepare:" .. e.id, function() prep(Kit.Pause) end, {
        budget = 3, combatBudget = 1,
        done = function(ok)
            e.preparing, e.prepared = false, ok and true or false
            e.bump = e.bump + 1
            if ns.Block then ns.Block.RefreshAll() end
        end,
    })
end

function Providers.Register(spec)
    if Kit.IsSecret(spec) or type(spec) ~= "table" then return nil, "spec" end
    local id = Kit.Str(field(spec, "id"))
    if not id or id == "" then return nil, "id" end
    if type(field(spec, "rows")) ~= "function" then return nil, "rows" end
    local kinds = kindsOf(field(spec, "kinds"))
    if not kinds then return nil, "kinds" end
    local e = byId[id]
    if not e then
        serial = serial + 1
        e = { id = id, serial = serial, errors = 0, strikes = 0, bump = 0, cache = {}, cacheN = 0 }
        byId[id] = e
        list[#list + 1] = e
    end

    e.spec, e.kinds = spec, kinds
    e.slot = field(spec, "slot")
    e.order = Kit.Num(field(spec, "order"))
    e.builtin = field(spec, "builtin") == true
    e.budgetMs = Kit.Num(field(spec, "budgetMs")) or Providers.DEFAULT_BUDGET
    e.combatSafe = field(spec, "combatSafe") ~= false
    e.growOnce = field(spec, "growOnce") == true
    e.deferFor = type(field(spec, "deferFor")) == "function"
    e.errors, e.strikes, e.async, e.disabled = 0, 0, false, false
    e.cache, e.cacheN, e.bump = {}, 0, e.bump + 1
    e.last, e.lastN = {}, 0
    e.lastKeys, e.lastCursor, e.cacheKeys, e.cacheCursor = {}, 0, {}, 0
    e.prepared, e.preparing = false, false
    local covers = field(spec, "covers")
    e.coversSet = nil
    if type(covers) == "table" then
        e.coversSet = {}
        for k, v in pairs(covers) do
            if type(k) == "number" and type(v) == "string" then e.coversSet[v] = true end
            if type(k) == "string" and v then e.coversSet[k] = true end
        end
    end
    rebuild()
    if loggedIn then startPrepare(e) end
    return e
end

local mailbox, drained = nil, 0
function Providers.Drain()
    local box = _G.BayzUITooltipProviders
    if type(box) ~= "table" or Kit.IsSecret(box) then
        box = {}
        _G.BayzUITooltipProviders = box
    end
    if box ~= mailbox then mailbox, drained = box, 0 end
    local n = #box
    while drained < n do
        drained = drained + 1
        local spec = box[drained]
        local e, why = Providers.Register(spec)
        if not e and Kit.Dev and Kit.Dev.Note then
            Kit.Dev.Note("BayzUI-Tooltip", "provider", "bad:" .. tostring(drained), "row provider not taken in: " .. tostring(why))
        end
    end
end

function Providers.HasKind(kind)
    Providers.Drain()
    local l = byKind[kind]
    return l ~= nil and l[1] ~= nil
end

function Providers.Get(id) return byId[id] end

function Providers.HasOn(prefix, slot)
    if type(prefix) ~= "string" then return false end
    Providers.Drain()
    for _, e in ipairs(list) do
        if not e.disabled and e.id:sub(1, #prefix) == prefix and (slot == nil or e.slot == slot) then return true end
    end
    return false
end

local function versionOf(e, ctx)
    local contextVersion = field(e.spec, "contextVersion")
    local v = field(e.spec, "version")
    if type(contextVersion) == "function" then
        local ok, r = Kit.SafeCall(contextVersion, ctx)
        if ok and Kit.Str(r) then v = r end
    end
    if type(v) == "function" then
        local ok, r = Kit.SafeCall(v)
        v = ok and r or nil
    end
    v = Kit.Str(v) or ""
    return tostring(e.bump) .. ":" .. v
end

function Providers.Bump(id)
    local e = byId[id]
    if not e then return false end
    e.bump = e.bump + 1
    if ns.Block then ns.Block.RefreshAll() end
    return true
end

function Providers.Invalidate(id)
    local e = byId[id]
    if not e then return false end
    e.cache, e.cacheN, e.cacheKeys, e.cacheCursor = {}, 0, {}, 0
    if ns.Block then ns.Block.RefreshAll() end
    return true
end

local function plainColor(v, default)
    local n = Kit.Num(v)
    if not n then return default end
    if n < 0 then return 0 end
    if n > 1 then return 1 end
    return n
end

function Providers.NormalizeRow(row)
    if Kit.IsSecret(row) then return nil end
    if type(row) == "string" then return { text = row, r = 1, g = 0.82, b = 0 } end
    if type(row) ~= "table" then return nil end
    local text = Kit.Str(row.text or row.left or row[1])
    if not text then return nil end
    local out = { text = text,
        r = plainColor(row.r or row[2], 1), g = plainColor(row.g or row[3], 0.82), b = plainColor(row.b or row[4], 0) }
    local right = Kit.Str(row.right)
    if right and right ~= "" then
        out.right = right
        out.rr, out.rg, out.rb = plainColor(row.rr, 1), plainColor(row.rg, 1), plainColor(row.rb, 1)
    end
    if row.wrap == true then out.wrap = true end
    local indent = Kit.Num(row.indent)
    if indent and indent > 0 then out.indent = math.min(indent, 200) end
    if row.small == true then out.small = true end
    out.dropKey, out.seenDrop = Kit.Str(row.dropKey), Kit.Str(row.seenDrop)
    return out
end

local function normalizeRows(result)
    if result == nil then return "none", nil end
    if result == Providers.PENDING then return "pending", nil end
    if Kit.IsSecret(result) or type(result) ~= "table" then return "none", nil end
    local rows = {}
    for i = 1, Providers.MAX_ROWS do
        local r = result[i]
        if r == nil then break end
        local n = Providers.NormalizeRow(r)
        if n then rows[#rows + 1] = n end
    end
    if not rows[1] then return "none", nil end
    return "rows", rows
end

local function note(e, kind, msg)
    if Kit.Dev and Kit.Dev.Note then Kit.Dev.Note("BayzUI-Tooltip", kind, e.id, e.id .. ": " .. msg) end
end

local function clock()
    local f = _G.debugprofilestop
    if type(f) == "function" then
        local ok, t = pcall(f)
        if ok and type(t) == "number" then return t end
    end
    return 0
end

local function cacheKey(ctx)
    return ctx.subject .. "|" .. (ctx.variant or "") .. (ctx.shift and "|s" or "") .. (ctx.compare and "|c" or "")
end

local function plainText(s)
    if type(s) ~= "string" then return "" end
    return (s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|T.-|t", ""):gsub("|A.-|a", "")
        :gsub("^%s+", ""):gsub("%s+$", ""))
end
Providers.PlainText = plainText

function Providers.IsNameRow(row)
    if type(row) ~= "table" or row.tag then return false end
    local left = plainText(row.text)
    if left:find("^BayzUI %- ") then return true end
    return left == "" and plainText(row.right):find("^BayzUI %- ") ~= nil
end

local function dropNameRows(e, state, rows)
    if state ~= "rows" then return state, rows end
    local kept
    for i, row in ipairs(rows) do
        if Providers.IsNameRow(row) then
            if not kept then
                kept = {}
                for k = 1, i - 1 do kept[k] = rows[k] end
            end
            if not e.nameRowNoted then
                e.nameRowNoted = true
                local t = plainText(row.text)
                note(e, "tipcontent", "a row that was only a name line was left out: " .. (t ~= "" and t or plainText(row.right)))
            end
        elseif kept then
            kept[#kept + 1] = row
        end
    end
    if not kept then return state, rows end
    if not kept[1] then return "none", nil end
    return state, kept
end

local function store(e, key, ver, state, rows)
    if not e.cache[key] then
        e.cacheCursor = e.cacheCursor % Providers.CACHE_MAX + 1
        local old = e.cacheKeys[e.cacheCursor]
        if old then e.cache[old] = nil else e.cacheN = e.cacheN + 1 end
        e.cacheKeys[e.cacheCursor] = key
    end
    e.cache[key] = { ver = ver, state = state, rows = rows }
end

local function compute(e, ctx, key, ver)
    local t0 = clock()
    local ok, result = Kit.SafeCall(e.spec.rows, ctx)
    local spent = clock() - t0
    if not ok then
        e.errors = e.errors + 1
        if e.errors >= Providers.ERRORS_OFF then
            e.disabled = true
            note(e, "provider", "off for this session after " .. e.errors .. " errors")
        end
        return "off", nil
    end

    if spent > e.budgetMs * Providers.STRIKE_FACTOR then
        e.strikes = e.strikes + 1
        e.fast = 0
        if not e.async and (e.strikes >= Providers.STRIKES_IN_A_ROW or spent > e.budgetMs * Providers.SPIKE_FACTOR) then
            e.async = true
            note(e, "provider", string.format("answers in the background from now on (%.1f ms > %.1f ms)", spent, e.budgetMs))
        end
    else
        e.strikes = 0
        if e.async and spent <= e.budgetMs then
            e.fast = (e.fast or 0) + 1
            if e.fast >= Providers.FAST_TO_RETURN then
                e.async, e.fast = false, 0
            end
        end
    end
    local state, rows = dropNameRows(e, normalizeRows(result))
    if state ~= "pending" then store(e, key, ver, state, rows) end
    return state, rows
end

local function asyncJob()
    while asyncHead <= asyncTail do
        local job = asyncQueue[asyncHead]
        asyncQueue[asyncHead], asyncHead = nil, asyncHead + 1
        local e, ctx = job.e, job.ctx
        e.queued[ctx.tip or e] = nil
        local st = ctx.tip and ns.Block and ns.Block.Get(ctx.tip)
        if not e.disabled and e.spec == job.spec and (not st or st.ctx == ctx) then
            local hit = e.cache[job.cacheKey]
            if job.cache == e.cache and job.ver == versionOf(e, ctx) and not (hit and hit.ver == job.ver) then
                local state = compute(e, ctx, job.cacheKey, job.ver)
                if state ~= "pending" and ns.Block then ns.Block.RefreshSubject(ctx.subject) end
            elseif ns.Block then
                ns.Block.RefreshSubject(ctx.subject)
            end
        end
        Kit.Pause()
    end
    asyncHead, asyncTail = 1, 0
end

local function queueAsync(e, ctx, key, ver)
    e.queued = e.queued or {}
    local owner = ctx.tip or e
    local job = e.queued[owner]
    if not job then
        job = { e = e }
        e.queued[owner] = job
        asyncTail = asyncTail + 1
        asyncQueue[asyncTail] = job
    end
    job.ctx, job.cacheKey, job.ver, job.spec, job.cache = ctx, key, ver, e.spec, e.cache
    if not Kit.JobBusy("BayzUI-Tooltip:async") then
        Kit.Job("BayzUI-Tooltip:async", asyncJob, { budget = 1, combatBudget = 0.45, interactive = true })
    end
end

function Providers.Busy(subject)
    if subject == nil then return false end
    for i = asyncHead, asyncTail do
        local job = asyncQueue[i]
        if job.ctx and job.ctx.subject == subject and not job.e.disabled then return true end
    end
    return false
end

local function call(e, name, ctx)
    local f = field(e.spec, name)
    if type(f) ~= "function" then return nil, false end
    local ok, r = Kit.SafeCall(f, ctx)
    if not ok then return nil, true end
    return r, false
end

Providers.LAST_MAX = 192
local NOTHING = {}

local function lastKey(ctx, plain)
    return tostring(ctx.subject) .. "|" .. (plain and "" or (ctx.variant or "")) .. (ctx.compare and "|c" or "")
end

local function loadingIn(rows)
    local word = addon.EL and addon.EL("zcLoading")
    if type(word) ~= "string" or word == "" or type(rows) ~= "table" then return false end
    for _, row in ipairs(rows) do
        if type(row.text) == "string" and row.text:find(word, 1, true) then return true end
        if type(row.right) == "string" and row.right:find(word, 1, true) then return true end
    end
    return false
end
Providers.LoadingIn = loadingIn

local function rememberAt(e, k, rows)
    e.last = e.last or {}
    if e.last[k] == nil then
        e.lastCursor = e.lastCursor % Providers.LAST_MAX + 1
        local old = e.lastKeys[e.lastCursor]
        if old then e.last[old] = nil else e.lastN = e.lastN + 1 end
        e.lastKeys[e.lastCursor] = k
    end
    e.last[k] = rows
end

local function remember(e, ctx, rows)
    rememberAt(e, lastKey(ctx), rows)
    if (ctx.variant or "") ~= "" then rememberAt(e, lastKey(ctx, true), rows) end
end

local function settle(e, ctx, state, rows)
    local last = e.last and (e.last[lastKey(ctx)] or e.last[lastKey(ctx, true)])
    if state == "pending" or state == "notready" then
        if last == NOTHING then return "none", nil end
        if last then return "rows", last end
        return state, rows
    end
    if state == "rows" then
        if last and last ~= NOTHING and loadingIn(rows) and not loadingIn(last) then return "rows", last end
        remember(e, ctx, rows)
    elseif state == "none" then
        remember(e, ctx, NOTHING)
    end
    return state, rows
end

function Providers.Run(e, ctx)
    if e.disabled then return "off" end
    local on, failed = call(e, "enabled", ctx)
    if failed or (field(e.spec, "enabled") ~= nil and Kit.Bool(on) == false) then return "off" end
    local ready = call(e, "ready", ctx)
    if field(e.spec, "ready") ~= nil and Kit.Bool(ready) ~= true then return settle(e, ctx, "notready") end
    local key, ver = cacheKey(ctx), versionOf(e, ctx)
    local hit = e.cache[key]
    if hit and hit.ver == ver then return settle(e, ctx, hit.state, hit.rows) end
    local defer = e.deferFor and call(e, "deferFor", ctx)
    if Kit.Bool(defer) == true or e.async or (not e.combatSafe and Kit.InCombat()) then
        queueAsync(e, ctx, key, ver)
        return settle(e, ctx, "pending")
    end
    return settle(e, ctx, compute(e, ctx, key, ver))
end

local function expected(e, ctx, pending)
    local has = field(e.spec, "has")
    if type(has) ~= "function" then return pending and 1 or 0 end
    local ok, n = Kit.SafeCall(has, ctx)
    if not ok then return 0 end
    if n == true then return 1 end
    n = Kit.Num(n)
    if not n or n < 1 then return 0 end
    return math.min(math.floor(n), Providers.MAX_ROWS)
end

local BLANK = { text = " ", r = 1, g = 1, b = 1, blank = true }
Providers.BLANK = BLANK

local DASH_HEX = "8398A6"
function Providers.Dash(e, ctx)
    local f = e and field(e.spec, "dash")
    if type(f) == "function" then
        local ok, row = Kit.SafeCall(f, ctx)
        local n = ok and Providers.NormalizeRow(row) or nil
        if n then return n end
    end
    return { text = "|cff" .. DASH_HEX .. "-|r", r = 0.51, g = 0.6, b = 0.65, dash = true }
end

function Providers.Placeholder(e, ctx)
    local f = e and field(e.spec, "placeholder")
    if type(f) == "function" then
        local ok, text, reserve = Kit.SafeCall(f, ctx)
        text = ok and Kit.Str(text) or nil
        reserve = ok and Kit.Str(reserve) or nil
        if text and text ~= "" then
            return { text = text, r = 1, g = 1, b = 1, placeholder = true, reserve = reserve ~= "" and reserve or nil }
        end
    end
    local loading = addon.EL and addon.EL("zcLoading") or "..."
    return { text = "|cff8398A6" .. loading .. "|r", r = 1, g = 1, b = 1, placeholder = true }
end

local function stableItemRow(answer, e, ctx, hover, state, rows)
    local known = answer[e.id]
    if state == "rows" and (not known or rows ~= known.rows) and not loadingIn(rows) then
        answer[e.id] = { rows = rows }
        return state, rows
    end
    if not known then return state, rows end
    if state == "rows" or state == "pending" or state == "notready" then
        known.emptyCheck = nil
        return "rows", known.rows
    end
    if state == "none" then
        local check = known.emptyCheck
        if not check then
            check = {}
            known.emptyCheck = check
            C_Timer.After(0.25, function()
                if hover.itemAnswers ~= answer or answer[e.id] ~= known or known.emptyCheck ~= check then return end
                check.elapsed = true
                local block = ns.Block
                local display = block and block.Get(ctx.tip)
                if display and display.hover == hover then block.Refresh(ctx.tip) end
            end)
        end
        if not check.elapsed then return "rows", known.rows end
    end
    answer[e.id] = nil
    return state, rows
end

function Providers.Compose(ctx, hover)
    Providers.Drain()
    local l = byKind[ctx.kind]
    local out = {}
    if not l then return out, false end
    local results = {}

    local provisional = hover.provisional == true
    if provisional then hover.covers = nil end

    local firstFill = hover.covers == nil
    if not hover.covers then
        hover.covers = {}
        for _, e in ipairs(l) do
            if not e.builtin and (e.coversSet or field(e.spec, "coversFor") ~= nil) then
                local state, rows = Providers.Run(e, ctx)
                results[e] = { state, rows }
                local set
                if state == "rows" or state == "pending" then
                    local custom, failed = call(e, "coversFor", ctx)
                    if field(e.spec, "coversFor") ~= nil then
                        set = (not failed and type(custom) == "table" and not Kit.IsSecret(custom)) and custom or nil
                    elseif state == "rows" then
                        set = e.coversSet
                    end
                end
                if set then
                    for k, v in pairs(set) do
                        local slot = (type(k) == "number" and v) or (type(k) == "string" and v and k) or nil
                        if type(slot) == "string" then hover.covers[slot] = e.id end
                    end
                end
            end
        end
    end
    local waiting = false
    local sections = {}
    local itemAnswers
    if ctx.kind == "item" then
        if not hover.itemAnswers or hover.itemAnswers.shift ~= ctx.shift then
            hover.itemAnswers = { shift = ctx.shift }
        end
        itemAnswers = hover.itemAnswers
    end
    for _, e in ipairs(l) do
        local mark = #out
        local state, rows
        if e.builtin and type(e.slot) == "string" and hover.covers[e.slot] then
            state = "off"
        elseif results[e] then
            state, rows = results[e][1], results[e][2]
        else
            state, rows = Providers.Run(e, ctx)
        end
        if itemAnswers and not e.growOnce then
            state, rows = stableItemRow(itemAnswers, e, ctx, hover, state, rows)
        end
        local reserved = hover.slots[e.id]
        if provisional and not e.growOnce then reserved = nil end
        if e.growOnce then

            hover.grown = hover.grown or {}
            reserved = hover.grown[e.id] or 0
            if reserved == 0 and state == "rows" then
                reserved = #rows
                hover.grown[e.id] = reserved

                hover.growLog = hover.growLog or {}
                hover.growLog[#hover.growLog + 1] = { id = e.id, rows = reserved, start = #out + 1, first = firstFill }
            end
            if reserved > 0 then
                if state == "rows" then
                    for i = 1, reserved do out[#out + 1] = rows[i] or BLANK end
                else
                    local dash = Providers.Dash(e, ctx)
                    out[#out + 1] = dash
                    for _ = 2, reserved do out[#out + 1] = BLANK end
                end
            end
            reserved = -1
        elseif reserved == nil then
            if state == "rows" then
                reserved = #rows
            elseif state == "pending" then
                reserved = math.max(expected(e, ctx, true), 1)
            elseif state == "notready" then
                reserved = expected(e, ctx, false)
            else
                reserved = 0
            end
            hover.slots[e.id] = reserved
        end
        if reserved > 0 then
            if state == "rows" then
                for i = 1, reserved do out[#out + 1] = rows[i] or BLANK end
                if #rows > reserved then hover.more = true end
            elseif state == "pending" or state == "notready" then
                out[#out + 1] = Providers.Placeholder(e, ctx)
                for _ = 2, reserved do out[#out + 1] = BLANK end
                waiting = true
            else
                for _ = 1, reserved do out[#out + 1] = BLANK end
            end
        end

        local group = Providers.GroupOf(ctx.kind, e.slot)
        if group and (group ~= "footer" or e.builtin) then
            for i = mark + 1, #out do sections[i] = group end
        end
    end
    out.sections = sections
    return out, waiting
end

Providers.GROUPS = {
    item = { title = "info", ilvl = "info", collection = "info",
             seen = "source", gear = "source", sources = "source", recipe = "source", reagents = "source",
             tokens = "source", dungeon = "source", usedin = "source", fish = "source",
             counts = "owned", sell = "value", buy = "value", auction = "value", craftcost = "value",
             storage = "storage", id = "footer" },
    spell = { id = "footer" }, aura = { id = "footer" }, quest = { id = "footer" }, unit = { id = "footer" },
}
function Providers.GroupOf(kind, slot)
    local groups = Providers.GROUPS[kind]
    return groups and type(slot) == "string" and groups[slot] or nil
end

local DRAWS_OLD = {
    sources = function(db) return db.item.showSourceInfo ~= false end,
    recipe = function(db) return db.item.showSourceInfo ~= false end,
    reagents = function(db) return db.item.showSourceInfo ~= false end,
    usedin = function(db) return db.item.showSourceInfo ~= false end,
    collection = function(db) return db.item.showCollectionStatus ~= false end,
    counts = function(db) return db.item.showBagCount ~= false end,
    sell = function(db) return db.item.showItemDetails ~= false end,
    buy = function(db) return db.item.showItemDetails ~= false end,
    auction = function(db) return db.item.showAuctionPrice ~= false end,
    gear = function() return true end,
    seen = function() return true end,
    craftcost = function() return true end,
}
function Providers.Draws(slot, kind)
    if not (ns.Tip and ns.Tip.LinesOn()) then return false end
    kind = kind or "item"
    Providers.Drain()
    for _, e in ipairs(byKind[kind] or {}) do
        if e.builtin and e.slot == slot and not e.disabled then
            local on, failed = call(e, "enabled", {})
            if not failed and (field(e.spec, "enabled") == nil or Kit.Bool(on) ~= false) then return true end
            return false
        end
    end
    local old = kind == "item" and DRAWS_OLD[slot]
    local db = addon.db
    if old and type(db) == "table" and type(db.item) == "table" then return old(db) == true end
    return false
end

function Providers.Get(id)
    Providers.Drain()
    return byId[id]
end

function Providers.List()
    local out = {}
    for _, e in ipairs(list) do
        local kinds = {}
        for k in pairs(e.kinds) do kinds[#kinds + 1] = k end
        table.sort(kinds)
        out[#out + 1] = { id = e.id, kinds = table.concat(kinds, ","), slot = tostring(e.slot), builtin = e.builtin,
            errors = e.errors, async = e.async, disabled = e.disabled, cached = e.cacheN,
            prepared = e.prepared, preparing = e.preparing }
    end
    return out
end

function Providers.OnLogin()
    loggedIn = true
    Providers.Drain()
    for _, e in ipairs(list) do startPrepare(e) end
end

addon.RegisterProvider = Providers.Register
addon.Provider = {
    apiVersion = Providers.API,
    PENDING = Providers.PENDING,
    Register = Providers.Register,
    Bump = Providers.Bump,
    Invalidate = Providers.Invalidate,
    Draws = Providers.Draws,
    Refresh = function() if ns.Block then ns.Block.RefreshAll() end end,
}

Kit.On(Providers, "ADDON_LOADED", function() Providers.Drain() end)
Kit.On(Providers, "PLAYER_LOGIN", function() Providers.OnLogin() end)
Providers.Drain()
