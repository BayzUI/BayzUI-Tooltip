local _, ns = ...
local type, pairs, ipairs, tonumber, tostring, select, pcall, next = type, pairs, ipairs, tonumber, tostring, select, pcall, next
local abs = math.abs

local Kit = ns.Kit or _G.BayzUIKit
if type(Kit) ~= "table" then
    local function secret(v) return type(issecretvalue) == "function" and issecretvalue(v) == true end
    Kit = {
        IsSecret = secret,
        Num = function(v)
            if secret(v) then return nil end
            v = tonumber(v)
            if v and v == v and v ~= math.huge and v ~= -math.huge then return v end
            return nil
        end,
        Str = function(v)
            if secret(v) then return nil end
            if type(v) == "string" then return v end
            if type(v) == "number" then return tostring(v) end
            return nil
        end,
        Bool = function(v)
            if secret(v) then return nil end
            if type(v) == "boolean" then return v end
            if type(v) == "number" then return v ~= 0 end
            return nil
        end,
        InCombat = function() return type(InCombatLockdown) == "function" and InCombatLockdown() and true or false end,
        Defer = function(_, fn) fn() end,
    }
end
local TooltipEngine = BayzUI_Tooltip
local PlatformBridge = ns.compat
local EventDispatcher = ns.events

local max, min, huge = math.max, math.min, math.huge
local Place = {}
ns.Place = Place

Place.PRESETS = {
    topLeft      = { cp = "BOTTOMRIGHT", cx = -14, cy = 14 },
    topCenter    = { cp = "BOTTOM",      cx = 0,   cy = 22 },
    topRight     = { cp = "BOTTOMLEFT",  cx = 18,  cy = 14 },
    bottomLeft   = { cp = "TOPRIGHT",    cx = -14, cy = -22 },
    bottomCenter = { cp = "TOP",         cx = 0,   cy = -26 },
    bottomRight  = { cp = "TOPLEFT",     cx = 22,  cy = -22 },
}
Place.FLIP_V = { topLeft = "bottomLeft", topCenter = "bottomCenter", topRight = "bottomRight",
                 bottomLeft = "topLeft", bottomCenter = "topCenter", bottomRight = "topRight" }
Place.FLIP_H = { topLeft = "topRight", topRight = "topLeft", bottomLeft = "bottomRight", bottomRight = "bottomLeft" }

Place.MIN_SIDE_ROOM = 340
Place.MOUSE_MARGIN = 2
Place.RESIZE_FOLLOW_PX = 32
Place.REST_PX = 4
local COMPARE_HEADER_ROOM = 20
local COMPARE_CURSOR_GAP = 8

local FALLBACK = { "topRight", "topLeft", "bottomRight", "bottomLeft", "topCenter", "bottomCenter" }
local OFFSETS = {
    BOTTOMLEFT = { 0, 0 }, BOTTOM = { 0.5, 0 }, BOTTOMRIGHT = { 1, 0 },
    LEFT = { 0, 0.5 }, CENTER = { 0.5, 0.5 }, RIGHT = { 1, 0.5 },
    TOPLEFT = { 0, 1 }, TOP = { 0.5, 1 }, TOPRIGHT = { 1, 1 },
}

local function num(v)
    return type(v) == "number" and v == v and v > -huge and v < huge
end

function Place.RectAt(point, x, y, w, h)
    local o = OFFSETS[point] or OFFSETS.BOTTOMLEFT
    local l, b = x - o[1] * w, y - o[2] * h
    return l, b, l + w, b + h
end

function Place.Clamp(l, b, r, t, sw, sh)
    local w, h = r - l, t - b
    if r > sw then l = sw - w end
    if l < 0 then l = 0 end
    if t > sh then b = sh - h end
    if b < 0 then b = 0 end
    return l, b, l + w, b + h
end

function Place.Contains(l, b, r, t, x, y, margin)
    margin = margin or 0
    return x >= l - margin and x <= r + margin and y >= b - margin and y <= t + margin
end

function Place.Overlaps(a, c, slack)
    slack = slack or 1
    return min(a[3], c[3]) - max(a[1], c[1]) > slack and min(a[4], c[4]) - max(a[2], c[2]) > slack
end

local function fitsV(d, y, h, sh)
    local yy = y + Place.PRESETS[d].cy
    if d:find("^top") then return yy + h <= sh end
    return yy - h >= 0
end

local function fitsH(d, x, width, sw)
    local xx = x + Place.PRESETS[d].cx
    if d:find("Right$") then return xx + width <= sw end
    if d:find("Left$") then return xx - width >= 0 end
    return xx - width / 2 >= 0 and xx + width / 2 <= sw
end

function Place.FitDirection(dir, x, y, w, h, sw, sh, current, minRoom)
    local P = Place.PRESETS
    if not P[dir or ""] then return dir end
    local pickW = max(w, minRoom or Place.MIN_SIDE_ROOM)
    if current and P[current] and fitsV(current, y, h, sh) and fitsH(current, x, w, sw) then
        return current
    end
    if not fitsV(dir, y, h, sh) and Place.FLIP_V[dir] and fitsV(Place.FLIP_V[dir], y, h, sh) then
        dir = Place.FLIP_V[dir]
    end
    local opposite = Place.FLIP_H[dir]
    if opposite then
        if (not fitsH(dir, x, pickW, sw) and fitsH(opposite, x, pickW, sw))
            or (not fitsH(dir, x, w, sw) and fitsH(opposite, x, w, sw)) then
            return opposite
        end
    elseif not fitsH(dir, x, w, sw) then
        local side = (dir:find("^top") and "top" or "bottom") .. (x < sw / 2 and "Right" or "Left")
        if P[side] and fitsH(side, x, w, sw) then return side end
    end
    return dir
end

local function cursorPlan(d, x, y, w, h, sw, sh)
    local p = Place.PRESETS[d]
    local px, py = x + p.cx, y + p.cy
    local l, b, r, t = Place.RectAt(p.cp, px, py, w, h)
    local cl, cb, cr, ct = Place.Clamp(l, b, r, t, sw, sh)
    return { dir = d, point = p.cp, x = px + cl - l, y = py + cb - b, l = cl, b = cb, r = cr, t = ct }
end

local function depth(plan, x, y)
    return min(x - plan.l, plan.r - x, y - plan.b, plan.t - y)
end

