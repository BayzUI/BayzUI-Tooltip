local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall
local format = string.format
local Kit = ns.Kit
local compat = ns.compat
local bus = ns.events
local addon = _G.BayzUI_Tooltip
local U = ns.Units

local Caster = ns.AuraCaster or {}
ns.AuraCaster = Caster
Caster.serial = 0

local KEEP_SECONDS = 7200
local KEEP_MAX = 200
local CAST_WINDOW = 5

local CLASS_SPELLS = {
    PRIEST = {
        1243, 1244, 1245, 2791, 10937, 10938, 21562, 21564,
        14752, 14818, 14819, 27841, 27681,
        976, 10957, 10958, 27683,
        6346, 10060, 552, 1706, 14893, 15357, 15359,
        17, 592, 600, 3747, 6065, 6066, 10898, 10899, 10900, 10901,
        139, 6074, 6075, 6076, 6077, 6078, 10927, 10928, 10929, 25315,
    },
    MAGE = {
        1459, 1460, 1461, 10156, 10157, 23028,
        604, 8450, 8451, 10173, 10174, 1008, 8455, 10169, 10170,
        130,
    },
    DRUID = {
        1126, 5232, 6756, 5234, 8907, 9884, 9885, 21849, 21850,
        467, 782, 1075, 8914, 9756, 9910,
        774, 1058, 1430, 2090, 2091, 3627, 8910, 9839, 9840, 9841, 25299,
        8936, 8938, 8939, 8940, 8941, 9750, 9856, 9857, 9858,
        2893, 29166, 17007, 24932, 24907,
    },
    PALADIN = {
        19740, 19834, 19835, 19836, 19837, 19838, 25291, 25782, 25916,
        19742, 19850, 19852, 19853, 19854, 25290, 25894, 25918,
        20217, 25898,
        1022, 5599, 10278, 1044, 6940, 20729,
        465, 10290, 643, 10291, 1032, 10292, 10293,
        7294, 10298, 10299, 10300, 10301,
        19746, 19876, 19895, 19896, 19888, 19897, 19898, 19891, 19899, 19900, 20218,
    },
    WARLOCK = {
        5697, 132, 2970, 11743,
        20707, 20762, 20763, 20764, 20765,
        6307, 7804, 7805, 11766, 11767, 19480,
    },
    SHAMAN = { 131, 546 },
    WARRIOR = { 6673, 5242, 6192, 11549, 11550, 11551, 25289 },
    HUNTER = { 19506, 20905, 20906, 13159, 20043, 20190 },
}
local SPELL_CLASS = {}
for class, list in pairs(CLASS_SPELLS) do
    for _, id in ipairs(list) do SPELL_CLASS[id] = class end
end
Caster.SPELL_CLASS = SPELL_CLASS
local NAME_CLASS = {}

local byInstance = {}
local noSource = {}
local casts = { byId = {}, byName = {} }

local function saved()
    local db = _G.BayzUI_TooltipDB
    if type(db) ~= "table" then return nil end
    if type(db.auraCasters) ~= "table" then db.auraCasters = {} end
    return db.auraCasters
end

local function epoch()
    local f = _G.time
    if type(f) ~= "function" then return 0 end
    local ok, t = pcall(f)
    return ok and Kit.Num(t) or 0
end

