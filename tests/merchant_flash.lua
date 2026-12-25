-- 상인 창은 0.2초마다 툴팁을 새로 띄우고 게임 비교 창을 다시 부른다. 게임이 투명도를 되돌려도 화면에 나오면 안 된다.
local met=getmetatable(t).__index
function met:SetParent(p) self.parent=p end
function met:GetFrameStrata() return self.strata or "TOOLTIP" end
function met:SetFrameStrata(v) self.strata=v end
function met:GetFrameLevel() return self.level or 2 end
function met:SetFrameLevel(v) self.level=v end
local function panel(name)
    local f=CreateFrame("GameTooltip",name,UIParent)
    f:Hide()
    return f
end
local s1,s2=panel("ShoppingTooltip1"),panel("ShoppingTooltip2")
local function onScreen(p)
    if p:GetAlpha()<=0 then return false end
    while p do
        if not p:IsShown() then return false end
        p=p:GetParent()
    end
    return true
end
local button=CreateFrame("Button","MerchantItem1ItemButton")
t.GetAnchorType=function() return "ANCHOR_RIGHT" end
TooltipComparisonManager={AnchorShoppingTooltips=function() end}
function TooltipComparisonManager:Clear() s1:Hide();s2:Hide();self.tooltip=nil end
GameTooltip_SuppressAutomaticCompareItem=function(f) f.suppressAutomaticCompareItem=true end
GetInventoryItemLink=function(_,id) if id==13 or id==14 then return "item:"..id end end
C_TooltipInfo.GetInventoryItem=function(_,id) return {lines={{leftText="착용 "..id},{leftText="효과 "..id}}} end
UIParent:SetSize(2480,930)
location="INVTYPE_TRINKET";mx,my=1840,640
login()
local function enter()
    t:Hide()
    t:SetOwner(button);t:SetAlpha(1);t.suppressAutomaticCompareItem=false
    surface("GetMerchantItem",3)
    offer(44,{"장신구","설명","정신력 +3"},1)
end
local function compare()
    TooltipComparisonManager.tooltip=t
    for _,p in ipairs({s1,s2}) do p:Hide();p:SetOwner(t);p:SetAlpha(1);p:Show() end
    callbacks.AnchorShoppingTooltips(TooltipComparisonManager)
    -- 후크가 끝난 뒤 게임이 투명도를 되돌림
    s1:SetAlpha(1);s2:SetAlpha(1)
end
local function clean(label)
    expect(not onScreen(s1) and not onScreen(s2),label)
    expect(N.active and N.active.compare and N.active.compare:IsShown(),label.." / our comparison")
end
for round=1,4 do
    enter();compare();clean("refresh "..round)
    for _=1,12 do step(1);clean("between "..round) end
end
t:Hide();s1:Hide();s2:Hide();step(2)
expect(not N.active,"session left")
for _,p in ipairs({s1,s2}) do
    eq(p:GetParent(),UIParent,"parent returned");eq(p.strata,"TOOLTIP");eq(p.level,2)
    p:SetOwner(button);p:SetAlpha(1);p:Show();expect(onScreen(p),"later owner can show it");p:Hide()
end
eq(A.metrics.errors,0)
