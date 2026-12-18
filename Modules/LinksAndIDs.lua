local addonName, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall = type, pairs, ipairs, tonumber, tostring, select, pcall
local Kit = ns.Kit

local EntryIdentifierAppender = ns.EntryIdentifierAppender or {}
ns.EntryIdentifierAppender = EntryIdentifierAppender
local platformHelper = ns.compat
local bus = ns.events
local addon = BayzUI_Tooltip

local issecret, nosecret, anysecret = platformHelper.issecret, platformHelper.nosecret, platformHelper.anysecret
local GetItemInfo, GetItemInfoInstant = platformHelper.GetItemInfo, platformHelper.GetItemInfoInstant
local GetItemQualityColor = platformHelper.GetItemQualityColor
local GetSpellTexture = platformHelper.GetSpellTexture
local resolveQuestLevel = platformHelper.GetQuestLevel
local format = string.format

function EntryIdentifierAppender.prefixTitleIcon(tip, tex)
    tex = nosecret(tex)
    if not tex or tex == "" or not tip then return end
    local tipName = tip.GetName and tip:GetName()
    if type(tipName) ~= "string" or issecret(tipName) then return end
    local line1 = _G[tipName .. "TextLeft1"]
    local titleText = line1 and nosecret(line1:GetText())
    if not titleText or titleText == "" then return end
    local tag = format("|T%s:16:16:0:0:32:32:2:30:2:30|t ", tostring(tex))
    if not titleText:find("^|T") then
        line1:SetFormattedText("%s%s", tag, titleText)
    end
end

local qualitySeen = {}
function EntryIdentifierAppender.extractItemQuality(link)
    link = nosecret(link)
    if not link then return nil, nil end
    local _, _, quality, _, _, _, _, _, _, tex = GetItemInfo(link)
    quality = nosecret(quality)
    local itemID = tonumber(tostring(link):match("item:(%d+)")) or tonumber(link)
    if not tex then
        tex = select(5, GetItemInfoInstant(link))
    end
    if not quality and itemID and C_Item and C_Item.GetItemQualityByID then
        local ok, q = pcall(C_Item.GetItemQualityByID, itemID)
        if ok then quality = tonumber(nosecret(q)) end
    end
    if not quality then

        quality = tonumber((tostring(link):match("|cnIQ(%d+):")))
    end
    if not quality then
        local hex = tostring(link):match("|c([%x]+)|H")
        if hex and #hex >= 8 then
            local rgb = hex:sub(3):lower()
            for q = 0, 8 do
                local _, _, _, qHex = GetItemQualityColor(q)
                if qHex and qHex:lower():find(rgb, 1, true) then
                    quality = q
                    break
                end
            end
        end
    end
    if itemID then
        if quality then qualitySeen[itemID] = quality else quality = qualitySeen[itemID] end
    end
    return quality, tex
end

function EntryIdentifierAppender.onItemTooltip(tip, link)
    link = link or select(2, platformHelper.GetTooltipItem(tip))
    if not link or issecret(link) then return end
    local quality, tex = EntryIdentifierAppender.extractItemQuality(link)
    local cfg = addon.db and addon.db.item or {}
    if cfg.coloredItemBorder then
        quality = nosecret(quality)
        if quality and quality >= 0 then
            local r, g, b = GetItemQualityColor(quality)
            bus:trigger("tooltip.style.border.color", tip, r, g, b)
        elseif addon.db and addon.db.general and addon.db.general.borderColor then
            bus:trigger("tooltip.style.border.color", tip, unpack(addon.db.general.borderColor))
        end
    end
    if cfg.showItemIcon and tex then
        EntryIdentifierAppender.prefixTitleIcon(tip, tex)
    end
end

function EntryIdentifierAppender.decorateItem(tip, link)
    EntryIdentifierAppender.onItemTooltip(tip, link)
    local itemID = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
    if addon.AppendDualNameToTitle then addon.AppendDualNameToTitle(tip, "item", itemID) end
end

platformHelper.AddTooltipPostCall("Item", "OnTooltipSetItem", function(tip, data)
    if not addon.IsDecoratableTooltip(tip) then return end

    local okKeep, kept = false, false
    if addon.KeepItemLines then okKeep, kept = pcall(addon.KeepItemLines, tip, data) end

    if not (okKeep and kept) and addon.WatchCompareStub then pcall(addon.WatchCompareStub, tip, data) end
    local _, link = platformHelper.GetTooltipItem(tip, data)
    if link then
        EntryIdentifierAppender.decorateItem(tip, link)
        bus:trigger("tooltip:item", tip, link)
    end
end)