function Caster.Prune()
    local db = saved()
    if not db then return end
    local now = epoch()
    local list = {}
    for key, rec in pairs(db) do
        if type(rec) ~= "table" or type(rec.name) ~= "string" or type(rec.ts) ~= "number" or now - rec.ts > KEEP_SECONDS then
            db[key] = nil
        else
            list[#list + 1] = { key, rec.ts }
        end
    end
    if #list > KEEP_MAX then
        table.sort(list, function(a, b) return a[2] < b[2] end)
        for i = 1, #list - KEEP_MAX do db[list[i][1]] = nil end
    end
end

local savedCount = 0
local function remember(spellId, spellName, instanceID, exp, name, class, isPlayer)
    if type(name) ~= "string" or name == "" then return end
    local rec = { name = name, class = class, isPlayer = isPlayer ~= false, exp = exp and math.floor(exp + 0.5) or 0, ts = epoch() }
    if instanceID then byInstance[instanceID] = rec end
    local db = saved()
    if db then
        if spellId then db["id:" .. tostring(spellId)] = rec end
        if type(spellName) == "string" and spellName ~= "" then db["nm:" .. spellName] = rec end
        savedCount = savedCount + 1
        if savedCount >= 50 then
            savedCount = 0
            Caster.Prune()
        end
    end
    Caster.serial = Caster.serial + 1
end

function Caster.NameAndClass(unit)
    if type(unit) ~= "string" or unit == "" or U.Bool(UnitExists, unit) ~= true then return nil end
    local name = U.DisplayName(unit)
    if not name or name == "" then return nil end
    local isPlayer = U.Bool(UnitIsPlayer, unit) == true
    local class
    if isPlayer then
        local _, file = U.ClassOf(unit)
        class = file
    end
    return name, class, isPlayer
end

local function readAura(aura)
    return {
        id = Kit.Num(U.Field(aura, "auraInstanceID")),
        spellId = Kit.Num(U.Field(aura, "spellId")),
        name = Kit.Str(U.Field(aura, "name")),
        exp = Kit.Num(U.Field(aura, "expirationTime")) or 0,
        dur = Kit.Num(U.Field(aura, "duration")) or 0,
        source = Kit.Str(U.Field(aura, "sourceUnit")),
        harmful = Kit.Bool(U.Field(aura, "isHarmful")) == true,
    }
end

local function recentCast(spellId, name)
    local c = (spellId and casts.byId[spellId]) or (name and casts.byName[name])
    if c and U.Now() - c.at <= CAST_WINDOW then return c end
    return nil
end

function Caster.Learn(a)
    if not a.id then return end
    if a.source then
        local name, class, isPlayer = Caster.NameAndClass(a.source)
        if name then
            remember(a.spellId, a.name, a.id, a.exp, name, class, isPlayer)
            noSource[a.id] = nil
            return
        end
    end
    local c = recentCast(a.spellId, a.name)
    if c then
        remember(a.spellId, a.name, a.id, a.exp, c.name, c.class, true)
        noSource[a.id] = nil
        return
    end

    noSource[a.id] = { spellId = a.spellId, name = a.name, exp = a.exp, at = U.Now() }
end

local function aurasOpen()
    if Kit.InCombat() then return false end
    if compat.AurasRestricted and compat.AurasRestricted() then return false end
    return type(C_UnitAuras) == "table"
end

function Caster.OnPlayerAura(info)
    if not aurasOpen() then return end
    if type(info) ~= "table" or Kit.IsSecret(info) or U.Field(info, "isFullUpdate") then

        if type(C_UnitAuras.GetAuraDataByIndex) ~= "function" then return end
        for _, filter in ipairs({ "HELPFUL", "HARMFUL" }) do
            for i = 1, 40 do
                local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, "player", i, filter)
                if not ok or type(aura) ~= "table" then break end
                local a = readAura(aura)
                if a.id and not byInstance[a.id] then Caster.Learn(a) end
            end
        end
        return
    end
    local added = U.Field(info, "addedAuras")
    if type(added) == "table" then
        for i = 1, 40 do
            local aura = U.Field(added, i)
            if aura == nil then break end
            Caster.Learn(readAura(aura))
        end
    end
    local updated = U.Field(info, "updatedAuraInstanceIDs")
    if type(updated) == "table" and type(C_UnitAuras.GetAuraDataByAuraInstanceID) == "function" then
        for i = 1, 40 do
            local id = Kit.Num(U.Field(updated, i))
            if not id then break end

            if not byInstance[id] then
                local ok, aura = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, "player", id)
                if ok and type(aura) == "table" then Caster.Learn(readAura(aura)) end
            end
        end
    end
    local removed = U.Field(info, "removedAuraInstanceIDs")
    if type(removed) == "table" then
        for i = 1, 40 do
            local id = Kit.Num(U.Field(removed, i))
            if not id then break end
            byInstance[id], noSource[id] = nil, nil
        end
    end
