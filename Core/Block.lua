local _, ns = ...
local type, pairs, ipairs, tostring, pcall, select = type, pairs, ipairs, tostring, pcall, select
local max, min, floor, abs = math.max, math.min, math.floor, math.abs
local concat = table.concat
local Kit = ns.Kit
local addon = _G.BayzUI_Tooltip

local Block = {}
ns.Block = Block
addon.Block = Block

Block.INSET = 10
Block.SPACING = 2
Block.TOP_GAP = 4
Block.RIGHT_GAP = 20
Block.WRAP_MIN = 260
Block.MAX_EM = 25
Block.CONT_INDENT = 14
Block.TAG_TEXT = "BayzUI - Tooltip"

local weak = { __mode = "k" }
local states = setmetatable({}, weak)
local pendingClear = {}
local dirty = {}

local minWidthHasInsets = nil

local function num(v) return Kit.Num(v) end

local function now()
    local ok, t = pcall(GetTime)
    return ok and num(t) or 0
end

local function tagFont()
    local f = _G.BayzUITooltipTagFont
    if not f and type(CreateFont) == "function" then
        f = CreateFont("BayzUITooltipTagFont")
        if f and f.CopyFontObject then
            f:CopyFontObject(_G.GameTooltipTextSmall or _G.GameTooltipText)
            local path, _, flags = f:GetFont()
            if path then f:SetFont(path, 8, flags) end
        end
    end
    return f
end

local function sectionFont()
    local f = _G.BayzUITooltipSectionFont
    if not f and type(CreateFont) == "function" then
        f = CreateFont("BayzUITooltipSectionFont")
        if f and f.CopyFontObject then
            f:CopyFontObject(_G.GameTooltipTextSmall or _G.GameTooltipText)
            local path, _, flags = f:GetFont()
            local body = _G.GameTooltipText
            local okB, _, size = pcall(function() return body:GetFont() end)
            size = okB and num(size) or 12
            if path then f:SetFont(path, max(9, size - 2), flags) end
        end
    end
    return f or _G.GameTooltipTextSmall or _G.GameTooltipText
end

local function shown(frame)
    local ok, v = pcall(frame.IsShown, frame)
    return ok and Kit.Bool(v) == true
end

local function readPadding(tipFrame)
    if type(tipFrame.GetPadding) ~= "function" then return nil end
    local ok, r, b, l, t = pcall(tipFrame.GetPadding, tipFrame)
    if not ok then return nil end
    r, b, l, t = num(r), num(b), num(l or 0), num(t or 0)
    if not (r and b and l and t) then return nil end
    return r, b, l, t
end

local function readMinWidth(tipFrame)
    if type(tipFrame.GetMinimumWidth) ~= "function" then return nil end
    local ok, w = pcall(tipFrame.GetMinimumWidth, tipFrame)
    return ok and num(w) or nil
end

local function readWidth(tipFrame)

    local st = states[tipFrame]
    if (tipFrame == GameTooltip or st and st.hover and st.hover.comparedOwner)
        and type(tipFrame.GetNumPoints) == "function" then
        local ok, points = pcall(tipFrame.GetNumPoints, tipFrame)
        points = ok and num(points)
        if points and points > 1 then return nil end
    end
    local ok, width = pcall(tipFrame.GetWidth, tipFrame)
    return ok and num(width) or nil
end

local function comparisonRoom(st, width)
    if not (ns.Tip and ns.Tip.IsComparison(st.tip)) then return nil end
    width = width or readWidth(st.tip)
    local inner = width and width - Block.INSET * 2 - st.base[1] - st.base[3]
    return inner and inner >= 1 and inner or nil
end

function Block.State(tipFrame)
    local st = states[tipFrame]
    if not st then
        st = { tip = tipFrame, lines = {}, lineH = {}, n = 0, token = 0, clearToken = -1,
               base = { 0, 0, 0, 0 }, baseMin = 0, ourB = 0, ourMin = 0 }
        states[tipFrame] = st
        Block.Hook(st)
    end
    return st
end

function Block.Get(tipFrame) return states[tipFrame] end

function Block.ApplyPadding(st)
    if not st.active or st.applying then return end
    local tipFrame = st.tip
    if not shown(tipFrame) then return end
    local base, hover = st.base, st.hover
    local reserve = hover and hover.extraBottom or 0
    local wr, wb, wl, wt = base[1], base[2] + st.ourB + reserve, base[3], base[4]
    local cr, cb, cl, ct = readPadding(tipFrame)
    st.applying = true
    local resized = false
    if not cr or abs(cr - wr) > 0.5 or abs(cb - wb) > 0.5 or abs(cl - wl) > 0.5 or abs(ct - wt) > 0.5 then
        if type(tipFrame.SetPadding) == "function" then pcall(tipFrame.SetPadding, tipFrame, wr, wb, wl, wt) end
        resized = true
    end

    local extra = minWidthHasInsets and (Block.INSET * 2 + wl) or 0
    local widthInsets = minWidthHasInsets and 0 or (Block.INSET * 2 + wr + wl)
    local floorWidth = hover and hover.frameWidth
    local floorMin = floorWidth and floorWidth - widthInsets - (hover.floorInsetCorrection or 0) or 0
    local preferred = hover and hover.readableWidth or 0
    local contentMin = max(st.baseMin or 0, max(st.ourMin, st.ourMin > 0 and preferred or 0) + extra)
    local wantMin = max(contentMin, floorMin)
    local curMin = readMinWidth(tipFrame)
    if curMin == nil or abs(curMin - wantMin) > 0.5 then
        if curMin ~= nil or st.appliedMin ~= wantMin then
            st.appliedMin, st.lastOurMin = wantMin, wantMin
            if type(tipFrame.SetMinimumWidth) == "function" then
                local before = floorMin > contentMin and not hover.floorInsetCorrection and readWidth(tipFrame)
                pcall(tipFrame.SetMinimumWidth, tipFrame, wantMin)

                if before and before < floorWidth - 0.5 then
                    local after = readWidth(tipFrame)
                    if after and after > floorWidth + 0.5 then
                        hover.floorInsetCorrection = after - floorWidth
                        local corrected = max(contentMin, wantMin - hover.floorInsetCorrection)
                        st.appliedMin, st.lastOurMin = corrected, corrected
                        pcall(tipFrame.SetMinimumWidth, tipFrame, corrected)
                    end
                end
            end
            resized = true
        end
    end
    st.applying = false

    if resized then
        local engine = ns.AnchorPlacementEngine
        if engine and engine.isFollowing and engine.refreshCursorTooltipPosition and engine.isFollowing(tipFrame) then
            pcall(engine.refreshCursorTooltipPosition)
        end
    end

    local x, y, right = Block.INSET + wl, Block.INSET + base[2], Block.INSET + wr
    if st.frame and (st.atX ~= x or st.atY ~= y or st.atRight ~= right) then
        st.atX, st.atY, st.atRight = x, y, right
        st.frame:ClearAllPoints()
        st.frame:SetPoint("BOTTOMLEFT", tipFrame, "BOTTOMLEFT", x, y)
        st.frame:SetPoint("BOTTOMRIGHT", tipFrame, "BOTTOMRIGHT", -right, y)
    end
