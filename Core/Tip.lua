local _, ns = ...
local type, pairs, ipairs, tostring, pcall = type, pairs, ipairs, tostring, pcall
local Kit = ns.Kit
local compat = ns.compat
local bus = ns.events
local addon = _G.BayzUI_Tooltip

local Tip = {}
ns.Tip = Tip
addon.Tip = Tip

Tip.KINDS = {
    Item = "item", Unit = "unit", Spell = "spell", UnitAura = "aura",
    Quest = "quest", Object = "object", MinimapMouseover = "minimap",
}

local GAME_TIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
    "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2", "WorldMapTooltip", "NamePlateTooltip" }
local COMPARISON = { ShoppingTooltip1 = true, ShoppingTooltip2 = true,
    ItemRefShoppingTooltip1 = true, ItemRefShoppingTooltip2 = true }

local OWN_TIPS = { "BayzUITranslatorPlayerTooltip", "BayzUIDevCheckTip" }

local weak = { __mode = "k" }
local kindOf = setmetatable({}, weak)
local inPost = setmetatable({}, weak)
local legacy = {}
local hooked = {}

function Tip.LinesOn()
    local share = _G.BayzUI_Share
    if type(share) ~= "table" or type(share.TooltipLinesOn) ~= "function" then return true end
    local ok, on = pcall(share.TooltipLinesOn)
    return not ok or on ~= false
end

function Tip.Forbidden(frame)
    if frame == nil then return false end
    if Kit.IsSecret(frame) or type(frame) ~= "table" then return true end
    local f = frame.IsForbidden
    if type(f) ~= "function" then return false end
    local ok, r = pcall(f, frame)
    return not ok or Kit.IsSecret(r) or r == true
end

local function nameOf(frame)
    local f = type(frame) == "table" and frame.GetName
    if type(f) ~= "function" then return nil end
    local ok, n = pcall(f, frame)
    return ok and Kit.Str(n) or nil
end
Tip.NameOf = nameOf

local function dataField(data, key)
    if type(data) ~= "table" or Kit.IsSecret(data) then return nil end
    local ok, v = pcall(function() return data[key] end)
    if not ok then return nil end
    return v
end

local classify

function Tip.Allow(tipFrame, how)
    if type(tipFrame) ~= "table" or Kit.IsSecret(tipFrame) then return end
    how = how or "own"
    if how == "tracked" then
        local known = kindOf[tipFrame]
        if known == nil then known = classify(tipFrame) end
        if known then
            kindOf[tipFrame] = known
            return
        end
    end
    kindOf[tipFrame] = how
end

function classify(tipFrame)
    for _, name in ipairs(GAME_TIPS) do
        if _G[name] == tipFrame then return "game" end
    end
    for _, name in ipairs(OWN_TIPS) do
        if _G[name] == tipFrame then return "own" end
    end
    for _, tracked in ipairs(addon.tooltips or {}) do
        if tracked == tipFrame then return "tracked" end
    end
    return false
end

local function anchored(tipFrame)
    local okP, points = pcall(tipFrame.GetNumPoints, tipFrame)
    points = okP and Kit.Num(points) or 0
    if points > 0 then return true end
    if type(tipFrame.GetAnchorType) == "function" then
        local okA, anchorType = pcall(tipFrame.GetAnchorType, tipFrame)
        anchorType = okA and Kit.Str(anchorType) or nil
        if anchorType and anchorType ~= "ANCHOR_NONE" then return true end
    end
    return false
end

function Tip.Allowed(tipFrame)
    if type(tipFrame) ~= "table" or Kit.IsSecret(tipFrame) or Tip.Forbidden(tipFrame) then return false end
    local how = kindOf[tipFrame]
    if how == nil then
        how = classify(tipFrame)

        if how then kindOf[tipFrame] = how end
    end
    if how == "game" then return true end
    if how == "own" or how == "tracked" then return anchored(tipFrame) end
    return false
end

function Tip.IsOwn(tipFrame)
    return Tip.Allowed(tipFrame) and kindOf[tipFrame] == "own"
end

function Tip.IsComparison(tipFrame)
    local name = nameOf(tipFrame)
    return name ~= nil and COMPARISON[name] == true and _G[name] == tipFrame
end

function Tip.InPostCall(tipFrame)
    return inPost[tipFrame] ~= nil
end

function Tip.IsPrimary(tipFrame, data)
    local f = tipFrame.GetPrimaryTooltipData
    if type(f) ~= "function" then return true end
    local ok, primary = pcall(f, tipFrame)
    if not ok or primary == nil then return true end
    if Kit.IsSecret(primary) or Kit.IsSecret(data) then return nil end
    return primary == data
end

Tip.Prefetch = Tip.Prefetch or {}

local function prefetch(kind, data)
    local fn = kind and Tip.Prefetch[kind]
    if type(fn) ~= "function" then return end
    local id = dataField(data, "id")
    if kind == "unit" then id = dataField(data, "guid") end
    if Kit.IsSecret(id) or id == nil then return end
    Kit.SafeCall(fn, id, data)