end

function Caster.OnCast(unit, spellId)
    unit, spellId = Kit.Str(unit), Kit.Num(spellId)
    if not unit or unit == "player" or not spellId or spellId <= 0 then return end
    if U.Bool(UnitIsPlayer, unit) ~= true or U.Bool(UnitIsFriend, "player", unit) ~= true then return end
    if U.Bool(UnitIsUnit, unit, "player") then return end
    local name, class = Caster.NameAndClass(unit)
    if not name then return end
    local c = { name = name, class = class, at = U.Now() }
    casts.byId[spellId] = c
    local spellName = C_Spell and U.Str(C_Spell.GetSpellName, spellId)
    if spellName then casts.byName[spellName] = c end
    local now = U.Now()
    for id, a in pairs(noSource) do
        if now - a.at > CAST_WINDOW then
            noSource[id] = nil
        elseif a.spellId == spellId or (spellName and a.name == spellName) then
            remember(a.spellId, a.name, id, a.exp, name, class, true)
            noSource[id] = nil
        end
    end
end

function Caster.Known(instanceID, spellId, spellName, exp)
    local rec = instanceID and byInstance[instanceID]
    if rec then return rec end
    local db = saved()
    if not db then return nil end
    rec = (spellId and db["id:" .. tostring(spellId)]) or (spellName and db["nm:" .. spellName])
    if type(rec) ~= "table" or type(rec.name) ~= "string" then return nil end
    if type(rec.ts) ~= "number" or epoch() - rec.ts > KEEP_SECONDS then return nil end

    if exp and exp > 0 and rec.exp and rec.exp > 0 and math.abs(rec.exp - exp) > 5 then return nil end
    return rec
end

function Caster.Display(name, class, isPlayer, sourceUnit)
    if not name or name == "" then return nil end
    if isPlayer or class then
        local hex = "ffedf4f7"
        if class and type(GetClassColor) == "function" then
            local ok, _, _, _, h = pcall(GetClassColor, class)
            hex = ok and Kit.Str(h) or hex
        end
        local icon = class and addon:GetClassIcon(class) or ""
        return format("%s|c%s%s|r", icon ~= "" and (icon .. " ") or "", hex, name)
    elseif sourceUnit then
        local ok, r, g, b = pcall(GameTooltip_UnitColor, sourceUnit)
        local hex = (ok and Kit.Num(r)) and addon:GetHexColor(r, g, b) or "edf4f7"
        return format("|cff%s%s|r", hex, name)
    end
    return format("|cffedf4f7%s|r", name)
end

local function guessMark() return format(" |cff%s(%s)|r", U.DIM, U.EL("unitGuess")) end

local function nearestOfClass(class)
    for _, token in ipairs({ "mouseover", "target", "focus", "party1", "party2", "party3", "party4" }) do
        if U.Bool(UnitExists, token) and U.Bool(UnitIsPlayer, token) and U.Bool(UnitIsFriend, "player", token)
            and not U.Bool(UnitIsUnit, token, "player") then
            local _, c = U.ClassOf(token)
            if c == class then
                local name, file, isPlayer = Caster.NameAndClass(token)
                if name then return name, file, isPlayer end
            end
        end
    end
    return nil
end

local function className(class)
    local m = _G.LOCALIZED_CLASS_NAMES_MALE or _G.LOCALIZED_CLASS_NAMES_FEMALE
    return (type(m) == "table" and m[class]) or class
end

