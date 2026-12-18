local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall
local format, floor = string.format, math.floor
local Kit = ns.Kit
local compat = ns.compat
local bus = ns.events
local addon = _G.BayzUI_Tooltip
local U = ns.Units
local TAGS = U.TAGS
local PENDING = addon.Provider and addon.Provider.PENDING

local Rows = ns.UnitRows or {}
ns.UnitRows = Rows

local Live = { ver = 0, texts = {}, ctx = nil }
Rows.Live = Live
Live.INTERVAL = 0.25

local function targetText(unit)
    local t = unit .. "target"
    if not U.Bool(UnitExists, t) then return "" end
    local who = U.UnitLabel(t)
    if not who then return "" end
    return TAGS.target .. U.Paint((_G.TARGET or "Target") .. ":", U.MUTED) .. " " .. who
end

local function targetedByText(unit)
    local names, count = {}, 0
    local function check(member)
        if U.Bool(UnitExists, member) and U.Bool(UnitIsUnit, member .. "target", unit) then
            count = count + 1
            if #names < 4 then
                local who = U.UnitLabel(member)
                if who then names[#names + 1] = who end
            end
        end
    end
    if U.Bool(IsInRaid) then
        for i = 1, math.min(U.Num(GetNumGroupMembers) or 0, 40) do check("raid" .. i) end
    elseif U.Bool(IsInGroup) then
        check("player")
        for i = 1, 4 do check("party" .. i) end
    end
    if count == 0 then return "" end
    local caption = (addon.L and rawget(addon.L, "TargetBy")) or U.EL("targetBy")
    local list = table.concat(names, ", ")
    if count > #names then list = list .. U.Paint(" +" .. (count - #names), U.MUTED) end
    return TAGS.targetby .. U.Paint(caption .. " (" .. count .. "):", U.MUTED) .. " " .. list
end

local function speedText(unit)
    local speed = U.Num(GetUnitSpeed, unit)
    if not speed or speed <= 0 then return "" end
    local pct = floor(speed / 7 * 100 + 0.5)
    if pct <= 0 then return "" end
    local hex = (pct > 100 and "AEE26A") or (pct < 100 and "EA837E") or "E8E7A8"
    return TAGS.speed .. "|cff" .. U.MUTED .. U.EL("speed") .. ":|r " .. format("|cff%s%d%%|r", hex, pct)
end

local function castText(unit)
    local name, text, tex
    for _, fn in ipairs({ _G.UnitCastingInfo, _G.UnitChannelInfo }) do
        if type(fn) == "function" then
            local ok, a, b, c = pcall(fn, unit)
            if ok then name, text, tex = Kit.Str(a), Kit.Str(b), c end
            if name then break end
        end
    end
    local shown = (text and text ~= "") and text or name
    if not shown or shown == "" then return "" end
    if Kit.IsSecret(tex) then tex = nil end
    return TAGS.cast .. "|cff" .. U.MUTED .. U.EL("casting") .. ":|r " .. U.Icon(tex) .. "|cffF1BD57" .. shown .. "|r"
end

local function threatText(unit)
    if type(_G.UnitDetailedThreatSituation) ~= "function" then return "" end

    local secrets = _G.C_Secrets
    if secrets and U.Bool(secrets.ShouldUnitThreatValuesBeSecret, unit) == true then return "" end
    local ok, tanking, status, pct = pcall(_G.UnitDetailedThreatSituation, "player", unit)
    pct = ok and Kit.Num(pct) or nil
    if not pct or pct <= 0 then return "" end
    tanking = Kit.Bool(tanking) == true
    status = Kit.Num(status) or 0
    local hex = (status >= 3 or tanking) and "EA837E" or ((status == 2) and "F1BD57" or "AEE26A")
    local suffix = tanking and format(" |cffEA837E[%s]|r", U.EL("tanking")) or ""
    return TAGS.threat .. "|cff" .. U.MUTED .. U.EL("threat") .. ":|r " .. format("|cff%s%d%%|r%s", hex, floor(pct + 0.5), suffix)
end

Live.COMPUTE = { target = targetText, targetby = targetedByText, speed = speedText, cast = castText, threat = threatText }

local function applies(slot, unit, isPlayer, ctx)
    if slot == "target" then return U.On(isPlayer, "showTarget") end
    if slot == "targetby" then return U.On(isPlayer, "showTargetBy") and U.Bool(IsInGroup) == true end
    if slot == "speed" then return U.On(isPlayer, "showSpeed") end
    if slot == "cast" then return U.On(isPlayer, "showCastAndThreat") end
    if slot == "threat" then
        return not isPlayer and U.On(false, "showCastAndThreat") and U.Bool(UnitCanAttack, "player", unit) == true
            and U.Bool(UnitIsDeadOrGhost, unit) ~= true
    end
    return false
end

local watcher = CreateFrame("Frame")
addon.NoMouse(watcher)
watcher:Hide()
local elapsedSince = 0

local function shownTip(tip)
    local ok, v = pcall(tip.IsShown, tip)
    return ok and Kit.Bool(v) == true
end

function Live.Tick()
    local ctx = Live.ctx
    local st = ns.Block and ns.Block.Get(GameTooltip)
    if not ctx or not st or st.ctx ~= ctx or not shownTip(GameTooltip) then
        Live.ctx = nil
        watcher:Hide()
        return
    end
    local unit = U.Token(ctx)

    if not unit then return end
    local changed = false
    for slot, last in pairs(Live.texts) do
        local ok, text = pcall(Live.COMPUTE[slot], unit)
        if ok and type(text) == "string" and text ~= last then
            Live.texts[slot] = text
            changed = true
        end
    end
    if changed then
        Live.ver = Live.ver + 1
        ns.Block.Refresh(GameTooltip)
    end
end

watcher:SetScript("OnUpdate", function(_, elapsed)
    elapsedSince = elapsedSince + (Kit.Num(elapsed) or 0)
    if elapsedSince < Live.INTERVAL then return end
    elapsedSince = 0
    Live.Tick()
end)

local function liveRows(slot)
    return function(ctx)
        local unit, isPlayer = U.Ready(ctx)
        if not unit or not applies(slot, unit, isPlayer, ctx) then return nil end
        local ok, text = pcall(Live.COMPUTE[slot], unit)
        text = ok and type(text) == "string" and text or ""
        if ctx.tip == GameTooltip then
            if Live.ctx ~= ctx then
                Live.ctx, Live.texts = ctx, {}
                elapsedSince = 0
            end
            Live.texts[slot] = text
            watcher:Show()
        end
        if text == "" then return nil end
        return { { text = text, r = 1, g = 1, b = 1 } }
    end
end

local LIVE_LABEL = {
    target = function() return _G.TARGET or "Target" end,
    targetby = function() return (addon.L and rawget(addon.L, "TargetBy")) or U.EL("targetBy") end,
    speed = function() return U.EL("speed") end,
    cast = function() return U.EL("casting") end,
    threat = function() return U.EL("threat") end,
}
local function liveDash(slot)
    return function()
        return { text = TAGS[slot] .. "|cff" .. U.MUTED .. LIVE_LABEL[slot]() .. ":|r |cff" .. U.DIM .. "-|r", r = 1, g = 1, b = 1 }
    end
end

local function liveVersion() return U.Version() .. ":" .. tostring(Live.ver) end

for _, def in ipairs({
    { "target", "showTarget" }, { "targetby", "showTargetBy" }, { "speed", "showSpeed" },
    { "cast", "showCastAndThreat" }, { "threat", "showCastAndThreat" },
}) do
    local slot, key = def[1], def[2]
    U.Provide({
        key = slot, kinds = "unit", slot = slot, growOnce = true,
        enabled = function() return U.OnAny(key) end,
        version = liveVersion,
        rows = liveRows(slot),
        dash = liveDash(slot),
    })
end

bus:attachTrigger("tooltip:hide", function(_, tip)
    if tip == GameTooltip then
        Live.ctx = nil
        watcher:Hide()
        if ns.UnitInspect then ns.UnitInspect.Drop() end
    end
end)

local mountBySpell
local NO_MOUNTS = {}
local function mountMap() return mountBySpell or NO_MOUNTS end

function Rows.BuildMountMap(pause)
    local out = {}
    local mj = _G.C_MountJournal
    if mj and type(mj.GetMountIDs) == "function" and type(mj.GetMountInfoByID) == "function" then
        local ok, ids = pcall(mj.GetMountIDs)
        for _, id in ipairs(ok and type(ids) == "table" and ids or NO_MOUNTS) do
            local okI, name, spellID, icon, _, _, _, _, _, _, _, collected = pcall(mj.GetMountInfoByID, id)
            spellID = okI and Kit.Num(spellID)
            if spellID then out[spellID] = { id = id, name = Kit.Str(name), icon = icon, collected = Kit.Bool(collected) } end
            if pause then pause() end
        end
    end
    mountBySpell = out
end

local function badge(collected)
    if collected then return format(" |cffAEE26A[%s]|r", U.EL("collected")) end
    return format(" |cffEA837E[%s]|r", U.EL("uncollected"))
end

function Rows.MountText(unit)

    if Kit.InCombat() or type(C_UnitAuras) ~= "table" or type(C_UnitAuras.GetAuraDataByIndex) ~= "function" then return nil end
    if compat.AurasRestricted and compat.AurasRestricted() then return nil end
    local mj = _G.C_MountJournal
    for i = 1, 40 do
        local ok, aura = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
        if not ok or type(aura) ~= "table" then break end
        local spellID = Kit.Num(U.Field(aura, "spellId"))
        if spellID then
            local mountID = mj and U.Num(mj.GetMountFromSpell, spellID)
            if mountID and mountID > 0 and type(mj.GetMountInfoByID) == "function" then
                local okI, name, _, icon, _, _, _, _, _, _, _, collected = pcall(mj.GetMountInfoByID, mountID)
                name = okI and Kit.Str(name)
                if name then
                    return U.Icon(Kit.Str(icon) or Kit.Num(icon) or Kit.Num(U.Field(aura, "icon"))) .. "|cff" .. U.TEXT .. name .. "|r" .. badge(Kit.Bool(collected))
                end
            end
            local m = mountMap()[spellID]
            if m and m.name then
                return U.Icon(m.icon or Kit.Num(U.Field(aura, "icon"))) .. "|cff" .. U.TEXT .. m.name .. "|r" .. badge(m.collected)
            end
        end
    end
    return nil
end

function Rows.PvpText(unit)
    local parts = {}
    if type(_G.UnitPVPRank) == "function" and type(_G.GetPVPRankInfo) == "function" then
        local rank = U.Num(_G.UnitPVPRank, unit)
        if rank and rank >= 5 then
            local ok, name, number = pcall(_G.GetPVPRankInfo, rank, unit)
            name, number = ok and Kit.Str(name), ok and Kit.Num(number)
            if name and name ~= "" then
                local icon = (number and number > 0) and format("|TInterface\\PvPRankBadges\\PvPRank%02d:14:14:0:0|t ", number) or ""
                parts[#parts + 1] = format("%s|cff%s%s|r |cffAEE26A(R%d)|r", icon, U.TEXT, name, number or (rank - 4))
            end
        end
    end
    local pi = _G.C_PlayerInfo
    if pi and type(pi.GetPlayerMythicPlusRatingSummary) == "function" then
        local ok, info = pcall(pi.GetPlayerMythicPlusRatingSummary, unit)
        local score = ok and Kit.Num(U.Field(info, "currentSeasonScore"))
        if score and score > 0 then parts[#parts + 1] = format("|cffF1BD57M+ %d|r", score) end
    end
    if parts[1] then return table.concat(parts, "  ·  ") end
    return nil
end

local function onGamePlayer(ctx)
    if ctx.tip ~= GameTooltip then return nil end
    local unit, isPlayer = U.Ready(ctx)
    if not unit or not isPlayer then return nil end
    return unit
end

U.Provide({
    key = "mount", kinds = "unit", slot = "mount",
    enabled = function() return U.On(true, "showMount") end,

    prepare = function(pause) Rows.BuildMountMap(pause) end,
    version = U.Version,
    rows = function(ctx)
        local unit = onGamePlayer(ctx)
        local text = unit and Rows.MountText(unit)
        return text and { U.Row(TAGS.mount, U.EL("mount"), text) } or nil
    end,
})

U.Provide({
    key = "pvp", kinds = "unit", slot = "pvp",
    enabled = function() return U.On(true, "showRoleAndScore") end,
    version = U.Version,
    rows = function(ctx)
        local unit = onGamePlayer(ctx)
        local text = unit and Rows.PvpText(unit)
        return text and { U.Row(TAGS.pvp, U.EL("pvpRank"), text) } or nil
    end,
})

local npcParsed = {}
local npcParsedN = 0
function Rows.NpcInfo(npcID)
    if not npcID then return nil end
    local known = npcParsed[npcID]
    if known ~= nil then return known or nil end
    local db = addon.NpcSourceDB
    local raw = type(db) == "table" and db[npcID]
    local info = false
    if type(raw) == "string" and raw ~= "" then
        local locPart, itemsPart, questsPart = strsplit("|", raw)
        info = { loc = tonumber((strsplit(":", locPart or ""))), items = {}, quests = {} }
        for entry in (itemsPart or ""):gmatch("([^,]+)") do
            local idStr, rate = strsplit(":", entry)
            local id = tonumber(idStr)
            if id and id > 0 then info.items[#info.items + 1] = { id = id, rate = rate } end
        end
        for q in (questsPart or ""):gmatch("(%d+)") do
            local id = tonumber(q)
            if id and id > 0 then info.quests[#info.quests + 1] = id end
        end
    end
    if npcParsedN > 2000 then npcParsed, npcParsedN = {}, 0 end
    npcParsed[npcID], npcParsedN = info, npcParsedN + 1
    return info or nil
end

local function duration(sec)
    local d, h, m, s = floor(sec / 86400), floor(sec % 86400 / 3600), floor(sec % 3600 / 60), floor(sec % 60)
    if d > 0 then return format("%dd %dh %dm", d, h, m) end
    if h > 0 then return format("%dh %dm %ds", h, m, s) end
    if m > 0 then return format("%dm %ds", m, s) end
    return format("%ds", s)
end

function Rows.AliveText(guid)
    local _, zoneUID, _, spawnUID = U.ParseGUID(guid)
    local parts = {}
    local band = bit and bit.band
    if spawnUID and #spawnUID >= 5 and band then
        local now = U.Num(GetServerTime)
        local hex = tonumber(spawnUID:sub(5), 16)
        if now and hex and hex > 0 then
            local epoch = (now - (now % 8388608)) + band(hex, 0x7fffff)
            if epoch > now then epoch = epoch - 8388607 end
            local alive = now - epoch
            if alive >= 0 and alive < 8388607 then parts[#parts + 1] = "|cff" .. U.TEXT .. duration(alive) .. "|r" end
        end
    end
    if zoneUID and zoneUID ~= "" and zoneUID ~= "0" then
        parts[#parts + 1] = format("|cff8398A6%s #%s|r", U.EL("layer"), zoneUID)
    end
    if parts[1] then return table.concat(parts, "  ·  ") end
    return nil
end

local function collected(itemID)
    local f = addon.CheckItemCollectionStatus
    if type(f) ~= "function" then return nil end
    local ok, v = pcall(f, itemID, nil, true)
    if ok then return v end
    return nil
end

local function questDone(questID)
    local f = addon.IsQuestCompleted
    if type(f) ~= "function" then return false end
    local ok, v = pcall(f, questID)
    return ok and v == true
end

function Rows.TrackText(info)
    local parts = {}
    if info.items[1] then
        local total, done = 0, 0
        for _, it in ipairs(info.items) do
            local c = collected(it.id)
            if c ~= nil then
                total = total + 1
                if c then done = done + 1 end
            end
        end
        if total > 0 then
            local hex = (done == total and "AEE26A") or (done > 0 and "F1BD57") or "EA837E"
            parts[#parts + 1] = format("|cff%s" .. U.EL("npcDropsFmt") .. "|r", hex, done, total)
        end
    end
    if info.quests[1] then
        local done = 0
        for _, q in ipairs(info.quests) do if questDone(q) then done = done + 1 end end
        local hex = (done == #info.quests) and "AEE26A" or "F1BD57"
        parts[#parts + 1] = format("|cff%s" .. U.EL("npcQuestsFmt") .. "|r", hex, done, #info.quests)
    end
    if parts[1] then return table.concat(parts, "  ·  ") end
    return nil
end

local function onGameNpc(ctx)
    if ctx.tip ~= GameTooltip or not U.IsCreatureGUID(ctx.guid) then return nil end
    local unit, isPlayer = U.Ready(ctx)
    if not unit or isPlayer then return nil end
    local _, _, npcID = U.ParseGUID(ctx.guid)
    return unit, npcID
end

local function npcVersion() return U.Version() .. ":" .. tostring(floor(U.Now())) end

U.Provide({
    key = "npc", kinds = "unit", slot = "npc",
    enabled = function() return U.On(false, "showNpcTracking") end,
    version = npcVersion,
    rows = function(ctx)
        local unit, npcID = onGameNpc(ctx)
        if not unit then return nil end
        local out = {}
        local alive = Rows.AliveText(ctx.guid)
        if alive then out[#out + 1] = U.Row(TAGS.alive, U.EL("npcAlive"), alive) end
        local info = Rows.NpcInfo(npcID)
        local track = info and Rows.TrackText(info)
        if track then out[#out + 1] = U.Row(TAGS.track, U.EL("npcTrack"), track) end
        return out[1] and out or nil
    end,
})

U.Provide({
    key = "drops", kinds = "unit", slot = "drops",
    enabled = function() return U.On(false, "showNpcTracking") end,
    has = function() return 1 end,
    version = U.Version,
    placeholder = function()
        return TAGS.notable .. "|cff" .. U.MUTED .. U.EL("npcNotable") .. ":|r |cff8398A6" .. U.EL("zcLoading") .. "|r"
    end,
    rows = function(ctx)
        local unit, npcID = onGameNpc(ctx)
        local info = unit and Rows.NpcInfo(npcID)
        if not info or not info.items[1] then return nil end
        local most = ctx.shift and 5 or 2
        local names, loading = {}, false
        for _, it in ipairs(info.items) do
            if #names >= most then break end
            local item, state = ctx:Item(it.id)
            if state == "loading" then
                loading = true
            elseif type(item) == "table" and type(item.name) == "string" and item.name ~= "" then
                local q = Kit.Num(item.quality)
                local qc = q and _G.ITEM_QUALITY_COLORS and _G.ITEM_QUALITY_COLORS[q]
                local qHex = (type(qc) == "table" and type(qc.hex) == "string" and qc.hex) or ("|cff" .. U.TEXT)
                local rate = (it.rate and it.rate ~= "") and format(" |cff8398A6(%s%%)|r", it.rate) or ""
                local c = collected(it.id)
                local mark = (c == true and (" " .. compat.CheckIcon())) or (c == false and " |cffEA837E!|r") or ""
                names[#names + 1] = format("%s%s[%s]|r%s%s", U.Icon(item.icon), qHex, item.name, rate, mark)
            end
        end
        if loading then return PENDING end
        if not names[1] then return nil end
        local extra = #info.items - #names
        local more = ""
        if extra > 0 then more = ctx.shift and format(" |cff8398A6(+%d)|r", extra) or format(" |cff8398A6(+%d Shift)|r", extra) end
        return { U.Row(TAGS.notable, U.EL("npcNotable"), table.concat(names, "  ") .. more) }
    end,
})

local SKINNING = 393

U.Provide({
    key = "skinning", kinds = "unit", slot = "skinning",
    enabled = function() local g = addon.db and addon.db.general return not g or g.showGatherSkill ~= false end,
    version = U.Version,

    rows = function(ctx)
        if not U.IsCreatureGUID(ctx.guid) then return nil end
        local skinnable = Kit.Str(_G.UNIT_SKINNABLE_LEATHER)
        if not skinnable or skinnable == "" then return nil end
        local found = false
        local lines = U.Field(ctx.data, "lines")
        if type(lines) == "table" then
            for i = 1, 40 do
                local line = U.Field(lines, i)
                if line == nil then break end
                local text = Kit.Str(U.Field(line, "leftText"))
                if text and text:find(skinnable, 1, true)
                    and U.Plain(text):gsub("^%s+", ""):gsub("%s+$", "") == skinnable then
                    found = true
                    break
                end
            end
        end
        if not found then return nil end
        local gs = ns.GatherSkill
        if type(gs) ~= "table" or gs.onUnitTooltip ~= nil then return nil end
        if type(gs.composeLine) ~= "function" or type(gs.skinningRequirement) ~= "function" then return nil end
        if U.Stands("unit", "skinning") then return nil end
        local unit, isPlayer = U.Ready(ctx)
        if not unit or isPlayer then return nil end
        local level = U.Num(UnitLevel, unit)
        if not level or level <= 0 then return nil end
        local ok, text = pcall(gs.composeLine, SKINNING, gs.skinningRequirement(level))
        if not ok or type(text) ~= "string" then return nil end
        return { { text = text, r = 1, g = 1, b = 1 } }
    end,
})

local function wantID()
    local g = addon.db and addon.db.general
    if g and g.alwaysShowIdInfo then return true end
    return U.Bool(IsShiftKeyDown) or U.Bool(IsControlKeyDown) or U.Bool(IsAltKeyDown) or false
end

U.Provide({
    key = "id", kinds = "unit", slot = "id",
    version = function() return U.Version() .. (wantID() and ":id" or "") end,
    rows = function(ctx)
        if not U.IsCreatureGUID(ctx.guid) or U.Stands("unit", "id") or not wantID() then return nil end
        local _, _, npcID = U.ParseGUID(ctx.guid)
        if not npcID then return nil end
        local labelText = (addon.L and rawget(addon.L, "npc.id")) or "NPC"
        return { { text = format("%s: |cffffffff%s|r", labelText, tostring(npcID)), r = 1, g = 0.82, b = 0 } }
    end,
})

Kit.On(Rows, "PLAYER_REGEN_ENABLED", function()
    local st = ns.Block and ns.Block.Get(GameTooltip)
    if st and st.ctx and st.ctx.kind == "unit" and shownTip(GameTooltip) then U.Changed() end
end)