end

function Tip.OnPostCall(typeKey, tipFrame, data)
    if not Tip.LinesOn() then
        local block = ns.Block
        if block then block.Drop(tipFrame) end
        return
    end
    if not Tip.Allowed(tipFrame) then return end
    local primary = Tip.IsPrimary(tipFrame, data)
    if primary == false then return end
    inPost[tipFrame] = typeKey
    if primary == true then prefetch(Tip.KINDS[typeKey], data) end

    Kit.SafeCall(bus.trigger, bus, "tooltip:fill", tipFrame, Tip.KINDS[typeKey], primary == true and data or nil)
    local list = legacy[typeKey]
    if list then
        for i = 1, #list do Kit.SafeCall(list[i], tipFrame, data) end
    end
    if primary == true and Tip.KINDS[typeKey] then
        Kit.SafeCall(bus.trigger, bus, "tooltip:block", tipFrame, Tip.KINDS[typeKey], data)
    end
    inPost[tipFrame] = nil
end

local function hookType(typeKey)
    if hooked[typeKey] then return true end
    local proc = _G.TooltipDataProcessor
    local enum = _G.Enum and _G.Enum.TooltipDataType
    local id = type(enum) == "table" and enum[typeKey] or nil
    if type(proc) ~= "table" or type(proc.AddTooltipPostCall) ~= "function" or id == nil then return false end
    local ok = pcall(proc.AddTooltipPostCall, id, function(tipFrame, data)
        local fn = Tip.OnPostCall
        if fn then fn(typeKey, tipFrame, data) end
    end)
    if ok then hooked[typeKey] = true end
    return ok
end

function Tip.AddLegacy(typeKey, handler)
    if type(typeKey) ~= "string" or type(handler) ~= "function" then return false end
    if not hookType(typeKey) then return false end
    local list = legacy[typeKey]
    if not list then
        list = {}
        legacy[typeKey] = list
    end
    list[#list + 1] = handler
    return true
end

function Tip.HookedTypes()
    local out = {}
    for typeKey in pairs(hooked) do out[#out + 1] = typeKey end
    table.sort(out)
    return out
end

for typeKey in pairs(Tip.KINDS) do hookType(typeKey) end

local Ctx = {}
Ctx.__index = Ctx

function Ctx:Item(itemID)
    local info, state = Kit.Items.Get(itemID or self.id)
    if state == "loading" then
        local id = Kit.Num(itemID or self.id)
        if id then self.waits[id] = true end
    end
    return info, state
end

local function shiftDown()
    local f = _G.IsShiftKeyDown
    if type(f) ~= "function" then return false end
    local ok, down = pcall(f)
    return ok and Kit.Bool(down) == true
end
Tip.ShiftDown = shiftDown

local function ownerOf(tipFrame)
    local f = tipFrame.GetOwner
    if type(f) ~= "function" then return nil end
    local ok, owner = pcall(f, tipFrame)
    if not ok or Kit.IsSecret(owner) then return nil end
    return owner
end
Tip.OwnerOf = ownerOf

function Tip.Context(tipFrame, kind, data)
    if type(kind) ~= "string" then return nil end
    local ctx = setmetatable({ tip = tipFrame, kind = kind, data = data, owner = ownerOf(tipFrame),
        compare = Tip.IsComparison(tipFrame), shift = shiftDown(), waits = {} }, Ctx)
    if kind == "item" then
        local okItem, _, link, id = pcall(compat.GetTooltipItem, tipFrame, data)
        link = okItem and Kit.Str(link) or nil
        id = okItem and Kit.Num(id) or nil
        if not id and link then id = Kit.Num(link:match("item:(%d+)")) end
        if not id then id = Kit.Num(dataField(data, "id")) end
        if not id or id <= 0 then return nil end
        ctx.id, ctx.link = id, link
        ctx.subject = "item:" .. id
        ctx.variant = link or ""
    elseif kind == "unit" then
        local guid = Kit.Str(dataField(data, "guid"))
        if not guid or guid == "" then return nil end
        local okUnit, _, unit = pcall(compat.GetTooltipUnit, tipFrame, data)
        ctx.guid, ctx.unit = guid, okUnit and Kit.Str(unit) or nil
        ctx.subject = "unit:" .. guid
    elseif kind == "minimap" then
        ctx.subject = "minimap"
    elseif kind == "object" and not Kit.Num(dataField(data, "id")) then

        ctx.subject = "object:"
    else
        local id = Kit.Num(dataField(data, "id"))
        if not id then return nil end
        ctx.id = id
        ctx.subject = kind .. ":" .. tostring(id)
    end

    local extra = Tip.ContextExtras and Tip.ContextExtras[kind]
    if extra then Kit.SafeCall(extra, ctx) end
    return ctx
end
