local addonName, ns = ...
local type, pairs, ipairs, tonumber, tostring, next = type, pairs, ipairs, tonumber, tostring, next
local Kit = ns.Kit
local addon = _G.BayzUI_Tooltip
local bus = ns.events

local CoreBootstrap = ns.CoreBootstrap or {}
ns.CoreBootstrap = CoreBootstrap
local Settings = {}
ns.Settings = Settings
addon.Settings = Settings

local DEFAULT_STATUSBAR_TEX = addon.MEDIA .. "StatusBar"

Settings.DATA_KEYS = {
    "auctionPrices", "auctionTimes", "auctionLastScan", "auctionQuantities", "auctionQuantityTime",
    "auctionReplicateAt", "migratedEquipCompare", "equipCompareDefaultOff", "equipCompareCVarSet",
    "BayzUIBagsPriceScopes", "auraCasters", "windowPos", "layoutDump", "kitSteps",
}

function CoreBootstrap.sanitizeSavedConfig(configTbl)
    local gen = type(configTbl) == "table" and configTbl.general
    if type(gen) ~= "table" then return end
    local barTex = gen.statusbarTexture
    if type(barTex) == "string" then
        if barTex:find("\\BayzUI_Tooltip\\", 1, true) then
            gen.statusbarTexture = (barTex:gsub("\\BayzUI_Tooltip\\", "\\" .. (addonName or "BayzUI-Tooltip") .. "\\"))
        elseif not barTex:find("\\", 1, true) then
            gen.statusbarTexture = DEFAULT_STATUSBAR_TEX
        end
    end
    if type(gen.scale) == "string" then gen.scale = tonumber(gen.scale) or 1 end
    if gen.borderCorner ~= "angular" and gen.borderCorner ~= "default" then gen.borderCorner = "angular" end
end

local LEGACY_CURSOR = { BOTTOMRIGHT = "topLeft", BOTTOM = "topCenter", BOTTOMLEFT = "topRight",
                        TOPRIGHT = "bottomLeft", TOP = "bottomCenter", TOPLEFT = "bottomRight" }

Settings.STEPS = {

    [1] = function(db)
        local gen = db.general
        if type(gen) ~= "table" then return true end
        if gen.hoverDelayFrom025 == nil then
            if tonumber(gen.hoverDelay) == 0.25 then gen.hoverDelay = 0.1 end
            gen.hoverDelayFrom025 = true
        end
        return true
    end,

    [2] = function(db)
        local gen = db.general
        local anc = type(gen) == "table" and gen.anchor
        if type(anc) ~= "table" then return true end
        if anc.position == "cursorRight" then
            anc.position = "cursor"
            if anc.cursorDir == nil then anc.cursorDir = "bottomRight" end
        end
        if anc.position == "cursor" and anc.cursorDir == nil and type(anc.cp) == "string" then
            anc.cursorDir = LEGACY_CURSOR[anc.cp] or "topRight"
        end
        return true
    end,

    [3] = function(db)
        local gen = db.general
        if type(gen) ~= "table" then return true end
        if gen.fadeOut ~= nil then gen.fadeOut = false end
        return true
    end,

    [4] = function(db)
        local function lift(c, key)
            if type(c) == "table" and type(c[key]) == "number" and math.abs(c[key] - 0.92) < 0.001 then c[key] = 0.97 end
        end
        if type(db.general) == "table" then lift(db.general.background, 4) end
        if type(db.spell) == "table" then lift(db.spell.background, 4) end
        if type(db.unit) == "table" then
            for _, who in ipairs({ "player", "npc" }) do
                if type(db.unit[who]) == "table" then lift(db.unit[who].background, "alpha") end
            end
        end
        return true
    end,
}

function CoreBootstrap.settingsView(srcTbl, schemaTbl)
    local out = {}
    for k in pairs(schemaTbl) do out[k] = srcTbl[k] end
    return out
end

function CoreBootstrap.dropDataKeys(charTbl, schemaTbl)
    if type(charTbl) ~= "table" then return end
    for k in pairs(charTbl) do
        if schemaTbl[k] == nil and k ~= "kitSteps" then charTbl[k] = nil end
    end
end

local function savedTable(name)
    local t = _G[name]
    if type(t) ~= "table" or Kit.IsSecret(t) then
        t = {}
        _G[name] = t
    end
    return t
end

local loaded = false
function Settings.IsLoaded() return loaded end

function Settings.Rebuild()
    local account, char = savedTable("BayzUI_TooltipDB"), savedTable("BayzUI_TooltipPerCharDB")
    if type(account.general) == "table" and account.general.SavedVariablesPerCharacter then
        CoreBootstrap.dropDataKeys(char, addon.defaultDB)
        addon.db = addon:MergeVariable(addon.DeepCopy(CoreBootstrap.settingsView(account, addon.defaultDB)), char)
    else
        addon.db = account
    end
    return addon.db
end

local function announce()
    bus:trigger("tooltip:variables:loaded")
    bus:trigger("BAYZUI_TOOLTIP_GENERAL_INIT")
end

function Settings.Load()
    local defaults = addon.defaultDB
    local first = _G.BayzUI_TooltipDB == nil
    local account, char = savedTable("BayzUI_TooltipDB"), savedTable("BayzUI_TooltipPerCharDB")
    if first then account.firstLayout = 1 end
    CoreBootstrap.sanitizeSavedConfig(account)
    Kit.Migrate(account, Settings.STEPS)
    addon:MergeVariable(defaults, account)
    account.version = defaults.version
    CoreBootstrap.dropDataKeys(char, defaults)
    if next(char) ~= nil then
        CoreBootstrap.sanitizeSavedConfig(char)
        Kit.Migrate(char, Settings.STEPS)
    end
    Settings.Rebuild()
    loaded = true
    announce()
end

function addon:LoadSettings() return Settings.Load() end

function Settings.Reset()
    local keepLang = addon.db and addon.db.general and addon.db.general.language or "auto"
    local defaults = addon.defaultDB
    local account, char = savedTable("BayzUI_TooltipDB"), savedTable("BayzUI_TooltipPerCharDB")
    for key in pairs(defaults) do account[key] = nil end
    addon:MergeVariable(defaults, account)
    account.general.language = keepLang

    account.general.hoverDelayFrom025 = true
    for key in pairs(defaults) do char[key] = nil end
    Settings.Rebuild()
    announce()
end

function Settings.SetPerCharacter(on)
    local account = savedTable("BayzUI_TooltipDB")
    if type(account.general) ~= "table" then return end
    account.general.SavedVariablesPerCharacter = on and true or false
    Settings.Rebuild()
    announce()
end

Kit.On(Settings, "ADDON_LOADED", function(_, _, name)
    if name == addonName and not loaded then Settings.Load() end
end)
Kit.On(Settings, "VARIABLES_LOADED", function()
    if not loaded then Settings.Load() end
end)