if type(_G.EmbeddedItemTooltip_OnTooltipSetItem) == "function" then
    hooksecurefunc("EmbeddedItemTooltip_OnTooltipSetItem", function(sub)
        if type(sub) ~= "table" or type(sub.GetParent) ~= "function" then return end
        local okP, parentFrame = pcall(sub.GetParent, sub)
        if not okP or not addon.IsDecoratableTooltip(parentFrame) then return end
        local own = type(parentFrame.GetPrimaryTooltipData) == "function" and select(2, pcall(parentFrame.GetPrimaryTooltipData, parentFrame))
        local itemType = Enum and Enum.TooltipDataType and Enum.TooltipDataType.Item
        if type(own) == "table" and not issecret(own) and nosecret(own.type) == itemType then return end
        local inner = type(sub.Tooltip) == "table" and sub.Tooltip or sub
        local okD, data = false, nil
        if type(inner.GetPrimaryTooltipData) == "function" then okD, data = pcall(inner.GetPrimaryTooltipData, inner) end
        if okD and type(data) == "table" and not issecret(data) then
            bus:trigger("tooltip:block", parentFrame, "item", data)
        end
    end)
end

function EntryIdentifierAppender.onSpellTooltip(tip, spellId)
    local activeCfg = addon.db and addon.db.spell or {}
    if activeCfg.background then
        local c = activeCfg.background
        bus:trigger("tooltip.style.bg.color", tip, c[1], c[2], c[3], c[4])
    end
    if activeCfg.borderColor then
        local c = activeCfg.borderColor
        bus:trigger("tooltip.style.border.color", tip, c[1], c[2], c[3], c[4])
    end
    if activeCfg.showIcon then
        spellId = nosecret(spellId) or select(2, platformHelper.GetTooltipSpell(tip))
        EntryIdentifierAppender.prefixTitleIcon(tip, GetSpellTexture(spellId))
    end
end

platformHelper.AddTooltipPostCall("Spell", "OnTooltipSetSpell", function(tip, data)
    if not addon.IsDecoratableTooltip(tip) then return end
    local _, spellId = platformHelper.GetTooltipSpell(tip, data)
    EntryIdentifierAppender.onSpellTooltip(tip, spellId)
    if addon.AppendDualNameToTitle then addon.AppendDualNameToTitle(tip, "spell", tonumber(nosecret(spellId))) end
    bus:trigger("tooltip:spell", tip, spellId)
end)

platformHelper.AddTooltipPostCall("Quest", nil, function(tip, data)
    if not addon.IsDecoratableTooltip(tip) or type(data) ~= "table" or issecret(data) then return end
    local questID = tonumber(nosecret(data.id))
    if questID and questID > 0 and addon.AppendDualNameToTitle then addon.AppendDualNameToTitle(tip, "quest", questID) end
end)

platformHelper.AddTooltipPostCall("UnitAura", nil, function(tip, data)
    if not addon.IsDecoratableTooltip(tip) or type(data) ~= "table" or issecret(data) then return end
    EntryIdentifierAppender.onAuraTooltip(tip, data.id)
end)

function EntryIdentifierAppender.onAuraTooltip(tip, spellId)
    spellId = tonumber(nosecret(spellId))
    if not tip or not spellId then return end
    if addon.db and addon.db.spell and addon.db.spell.showIcon then
        EntryIdentifierAppender.prefixTitleIcon(tip, GetSpellTexture(spellId))
    end
end

if ItemRefTooltip and ItemRefTooltip.SetHyperlink then
    hooksecurefunc(ItemRefTooltip, "SetHyperlink", function(tip, link)
        link = nosecret(link)
        if type(link) ~= "string" or not (addon.db and addon.db.quest and addon.db.quest.coloredQuestBorder) then return end
        local schema, entityID, level = link:match("|?H?(%a+):(%d+):([%-%d]+)")
        if schema and schema:lower() == "quest" then
            level = tonumber(level)
            if not level or level < 0 then
                level = resolveQuestLevel(tonumber(entityID))
            end
            local colorRGB = GetQuestDifficultyColor(level and level > 0 and level or UnitLevel("player"))
            if colorRGB then
                bus:trigger("tooltip.style.border.color", tip, colorRGB.r, colorRGB.g, colorRGB.b)
            end
        end
    end)
end

local ID_LABELS = {
    item        = ID or "ID",
    spell       = STAT_CATEGORY_SPELL or "Spell",
    aura        = STAT_CATEGORY_SPELL or "Spell",
    quest       = QUESTS_LABEL or "Quest",
    achievement = ACHIEVEMENT_BUTTON or "Achievement",
    npc         = "NPC",
}

local function modifierDown(fnName)
    local fn = _G[fnName]
    if type(fn) ~= "function" then return false end
    local ok, down = pcall(fn)
    return ok and Kit.Bool(down) == true
end

function EntryIdentifierAppender.wantIDRow()
    local gen = addon.db and addon.db.general
    return (gen and gen.alwaysShowIdInfo) or modifierDown("IsShiftKeyDown") or modifierDown("IsControlKeyDown")
        or modifierDown("IsAltKeyDown")
end

function EntryIdentifierAppender.idRowText(kind, rawId)
    local label = rawget(addon.L, kind .. ".id") or ID_LABELS[kind] or ID or "ID"
    return format("%s: |cffffffff%s|r", label, tostring(rawId))
end