end

function Block.OnSetPadding(tipFrame, r, b, l, t)
    local st = states[tipFrame]
    if not st or not st.active or st.applying or not shown(tipFrame) then return end
    r, b, l, t = num(r), num(b), num(l or 0), num(t or 0)
    if r and b and l and t then st.base[1], st.base[2], st.base[3], st.base[4] = r, b, l, t end
    Block.ApplyPadding(st)
end

function Block.OnClearPadding(tipFrame)
    local st = states[tipFrame]
    if not st or not st.active or st.applying or not shown(tipFrame) then return end
    st.base[1], st.base[2], st.base[3], st.base[4] = 0, 0, 0, 0
    Block.ApplyPadding(st)
end

function Block.OnSetMinimumWidth(tipFrame, w)
    local st = states[tipFrame]
    if not st or not st.active or st.applying or not shown(tipFrame) then return end
    w = num(w)
    if w then st.baseMin = w end
    st.appliedMin = nil
    Block.ApplyPadding(st)
end

function Block.OnSizeChanged(tipFrame)
    local st = states[tipFrame]
    if not st or not st.active then return end
    if st.hover and not st.applying and not st.relayout then
        local room = comparisonRoom(st)
        if room and (st.ourMin > room + 0.5 or st.hover.widthLimit
            and abs(min(room, Block.MaxWidth()) - st.hover.widthLimit) > 0.5) then Block.Refresh(tipFrame) end
    end
    if tipFrame == GameTooltip and st.hover and st.hover.frameHeight and not st.applying then
        Kit.Defer("BayzUI-Tooltip:footprint", Block.CheckMainFootprint)
    end
    if minWidthHasInsets ~= nil or not st.appliedMin then return end
    local w = readWidth(tipFrame)
    if not w then return end
    local r, _, l = readPadding(tipFrame)
    if abs(w - st.appliedMin) < 1 then
        minWidthHasInsets = true
        st.appliedMin = nil
        Block.ApplyPadding(st)
    elseif abs(w - st.appliedMin - Block.INSET * 2 - (r or 0) - (l or 0)) < 1 then
        minWidthHasInsets = false
    end
end

local function readOwner(tipFrame)
    local ok, owner = pcall(tipFrame.GetOwner, tipFrame)
    if not ok or Kit.IsSecret(owner) then return nil end
    return owner
end

function Block.Hook(st)
    local tipFrame = st.tip
    local function post(method, fn)
        if type(tipFrame[method]) == "function" then pcall(hooksecurefunc, tipFrame, method, fn) end
    end
    post("SetPadding", function(self, r, b, l, t) Block.OnSetPadding(self, r, b, l, t) end)
    post("ClearPadding", function(self) Block.OnClearPadding(self) end)
    post("SetMinimumWidth", function(self, w) Block.OnSetMinimumWidth(self, w) end)
    local function onShown(self)
        local s = states[self]
        if s then
            if not s.relayout then s.relayoutPending = nil end
            Block.ApplyPadding(s)
            Block.CheckTag(s)
            Block.NoteSeen(s)
        end
    end
    post("Show", onShown)
    post("SetShown", function(self, visible) if Kit.Bool(visible) == true then onShown(self) end end)
    post("SetOwner", function(self, owner) Block.OnSetOwner(self, owner) end)
    if type(tipFrame.HookScript) == "function" then
        pcall(tipFrame.HookScript, tipFrame, "OnTooltipCleared", function(self) Block.OnCleared(self) end)
        pcall(tipFrame.HookScript, tipFrame, "OnHide", function(self) Block.OnHidden(self) end)
        pcall(tipFrame.HookScript, tipFrame, "OnSizeChanged", function(self) Block.OnSizeChanged(self) end)
    end
end

local function frameFor(st)
    local f = st.frame
    if f then return f end
    f = CreateFrame("Frame", nil, st.tip)

    addon.NoMouse(f)
    f:Hide()
    st.frame = f
    return f
end

local function lineFor(st, i)
    local line = st.lines[i]
    if line then return line end
    local f = frameFor(st)
    line = { left = f:CreateFontString(nil, "ARTWORK", "GameTooltipText"),
             right = f:CreateFontString(nil, "ARTWORK", "GameTooltipText"),
             value = f:CreateFontString(nil, "ARTWORK", "GameTooltipText") }
    line.left:SetJustifyH("LEFT")
    line.right:SetJustifyH("RIGHT")
    line.value:SetJustifyH("LEFT")
    line.value:Hide()
    if line.left.SetNonSpaceWrap then line.left:SetNonSpaceWrap(true) end
    if line.right.SetNonSpaceWrap then line.right:SetNonSpaceWrap(true) end
    if line.value.SetNonSpaceWrap then line.value:SetNonSpaceWrap(true) end
    st.lines[i] = line
    return line
end

local function setFont(line, row)
    local want = ((row.section or row.footer) and sectionFont()) or (row.small and tagFont()) or _G.GameTooltipText
    if want and line.font ~= want then
        line.font = want
        line.left:SetFontObject(want)
        if line.value then line.value:SetFontObject(want) end
    end

    local wantRight = (row.tagRight and tagFont()) or want
    if wantRight and line.rightFont ~= wantRight then
        line.rightFont = wantRight
        line.right:SetFontObject(wantRight)
    end
end

local function fontHeight(fs)
    local ok, _, size = pcall(fs.GetFont, fs)
    return ok and num(size) or 12
end

local function fingerprint(rows)
    local parts = {}
    for i, row in ipairs(rows) do
        parts[i] = concat({ row.text, row.r, row.g, row.b, row.right or "", row.rr or "", row.rg or "", row.rb or "",
            row.wrap and "w" or "", row.indent or "", row.small and "s" or "", row.reserve or "",
            row.section and "h" or "", row.gap and "g" or "", row.footer and "f" or "", row.tagRight and "t" or "" }, "\1")
    end
    return concat(parts, "\2")
end
Block.Fingerprint = fingerprint

function Block.MaxWidth()
    local size = 12
    local font = _G.GameTooltipText
    if font and type(font.GetFont) == "function" then
        local ok, _, s = pcall(font.GetFont, font)
        s = ok and num(s) or nil
        if s and s > 0 then size = s end
    end
    return floor(Block.MAX_EM * size + 0.5)
end