local AURA_GETTERS = {
    GetUnitAura = "index", GetUnitBuff = "index", GetUnitDebuff = "index",
    GetUnitBuffByAuraInstanceID = "instance", GetUnitDebuffByAuraInstanceID = "instance",
    GetUnitAuraByAuraInstanceID = "instance",
}
function Caster.Asked(tip, data)
    local q = { unit = Kit.Str(U.Field(data, "unit")), index = Kit.Num(U.Field(data, "index")),
                filter = Kit.Str(U.Field(data, "filter")), instance = Kit.Num(U.Field(data, "auraInstanceID")) }
    if type(tip.GetPrimaryTooltipInfo) == "function" then
        local ok, info = pcall(tip.GetPrimaryTooltipInfo, tip)
        local getter = ok and Kit.Str(U.Field(info, "getterName"))
        local args = ok and U.Field(info, "getterArgs")
        local how = getter and AURA_GETTERS[getter]
        if how and type(args) == "table" then
            q.unit = Kit.Str(U.Field(args, 1)) or q.unit
            if how == "index" then
                q.index = Kit.Num(U.Field(args, 2)) or q.index
                q.filter = Kit.Str(U.Field(args, 3)) or q.filter
                    or (getter == "GetUnitDebuff" and "HARMFUL") or (getter == "GetUnitBuff" and "HELPFUL") or nil
            else
                q.instance = Kit.Num(U.Field(args, 2)) or q.instance
                if getter == "GetUnitDebuffByAuraInstanceID" then q.filter = q.filter or "HARMFUL" end
            end
        end
    end
    local owner = ns.Tip and ns.Tip.OwnerOf(tip)
    if owner and not (ns.Tip.Forbidden(owner)) then
        local bi = U.Field(owner, "buttonInfo")
        q.unit = q.unit or Kit.Str(U.Field(owner, "unit")) or Kit.Str(U.Field(bi, "unit"))
        if not q.unit and type(U.Field(owner, "GetAttribute")) == "function" then q.unit = U.Str(owner.GetAttribute, owner, "unit") end
        q.instance = q.instance or Kit.Num(U.Field(owner, "auraInstanceID")) or Kit.Num(U.Field(bi, "auraInstanceID"))
        q.index = q.index or Kit.Num(U.Field(bi, "index"))
        if not q.filter then
            local bt = Kit.Str(U.Field(owner, "buttonType"))
            q.filter = Kit.Str(U.Field(owner, "filter")) or ((bt == "DEBUFF" or bt == "HARMFUL") and "HARMFUL") or nil
            if not q.filter and type(U.Field(owner, "GetFilter")) == "function" then q.filter = U.Str(owner.GetFilter, owner) end
        end
    end
    return q
end

