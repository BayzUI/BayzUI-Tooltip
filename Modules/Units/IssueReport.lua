local _, ns = ...
local type, pairs, ipairs, pcall = type, pairs, ipairs, pcall
local Kit = ns.Kit
local compat = ns.compat
local bus = ns.events
local addon = _G.BayzUI_Tooltip
local U = ns.Units

local Report = ns.IssueReport or {}
ns.IssueReport = Report
Report.OWNER = "BayzUI-ErrorCatcher"

function Report.OwnedElsewhere()
    if type(IsLoggedIn) == "function" and not IsLoggedIn() then return true end
    return addon.OwnsOption(Report.OWNER)
end

function Report.ShouldHide()
    if Report.OwnedElsewhere() then return false end
    local g = addon.db and addon.db.general
    if type(g) == "table" and g.hideIssueReport == false then return false end
    local acc = _G.BayzUI_TooltipDB
    if type(acc) == "table" and type(acc.general) == "table" and acc.general.hideIssueReport == false then return false end
    return true
end

function Report.IsReportRow(plain)
    if type(plain) ~= "string" or plain == "" then return false end
    local lower = plain:lower()
    if lower:find("to submit an issue", 1, true) or lower:find("submit an issue for this", 1, true)
        or lower:find("to submit a bug", 1, true) or lower:find("issue report", 1, true)
        or lower:find("bug report", 1, true) or lower:match("^press .+ to submit") then
        return true
    end
    return (plain:find("이슈", 1, true) or plain:find("버그", 1, true) or plain:find("오류", 1, true))
        and (plain:find("제보", 1, true) or plain:find("신고", 1, true)) and true or false
end

local hooked = false
local hiddenByUs = false
function addon:UpdateIssueReportState()
    local reporter = _G.PTR_IssueReporter
    if type(reporter) ~= "table" or Report.OwnedElsewhere() then return end
    if not hooked and type(reporter.Hide) == "function" then
        hooked = true
        if type(reporter.Show) == "function" then
            hooksecurefunc(reporter, "Show", function(self) if Report.ShouldHide() then self:Hide() end end)
        end
        if type(reporter.HookScript) == "function" then
            pcall(reporter.HookScript, reporter, "OnShow", function(self) if Report.ShouldHide() then self:Hide() end end)
        end
    end
    if type(reporter.Hide) ~= "function" then return end
    if Report.ShouldHide() then
        reporter:Hide()
        hiddenByUs = true
    elseif hiddenByUs then
        hiddenByUs = false
        if type(reporter.Show) == "function" then pcall(reporter.Show, reporter) end
    end
end

local hiddenRows = setmetatable({}, { __mode = "k" })
local clearHooked = setmetatable({}, { __mode = "k" })

function Report.Restore(tip)
    local rows = tip and hiddenRows[tip]
    if not rows then return end
    hiddenRows[tip] = nil
    for _, row in ipairs(rows) do row:Show() end
end

local function hideRow(tip, row)
    row:SetText(nil)
    row:Hide()
    local rows = hiddenRows[tip]
    if not rows then
        rows = {}
        hiddenRows[tip] = rows
        if not clearHooked[tip] and type(tip.HookScript) == "function" then
            clearHooked[tip] = true
            pcall(tip.HookScript, tip, "OnTooltipCleared", Report.Restore)
        end
    end
    rows[#rows + 1] = row
end

local function rowText(region)
    if not region then return nil end
    local ok, t = pcall(region.GetText, region)
    return ok and Kit.Str(t) or nil
end

local filling = false

function addon.RemoveDebugTelemetryTooltipLines(tip)
    if type(tip) ~= "table" or not Report.ShouldHide() then return end
    if not (ns.Tip and ns.Tip.Allowed(tip)) then return end
    local okN, n = pcall(tip.NumLines, tip)
    n = okN and Kit.Num(n) or 0
    local changed = false
    for i = n, 2, -1 do
        local left = addon.LineRegions(tip, i)
        local text = rowText(left)
        if text and text ~= "" and Report.IsReportRow(U.Plain(text)) then
            hideRow(tip, left)
            changed = true
            local prev = addon.LineRegions(tip, i - 1)
            local prevText = rowText(prev)
            if prev and (not prevText or prevText == "" or prevText == " ") then hideRow(tip, prev) end
        end
    end

    if changed and not filling and not ns.Tip.InPostCall(tip) then
        local okS, shown = pcall(tip.IsShown, tip)
        if okS and Kit.Bool(shown) then pcall(tip.Show, tip) end
    end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and TooltipDataProcessor.AllTypes then
    pcall(TooltipDataProcessor.AddTooltipPostCall, TooltipDataProcessor.AllTypes, function(tip)
        filling = true
        pcall(addon.RemoveDebugTelemetryTooltipLines, tip)
        filling = false
    end)
end
bus:attachTrigger("tooltip:show", function(_, tip) addon.RemoveDebugTelemetryTooltipLines(tip) end)

Kit.On(Report, "PLAYER_LOGIN", function() addon:UpdateIssueReportState() end)
bus:attachTrigger("BAYZUI_TOOLTIP_GENERAL_INIT", function() addon:UpdateIssueReportState() end)