local function measure(st, text, small)
    local fs = st.measure
    if not fs then
        fs = frameFor(st):CreateFontString(nil, "ARTWORK", "GameTooltipText")
        fs:SetWordWrap(false)
        fs:Hide()
        st.measure = fs
    end
    local want = small and tagFont() or _G.GameTooltipText
    if want and st.measureFont ~= want then
        st.measureFont = want
        fs:SetFontObject(want)
    end
    fs:SetText(text)
    return num(fs:GetStringWidth()) or 0
end

local function textParts(text)
    local out, i, n = {}, 1, #text
    while i <= n do
        local b = text:byte(i)
        if b == 124 then
            local nx = text:sub(i + 1, i + 1)
            if nx == "c" and text:find("^%x%x%x%x%x%x%x%x", i + 2) then
                out[#out + 1] = { s = text:sub(i, i + 9), open = true }
                i = i + 10
            elseif nx == "r" then
                out[#out + 1] = { s = "|r", close = true }
                i = i + 2
            elseif nx == "T" or nx == "A" or nx == "H" then
                local e = text:find((nx == "T" and "|t") or (nx == "A" and "|a") or "|h", i + 2, true)
                if e and nx == "H" then e = text:find("|h", e + 2, true) end
                e = e or n
                out[#out + 1] = { s = text:sub(i, e + 1), pic = true }
                i = e + 2
            else
                out[#out + 1] = { s = text:sub(i, i + 1), ch = text:sub(i, i + 1) }
                i = i + 2
            end
        else
            local len = (b >= 240 and 4) or (b >= 224 and 3) or (b >= 192 and 2) or 1
            local ch = text:sub(i, i + len - 1)
            out[#out + 1] = { s = ch, ch = ch }
            i = i + len
        end
    end
    return out
end

local LIST_MARKS = { [","] = true, ["\194\183"] = true, [">"] = true, ["/"] = true, ["\239\188\140"] = true,
                     ["\227\128\129"] = true }
local LABEL_MARKS = { [":"] = true, ["\239\188\154"] = true }

local function fitIndent(indent, width)
    return min(indent or 0, width * 0.5)
end

local function splitText(st, row, maxW)
    local small = row.small
    if measure(st, row.text, small) <= maxW + 0.5 then return nil end
    local parts = textParts(row.text)
    local cand, stack = {}, {}
    local lastVis, letters, labelK, labelStack, leadK = nil, 0, nil, nil, 0
    local leading = true
    for k, t in ipairs(parts) do
        if t.open then
            stack[#stack + 1] = t.s
        elseif t.close then
            if stack[1] then stack[#stack] = nil end
        elseif t.ch == " " then
            local nextVis
            for m = k + 1, #parts do
                if parts[m].ch or parts[m].pic then
                    nextVis = parts[m].ch or "pic"
                    break
                end
            end
            local copy = {}
            for m = 1, #stack do copy[m] = stack[m] end
            if not labelK and LABEL_MARKS[lastVis] then labelK, labelStack = k, copy end
            if nextVis and nextVis ~= " " then
                if LIST_MARKS[lastVis] or nextVis == "(" then
                    cand[#cand + 1] = { k = k, p = 1, stack = copy }
                elseif letters >= 4 then
                    cand[#cand + 1] = { k = k, p = 2, stack = copy }
                end
            end
        elseif t.ch or t.pic then
            lastVis = t.ch or "pic"
            if t.ch then letters = letters + 1 end
        end
        if leading then
            if t.ch and t.ch ~= " " then leading = false else leadK = k end
        end
    end
    if not cand[1] then return nil end
    local function textOf(from, to, openAtStart, openAtEnd)
        local out = { concat(openAtStart) }
        for m = from, to do out[#out + 1] = parts[m].s end
        out[#out + 1] = string.rep("|r", #openAtEnd)
        return concat(out)
    end

    local indent = 0
    if labelK then
        local w = measure(st, textOf(1, labelK, {}, labelStack), small)
        if w <= maxW * 0.45 then indent = w end
    end
    if indent <= 0 and leadK > 0 then
        local openAt = {}
        for m = 1, leadK do
            if parts[m].open then openAt[#openAt + 1] = parts[m].s elseif parts[m].close and openAt[1] then openAt[#openAt] = nil end
        end
        indent = measure(st, textOf(1, leadK, {}, openAt), small)
    end
    if indent <= 0 or indent > maxW * 0.45 then indent = min(Block.CONT_INDENT, maxW * 0.45) end
    local lines = {}
    local start, startOpen = 1, {}
    while start <= #parts do
        local avail = (#lines == 0) and maxW or (maxW - indent)
        local restParts = { concat(startOpen) }
        for m = start, #parts do restParts[#restParts + 1] = parts[m].s end
        local rest = concat(restParts)
        if measure(st, rest, small) <= avail + 0.5 then
            lines[#lines + 1] = rest
            break
        end
        local pick
        for prio = 1, 2 do
            for _, c in ipairs(cand) do
                if c.k >= start and c.p == prio then
                    if measure(st, textOf(start, c.k, startOpen, c.stack), small) <= avail + 0.5 then
                        pick = c
                    else
                        break
                    end
                end
            end
            if pick then break end
        end
        if not pick then
            lines[#lines + 1] = rest
            break
        end
        lines[#lines + 1] = textOf(start, pick.k, startOpen, pick.stack)
        start, startOpen = pick.k + 1, pick.stack
    end
    if not lines[1] or (#lines == 1 and lines[1] == row.text) then return nil end
    return lines, indent
end

local function splitKey(row, available)
    local font = row.small and tagFont() or _G.GameTooltipText
    if not font or type(font.GetFont) ~= "function" then return nil end
    local ok, path, size, flags = pcall(font.GetFont, font)
    path, size = Kit.Str(path), num(size)
    if not ok or not path or not size then return nil end
    return concat({ path, size, Kit.Str(flags) or "", available, row.text }, "\0")
end

function Block.Split(st, row, widthLimit)
    if row.wrap or row.right or row.tag or row.section or row.blank or row.placeholder or type(row.text) ~= "string" then return { row } end
    local rowIndent = fitIndent(row.indent, widthLimit)
    local available = widthLimit - rowIndent
    local key = splitKey(row, available)
    local cached = key and st.splitCache and st.splitCache[key]
    if not cached then
        local lines, indent = splitText(st, row, available)
        cached = { lines = lines, indent = indent }
        if key then
            local i = st.splitNext or 1
            if not st.splitCache then st.splitCache, st.splitKeys = {}, {} end
            local old = st.splitKeys[i]
            if old then st.splitCache[old] = nil end
            st.splitCache[key], st.splitKeys[i], st.splitNext = cached, key, i % 256 + 1
        end
    end
    if not cached.lines then return { row } end
    local out = {}
    for i, text in ipairs(cached.lines) do
        local line = {}
        for key, v in pairs(row) do line[key] = v end
        line.text = text
        if i > 1 then
            line.indent = min(rowIndent + cached.indent, widthLimit * 0.5)
            line.cont = true
        end
        out[i] = line
    end
    return out
end

Block.ALIGN_GAP = 6
Block.ALIGN_MAX = 0.45

local function labelAndValue(row)
    if row.wrap or row.right or row.tag or row.section or row.blank or type(row.text) ~= "string" then return nil end
    if (row.indent or 0) > 0 then return nil end
    local p = row.text:find(":|r ", 1, true)
    if not p then return nil end
    local label, value = row.text:sub(1, p + 2), row.text:sub(p + 4)
    if value:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("%s", "") == "" then return nil end
    return label, value
end

function Block.AlignColumn(st, rows, widthLimit)
    local found, n, widest = {}, 0, 0
    local cap = floor(widthLimit * Block.ALIGN_MAX)
    for i, row in ipairs(rows) do
        local label, value = labelAndValue(row)
        if label then
            local w = measure(st, label, row.small)
            if w + Block.ALIGN_GAP <= cap then
                found[i] = { label = label, value = value }
                n = n + 1
                if w > widest then widest = w end
            end
        end
    end
    if n < 2 then return nil end
    return { x = math.ceil(widest + Block.ALIGN_GAP), rows = found }
end

function Block.SplitValue(st, row, label, value, x, widthLimit)
    local room = max(1, widthLimit - x)
    local texts = { value }
    if measure(st, value, row.small) > room + 0.5 then
        local lines = splitText(st, { text = value, small = row.small }, room)
        if lines then texts = lines end
    end
    local out = {}
    for k, text in ipairs(texts) do
        local line = {}
        for key, v in pairs(row) do line[key] = v end
        line.text = k == 1 and label or ""
        line.value, line.valueX = text, x
        if k > 1 then line.cont = true end
        out[k] = line
    end
    return out
end

function Block.WrapBagTradeNote(tip, text, offset)
    if text:find("\n", 1, true) then return text end
    local width = min(Block.WRAP_MIN, Block.MaxWidth())
    local lines = Block.Split(Block.State(tip), { text = text, indent = offset }, width)
    if #lines == 1 then return text end
    local out = {}
    for i, line in ipairs(lines) do out[i] = line.text end
    return concat(out, "\n")
end

local TAG_ROW = { text = "", r = 0, g = 0, b = 0, right = Block.TAG_TEXT, rr = 0.5, rg = 0.5, rb = 0.5, small = true, tag = true }

local function nameAsked(tipFrame)
    local f = addon.NameLineAsked
    return type(f) == "function" and f(tipFrame) == true
end

local function rowText(fs)
    if not fs then return "" end
    local okS, isShown = pcall(fs.IsShown, fs)
    if not okS or Kit.Bool(isShown) ~= true then return "" end
    local ok, t = pcall(fs.GetText, fs)
    if not ok then return nil end
    t = Kit.Str(t)
    if not t then return nil end
    return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("^%s+", ""):gsub("%s+$", ""))
end

function Block.GameHasTag(tipFrame)
    local name = ns.Tip.NameOf(tipFrame)
    if not name then return false end
    local okN, n = pcall(tipFrame.NumLines, tipFrame)
    n = okN and Kit.Num(n) or 0
    for i = 1, min(n, 60) do
        if rowText(_G[name .. "TextRight" .. i]) == Block.TAG_TEXT then return true end
        if i > 1 and rowText(_G[name .. "TextLeft" .. i]) == Block.TAG_TEXT then return true end
    end
    return false
end

function Block.TagShown(tipFrame)
    local st = states[tipFrame]
    return st ~= nil and st.active == true and st.tagDrawn == true and shown(tipFrame)
end

local function nameRow(row)
    local P = ns.Providers
    return P ~= nil and P.IsNameRow ~= nil and P.IsNameRow(row) == true
end

Block.HEAD_GAP = 3
local GROUP_TEXT = {
    koKR = { info = "정보", source = "획득", owned = "보유", value = "시세", storage = "보관 위치" },
    enUS = { info = "Info", source = "Source", owned = "Owned", value = "Value", storage = "Storage" },
}
function Block.GroupsOn()
    local g = addon.db and addon.db.general
    return type(g) ~= "table" or g.groupHeadings ~= false
end
local function groupText(group)
    local lang = addon.GetActiveLocale and addon.GetActiveLocale() or "enUS"
    local t = GROUP_TEXT[lang] or GROUP_TEXT.enUS
    return t[group] or GROUP_TEXT.enUS[group] or group
end

local function arrange(rows, gameTag)
    local sections = type(rows.sections) == "table" and rows.sections or {}
    local body, blanks, footer = {}, {}, {}
    local any = false
    local observed, sources
    for i, row in ipairs(rows) do
        if not nameRow(row) then
            if row.blank then
                blanks[#blanks + 1] = i
            elseif sections[i] == "footer" then
                footer[#footer + 1] = i
                any = true
            else
                body[#body + 1] = i
                if row.seenDrop then observed = #body end
                if row.dropKey then
                    sources = sources or {}
                    sources[row.dropKey] = true
                end
                any = true
            end
        end
    end

    if observed and sources and sources[rows[body[observed]].seenDrop] then table.remove(body, observed) end
    local list, srcOf = {}, {}
    local function add(row, src)
        list[#list + 1] = row
        srcOf[#list] = src
    end
    local groups, seen = 0, {}
    if Block.GroupsOn() then
        for _, i in ipairs(body) do
            local g = sections[i]
            if g and not seen[g] then
                seen[g] = true
                groups = groups + 1
            end
        end
    end
    local last
    for _, i in ipairs(body) do
        local g = sections[i]
        if groups >= 2 and g and g ~= last then
            add({ text = groupText(g), r = 0.51, g = 0.6, b = 0.65, section = true, gap = list[1] ~= nil })
            last = g
        end
        add(rows[i], i)
    end
    for _, i in ipairs(blanks) do add(rows[i], i) end
    local merged = false
    for k, i in ipairs(footer) do
        local row = rows[i]
        local copy = {}
        for key, v in pairs(row) do copy[key] = v end
        copy.footer, copy.r, copy.g, copy.b = true, 0.65, 0.71, 0.75
        if k == #footer and not gameTag and not row.right and not row.wrap then
            copy.right, copy.rr, copy.rg, copy.rb = TAG_ROW.right, TAG_ROW.rr, TAG_ROW.rg, TAG_ROW.rb
            copy.tagRight = true
            merged = true
        end
        add(copy, i)
    end
    if not gameTag and not merged then add(TAG_ROW) end
    return list, srcOf, any
end

function Block.Render(st, rows)
    local sameHover = st.active and st.hover ~= nil and st.drawnHover == st.hover

    local gameTag = Block.GameHasTag(st.tip)
    local list, srcOf, any = arrange(rows, gameTag)

    if not any and not sameHover and (gameTag or not nameAsked(st.tip)) then
        Block.Hide(st)
        return false
    end
    if not list[1] then
        Block.Hide(st)
        return false
    end
    local fp = fingerprint(list)
    st.inputRows = rows
    if fp == st.fp and st.active then
        local src, n = {}, 0
        for i, count in ipairs(st.splitN or {}) do
            for _ = 1, count do
                n = n + 1
                src[n] = srcOf[i]
            end
        end
        st.srcOf = src
        Block.ApplyPadding(st)
        return true
    end
    local f = frameFor(st)

    local whole = list
    local hover = st.hover
    local widthLimit = hover and hover.widthLimit or Block.MaxWidth()
    local drawn, drawnSrc, splitN = {}, {}, {}
    local align = Block.AlignColumn(st, whole, widthLimit)
    for i, row in ipairs(whole) do
        local lv = align and align.rows[i]
        local lines = lv and Block.SplitValue(st, row, lv.label, lv.value, align.x, widthLimit)
            or Block.Split(st, row, widthLimit)
        splitN[i] = #lines
        for _, line in ipairs(lines) do
            drawn[#drawn + 1] = line
            drawnSrc[#drawn] = srcOf[i]
        end
    end
    list, srcOf = drawn, drawnSrc

    local widest = min(any and hover and hover.readableWidth or 0, widthLimit)
    for i, row in ipairs(list) do
        local line = lineFor(st, i)
        setFont(line, row)
        line.left:SetWidth(0)
        line.right:SetWidth(0)
        line.left:SetWordWrap(false)
        line.right:SetWordWrap(false)
        line.indent = fitIndent(row.indent, widthLimit)

        local reserved = 0
        if row.reserve and not row.wrap then
            line.left:SetText(row.reserve)
            reserved = min(line.indent + (num(line.left:GetStringWidth()) or 0), widthLimit)
        end
        line.left:SetText(row.text)
        line.left:SetTextColor(row.r or 1, row.g or 1, row.b or 1)
        if row.right then
            line.right:SetText(row.right)
            line.right:SetTextColor(row.rr or 1, row.rg or 1, row.rb or 1)
            line.right:Show()
        else
            line.right:SetText("")
            line.right:Hide()
        end
        line.left:Show()
        local leftWidth = num(line.left:GetStringWidth()) or 0
        local rightWidth = row.right and (num(line.right:GetStringWidth()) or 0) or 0
        local available = max(1, widthLimit - line.indent)

        local valueEnd = 0
        if row.value then
            local fs = line.value
            local room = max(1, available - row.valueX)
            fs:SetWidth(0)
            fs:SetWordWrap(false)
            fs:SetText(row.value)
            fs:SetTextColor(row.r or 1, row.g or 1, row.b or 1)
            fs:Show()
            local w = num(fs:GetStringWidth()) or 0
            if w > room then
                w = room
                fs:SetWidth(room)
                fs:SetWordWrap(true)
            end
            valueEnd = row.valueX + w
        elseif line.value then
            line.value:SetText("")
            line.value:Hide()
        end
        local gap = rightWidth > 0 and leftWidth > 0 and min(Block.RIGHT_GAP, available * 0.2) or 0
        if leftWidth + rightWidth + gap > available then
            local rightRoom = leftWidth > 0 and max(available * 0.5, available - gap - leftWidth) or available
            if rightWidth > rightRoom then
                rightWidth = rightRoom
                line.right:SetWidth(rightWidth)
                line.right:SetWordWrap(true)
            end
            local leftRoom = max(1, available - rightWidth - gap)
            if leftWidth > leftRoom then
                leftWidth = leftRoom
                line.left:SetWidth(leftWidth)
                line.left:SetWordWrap(true)
            end
        end
        line.rightSpace = rightWidth + gap
        widest = max(widest, min(widthLimit, line.indent + line.rightSpace + (row.wrap and 0 or max(leftWidth, valueEnd))), reserved)
    end
    local wrapWidth = min(max(widest, Block.WRAP_MIN), widthLimit)
    local y = 0
    st.lineH = {}
    for i, row in ipairs(list) do
        local line = st.lines[i]
        local h
        if row.wrap then
            local w = max(1, wrapWidth - line.indent - line.rightSpace)
            line.left:SetWidth(w)
            line.left:SetWordWrap(true)
            local textW = num(line.left:GetStringWidth()) or w
            widest = max(widest, min(widthLimit, min(textW, w) + line.indent + line.rightSpace))
        end
        h = num(line.left:GetStringHeight()) or 0
        if h <= 0 then h = fontHeight(line.left) end
        if row.right then h = max(h, num(line.right:GetStringHeight()) or 0) end
        if row.value then h = max(h, num(line.value:GetStringHeight()) or 0) end
        if row.section and row.gap then y = y + Block.HEAD_GAP end
        line.left:ClearAllPoints()
        line.left:SetPoint("TOPLEFT", f, "TOPLEFT", line.indent, -y)
        line.right:ClearAllPoints()
        line.right:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, -y)
        if row.value then
            line.value:ClearAllPoints()
            line.value:SetPoint("TOPLEFT", f, "TOPLEFT", line.indent + row.valueX, -y)
        end

        if row.section then
            local rule = line.rule
            if not rule then
                rule = f:CreateTexture(nil, "ARTWORK")
                rule:SetTexture("Interface\\Buttons\\WHITE8X8")
                line.rule = rule
            end
            local textW = num(line.left:GetStringWidth()) or 0
            local mid = -(y + floor(h / 2 + 0.5))
            rule:SetVertexColor(0.51, 0.6, 0.65, 0.5)
            rule:ClearAllPoints()
            rule:SetPoint("TOPLEFT", f, "TOPLEFT", line.indent + textW + 6, mid)
            rule:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, mid)
            rule:SetHeight(1)
            rule:Show()
        elseif line.rule then
            line.rule:Hide()
        end
        y = y + h + Block.SPACING
        if srcOf[i] then st.lineH[srcOf[i]] = (st.lineH[srcOf[i]] or 0) + h + Block.SPACING end
    end
    for i = #list + 1, #st.lines do
        local line = st.lines[i]
        line.left:SetText("")
        line.left:Hide()
        line.right:SetText("")
        line.right:Hide()
        if line.rule then line.rule:Hide() end
        if line.value then
            line.value:SetText("")
            line.value:Hide()
        end
    end
    local height = max(y - Block.SPACING, 1)

    if sameHover and not (hover and hover.provisional) then
        widest = max(widest, min(st.keepMin or 0, widthLimit))
        height = max(height, st.keepH or 0)
    end
    if any and hover and hover.measureInventory and (not hover.frameWidth or hover.provisional) then
        hover.readableWidth = max(hover.readableWidth or 0, min(widest, Block.WRAP_MIN))
    end
    st.keepMin, st.keepH = widest, height
    f:SetHeight(height)
    st.n, st.fp, st.rows, st.srcOf, st.whole, st.splitN = #list, fp, list, srcOf, whole, splitN
    st.tagDrawn = not gameTag
    st.drawnHover = st.hover
    st.ourB = height + Block.TOP_GAP
    st.ourMin = widest
    if not st.active then

        local r, b, l, t = readPadding(st.tip)
        if r then st.base[1], st.base[2], st.base[3], st.base[4] = r, b, l, t end

        local m = readMinWidth(st.tip) or 0
        if st.lastOurMin and abs(m - st.lastOurMin) < 0.5 then m = 0 end
        st.baseMin = m
        st.appliedMin, st.atX, st.atY, st.atRight = nil, nil, nil, nil
        st.active = true
    end
    f:Show()
    Block.ApplyPadding(st)

    local card = ns.CardThemeRenderer
    if card and card.QueueBand then card.QueueBand(st.tip) end
    return true
end

local function fitComparison(st, room)
    local hover = st.hover
    local previous = hover.widthLimit
    hover.widthLimit = min(Block.MaxWidth(), room)
    if previous and hover.widthLimit > previous + 0.5 then
        st.keepH = nil
        hover.frameHeight, hover.extraBottom = nil, nil
    end
    if (previous and abs(hover.widthLimit - previous) > 0.5) or st.ourMin > hover.widthLimit + 0.5 then
        st.fp = nil
        return true
    end
    return false
end

function Block.NoteSeen(st, beforeDisplay)
    local hover, tipFrame = st.hover, st.tip
    if not hover or st.applying or st.relayout or pendingClear[st] then return end
    if not beforeDisplay and addon.IsTooltipWaiting and addon.IsTooltipWaiting(tipFrame) then return end
    local width = readWidth(tipFrame)
    local room = width and comparisonRoom(st, width)
    if room then
        if fitComparison(st, room) and st.inputRows then Block.Render(st, st.inputRows) end
        if not hover.comparedOwner then return end
    elseif width and hover.readableWidth and st.active then
        local inner = width - Block.INSET * 2 - st.base[1] - st.base[3]
        if inner > 0 and fitComparison(st, inner) and st.inputRows then Block.Render(st, st.inputRows) end
    elseif width and (not hover.widthLimit or (not hover.frameWidth and st.active)) then
        local right, _, left = readPadding(tipFrame)
        local inner = width - Block.INSET * 2 - (right or st.base[1]) - (left or st.base[3])
        if inner > 0 then
            hover.widthLimit = min(hover.widthLimit or inner, inner)
            if st.ourMin > hover.widthLimit + 0.5 and st.inputRows then
                st.fp = nil
                Block.Render(st, st.inputRows)
            end
        end
    end
    if (tipFrame ~= GameTooltip and not hover.comparedOwner) or not st.ctx then return end
    local kind = st.ctx.kind
    if kind ~= "item" and kind ~= "unit" and kind ~= "object" and kind ~= "spell" then return end
    if not width or width <= 0 then return end
    local okH, height = pcall(tipFrame.GetHeight, tipFrame)
    height = okH and num(height) or nil
    if not height or height <= 0 then return end
    local previousExtra = hover.extraBottom or 0
    local appliedExtra = previousExtra
    if appliedExtra > 0 then
        local _, bottom = readPadding(tipFrame)
        if bottom then appliedExtra = min(appliedExtra, max(0, bottom - st.base[2] - st.ourB)) end
    end
    local contentHeight = max(1, height - appliedExtra)

    hover.frameWidth = hover.frameWidth or width

    hover.frameHeight = kind == "item" and max(hover.frameHeight or 0, contentHeight)
        or (hover.frameHeight or contentHeight)
    hover.extraBottom = max(0, hover.frameHeight - contentHeight)
    local widthRestored = hover.frameWidth - width > 0.5
    if st.active and (widthRestored or abs(hover.extraBottom - previousExtra) > 0.5) then
        Block.ApplyPadding(st)
        if widthRestored then Block.Relayout(st, beforeDisplay) end
    end
end

function Block.CheckMainFootprint()
    local st = states[GameTooltip]
    if st and shown(GameTooltip) then Block.NoteSeen(st) end
end

function Block.Hide(st)
    if st.frame then st.frame:Hide() end
    st.fp, st.rows, st.n, st.drawnHover, st.whole = nil, nil, 0, nil, nil
    st.inputRows, st.waiting, st.relayoutPending = nil, nil, nil
    st.keepMin, st.keepH, st.tagDrawn = nil, nil, nil
    if not st.active then return end
    st.active = false
    local tipFrame = st.tip
    st.applying = true
    if shown(tipFrame) then
        local base = st.base
        if type(tipFrame.SetPadding) == "function" then pcall(tipFrame.SetPadding, tipFrame, base[1], base[2], base[3], base[4]) end
    end
    if type(tipFrame.SetMinimumWidth) == "function" then pcall(tipFrame.SetMinimumWidth, tipFrame, st.baseMin or 0) end
    st.appliedMin, st.lastOurMin = nil, nil
    st.applying = false
end

function Block.SeedItemWidth(tip, data)
    if type(data) ~= "table" or Kit.IsSecret(data) then return end
    local id, owner = num(data.id), readOwner(tip)
    local width = readWidth(tip)
    if not id or id <= 0 or not owner or not width then return end
    local right, _, left = readPadding(tip)
    local inner = width - Block.INSET * 2 - (right or 0) - (left or 0)
    if inner > 0 then
        local st = Block.State(tip)
        st.widthSeed = { owner = owner, id = id, inner = inner }
    end
end

local hoverSerial = 0
local ITEM_REFILL_GAP = 0.25

function Block.Hidden(tipFrame)
    return addon.IsTooltipWaiting ~= nil and addon.IsTooltipWaiting(tipFrame) == true
end

local function hoverFor(st, ctx)
    local previous, hidden = st.hover, st.hiddenItemFootprint
    st.hiddenItemFootprint = nil
    local data = ctx.data
    local guid = ctx.kind == "item" and type(data) == "table" and not Kit.IsSecret(data) and Kit.Str(data.guid) or nil
    local sameSubject = previous and previous.owner == ctx.owner and previous.subject == ctx.subject
        and previous.comparedOwner == ctx.comparedOwner and previous.comparedItem == ctx.comparedItem
        and (not previous.itemGUID or not guid or previous.itemGUID == guid)
    local variant = ctx.variant or ""
    if sameSubject and previous.variant == variant then
        previous.itemGUID = guid or previous.itemGUID
        return previous
    end

    hoverSerial = hoverSerial + 1
    local h = { tip = st.tip, owner = ctx.owner, subject = ctx.subject, variant = variant, slots = {},
          dataID = ctx.id or ctx.guid, itemGUID = guid, serial = hoverSerial, at = now(),
          comparedOwner = ctx.comparedOwner, comparedItem = ctx.comparedItem }

    local previousItem = st.ctx and st.ctx.itemString
    if sameSubject and ctx.kind == "item" and previousItem
        and (ctx.itemString == previousItem or previousItem == "item:" .. ctx.id
            or (previous.itemGUID and previous.itemGUID == guid)
            or (st.ctx.stackKnown and ctx.stackKnown)) then

        if shown(st.tip) and not Block.Hidden(st.tip) and not tostring(previous.variant):find("#r$") then
            previous.hoverVariants = (previous.hoverVariants or 0) + 1
            previous.variant = variant
            previous.itemGUID = guid or previous.itemGUID
            previous.dataID = ctx.id or ctx.guid or previous.dataID
            return previous
        end
        h.itemGUID = guid or previous.itemGUID
        h.widthLimit, h.frameWidth = previous.widthLimit, previous.frameWidth
        h.frameHeight, h.extraBottom = previous.frameHeight, previous.extraBottom
        h.readableWidth = previous.readableWidth
        h.floorInsetCorrection = previous.floorInsetCorrection
    end
    if hidden and not previous and ctx.kind == "item" and hidden.owner == ctx.owner and hidden.subject == ctx.subject
        and hidden.comparedOwner == ctx.comparedOwner and hidden.comparedItem == ctx.comparedItem
        and (hidden.variant == variant or hidden.itemString and hidden.itemString == ctx.itemString)
        and (not hidden.itemGUID or not guid or hidden.itemGUID == guid)
        and now() - hidden.hiddenAt <= ITEM_REFILL_GAP then
        h.itemGUID = guid or hidden.itemGUID
        h.widthLimit, h.frameWidth, h.frameHeight = hidden.widthLimit, hidden.frameWidth, hidden.frameHeight
        h.readableWidth = hidden.readableWidth
        h.floorInsetCorrection = hidden.floorInsetCorrection
    end
    st.hover = h
    return h
end

function Block.OnItemReady(hover)
    local st = hover and states[hover.tip]
    if st and st.hover == hover then Block.Refresh(st.tip) end
end

local function needWidth(st)
    if not st.active then return 0 end
    return (st.ourMin or 0) + (st.base[1] or 0) + (st.base[3] or 0) + Block.INSET * 2
end

function Block.NoteGrowth(st, hover, from, beforeB, beforeW)
    local log = hover.growLog
    if not log or #log <= from then return end
    local afterB = st.active and st.ourB or 0
    local afterW = needWidth(st)
    local mine, own, total = {}, {}, 0
    for i = from + 1, #log do
        local g, sum = log[i], 0
        for k = g.start, g.start + g.rows - 1 do
            sum = sum + (st.lineH[k] or 0)
            mine[k] = true
        end
        own[i] = sum
        total = total + sum
    end
    if beforeB <= 0 and afterB > 0 then
        local others = false
        for k, row in ipairs(st.rows or {}) do
            local src = st.srcOf and st.srcOf[k]
            if not (src and mine[src]) and not row.blank and not row.tag and not row.section then others = true break end
        end
        if not others then
            own[from + 1] = own[from + 1] + max(0, afterB - total)
            total = max(total, afterB)
        end
    end
    local left = max(0, min(afterB - beforeB, total))
    local t = now()
    for i = from + 1, #log do
        local g = log[i]
        g.at = t
        g.h = min(own[i], left)
        left = left - g.h
        g.w = (i == from + 1 and afterW > beforeW + 0.5) and afterW or nil
    end
end

Block.relayouts = 0
function Block.Relayout(st, preparingFirstDisplay)
    local tipFrame = st.tip
    if st.relayout or not shown(tipFrame) or type(tipFrame.Show) ~= "function" then return false end
    local tip = ns.Tip
    if tip and tip.InPostCall and tip.InPostCall(tipFrame) then return false end
    if not preparingFirstDisplay and addon.IsTooltipWaiting and addon.IsTooltipWaiting(tipFrame) then return false end
    local engine = ns.AnchorPlacementEngine
    if engine and engine.gateReasons and #engine.gateReasons(tipFrame) > 0 then return false end
    st.relayout = true
    pcall(tipFrame.Show, tipFrame)
    st.relayout = false
    st.relayoutPending = nil
    Block.relayouts = Block.relayouts + 1
    return true
end

function Block.FlushRelayout(tipFrame)
    local st = states[tipFrame]
    if st and st.active and st.relayoutPending then Block.Relayout(st, true) end
end

local function compose(st)
    local ctx = st.ctx
    if not ctx then return end
    ctx.waits = {}
    local hover = st.hover

    hover.provisional = Block.Hidden(st.tip)
    local logged = hover.growLog and #hover.growLog or 0
    local beforeB, beforeW = st.active and st.ourB or 0, needWidth(st)
    local rows, waiting = ns.Providers.Compose(ctx, hover)
    local grew = hover.growLog and #hover.growLog > logged
    Block.Render(st, rows)
    st.waiting = waiting
    if abs(needWidth(st) - beforeW) > 0.5 then

        if not Block.Relayout(st) then st.relayoutPending = true end
    end
    if grew then Block.NoteGrowth(st, hover, logged, beforeB, beforeW) end
    for id in pairs(ctx.waits) do Kit.Items.OnReady(id, st.hover, Block.OnItemReady) end
end

function Block.CheckTag(st)
    if not (st.active and st.tagDrawn and st.ctx and st.hover) then return end
    if not Block.GameHasTag(st.tip) then return end
    compose(st)
end

function Block.OnFill(tipFrame, kind, data)
    if not ns.Tip.Allowed(tipFrame) then return end
    local st = states[tipFrame]
    if not ns.Providers.HasKind(kind) then
        if st then Block.Drop(tipFrame) end
        return
    end
    local ctx = ns.Tip.Context(tipFrame, kind, data)
    if not ctx then
        if st then Block.Drop(tipFrame) end
        return
    end
    st = st or Block.State(tipFrame)
    st.token = st.token + 1
    pendingClear[st] = nil
    local engine = ns.AnchorPlacementEngine
    if kind == "item" and ctx.compare and engine and engine.bagComparisonContext then
        ctx.comparedOwner, ctx.comparedItem = engine.bagComparisonContext(tipFrame)
    end
    local hover = hoverFor(st, ctx)
    local seed = st.widthSeed
    st.widthSeed = nil
    local seeded = seed and ctx.owner == seed.owner and ctx.id == seed.id
    if kind == "item" and (hover.comparedOwner or seeded) then
        local readable = min(Block.WRAP_MIN, Block.MaxWidth())
        if hover.comparedOwner or seed.inner < readable then hover.readableWidth = readable end
        hover.widthLimit = hover.widthLimit or max(seeded and seed.inner or 0, readable)
    end
    if kind == "item" and tipFrame == GameTooltip and engine and engine.isInventoryItemSlot
        and engine.isInventoryItemSlot(ctx.owner) then
        hover.measureInventory = true
        hover.widthLimit = hover.widthLimit or Block.MaxWidth()
    end
    st.ctx = ctx
    compose(st)
end

function Block.Refresh(tipFrame)
    local st = states[tipFrame]
    if not st or not st.ctx then return end
    dirty[st] = true
    Kit.Defer("BayzUI-Tooltip:block", Block.FlushDirty)
end

function Block.FlushDirty()
    local list = dirty
    dirty = {}
    for st in pairs(list) do
        if st.ctx and st.hover and shown(st.tip) then
            st.ctx.shift = ns.Tip.ShiftDown()
            local room = st.active and not pendingClear[st] and comparisonRoom(st)
            if room then fitComparison(st, room) end
            compose(st)
        end
    end
end

function Block.RefreshAll()
    for tipFrame, st in pairs(states) do
        if st.active or st.ctx then Block.Refresh(tipFrame) end
    end
end

function Block.RefreshSubject(subject)
    for tipFrame, st in pairs(states) do
        if st.ctx and st.ctx.subject == subject then Block.Refresh(tipFrame) end
    end
end

function Block.OnShift()
    for tipFrame, st in pairs(states) do
        if st.ctx and st.hover and shown(tipFrame) then
            st.hover.slots = {}
            st.hover.frameHeight, st.hover.extraBottom = nil, nil
            st.keepH = nil
            Block.ApplyPadding(st)
            Block.Refresh(tipFrame)
        end
    end
end

function Block.Drop(tipFrame)
    local st = states[tipFrame]
    if not st then return end
    pendingClear[st] = nil
    dirty[st] = nil
    st.ctx, st.hover, st.hiddenItemFootprint, st.widthSeed = nil, nil, nil, nil
    Block.Hide(st)
end

function Block.OnHidden(tipFrame)
    local st = states[tipFrame]
    if not st then return end
    local hover = st.hover

    local footprint
    if st.ctx and st.ctx.kind == "item" and hover and hover.frameWidth then
        footprint = { owner = hover.owner, subject = hover.subject, variant = hover.variant, hiddenAt = now(),
            itemString = st.ctx.itemString, itemGUID = hover.itemGUID, widthLimit = hover.widthLimit,
            comparedOwner = hover.comparedOwner, comparedItem = hover.comparedItem,
            readableWidth = hover.readableWidth, frameWidth = hover.frameWidth, frameHeight = hover.frameHeight,
            floorInsetCorrection = hover.floorInsetCorrection }
    end
    Block.Drop(tipFrame)
    st.hiddenItemFootprint = footprint
end

function Block.OnSetOwner(tipFrame, owner)
    local st = states[tipFrame]
    if not st then return end
    local hover = st.hover or st.hiddenItemFootprint
    if hover and (Kit.IsSecret(owner) or owner ~= hover.owner) then Block.Drop(tipFrame) end
end

function Block.OnCleared(tipFrame)
    local st = states[tipFrame]
    if not st or not (st.active or st.ctx) then return end
    st.clearToken = st.token
    pendingClear[st] = true
    Kit.Defer("BayzUI-Tooltip:clear", Block.FlushClears)
end

local function sameThing(st)
    if not shown(st.tip) or not st.hover then return false end
    if readOwner(st.tip) ~= st.hover.owner then return false end
    local f = st.tip.GetPrimaryTooltipData
    if type(f) ~= "function" then return false end
    local ok, data = pcall(f, st.tip)
    if not ok or type(data) ~= "table" or Kit.IsSecret(data) then return false end
    local okID, id = pcall(function() return data.id end)
    local okGUID, guid = pcall(function() return data.guid end)
    id = okID and (Kit.Num(id) or nil) or nil
    guid = okGUID and Kit.Str(guid) or nil
    local want = st.hover.dataID
    return want ~= nil and (id == want or guid == want)
end

function Block.FlushClears()
    local list = pendingClear
    pendingClear = {}
    for st in pairs(list) do
        if st.token == st.clearToken and not sameThing(st) then Block.Drop(st.tip) end
    end
end

function Block.Rows(tipFrame)
    local st = states[tipFrame]

    if not st or not st.active or not st.rows or pendingClear[st] then return {} end
    local out = {}
    for _, row in ipairs(st.whole or st.rows) do

        if not row.section then
            out[#out + 1] = { text = row.text, right = not row.tagRight and row.right or nil,
                placeholder = row.placeholder == true, tag = row.tag == true }
            if row.tagRight then
                out[#out + 1] = { text = "", right = row.right, placeholder = false, tag = true }
            end
        end
    end
    return out
end

function Block.Lines(tipFrame)
    local st = states[tipFrame]
    if not st or not st.active or not st.rows or pendingClear[st] then return {} end
    local out = {}
    for _, row in ipairs(st.rows) do
        if not row.section then
            local text, indent = row.text, row.indent or 0

            if row.value then
                text = (row.text ~= "" and (row.text .. " ") or "") .. row.value
                if row.cont then indent = indent + (row.valueX or 0) end
            end
            out[#out + 1] = { text = text, indent = indent, cont = row.cont == true, tag = row.tag == true }
            if row.tagRight then out[#out + 1] = { text = "", indent = 0, cont = false, tag = true } end
        end
    end
    return out
end

function Block.Grown(tipFrame)
    local st = states[tipFrame]
    local hover = st and st.hover
    if not hover then return { hover = 0, count = 0, list = {} } end
    local out, count = {}, 0
    for i, g in ipairs(hover.growLog or {}) do
        out[i] = { id = g.id, rows = g.rows, at = g.at or hover.at, h = g.h or 0, w = g.w, first = g.first == true }
        if not g.first then count = count + g.rows end
    end
    return { hover = hover.serial or 0, at = hover.at, count = count, list = out }
end

function Block.ShownSubjects()
    local out = {}
    for tipFrame, st in pairs(states) do
        if st.ctx and st.ctx.subject and shown(tipFrame) then out[st.ctx.subject] = true end
    end
    return out
end

function Block.MouseFrames()
    local out = {}
    for tipFrame, st in pairs(states) do
        local f = st.frame
        if f and type(f.IsMouseEnabled) == "function" then
            local ok, on = pcall(f.IsMouseEnabled, f)
            if ok and on then out[#out + 1] = tostring(ns.Tip.NameOf(tipFrame) or "?") end
        end
    end
    return out
end

ns.events:attachTrigger("tooltip:block", function(_, tipFrame, kind, data) Block.OnFill(tipFrame, kind, data) end)
Kit.On(Block, "MODIFIER_STATE_CHANGED", function(_, _, key)
    if key == "LSHIFT" or key == "RSHIFT" then Block.OnShift() end
end)