function Caster.Resolve(q, spellId, title)
    local aura, auraUnit
    if aurasOpen() and q.unit then
        if q.instance and type(C_UnitAuras.GetAuraDataByAuraInstanceID) == "function" then
            local ok, a = pcall(C_UnitAuras.GetAuraDataByAuraInstanceID, q.unit, q.instance)
            if ok and type(a) == "table" then aura, auraUnit = a, q.unit end
        end
        if not aura and q.index and type(C_UnitAuras.GetAuraDataByIndex) == "function" then
            for _, f in ipairs(q.filter and { q.filter } or { "HELPFUL", "HARMFUL" }) do
                local ok, a = pcall(C_UnitAuras.GetAuraDataByIndex, q.unit, q.index, f)
                if ok and type(a) == "table" then
                    local id = Kit.Num(U.Field(a, "spellId"))
                    if not spellId or not id or id == spellId then
                        aura, auraUnit = a, q.unit
                        q.filter = f
                        break
                    end
                end
            end
        end
    end
    local a = aura and readAura(aura) or { exp = 0, dur = 0 }
    spellId = spellId or a.spellId
    title = title or a.name
    local instance = q.instance or a.id
    local onPlayer = (auraUnit or q.unit) == nil or U.Bool(UnitIsUnit, auraUnit or q.unit, "player") == true

    if a.source then
        local name, class, isPlayer = Caster.NameAndClass(a.source)
        if name then
            if onPlayer then remember(spellId, title, instance, a.exp, name, class, isPlayer) end
            return Caster.Display(name, class, isPlayer, a.source), name, "source"
        end
    end

    local rec
    if onPlayer then
        rec = Caster.Known(instance, spellId, title, a.exp > 0 and a.exp or nil)
    elseif instance and byInstance[instance] then
        rec = byInstance[instance]
    end
    if rec then return Caster.Display(rec.name, rec.class, rec.isPlayer, nil), rec.name, "known" end

    local class = (spellId and SPELL_CLASS[spellId]) or (title and NAME_CLASS[title])
    if class then
        if onPlayer then
            local name, file, isPlayer = nearestOfClass(class)
            if name then return Caster.Display(name, file, isPlayer, nil) .. guessMark(), nil, "guess" end
        end
        local hex = "ffedf4f7"
        if type(GetClassColor) == "function" then
            local ok, _, _, _, h = pcall(GetClassColor, class)
            hex = ok and Kit.Str(h) or hex
        end
        local icon = addon:GetClassIcon(class) or ""
        local colored = format("%s|c%s%s|r", icon ~= "" and (icon .. " ") or "", hex, className(class))
        return format(U.EL("otherPlayer"), colored), nil, "class"
    end
    if onPlayer and aura and q.filter ~= "HARMFUL" and not a.harmful and a.dur > 0 then
        return format("|cffedf4f7%s|r", U.EL("otherPlayerOnly")), nil, "other"
    end
    return nil
end

local fills = setmetatable({}, { __mode = "k" })

local function enabled()
    local s = addon.db and addon.db.spell
    return not (type(s) == "table" and s.showAuraCaster == false)
end

local function captionText(display)
    return U.TAGS.caster .. "|cff" .. U.MUTED .. U.EL("caster") .. ":|r " .. display
end

local function gameCasterRow(tip, data, plain)
    if not plain or plain == "" then return nil end
    local lines = U.Field(data, "lines")
    if type(lines) ~= "table" then return nil end
    for i = 2, 30 do
        local line = U.Field(lines, i)
        if line == nil then break end
        local text = Kit.Str(U.Field(line, "leftText"))
        if text and #text < 90 and text:find(plain, 1, true) then return i end
    end
    return nil
end

function Caster.OnAuraFill(tip, data)
    Caster.serial = Caster.serial + 1
    fills[tip] = nil
    if tip ~= GameTooltip then return end
    local spellId = Kit.Num(U.Field(data, "id"))

    if type(addon.AppendDualNameToTitle) == "function" then pcall(addon.AppendDualNameToTitle, tip, "spell", spellId) end
    local ids = ns.EntryIdentifierAppender
    if ids and type(ids.onAuraTooltip) == "function" then pcall(ids.onAuraTooltip, tip, spellId) end
    if not enabled() then return end
    local ok, display, plain = pcall(Caster.Resolve, Caster.Asked(tip, data), spellId, nil)
    if not ok or not display then return end
    local fill = { id = spellId, text = captionText(display) }
    local row = gameCasterRow(tip, data, plain)
    local left = row and addon.LineRegions(tip, row)
    if left then
        left:SetText(fill.text)
        fill.inPlace = true
    end
    fills[tip] = fill
end

compat.AddTooltipPostCall("UnitAura", nil, Caster.OnAuraFill)

hooksecurefunc(GameTooltip, "SetOwner", function() Caster.serial = Caster.serial + 1 end)