function Place.Cursor(input)
    if type(input) ~= "table" then return nil end
    local x, y, w, h, sw, sh = input.x, input.y, input.w, input.h, input.sw, input.sh
    if not (num(x) and num(y) and num(sw) and num(sh)) or sw <= 0 or sh <= 0 then return nil end
    local dir = Place.PRESETS[input.dir or ""] and input.dir or "topRight"
    if not (num(w) and num(h)) or w <= 0 or h <= 0 then

        local p = Place.PRESETS[dir]
        return { dir = dir, point = p.cp, x = x + p.cx, y = y + p.cy }
    end

    local margin = Place.MOUSE_MARGIN
    local keptDir = input.kept
    if Place.PRESETS[keptDir or ""] and input.keepUnitSide and not fitsV(keptDir, y, h, sh) then
        local opposite = Place.FLIP_V[keptDir]
        if opposite and fitsV(opposite, y, h, sh) then keptDir = opposite end
    end
    if Place.PRESETS[keptDir or ""] and fitsH(keptDir, x, w, sw) then
        local kept = cursorPlan(keptDir, x, y, w, h, sw, sh)
        if not Place.Contains(kept.l, kept.b, kept.r, kept.t, x, y, margin) then return kept end
    end
    local d = Place.FitDirection(dir, x, y, w, h, sw, sh, nil, input.minRoom)
    local plan = cursorPlan(d, x, y, w, h, sw, sh)
    if not Place.Contains(plan.l, plan.b, plan.r, plan.t, x, y, margin) then return plan end

    local tried, best, bestDepth = { [d] = true }, plan, depth(plan, x, y)
    local order = {}
    local flipV = Place.FLIP_V[d]
    if flipV then order[#order + 1] = flipV end
    if Place.FLIP_H[d] then order[#order + 1] = Place.FLIP_H[d] end
    if flipV and Place.FLIP_H[flipV] then order[#order + 1] = Place.FLIP_H[flipV] end
    for _, c in ipairs(FALLBACK) do order[#order + 1] = c end
    for _, c in ipairs(order) do
        if not tried[c] then
            tried[c] = true
            local other = cursorPlan(c, x, y, w, h, sw, sh)
            if not Place.Contains(other.l, other.b, other.r, other.t, x, y, margin) then return other end
            local dd = depth(other, x, y)
            if dd < bestDepth then best, bestDepth = other, dd end
        end
    end

    return best
end

local function restingPlan(previous, x, y, w, h, sw, sh, dx, dy, stableEdges)
    if not previous or not previous.l or w > sw or h > sh then return nil end
    local margin = Place.MOUSE_MARGIN + 1
    local minimum, maximum = 0, sw - w
    local t = min(sh, max(h, previous.t + dy))
    local b = t - h

    local preferredLeft = previous.l + dx
    local fitsAcross = stableEdges and (y < b - margin or y > t + margin)
    if not fitsAcross then
        if previous.dir:find("Right$") then
            minimum = max(minimum, x + margin)
        elseif previous.dir:find("Left$") then
            maximum = min(maximum, x - margin - w)
        end
    end
    if minimum > maximum then return nil end
    local l = min(maximum, max(minimum, preferredLeft))
    local r = l + w
    if Place.Contains(l, b, r, t, x, y, Place.MOUSE_MARGIN) then return nil end
    local offset = OFFSETS[previous.point]
    return { dir = previous.dir, point = previous.point, x = l + offset[1] * w, y = b + offset[2] * h,
        l = l, b = b, r = r, t = t }
end

function Place.Comparisons(input)
    if type(input) ~= "table" then return nil end
    local main, p, s, sw = input.main, input.p, input.s, input.sw
    if type(main) ~= "table" or not num(sw) then return nil end
    local pName, sName = "p", "s"
    if type(p) ~= "table" then p, s, pName, sName = s, nil, "s", nil end
    if type(p) ~= "table" then return nil end
    local maxTop = num(input.sh) and max(0, input.sh - COMPARE_HEADER_ROOM) or nil
    local function topFor(rect)
        if not maxTop then return main[4] end
        return min(maxTop, max(rect[4] - rect[2], main[4]))
    end
    local x, y = input.x, input.y
    local pixel = input.pixel or 0
    local function coversMouse(l, b, r, t)
        return x ~= nil and y ~= nil and Place.Contains(l, b, r, t, x, y, Place.MOUSE_MARGIN)
    end
    local function needsRepair(rect)
        return Place.Overlaps(main, rect) or rect[1] < -1 or rect[3] > sw + 1
            or (maxTop and abs(rect[4] - topFor(rect)) > 1)
            or (input.compact and abs(rect[1] - main[3]) > 1 and abs(rect[3] - main[1]) > 1)
            or coversMouse(rect[1], rect[2], rect[3], rect[4])
    end
    if not input.stable and not needsRepair(p) and not (s and (needsRepair(s) or Place.Overlaps(p, s))) then return nil end
    local left, rightRoom = main[1], sw - main[3]
    local pw, sw2 = p[3] - p[1], s and (s[3] - s[1]) or 0
    local rects = { [pName] = p, main = main }
    if s then rects[sName] = s end
    local function attach(who, rel, onLeft, edge, gap, previous)
        local rect = rects[who]
        local w, h = rect[3] - rect[1], rect[4] - rect[2]
        local top = topFor(rect)
        local adjacent = onLeft and edge - gap or edge + gap
        local l = onLeft and adjacent - w or adjacent
        local offset = 0
        if coversMouse(l, top - h, l + w, top) then

            local clearEdge = onLeft and (x - COMPARE_CURSOR_GAP) or (x + COMPARE_CURSOR_GAP)
            local shift = clearEdge - adjacent
            if (onLeft and shift >= 0) or (not onLeft and shift <= 0) then return nil end
            offset = clearEdge - edge
            l = l + shift
        end
        if l < 0 or l + w > sw then return nil end
        if pixel > 0 then

            local old = previous and previous[who]
            if old then
                local oldLeft, oldTop = main[1] + old.x, main[4] + old.y
                local inside = oldLeft >= 0 and oldLeft + w <= sw and oldTop >= h
                    and (not maxTop or oldTop <= maxTop)
                local separate = onLeft and oldLeft + w <= edge or not onLeft and oldLeft >= edge
                if inside and separate and abs(oldLeft - l) <= pixel + 0.001 and abs(oldTop - top) <= pixel + 0.001
                    and not coversMouse(oldLeft, oldTop - h, oldLeft + w, oldTop) then
                    l, top = oldLeft, oldTop
                end
            end
            return { who = who, rel = "main", point = "TOPLEFT", relPoint = "TOPLEFT",
                     x = l - main[1], y = top - main[4] }, onLeft and l or l + w
        end
        local relTop = rel == "main" and main[4] or topFor(rects[rel])
        return { who = who, rel = rel, point = onLeft and "TOPRIGHT" or "TOPLEFT",
                 relPoint = onLeft and "TOPLEFT" or "TOPRIGHT", x = offset, y = top - relTop }, onLeft and l or l + w
    end
    local function sameSide(onLeft, previous)
        local room = onLeft and left or rightRoom
        if pw + sw2 > room then return nil end
        local gap = min(pixel, (room - pw - sw2) / (s and 2 or 1))
        local near, far = pName, s and sName or nil
        if not onLeft and far then near, far = far, near end
        local first, edge = attach(near, "main", onLeft, onLeft and main[1] or main[3], gap, previous)
        if not first or not far then return first and { first } end
        local farRoom = onLeft and edge or sw - edge
        local farWidth = far == pName and pw or sw2
        local second = attach(far, near, onLeft, edge, min(gap, max(0, farRoom - farWidth)), previous)
        if second then return { first, second } end
    end
    local function split(leftTip, leftWidth, rightTip, rightWidth, previous)
        if leftWidth > left or rightWidth > rightRoom then return nil end
        local a = attach(leftTip, "main", true, main[1], min(pixel, left - leftWidth), previous)
        local b = attach(rightTip, "main", false, main[3], min(pixel, rightRoom - rightWidth), previous)
        if a and b then return { a, b } end
    end
    local function layoutFor(layout)
        local previous = layout == input.preferred and input.previous or nil
        if layout == "left" then return sameSide(true, previous) end
        if layout == "right" then return sameSide(false, previous) end
        if s and layout == "primaryLeft" then return split(pName, pw, sName, sw2, previous) end
        if s and layout == "secondaryLeft" then return split(sName, sw2, pName, pw, previous) end
    end
    if input.preferred then
        local plan = layoutFor(input.preferred)
        if plan then return plan, input.preferred end
    end
    local first, second = "left", "right"
    if left < rightRoom then first, second = second, first end
    for _, layout in ipairs({ first, second, "primaryLeft", "secondaryLeft" }) do
        local plan = layoutFor(layout)
        if plan then return plan, layout end
    end
end

local AnchorPlacementEngine = ns.AnchorPlacementEngine or {}
ns.AnchorPlacementEngine = AnchorPlacementEngine

local weak = { __mode = "k" }

TooltipEngine.CURSOR_DIRS = Place.PRESETS

local LEGACY_ANCHOR_MAP = {
    BOTTOMRIGHT = "topLeft", BOTTOM = "topCenter", BOTTOMLEFT = "topRight",
    TOPRIGHT = "bottomLeft", TOP = "bottomCenter", TOPLEFT = "bottomRight",
}

function TooltipEngine.ResolveCursorParams(anchorCfg)
    local dirKey = anchorCfg and anchorCfg.cursorDir
    if not Place.PRESETS[dirKey or ""] then
        if anchorCfg and anchorCfg.position == "cursorRight" then
            dirKey = "bottomRight"
        else
            dirKey = LEGACY_ANCHOR_MAP[anchorCfg and anchorCfg.cp or ""] or "topRight"
        end
    end
    local preset = Place.PRESETS[dirKey]
    return preset.cp, preset.cx, preset.cy, dirKey
end

local CORNER_ANCHOR_MAP = {
    defaultTopLeft = "TOPLEFT", defaultBottomLeft = "BOTTOMLEFT",
    defaultTopRight = "TOPRIGHT", defaultBottomRight = "BOTTOMRIGHT",
}
local CURSOR_MODES = { cursor = true, cursorRight = true }

function AnchorPlacementEngine.isFrameForbidden(frameObj)
    if frameObj == nil then return false end
    if Kit.IsSecret(frameObj) or type(frameObj) ~= "table" then return true end
    local f = frameObj.IsForbidden
    if type(f) ~= "function" then return false end
    local ok, forbidden = pcall(f, frameObj)
    return not ok or Kit.IsSecret(forbidden) or forbidden == true
end
local isForbidden = AnchorPlacementEngine.isFrameForbidden

local function generalCfg()
    local db = TooltipEngine.db
    return type(db) == "table" and type(db.general) == "table" and db.general or nil
end

local function shownTip(frame)
    local ok, v = pcall(frame.IsShown, frame)
    return ok and Kit.Bool(v) == true
end

local function ownerOf(tipFrame)
    if type(tipFrame.GetOwner) ~= "function" then return nil end
    local ok, owner = pcall(tipFrame.GetOwner, tipFrame)
    if not ok or Kit.IsSecret(owner) then return nil end
    return owner
end

local function isWorldOwner(owner)
    return owner == nil or owner == UIParent or owner == _G.WorldFrame
end

local function itemOwnerName(owner)
    if type(owner) ~= "table" or isForbidden(owner) or type(owner.GetName) ~= "function" then return nil end
    local ok, name = pcall(owner.GetName, owner)
    return ok and Kit.Str(name) or nil
end

local function isBayzUIBagSlot(owner)
    local name = itemOwnerName(owner)
    return name ~= nil and name:find("^BayzUIBagsSlot%d+$") ~= nil
end

function AnchorPlacementEngine.isInventoryItemSlot(owner)
    local name = itemOwnerName(owner)
    return name and (name:match("^BayzUIBagsSlot%d+$") or name:match("^Character%a+Slot$")) ~= nil
end

local lastSize = setmetatable({}, weak)

local function scaleOf(frame)
    local ok, s = pcall(frame.GetEffectiveScale, frame)
    s = ok and Kit.Num(s) or nil
    if not s or s <= 0 then return 1 end
    return s
end

local function screenFor(tipFrame)
    local okW, w = pcall(UIParent.GetWidth, UIParent)
    local okH, h = pcall(UIParent.GetHeight, UIParent)
    w, h = okW and Kit.Num(w) or nil, okH and Kit.Num(h) or nil
    if not w or not h then return nil end
    local k = scaleOf(UIParent) / scaleOf(tipFrame)
    return w * k, h * k
end

local function cursorFor(tipFrame)
    if type(GetCursorPosition) ~= "function" then return nil end
    local x, y = GetCursorPosition()
    x, y = Kit.Num(x), Kit.Num(y)
    if not x or not y then return nil end
    local s = scaleOf(tipFrame)
    return x / s, y / s
end

local function sizeOf(tipFrame)
    local okW, w = pcall(tipFrame.GetWidth, tipFrame)
    local okH, h = pcall(tipFrame.GetHeight, tipFrame)
    w, h = okW and Kit.Num(w) or nil, okH and Kit.Num(h) or nil
    if w and h and w > 0 and h > 0 then
        lastSize[tipFrame] = { w, h }
        return w, h
    end
    local last = lastSize[tipFrame]
    if last then return last[1], last[2] end
    return nil, nil
end

local function rectIn(frame, ref)
    if type(frame) ~= "table" or type(frame.GetRect) ~= "function" then return nil end
    local ok, l, b, w, h = pcall(frame.GetRect, frame)
    l, b, w, h = ok and Kit.Num(l), ok and Kit.Num(b), ok and Kit.Num(w), ok and Kit.Num(h)
    if not (l and b and w and h) or w <= 0 or h <= 0 then return nil end
    local k = scaleOf(frame) / scaleOf(ref)
    return { l * k, b * k, (l + w) * k, (b + h) * k }
end
AnchorPlacementEngine.rectIn = rectIn

local applied = setmetatable({}, weak)

local function pointIntact(tipFrame, a)
    local okN, n = pcall(tipFrame.GetNumPoints, tipFrame)
    if not okN or Kit.Num(n) ~= 1 then return false end
    local ok, p, rel, rp, x, y = pcall(tipFrame.GetPoint, tipFrame, 1)
    if not ok or Kit.IsSecret(p) or Kit.IsSecret(rel) or Kit.IsSecret(rp) then return false end
    x, y = Kit.Num(x), Kit.Num(y)
    return p == a.point and rel == a.rel and rp == a.relPoint and x ~= nil and y ~= nil
        and abs(x - a.x) <= 0.5 and abs(y - a.y) <= 0.5
end

function AnchorPlacementEngine.setPoint(tipFrame, point, rel, relPoint, x, y)
    local a = applied[tipFrame]
    if a and a.point == point and a.rel == rel and a.relPoint == relPoint and abs(a.x - x) <= 0.5
        and abs(a.y - y) <= 0.5 and pointIntact(tipFrame, a) then
        return false
    end
    tipFrame:ClearAllPoints()
    tipFrame:SetPoint(point, rel, relPoint, x, y)
    applied[tipFrame] = { point = point, rel = rel, relPoint = relPoint, x = x, y = y }
    return true
end

local gates = setmetatable({}, weak)
local gateHooked = setmetatable({}, weak)

local function gated(tipFrame)
    local g = gates[tipFrame]
    return g ~= nil and next(g) ~= nil
end

function TooltipEngine.GateAlpha(tipFrame)
    if gated(tipFrame) then return 0 end
    return 1
end

local function setAlphaIfNeeded(tipFrame, want)
    local ok, cur = pcall(tipFrame.GetAlpha, tipFrame)
    if not ok or Kit.IsSecret(cur) or cur ~= want then pcall(tipFrame.SetAlpha, tipFrame, want) end
end

local emptied = setmetatable({}, weak)

local function emptyContent(tipFrame)
    local saved = emptied[tipFrame]
    if not saved then
        saved = setmetatable({}, weak)
        emptied[tipFrame] = saved
    end
    local function zero(...)
        for i = 1, select("#", ...) do
            local obj = select(i, ...)
            if type(obj) == "table" and type(obj.SetAlpha) == "function" then
                local ok, a = pcall(obj.GetAlpha, obj)
                if ok and not Kit.IsSecret(a) and a ~= 0 then
                    if saved[obj] == nil then saved[obj] = a end
                    pcall(obj.SetAlpha, obj, 0)
                end
            end
        end
    end
    if type(tipFrame.GetRegions) == "function" then zero(tipFrame:GetRegions()) end
    if type(tipFrame.GetChildren) == "function" then zero(tipFrame:GetChildren()) end

    local cards = ns.CardThemeRenderer
    if cards and cards.holdGloss then cards.holdGloss(tipFrame, true) end
end

local function restoreContent(tipFrame)
    local saved = emptied[tipFrame]
    if not saved then return end
    emptied[tipFrame] = nil
    local cards = ns.CardThemeRenderer
    if cards and cards.holdGloss then cards.holdGloss(tipFrame, false) end
    for obj, a in pairs(saved) do

        local ok, cur = pcall(obj.GetAlpha, obj)
        if ok and not Kit.IsSecret(cur) and cur == 0 then pcall(obj.SetAlpha, obj, a) end
    end
end

local function applyGateAlpha(tipFrame)
    local want = gated(tipFrame) and 0 or 1
    if want == 1 then restoreContent(tipFrame) end
    if want == 1 and TooltipEngine.IsTooltipWaiting and TooltipEngine.IsTooltipWaiting(tipFrame) then want = 0 end
    setAlphaIfNeeded(tipFrame, want)
end

local function keepTransparent(self)
    if gated(self) then
        setAlphaIfNeeded(self, 0)
    elseif emptied[self] then
        restoreContent(self)
    end
end

local function keepTransparentEachFrame(self)
    if not gated(self) then return end
    local ok, cur = pcall(self.GetAlpha, self)
    if ok and not Kit.IsSecret(cur) and cur == 0 then return end
    pcall(self.SetAlpha, self, 0)
    emptyContent(self)
end

local function hookGate(tipFrame)
    if gateHooked[tipFrame] then return end
    gateHooked[tipFrame] = true

    for _, method in ipairs({ "Show", "SetShown" }) do
        if type(tipFrame[method]) == "function" then pcall(hooksecurefunc, tipFrame, method, keepTransparent) end
    end
    if type(tipFrame.HookScript) == "function" then
        pcall(tipFrame.HookScript, tipFrame, "OnShow", keepTransparent)
        pcall(tipFrame.HookScript, tipFrame, "OnUpdate", keepTransparentEachFrame)
        pcall(tipFrame.HookScript, tipFrame, "OnHide", function(self)
            if gates[self] or emptied[self] then
                gates[self] = nil
                applyGateAlpha(self)
            end
        end)
    end
end

function AnchorPlacementEngine.setGate(tipFrame, name, value)
    if type(tipFrame) ~= "table" or isForbidden(tipFrame) then return end
    local g = gates[tipFrame]
    if value ~= nil and value ~= false then
        hookGate(tipFrame)
        if not g then
            g = {}
            gates[tipFrame] = g
        end
        g[name] = value
    elseif g then
        g[name] = nil
        if next(g) == nil then gates[tipFrame] = nil end
    else
        return
    end
    applyGateAlpha(tipFrame)
end

function AnchorPlacementEngine.onNewOwner(tipFrame, owner)
    local g = gates[tipFrame]
    if not g then return end
    g.fade, g.combat = nil, nil
    if g.left ~= nil and (isWorldOwner(owner) or g.left ~= owner) then g.left = nil end
    if next(g) == nil then gates[tipFrame] = nil end
    applyGateAlpha(tipFrame)
end

function AnchorPlacementEngine.gateReasons(tipFrame)
    local out = {}
    for k in pairs(gates[tipFrame] or {}) do out[#out + 1] = k end
    table.sort(out)
    return out
end

local cursorDriver = CreateFrame("Frame")
cursorDriver:Hide()
local activeCursorTarget, lastCursorTarget = nil, nil
local worldUnitGUID, worldSubject
local CURSOR_REFILL_GAP = 0.25

function AnchorPlacementEngine.refreshCursorTooltipPosition(repick)
    local target = activeCursorTarget
    if not target then return end
    local tipFrame = target.tip

    local x, y = cursorFor(tipFrame)
    local sw, sh = screenFor(tipFrame)
    if not x or not sw then return end
    local okN, n = pcall(tipFrame.GetNumPoints, tipFrame)
    n = okN and Kit.Num(n) or nil
    local w, h
    if n and n > 1 then

        w, h = target.lastW, target.lastH
        tipFrame:ClearAllPoints()
        applied[tipFrame] = nil
    else
        w, h = sizeOf(tipFrame)
    end
    local comparisonHeight, comparisonMoved = AnchorPlacementEngine.comparisonHeight(tipFrame, target.compareLayout ~= nil)
    local world = tipFrame == GameTooltip and isWorldOwner(target.owner)
    local unitGUID = world and worldUnitGUID or nil
    local subject = world and worldSubject or nil
    local subjectChanged = subject ~= nil and target.subject ~= subject
    local still = target.lastX == x and target.lastY == y
    local pinTopLeft = target.stableEdges == true and w ~= nil and h ~= nil
    if not repick and not subjectChanged and still and target.lastW == w and target.lastH == h and target.sw == sw and target.sh == sh
        and target.comparisonHeight == comparisonHeight and target.pinnedTopLeft == pinTopLeft
        and applied[tipFrame] and pointIntact(tipFrame, applied[tipFrame]) then
        if comparisonMoved then AnchorPlacementEngine.repairComparisons(tipFrame) end
        return
    end

    local dx, dy = x - (target.pickX or x), y - (target.pickY or y)
    local movement = max(abs(dx), abs(dy))
    local steadyItem = target.bagSlot or (target.content and target.content:match("^item:"))
    local rests = (steadyItem or not target.stableEdges) and target.pickX ~= nil and movement <= Place.REST_PX
    local sameHover = not repick and not subjectChanged
    local keepSide = sameHover and (target.stableEdges or unitGUID ~= nil or target.compareLayout ~= nil or rests)
    local plan
    local nearbyResize = (w ~= target.lastW or h ~= target.lastH) and movement <= Place.RESIZE_FOLLOW_PX

    local opposite = target.plan and Place.FLIP_V[target.plan.dir]
    local verticalFlip = opposite and w and h and movement > Place.RESIZE_FOLLOW_PX
        and not fitsV(target.plan.dir, y, h, sh) and fitsV(opposite, y, h, sh) and fitsH(opposite, x, w, sw)
    if sameHover and not verticalFlip and (rests or nearbyResize or target.stableEdges) and w and h then
        plan = restingPlan(target.plan, x, y, w, h, sw, sh, rests and 0 or dx, rests and 0 or dy, target.stableEdges)
    end
    plan = plan or Place.Cursor({ dir = target.dir, kept = keepSide and target.curDir or nil,
        keepUnitSide = unitGUID ~= nil or verticalFlip, x = x, y = y, w = w, h = h, sw = sw, sh = sh })
    if not plan then return end

    if repick or subjectChanged or not rests then target.pickX, target.pickY = x, y end
    target.lastX, target.lastY, target.lastW, target.lastH = x, y, w, h
    if not rests then target.placedCursorX, target.placedCursorY = x, y end
    target.sw, target.sh = sw, sh
    target.comparisonHeight = comparisonHeight
    if subject then target.subject = subject end
    target.curDir, target.plan, target.pinnedTopLeft = plan.dir, plan, pinTopLeft

    if pinTopLeft then
        AnchorPlacementEngine.setPoint(tipFrame, "TOPLEFT", UIParent, "BOTTOMLEFT", plan.l, plan.t)
    else
        AnchorPlacementEngine.setPoint(tipFrame, plan.point, UIParent, "BOTTOMLEFT", plan.x, plan.y)
    end
    AnchorPlacementEngine.repairComparisons(tipFrame)
end

cursorDriver:SetScript("OnUpdate", function()
    local target = activeCursorTarget
    if not target or not shownTip(target.tip) then
        AnchorPlacementEngine.releaseCursorTracking()
        return
    end
    AnchorPlacementEngine.refreshCursorTooltipPosition()
end)

function AnchorPlacementEngine.releaseCursorTracking(tipFrame)
    if activeCursorTarget and (not tipFrame or activeCursorTarget.tip == tipFrame) then
        activeCursorTarget.releasedAt = GetTime()
        lastCursorTarget = activeCursorTarget
        activeCursorTarget = nil
        cursorDriver:Hide()
    end
end

function TooltipEngine.CursorPlacementSample(tipFrame)
    local target = activeCursorTarget
    if not target or target.tip ~= tipFrame then return end
    local point = applied[tipFrame]
    if target.pinnedTopLeft and point and point.point == "TOPLEFT" then
        return target.placedCursorX, target.placedCursorY, point.x, point.y, target.curDir
    end
    return target.placedCursorX, target.placedCursorY
end

function AnchorPlacementEngine.isFollowing(tipFrame)
    return activeCursorTarget ~= nil and activeCursorTarget.tip == tipFrame
end

local function trackCursorTooltip(tipFrame, ownerFrame, anchorCfg)
    local _, _, _, dir = TooltipEngine.ResolveCursorParams(anchorCfg)
    local target = activeCursorTarget or lastCursorTarget
    if not target or target.tip ~= tipFrame or target.owner ~= ownerFrame or target.dir ~= dir
        or (target.releasedAt and GetTime() - target.releasedAt > CURSOR_REFILL_GAP) then
        target = { tip = tipFrame, owner = ownerFrame, dir = dir,
            bagSlot = isBayzUIBagSlot(ownerFrame), stableEdges = tipFrame == GameTooltip }
    end
    target.releasedAt = nil
    activeCursorTarget, lastCursorTarget = target, nil
    AnchorPlacementEngine.refreshCursorTooltipPosition()
    cursorDriver:Show()
end

if type(GameTooltip.SetPoint) == "function" then
    hooksecurefunc(GameTooltip, "SetPoint", function(tip)
        local target = activeCursorTarget
        if not target or target.tip ~= tip or not target.pinnedTopLeft
            or not target.plan or isForbidden(tip) or ownerOf(tip) ~= target.owner then return end
        local ok, points = Kit.SafeCall(tip.GetNumPoints, tip)
        points = ok and Kit.Num(points)
        if points and points > 1 then
            AnchorPlacementEngine.setPoint(tip, "TOPLEFT", UIParent, "BOTTOMLEFT", target.plan.l, target.plan.t)
        end
    end)
end

local internalOwnerLock = false

function AnchorPlacementEngine.bindTooltipToCursor(tipFrame, ownerFrame, anchorCfg, how)
    if how == "owner" then
        internalOwnerLock = true
        local ok = pcall(tipFrame.SetOwner, tipFrame, ownerFrame or UIParent, "ANCHOR_NONE")
        internalOwnerLock = false
        if not ok then return false end
    elseif how == "type" and type(tipFrame.SetAnchorType) == "function" then
        pcall(tipFrame.SetAnchorType, tipFrame, "ANCHOR_NONE")
    end
    trackCursorTooltip(tipFrame, ownerFrame, anchorCfg)
    return true
end

local function cursorSettingFor(tipFrame, ownerFrame, anyTip)
    if (tipFrame ~= GameTooltip and not anyTip) or type(tipFrame) ~= "table" then return nil end
    local g = generalCfg()
    local cfg = g and g.anchor
    if type(cfg) ~= "table" or not CURSOR_MODES[cfg.position] then return nil end
    if cfg.returnInCombat and Kit.InCombat() then return nil end
    if type(IsUsingGamepad) == "function" and IsUsingGamepad() then return nil end
    if isForbidden(tipFrame) or isForbidden(ownerFrame) then return nil end
    return cfg
end

local bayzuiOwner = setmetatable({}, weak)
local function calledByBayzUI()
    if type(debugstack) ~= "function" then return false end
    local ok, stack = pcall(debugstack, 2, 10, 0)
    if not ok or type(stack) ~= "string" then return false end
    for line in stack:gmatch("[^\n]+") do

        if line:find("AddOns[\\/]BayzUI%-") and not line:find("AnchorPosition%.lua") then return true end
    end
    return false
end

local function isBayzUIOwner(ownerFrame)
    if isWorldOwner(ownerFrame) or type(ownerFrame) ~= "table" then return calledByBayzUI() end
    local known = bayzuiOwner[ownerFrame]
    if known == nil then
        known = calledByBayzUI()
        bayzuiOwner[ownerFrame] = known
    end
    return known
end

function AnchorPlacementEngine.followCursorForBayzUI(tipFrame, ownerFrame, anchorType)

    if anchorType == nil or Kit.IsSecret(anchorType) or anchorType == "ANCHOR_NONE" then return false end
    local cfg = cursorSettingFor(tipFrame, ownerFrame)
    if not cfg or not isBayzUIOwner(ownerFrame) then return false end
    return AnchorPlacementEngine.bindTooltipToCursor(tipFrame, ownerFrame, cfg, "type")
end

function TooltipEngine.FollowCursor(tipFrame, ownerFrame)
    local cfg = cursorSettingFor(tipFrame, ownerFrame, true)
    if not cfg then return false end
    return AnchorPlacementEngine.bindTooltipToCursor(tipFrame, ownerFrame, cfg, "owner")
end

function TooltipEngine.RefreshCursorPlacement(tipFrame, ownerFrame)
    local target = activeCursorTarget
    if target and target.tip == tipFrame and target.owner == ownerFrame then
        AnchorPlacementEngine.refreshCursorTooltipPosition()
    end
    AnchorPlacementEngine.repairComparisons(tipFrame)
end

function AnchorPlacementEngine.followCursorKeepContent(tipFrame, ownerFrame)
    local cfg = cursorSettingFor(tipFrame, ownerFrame)
    if not cfg then return false end
    return AnchorPlacementEngine.bindTooltipToCursor(tipFrame, ownerFrame, cfg, "type")
end
if type(ContainerFrameItemButton_CalculateItemTooltipAnchors) == "function" then
    hooksecurefunc("ContainerFrameItemButton_CalculateItemTooltipAnchors", function(button, tipFrame)
        if tipFrame ~= GameTooltip or not isBayzUIBagSlot(button) then return end
        AnchorPlacementEngine.followCursorKeepContent(tipFrame, button)
    end)
end

local function ownedBy(c, mainTip)
    return c and not isForbidden(c) and shownTip(c) and ownerOf(c) == mainTip
end

local function comparisonFrames(mainTip)
    local okList, list = pcall(function() return mainTip.shoppingTooltips end)
    if okList and type(list) == "table" and not Kit.IsSecret(list) then return list[1], list[2] end
end

local function itemGUID(tipFrame)
    local ok, data = pcall(tipFrame.GetTooltipData, tipFrame)
    if not ok or type(data) ~= "table" or Kit.IsSecret(data) then return nil end
    local guid = Kit.Str(data.guid)
    return guid ~= "" and guid or nil, Kit.Num(data.id)
end

local function comparisonItemKey(tipFrame)
    if not tipFrame then return nil end
    local guid, id = itemGUID(tipFrame)
    return guid or id
end

function AnchorPlacementEngine.bagComparisonContext(tipFrame)
    if tipFrame ~= _G.ShoppingTooltip1 and tipFrame ~= _G.ShoppingTooltip2 then return end
    if ownerOf(tipFrame) ~= GameTooltip then return end
    local owner, item = ownerOf(GameTooltip), comparisonItemKey(GameTooltip)
    if item and isBayzUIBagSlot(owner) then return owner, item end
end

local function visibleComparison(tipFrame, mainTip)
    return ownedBy(tipFrame, mainTip) and not (gates[tipFrame] and gates[tipFrame].sameItem)
end

function AnchorPlacementEngine.comparisonHeight(mainTip, checkAnchors)
    local p, s = comparisonFrames(mainTip)
    local height, moved = 0, false
    for _, tipFrame in pairs({ p, s }) do
        if visibleComparison(tipFrame, mainTip) then
            local ok, h = pcall(tipFrame.GetHeight, tipFrame)
            h = ok and Kit.Num(h) or nil
            if h then height = max(height, h * scaleOf(tipFrame) / scaleOf(mainTip)) end
            if checkAnchors and applied[tipFrame] and not pointIntact(tipFrame, applied[tipFrame]) then moved = true end
        end
    end
    return height, moved
end

local function updateSelfComparison(mainTip, tipFrame, mainGUID)
    if not ownedBy(tipFrame, mainTip) then return end

    local duplicate = mainGUID ~= nil and itemGUID(tipFrame) == mainGUID
    local wasDuplicate = gates[tipFrame] ~= nil and gates[tipFrame].sameItem == true
    if duplicate ~= wasDuplicate then
        AnchorPlacementEngine.setGate(tipFrame, "sameItem", duplicate)
        if duplicate then emptyContent(tipFrame) end
    end
end

function AnchorPlacementEngine.repairComparisons(mainTip)
    if type(mainTip) ~= "table" or isForbidden(mainTip) then return end
    local p, s = comparisonFrames(mainTip)
    if not ownedBy(p, mainTip) then p = nil end
    if not ownedBy(s, mainTip) then s = nil end
    local omitP = p and gates[p] and gates[p].sameItem
    local omitS = s and gates[s] and gates[s].sameItem
    if omitP then p = nil end
    if omitS then s = nil end
    if not p and not s then return end
    local main = rectIn(mainTip, UIParent)
    local pr, sr = p and rectIn(p, UIParent), s and rectIn(s, UIParent)
    local sw, sh = screenFor(UIParent)
    if not main or not sw or (p and not pr) or (s and not sr) then return end
    local x, y, target
    if AnchorPlacementEngine.isFollowing(mainTip) then
        x, y = cursorFor(UIParent)
        if activeCursorTarget.bagSlot then target = activeCursorTarget end
    end
    local mainKey, pKey, sKey, previous
    if target then
        mainKey, pKey, sKey = comparisonItemKey(mainTip), comparisonItemKey(p), comparisonItemKey(s)
        local saved = target.comparePositions
        if saved and mainKey and mainKey == saved.mainKey and pKey == saved.pKey and sKey == saved.sKey then
            previous = saved.cards
        end
    end

    local plan, layout = Place.Comparisons({ main = main, p = pr, s = sr, sw = sw, sh = sh, x = x, y = y,
        compact = omitP or omitS, stable = target ~= nil, preferred = target and target.compareLayout,
        pixel = target and 1 / scaleOf(UIParent), previous = previous })
    if not plan then return end
    if target then
        local cards = {}
        for _, step in ipairs(plan) do cards[step.who] = step end
        target.compareLayout = layout
        target.comparePositions = { mainKey = mainKey, pKey = pKey, sKey = sKey, cards = cards }
    end
    local frames = { main = mainTip, p = p, s = s }
    for _, step in ipairs(plan) do
        local f, rel = frames[step.who], frames[step.rel]
        local scale = scaleOf(UIParent) / scaleOf(f)
        AnchorPlacementEngine.setPoint(f, step.point, rel, step.relPoint, step.x * scale, step.y * scale)
    end
end

local repairNext = setmetatable({}, weak)
function AnchorPlacementEngine.flushComparisons()
    local list = repairNext
    repairNext = setmetatable({}, weak)
    for tipFrame in pairs(list) do
        if AnchorPlacementEngine.isFollowing(tipFrame) then AnchorPlacementEngine.refreshCursorTooltipPosition() end
        AnchorPlacementEngine.repairComparisons(tipFrame)
    end
end
local function queueComparisonRepair(mainTip)
    repairNext[mainTip] = true
    Kit.Defer("BayzUI-Tooltip:compare", AnchorPlacementEngine.flushComparisons)
end
do
    local manager = _G.TooltipComparisonManager
    if type(manager) == "table" and type(manager.AnchorShoppingTooltips) == "function" then
        hooksecurefunc(manager, "AnchorShoppingTooltips", function(self)
            local ok, mainTip = pcall(function() return self.tooltip end)
            if not ok or type(mainTip) ~= "table" or Kit.IsSecret(mainTip) then mainTip = GameTooltip end
            if isForbidden(mainTip) then return end
            local p, s = comparisonFrames(mainTip)
            local guid = itemGUID(mainTip)
            updateSelfComparison(mainTip, p, guid)
            updateSelfComparison(mainTip, s, guid)
            if AnchorPlacementEngine.isFollowing(mainTip) then AnchorPlacementEngine.refreshCursorTooltipPosition() end
            AnchorPlacementEngine.repairComparisons(mainTip)
            queueComparisonRepair(mainTip)
        end)
    end
    for _, tipFrame in pairs({ _G.ShoppingTooltip1, _G.ShoppingTooltip2, _G.ItemRefShoppingTooltip1, _G.ItemRefShoppingTooltip2 }) do
        if tipFrame.HookScript then
            tipFrame:HookScript("OnSizeChanged", function(self)
                if isForbidden(self) or not shownTip(self) then return end
                local mainTip = ownerOf(self)
                if mainTip and not isForbidden(mainTip) then queueComparisonRepair(mainTip) end
            end)
        end
    end
end

function AnchorPlacementEngine.commitStaticPlacement(tipFrame, anchorCfg)
    local point = anchorCfg.p or "BOTTOMRIGHT"
    local x = tonumber(anchorCfg.x) or -((_G.CONTAINER_OFFSET_X or 0) + 13)
    local y = tonumber(anchorCfg.y) or (_G.CONTAINER_OFFSET_Y or 0)
    AnchorPlacementEngine.setPoint(tipFrame, point, UIParent, point, x, y)
end

function AnchorPlacementEngine.commitCornerPin(tipFrame, corner)
    local ok, _, relFrame = pcall(tipFrame.GetPoint, tipFrame, 1)
    if not ok or Kit.IsSecret(relFrame) then return end
    relFrame = relFrame or _G.GameTooltipDefaultContainer or UIParent
    AnchorPlacementEngine.setPoint(tipFrame, corner, relFrame, corner, 0, 0)
end

function AnchorPlacementEngine.determineHoveredUnitContext()
    local focus = PlatformBridge.GetMouseFocus()
    local unitToken, hasUnitFrame
    if type(focus) == "table" and not isForbidden(focus) then
        local okUnit, u = pcall(function() return focus.unit end)
        if okUnit and u ~= nil then
            unitToken, hasUnitFrame = u, true
        elseif type(focus.GetAttribute) == "function" then
            local okAttr, a = pcall(focus.GetAttribute, focus, "unit")
            unitToken = okAttr and a or nil
        end
    end
    if Kit.IsSecret(unitToken) or type(unitToken) ~= "string" then unitToken = "mouseover" end
    return unitToken, hasUnitFrame
end

function AnchorPlacementEngine.commitAnchorRule(tipFrame, ownerFrame, anchorCfg, hasUnitFrame, isFallbackPass)
    if type(anchorCfg) ~= "table" then return false end
    local combat = Kit.InCombat()
    if anchorCfg.hiddenInCombat and combat then
        AnchorPlacementEngine.setGate(tipFrame, "combat", true)
        return false
    end
    if (anchorCfg.returnInCombat and combat) or (anchorCfg.returnOnUnitFrame and hasUnitFrame) then return false end
    local mode = anchorCfg.position
    if mode == "inherit" then
        if not isFallbackPass then
            local g = generalCfg()
            return AnchorPlacementEngine.commitAnchorRule(tipFrame, ownerFrame, g and g.anchor, hasUnitFrame, true)
        end
    elseif CURSOR_MODES[mode] then

        return AnchorPlacementEngine.bindTooltipToCursor(tipFrame, ownerFrame, anchorCfg, "none")
    elseif mode == "static" then
        AnchorPlacementEngine.commitStaticPlacement(tipFrame, anchorCfg)
    elseif CORNER_ANCHOR_MAP[mode] then
        AnchorPlacementEngine.commitCornerPin(tipFrame, CORNER_ANCHOR_MAP[mode])
    end
    return false
end

function TooltipEngine:PositionTooltip(tipFrame, ownerFrame)
    if tipFrame ~= GameTooltip or type(self.db) ~= "table" then return end
    local unitToken, hasUnitFrame = AnchorPlacementEngine.determineHoveredUnitContext()
    local unitCfg = self.db.unit or {}
    local cfg, fallback = self.db.general.anchor, true
    local okPlayer, isPlayer = pcall(UnitIsPlayer, unitToken)
    local okExists, exists = pcall(UnitExists, unitToken)
    if okPlayer and Kit.Bool(isPlayer) and unitCfg.player then
        cfg, fallback = unitCfg.player.anchor, false
    elseif okExists and Kit.Bool(exists) and unitCfg.npc then
        cfg, fallback = unitCfg.npc.anchor, false
    end
    if not AnchorPlacementEngine.commitAnchorRule(tipFrame, ownerFrame, cfg, hasUnitFrame, fallback) then
        AnchorPlacementEngine.releaseCursorTracking(tipFrame)
    end
end

local function isBagBarButton(ownerFrame)
    if not ownerFrame or isForbidden(ownerFrame) then return false end
    if ownerFrame == _G.MainMenuBarBackpackButton then return true end
    if type(ownerFrame.GetName) ~= "function" then return false end
    local ok, name = pcall(ownerFrame.GetName, ownerFrame)
    name = ok and Kit.Str(name) or nil
    return name ~= nil and (name:match("^CharacterBag%d+Slot$") ~= nil or name:match("^CharacterReagentBag%d+Slot$") ~= nil)
end

local function placeBagBarTooltip(tipFrame, ownerFrame)
    local g = generalCfg()
    local cfg = g and g.anchor
    if type(cfg) ~= "table" or isForbidden(tipFrame) then return false end
    local combat = Kit.InCombat()
    if combat and cfg.hiddenInCombat then
        AnchorPlacementEngine.setGate(tipFrame, "combat", true)
    elseif CURSOR_MODES[cfg.position] then

        return AnchorPlacementEngine.followCursorKeepContent(tipFrame, ownerFrame)
    elseif cfg.position == "static" and (not combat or not cfg.returnInCombat)
        and type(tipFrame.SetAnchorType) == "function" then
        if pcall(tipFrame.SetAnchorType, tipFrame, "ANCHOR_NONE") then
            AnchorPlacementEngine.commitStaticPlacement(tipFrame, cfg)
        end
    end
    return false
end

local COMPARE_TIPS = {}
for _, c in pairs({ _G.ShoppingTooltip1, _G.ShoppingTooltip2 }) do COMPARE_TIPS[#COMPARE_TIPS + 1] = c end
local function compareFade(mainTip, on)
    for _, c in ipairs(COMPARE_TIPS) do
        if on then
            if shownTip(c) and not isForbidden(c) and ownerOf(c) == mainTip then AnchorPlacementEngine.setGate(c, "fade", true) end
        elseif gates[c] and gates[c].fade then
            AnchorPlacementEngine.setGate(c, "fade", nil)
        end
    end
end
for _, c in ipairs(COMPARE_TIPS) do
    if type(c.SetOwner) == "function" then
        hooksecurefunc(c, "SetOwner", function(self)
            if gates[self] and gates[self].fade then AnchorPlacementEngine.setGate(self, "fade", nil) end
        end)
    end
end

hooksecurefunc(GameTooltip, "SetOwner", function(tipFrame, ownerFrame, anchorType)
    if internalOwnerLock then return end
    AnchorPlacementEngine.onNewOwner(tipFrame, ownerFrame)
    compareFade(tipFrame, false)
    local target = activeCursorTarget

    if not Kit.IsSecret(anchorType) and anchorType == "ANCHOR_NONE" and target and target.stableEdges
        and target.tip == tipFrame and target.owner == ownerFrame then return end
    local following
    if anchorType and not Kit.IsSecret(anchorType) and anchorType ~= "ANCHOR_NONE" and isBagBarButton(ownerFrame) then
        following = placeBagBarTooltip(tipFrame, ownerFrame)
    else
        following = AnchorPlacementEngine.followCursorForBayzUI(tipFrame, ownerFrame, anchorType)
    end
    if not following then AnchorPlacementEngine.releaseCursorTracking(tipFrame) end
end)

hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tipFrame, ownerFrame)
    if isForbidden(tipFrame) or isForbidden(ownerFrame) then return end
    TooltipEngine:PositionTooltip(tipFrame, ownerFrame)
    EventDispatcher:trigger("tooltip:anchor", tipFrame, ownerFrame)
end)

EventDispatcher:attachTrigger("tooltip:hide", function(_, tipFrame)
    AnchorPlacementEngine.releaseCursorTracking(tipFrame)
    applied[tipFrame] = nil
end)

if type(GameTooltip.FadeOut) == "function" then
    hooksecurefunc(GameTooltip, "FadeOut", function(self)
        local g = generalCfg()

        if g and not g.fadeOut and self:IsShown() then
            AnchorPlacementEngine.setGate(self, "fade", true)
            emptyContent(self)
            compareFade(self, true)
            pcall(self.Hide, self)
        end
    end)
end

do
    local LEAVE_SPEED = 1000
    local STILL_TIME = 0.3
    local EDGE_ROOM = 32
    local lastX, lastY, dx, dy
    local speed, sinceMove, done = 0, 0, false
    local leftSet = false
    local LEAVE_TIPS = {}
    for _, tipFrame in pairs({ GameTooltip, _G.ShoppingTooltip1, _G.ShoppingTooltip2 }) do
        LEAVE_TIPS[#LEAVE_TIPS + 1] = tipFrame
    end

    function AnchorPlacementEngine.leftWindow()
        local g = generalCfg()
        if g and g.closeOnWindowLeave == false then return end
        if type(IsMouselooking) == "function" and IsMouselooking() then return end
        if type(IsUsingGamepad) == "function" and IsUsingGamepad() then return end
        for _, tipFrame in ipairs(LEAVE_TIPS) do
            if shownTip(tipFrame) and not isForbidden(tipFrame) then
                AnchorPlacementEngine.setGate(tipFrame, "left", ownerOf(tipFrame) or true)
            end
        end
    end

    local watcher = CreateFrame("Frame")
    watcher:Hide()
    watcher:SetScript("OnUpdate", function(_, elapsed)
        if type(GetCursorPosition) ~= "function" then return end
        local x, y = GetCursorPosition()
        x, y = Kit.Num(x), Kit.Num(y)
        if not x or not y then return end
        sinceMove = sinceMove + (Kit.Num(elapsed) or 0)
        if x ~= lastX or y ~= lastY then
            if lastX then
                dx, dy = x - lastX, y - lastY
                speed = math.sqrt(dx * dx + dy * dy) / math.max(sinceMove, 0.001)
            end
            lastX, lastY, sinceMove, done = x, y, 0, false

            if leftSet then
                leftSet = false
                for _, tipFrame in ipairs(LEAVE_TIPS) do AnchorPlacementEngine.setGate(tipFrame, "left", nil) end
            end
            return
        end
        if done or sinceMove < STILL_TIME then return end
        done = true
        if speed < LEAVE_SPEED then return end
        local ux, uy = cursorFor(UIParent)
        local sw, sh = screenFor(UIParent)
        if not ux or not sw then return end
        if (dx < 0 and ux <= EDGE_ROOM) or (dx > 0 and ux >= sw - EDGE_ROOM)
            or (dy < 0 and uy <= EDGE_ROOM) or (dy > 0 and uy >= sh - EDGE_ROOM) then
            leftSet = true
            pcall(AnchorPlacementEngine.leftWindow)
        end
    end)
    if type(GameTooltip.HookScript) == "function" then
        GameTooltip:HookScript("OnShow", function()
            lastX, lastY, speed, sinceMove, done, leftSet = nil, nil, 0, 0, false, false
            watcher:Show()
        end)
        GameTooltip:HookScript("OnHide", function() watcher:Hide() end)
    end
end

do
    local REFILL_GAP = 0.25
    local OPEN_BEFORE = 0.1
    local LATE_FILL = 0.25
    local ITEM_LOAD_WAIT = 1.0
    local SET_LOAD_WAIT = 0.42
    local LAYOUT_QUIET = 0.045
    local LAYOUT_WAIT = 0.16
    local ITEM_PROVIDER_WAIT = 0.19
    local SPELL_REFILL_WAIT = 0.12
    local merchantRows, merchantOrder, merchantCursor = {}, {}, 0

    local function watchMerchant(current, owner, data)
        if type(data) ~= "table" or Kit.IsSecret(data) or type(owner) ~= "table" then return end
        local ok, name = Kit.SafeCall(owner.GetName, owner)
        name = ok and Kit.Str(name)
        if not name or not name:match("^MerchantItem%d+ItemButton$") then return end
        local id = Kit.Num(data.id)
        if not id or id <= 0 or Kit.IsSecret(data.lines) or type(data.lines) ~= "table" then return end
        local n, expected = #data.lines, merchantRows[id]
        if not expected then
            merchantCursor = merchantCursor % 128 + 1
            local old = merchantOrder[merchantCursor]
            if old then merchantRows[old] = nil end
            merchantOrder[merchantCursor] = id
        end
        merchantRows[id] = math.max(n, expected or 0)
        if current then current.shortMerchant = expected and n < expected end
    end
    local wait = nil
    local shownOwner, hiddenAt = nil, 0
    local expiredItemOwner, expiredItemKey
    local skipOwner, skipItem
    local held = {}
    local driver = CreateFrame("Frame")
    driver:Hide()

    local DELAY_TIPS = {}
    for _, tipFrame in pairs({ GameTooltip, _G.ShoppingTooltip1, _G.ShoppingTooltip2 }) do
        DELAY_TIPS[#DELAY_TIPS + 1] = tipFrame
    end
    local function isDelayTip(tipFrame)
        if tipFrame == nil then return false end
        for _, t in ipairs(DELAY_TIPS) do
            if t == tipFrame then return true end
        end
        return false
    end

    function TooltipEngine.ShowDelay()
        local g = TooltipEngine.db and TooltipEngine.db.general
        local d = g and tonumber(g.hoverDelay)
        if not d or d <= 0 then return 0 end
        return math.min(d, 2)
    end

    function TooltipEngine.ShowNextWithoutDelay(ownerFrame, measureItem)
        skipOwner, skipItem = ownerFrame, measureItem == true
    end

    function TooltipEngine.IsTooltipWaiting(tipFrame)
        return wait ~= nil and isDelayTip(tipFrame or GameTooltip)
    end

    local function setAlpha(alpha)
        for _, tipFrame in ipairs(DELAY_TIPS) do
            if not AnchorPlacementEngine.isFrameForbidden(tipFrame) then

                local want = alpha
                if want == 1 and TooltipEngine.GateAlpha then want = TooltipEngine.GateAlpha(tipFrame) end
                local okA, cur = pcall(tipFrame.GetAlpha, tipFrame)
                if not okA or PlatformBridge.issecret(cur) or cur ~= want then pcall(tipFrame.SetAlpha, tipFrame, want) end
            end
        end
    end

    local function release()
        wait = nil
        driver:Hide()
        setAlpha(1)
    end

    local function ownerRefills(ownerFrame)
        if type(ownerFrame) ~= "table" then return false end
        local ok, fn = pcall(function() return ownerFrame.UpdateTooltip end)
        return ok and type(fn) == "function"
    end

    local function beginWait(owner, now, delay, skipItemDelay)
        wait = { owner = owner, since = now, refills = ownerRefills(owner),
            measureItem = skipItemDelay or isBayzUIBagSlot(owner), skipDelay = skipItemDelay }
        if wait.refills and delay <= OPEN_BEFORE and not wait.measureItem then wait.open = true end
        shownOwner = nil
        setAlpha(0)
        driver:Show()
    end

    EventDispatcher:attachTrigger("tooltip:fill", function(_, tipFrame, kind, data)
        if tipFrame ~= GameTooltip then return end
        local owner = ownerOf(tipFrame)
        local target = activeCursorTarget
        if target and target.tip == tipFrame and target.owner == owner
            and (kind == "item" or kind == "spell") and type(data) == "table" and not Kit.IsSecret(data) then
            local id = Kit.Num(data.id)
            if id and id > 0 then
                local subject = kind .. ":" .. id
                if target.content and target.content ~= subject then
                    target.plan, target.curDir, target.lastX, target.lastY = nil, nil, nil, nil
                    target.pickX, target.pickY = nil, nil
                end
                target.content = subject
            end
        end
        local previous = worldSubject
        local world = isWorldOwner(owner) and not isForbidden(tipFrame) and not isForbidden(owner)
        if world and kind == "unit" then
            local guid = type(data) == "table" and not Kit.IsSecret(data) and Kit.Str(data.guid) or nil
            if guid and guid ~= "" then
                worldUnitGUID, worldSubject = guid, "unit:" .. guid
            elseif not worldUnitGUID then
                worldSubject = nil
            end
        elseif world and kind == "object" then
            local id = type(data) == "table" and not Kit.IsSecret(data) and Kit.Num(data.id) or nil
            local line = _G.GameTooltipTextLeft1
            local ok, text = Kit.SafeCall(line and line.GetText, line)
            local title = ok and Kit.Str(text)
            worldUnitGUID = nil
            worldSubject = title and title ~= "" and ("object:" .. title) or id and id > 0 and ("object:" .. id) or nil
        else
            worldUnitGUID, worldSubject = nil, nil
        end

        local delay = TooltipEngine.ShowDelay()
        if worldSubject and worldSubject ~= previous and delay > 0 then
            if not wait or wait.owner ~= owner or (wait.subject and wait.subject ~= worldSubject) then
                wipe(held)
                beginWait(owner, GetTime(), delay)
            end
        end
        if kind == "item" then watchMerchant(wait and wait.owner == owner and wait, owner, data) end
        if wait and wait.owner == owner then
            wait.fill = (wait.fill or 0) + 1
            if kind ~= "item" then wait.shortMerchant, wait.spellFill = nil, nil end
            wait.unit, wait.item = kind == "unit", kind == "item"
            wait.settling = wait.unit or wait.item or kind == "object" or kind == "spell"
            wait.subject = worldSubject
        end
    end)

    local function heldLeft()
        for _, tipFrame in ipairs(DELAY_TIPS) do
            if held[tipFrame] and tipFrame:IsShown() then return true end
        end
        return false
    end

    local function applyHeldSignals()
        wait.open = true
        local list = {}
        for _, tipFrame in ipairs(DELAY_TIPS) do
            if held[tipFrame] and tipFrame:IsShown() then list[#list + 1] = { tipFrame, held[tipFrame] } end
        end
        wipe(held)
        local block = ns.Block
        for _, entry in ipairs(list) do
            local before = block and block.Get(entry[1])
            local oldWidth = before and before.ourMin
            for _, rec in ipairs(entry[2]) do
                pcall(EventDispatcher.trigger, EventDispatcher, rec[1], unpack(rec, 3, rec[2] + 2))
            end
            local after = block and block.Get(entry[1])
            if after and after.active and after.ourMin ~= oldWidth then block.Relayout(after, true) end
        end
    end

    local function noteWaitLayout(current, now)
        current.sizes = current.sizes or {}
        for _, tipFrame in ipairs(DELAY_TIPS) do
            if tipFrame == GameTooltip or current.measureItem then
                local w, h
                if tipFrame:IsShown() then w, h = sizeOf(tipFrame) end
                local old = current.sizes[tipFrame]
                if not old or w ~= old.width or h ~= old.height then
                    current.sizes[tipFrame] = { width = w, height = h }
                    current.layoutStable = now
                end
            end
        end
    end

    local function prepareRows(current, block, measureItem)
        if not current.prepared then
            if measureItem then
                for _, rec in ipairs(held[GameTooltip] or {}) do
                    if rec[1] == "tooltip:block" and rec[4] == "item" then
                        block.SeedItemWidth(GameTooltip, rec[5])
                        break
                    end
                end
            end
            applyHeldSignals()
            if wait ~= current then return end
            current.prepared = true
        end
    end

    function AnchorPlacementEngine.revealWaitingTooltip(now)
        local current = wait
        if not current then return end
        local block = ns.Block
        local measureItem = current.measureItem and current.item and block
        prepareRows(current, block, measureItem)
        if wait ~= current then return end
        if current.settling or current.loading then
            current.layoutStarted = current.layoutStarted or now

            noteWaitLayout(current, now)
            local waited = now - current.layoutStarted

            local providers = ns.Providers
            if block and waited < ITEM_PROVIDER_WAIT then
                for _, tipFrame in ipairs(DELAY_TIPS) do
                    if tipFrame == GameTooltip or measureItem then
                        local state = block.Get(tipFrame)
                        if state and state.waiting and tipFrame:IsShown() and (current.item
                            or (providers and providers.Busy and state.ctx and providers.Busy(state.ctx.subject))) then
                            return
                        end
                    end
                end
            end
            if now - current.layoutStable < LAYOUT_QUIET and waited < LAYOUT_WAIT then return end
        end
        if measureItem and not current.finalLayout then
            current.finalLayout = true
            AnchorPlacementEngine.repairComparisons(GameTooltip)
            for _, tipFrame in ipairs(DELAY_TIPS) do
                local state = block.Get(tipFrame)
                if state and tipFrame:IsShown() then
                    block.NoteSeen(state, true)
                    block.Relayout(state, true)
                end
            end

            return
        end

        if block and block.FlushRelayout then
            for _, tipFrame in ipairs(DELAY_TIPS) do
                if tipFrame:IsShown() then block.FlushRelayout(tipFrame) end
            end
        end
        local follows, refresh = AnchorPlacementEngine.isFollowing, AnchorPlacementEngine.refreshCursorTooltipPosition
        if follows and refresh and follows(GameTooltip) then
            pcall(refresh, true)
        else
            AnchorPlacementEngine.repairComparisons(GameTooltip)
        end
        shownOwner = current.owner
        release()
        if block then
            for _, tipFrame in ipairs(DELAY_TIPS) do
                local st = block.Get(tipFrame)
                if st and shownTip(tipFrame) then block.NoteSeen(st) end
            end
        end
        local model = current.unit and ns.UnitModelPreviewer
        if model and model.syncModelAlpha then model.syncModelAlpha() end
    end

    EventDispatcher.holdSignal = function(signalName, tipFrame, ...)
        if not wait or not isDelayTip(tipFrame) then return false end
        if wait.open then

            held[tipFrame] = nil
            return false
        end
        local list = held[tipFrame]
        if not list then
            list = {}
            held[tipFrame] = list
        end
        local rec = { signalName, select("#", ...) + 1, tipFrame, ... }
        for index, old in ipairs(list) do
            if old[1] == signalName then
                list[index] = rec
                return true
            end
        end
        list[#list + 1] = rec
        return true
    end

    hooksecurefunc(GameTooltip, "SetOwner", function(tipFrame, ownerFrame)
        if internalOwnerLock then return end
        local delay = TooltipEngine.ShowDelay()
        if AnchorPlacementEngine.isFrameForbidden(tipFrame) or AnchorPlacementEngine.isFrameForbidden(ownerFrame) then
            if wait then release() end
            return
        end
        if ownerFrame ~= nil and ownerFrame == skipOwner then
            local measureItem = skipItem and delay > 0
            skipOwner, skipItem = nil, nil
            if measureItem then
                beginWait(ownerFrame, GetTime(), 0, true)
                return
            elseif delay > 0 then
                if wait then release() end
                shownOwner = ownerFrame
                return
            end
        end
        if delay <= 0 then
            if wait and (wait.owner ~= ownerFrame or not (wait.loading or wait.loadingSet)) then release() end
            if shownOwner ~= ownerFrame or GetTime() - hiddenAt >= REFILL_GAP and not tipFrame:IsShown() then
                shownOwner = nil
            end
            return
        end
        local now = GetTime()
        local refill = ownerFrame ~= nil and (tipFrame:IsShown() or now - hiddenAt < REFILL_GAP)
        if refill and wait and wait.owner == ownerFrame then
            wait.refills = true

            if not wait.measureItem and now - wait.since >= delay - OPEN_BEFORE then wait.open = true end
            return
        end
        if refill and not wait and shownOwner == ownerFrame then return end
        beginWait(ownerFrame, now, delay)
    end)

    local function loadingItemKey(tipFrame)
        local ok, info = Kit.SafeCall(tipFrame.GetPrimaryTooltipInfo, tipFrame)
        if ok and not Kit.IsSecret(info) and type(info) == "table" and Kit.Str(info.getterName) == "GetHyperlink" then
            local args = info.getterArgs
            if not Kit.IsSecret(args) and type(args) == "table" then
                local link = Kit.Str(args[1])
                if link then return link end
            end
        end
        local guid, id = itemGUID(tipFrame)
        return guid or id
    end

    local function keepHidden(self)
        if wait then pcall(self.SetAlpha, self, 0) end
    end
    local function beforeDisplay(self)
        if self == GameTooltip and shownTip(self) then
            local owner = ownerOf(self)
            local target = activeCursorTarget

            if target and target.tip == self and target.owner == owner and target.stableEdges and not isForbidden(self) then
                local ok, anchor = Kit.SafeCall(self.GetAnchorType, self)
                if ok and Kit.Str(anchor) and anchor ~= "ANCHOR_NONE" then
                    pcall(self.SetAnchorType, self, "ANCHOR_NONE")
                end
                AnchorPlacementEngine.refreshCursorTooltipPosition()
            end
            local loading, reason
            if TooltipEngine.IsItemLoading then loading, reason = TooltipEngine.IsItemLoading(self) end
            local loadingSet = TooltipEngine.IsSetLoading and TooltipEngine.IsSetLoading(self)
            if loading or loadingSet then
                local key = loading and loadingItemKey(self) or nil
                local expired = loading and owner == expiredItemOwner and key == expiredItemKey
                local differentItem = wait and wait.owner == owner and wait.loading and key ~= nil
                    and wait.loadingKey ~= nil and key ~= wait.loadingKey
                if owner and (differentItem or (not wait and (loading and not expired or loadingSet and shownOwner ~= owner))) then
                    beginWait(owner, GetTime(), 0)
                end
                if wait then
                    if reason == "spell" then
                        wait.spellFill, wait.spellReadyAt = wait.fill or 0, nil
                    end
                    wait.loading = wait.loading or loading
                    wait.loadingKey = key or wait.loadingKey
                    wait.loadingSet = wait.loadingSet or loadingSet
                end
            else
                expiredItemOwner, expiredItemKey = nil, nil
                if not wait then shownOwner = owner end
            end
        end
        keepHidden(self)
    end
    for _, tipFrame in ipairs(DELAY_TIPS) do
        if tipFrame then

            for _, method in ipairs({ "Show", "SetShown", "SetOwner" }) do
                if type(tipFrame[method]) == "function" then
                    hooksecurefunc(tipFrame, method, method == "SetOwner" and keepHidden or beforeDisplay)
                end
            end
            if tipFrame.HasScript and tipFrame.HookScript and tipFrame:HasScript("OnShow") then
                tipFrame:HookScript("OnShow", keepHidden)
            end
            if tipFrame.HasScript and tipFrame.HookScript and tipFrame:HasScript("OnTooltipCleared") then
                tipFrame:HookScript("OnTooltipCleared", function(self) held[self] = nil end)
            end
        end
    end
    if GameTooltip.HookScript then
        GameTooltip:HookScript("OnHide", function()
            hiddenAt = GetTime()
        end)
    end

    driver:SetScript("OnUpdate", function()
        if not wait then
            driver:Hide()
            return
        end
        if not GameTooltip:IsShown() then

            if GetTime() - hiddenAt >= REFILL_GAP then
                release()
                wipe(held)
            end
            return
        end
        setAlpha(0)
        local now = GetTime()

        if wait.settling or wait.loading then noteWaitLayout(wait, now) end
        local waited, delay = now - wait.since, wait.skipDelay and 0 or TooltipEngine.ShowDelay()
        if waited < delay and wait.item and not wait.prepared and not wait.loading and not wait.loadingSet
            and not wait.refills and held[GameTooltip] and delay - waited <= OPEN_BEFORE then
            prepareRows(wait, ns.Block, wait.measureItem and ns.Block)
            return
        end
        if waited >= delay then
            local loading = TooltipEngine.IsItemLoading
            if wait.loading and loading and loading(GameTooltip) then
                if waited < ITEM_LOAD_WAIT then return end
                expiredItemOwner, expiredItemKey = wait.owner, wait.loadingKey
            end

            if wait.spellFill and wait.spellFill == (wait.fill or 0) and waited < ITEM_LOAD_WAIT then
                wait.spellReadyAt = wait.spellReadyAt or now
                if now - wait.spellReadyAt < SPELL_REFILL_WAIT then return end
            end
            if wait.shortMerchant and waited < math.max(delay, 0.18) then return end
            local loadingSet = TooltipEngine.IsSetLoading
            if wait.loadingSet and loadingSet and loadingSet(GameTooltip) and waited < SET_LOAD_WAIT then return end

            if wait.refills and not wait.measureItem and heldLeft() and waited < delay + LATE_FILL then return end
            AnchorPlacementEngine.revealWaitingTooltip(now)
        end
    end)
end