local function idRow(kind, id)
    return { text = EntryIdentifierAppender.idRowText(kind, id), r = 1, g = 0.82, b = 0 }
end

local RECIPE_GETTERS = { GetRecipeResultItem = true, GetRecipeReagentItem = false }
local function recipeOf(tip)
    if type(tip) ~= "table" or type(tip.GetPrimaryTooltipInfo) ~= "function" then return nil end
    local ok, info = pcall(tip.GetPrimaryTooltipInfo, tip)
    if not ok or type(info) ~= "table" or issecret(info) then return nil end
    local getter = nosecret(info.getterName)
    local args = info.getterArgs
    if not (getter and RECIPE_GETTERS[getter]) or type(args) ~= "table" then return nil end
    return tonumber(nosecret(args[1]))
end

local function npcOf(guid)
    if type(guid) ~= "string" then return nil end
    local kind, npcId = guid:match("^(%a+)%-[^%-]*%-[^%-]*%-[^%-]*%-[^%-]*%-(%d+)")
    if kind == "Creature" or kind == "Vehicle" then return tonumber(npcId) end
    return nil
end
EntryIdentifierAppender.npcOf = npcOf

local function modifierState()
    return (modifierDown("IsControlKeyDown") and "c" or "") .. (modifierDown("IsAltKeyDown") and "a" or "")
        .. ((addon.db and addon.db.general and addon.db.general.alwaysShowIdInfo) and "1" or "0")
end

local idSpec = {

    id = "BayzUI-Tooltip:id", api = 1, kinds = { "item", "spell", "aura", "quest" }, slot = "id", builtin = true,
    version = function() return addon.GetActiveLocale() .. modifierState() end,
    rows = function(ctx)
        if not EntryIdentifierAppender.wantIDRow() then return nil end
        local kind = ctx.kind
        if not ctx.id then return nil end
        local out = { idRow(kind, ctx.id) }
        if kind == "item" then
            local recipe = recipeOf(ctx.tip)
            if recipe and recipe > 0 then out[2] = idRow("spell", recipe) end
        end
        return out
    end,
}
addon.RegisterProvider(idSpec)

Kit.On(EntryIdentifierAppender, "MODIFIER_STATE_CHANGED", function(_, _, key)
    if key ~= "LCTRL" and key ~= "RCTRL" and key ~= "LALT" and key ~= "RALT" then return end
    local gen = addon.db and addon.db.general
    if gen and gen.alwaysShowIdInfo then return end
    if ns.Block and ns.Block.OnShift then ns.Block.OnShift() end
end)

if type(_G.QuestMapLogTitleButton_OnEnter) == "function" then
    hooksecurefunc("QuestMapLogTitleButton_OnEnter", function(btn)
        local questID = type(btn) == "table" and tonumber(nosecret(btn.questID)) or nil
        if questID and questID > 0 and GameTooltip and addon.IsDecoratableTooltip(GameTooltip) then
            bus:trigger("tooltip:block", GameTooltip, "quest", { id = questID, bzQuestLog = true })
        end
    end)
end

local mountBySpell

local mountSpec = {
    id = "BayzUI-Tooltip:mount", api = 1, kinds = "aura", slot = "mount", builtin = true,
    ready = function() return mountBySpell ~= nil end,

    prepare = function(pause)
        local journal = _G.C_MountJournal
        local out = {}
        if journal and type(journal.GetMountIDs) == "function" and type(journal.GetMountInfoByID) == "function" then
            local ok, ids = pcall(journal.GetMountIDs)
            for _, mountID in ipairs(ok and type(ids) == "table" and ids or {}) do
                local okI, _, spellID = pcall(journal.GetMountInfoByID, mountID)
                spellID = okI and Kit.Num(spellID) or nil
                if spellID then out[spellID] = mountID end
                pause()
            end
        end
        mountBySpell = out
    end,
    version = function() return addon.GetActiveLocale() end,
    rows = function(ctx)
        local journal = _G.C_MountJournal
        local mountID = mountBySpell and mountBySpell[ctx.id]
        if not mountID or not journal or type(journal.GetMountInfoExtraByID) ~= "function" then return nil end
        local okExtra, _, desc, source = pcall(journal.GetMountInfoExtraByID, mountID)
        if not okExtra then return nil end
        local out = { { text = " ", r = 1, g = 1, b = 1 } }
        source, desc = Kit.Str(source), Kit.Str(desc)
        if source and source ~= "" then out[#out + 1] = { text = source, r = 1, g = 1, b = 1 } end

        local okInfo, _, _, _, _, _, _, _, _, _, _, collected = pcall(journal.GetMountInfoByID, mountID)
        if okInfo and Kit.Bool(collected) == true then
            out[#out + 1] = { text = COLLECTED or "Collected", r = 0.1, g = 1, b = 0.1 }
        end
        if desc and desc ~= "" then out[#out + 1] = { text = desc, r = 1, g = 0.82, b = 0, wrap = true } end
        return out
    end,
}
addon.RegisterProvider(mountSpec)
EntryIdentifierAppender.mountSpec = mountSpec