local AURA_OWNER_NAMES = { "BuffButton", "DebuffButton", "AuraButton" }
local AURA_PARENT_NAMES = { "BuffFrame", "DebuffFrame", "AuraContainer", "AuraFrame" }
local function auraOwner(tip)
    local owner = ns.Tip and ns.Tip.OwnerOf(tip)
    if not owner or ns.Tip.Forbidden(owner) then return nil end
    if U.Field(owner, "auraInstanceID") or U.Field(owner, "buttonInfo") then return owner end
    if type(U.Field(owner, "GetFilter")) == "function" and U.Str(owner.GetFilter, owner) then return owner end
    local name = ns.Tip.NameOf(owner)
    for _, n in ipairs(AURA_OWNER_NAMES) do
        if name and name:find(n, 1, true) then return owner end
    end
    local parent
    if type(U.Field(owner, "GetParent")) == "function" then
        local okP, p = pcall(owner.GetParent, owner)
        if okP and type(p) == "table" and not Kit.IsSecret(p) then parent = p end
    end
    local pName = parent and not ns.Tip.Forbidden(parent) and ns.Tip.NameOf(parent)
    for _, n in ipairs(AURA_PARENT_NAMES) do
        if pName and pName:find(n, 1, true) then return owner end
    end
    return false
end

U.Provide({
    key = "caster", kinds = { "aura", "spell" }, slot = "caster",
    enabled = enabled,

    version = function() return tostring(Caster.serial) end,
    rows = function(ctx)
        if ctx.tip ~= GameTooltip then return nil end
        if ctx.kind == "aura" then
            local f = fills[ctx.tip]
            if not f or f.id ~= ctx.id or f.inPlace then return nil end
            return { { text = f.text, r = 1, g = 1, b = 1 } }
        end
        local owner = auraOwner(ctx.tip)
        local q
        if owner then
            q = Caster.Asked(ctx.tip, nil)
        elseif owner == nil and SPELL_CLASS[ctx.id] then

            q = { unit = "player", filter = "HELPFUL" }
        else
            return nil
        end
        local ok, display = pcall(Caster.Resolve, q, ctx.id, nil)
        if not ok or not display then return nil end
        return { { text = captionText(display), r = 1, g = 1, b = 1 } }
    end,
})

local CVAR = "tooltipShowAuraCasterNames"
local function cvarStore()
    local db = _G.BayzUI_TooltipDB
    if type(db) ~= "table" then return nil end
    if type(db.kitCVars) ~= "table" then db.kitCVars = {} end
    return db.kitCVars
end

function addon.SynchronizeAuraCasterCVar()
    local store = cvarStore()
    if not store or not (ns.Settings and ns.Settings.IsLoaded()) then return end
    if enabled() then
        Kit.CVar.Set(store, CVAR, "1")
    else
        Kit.CVar.Restore(store, CVAR)
    end
end

bus:attachTrigger("BAYZUI_TOOLTIP_GENERAL_INIT", function() addon.SynchronizeAuraCasterCVar() end)

Kit.OnUnit(Caster, "UNIT_AURA", "player", function(_, _, unit, info)
    if unit == "player" then Caster.OnPlayerAura(info) end
end)
Kit.On(Caster, "UNIT_SPELLCAST_SUCCEEDED", function(_, _, unit, _, spellId) Caster.OnCast(unit, spellId) end)
Kit.On(Caster, "PLAYER_ENTERING_WORLD", function()
    Caster.Prune()
    Caster.OnPlayerAura(nil)
end)

Kit.On(Caster, "PLAYER_LOGIN", function()
    Kit.Job("BayzUI-Tooltip:casterNames", function()
        local n = 0
        for id, class in pairs(SPELL_CLASS) do
            local name = C_Spell and U.Str(C_Spell.GetSpellName, id)
            if name and name ~= "" then NAME_CLASS[name] = class end
            n = n + 1
            if n % 20 == 0 then Kit.Pause() end
        end
    end, { budget = 2, combatBudget = 1 })
end)

function Caster.Stats()
    local n, waiting = 0, 0
    for _ in pairs(byInstance) do n = n + 1 end
    for _ in pairs(noSource) do waiting = waiting + 1 end
    local kept = 0
    for _ in pairs(saved() or {}) do kept = kept + 1 end
    return { instances = n, waiting = waiting, saved = kept }
end
