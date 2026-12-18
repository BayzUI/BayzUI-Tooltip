local dungeon=false
IsInInstance=function() return dungeon,dungeon and "party" or "none" end
local function panel(name)
    local f=CreateFrame("GameTooltip",name,UIParent)
    f:Hide()
    f.GetAnchorType=function(self)return self.anchor or "ANCHOR_RIGHT" end
    f.SetAnchorType=function(self,value)self.anchor=value end
    return f
end
local s1,s2=panel("ShoppingTooltip1"),panel("ShoppingTooltip2")
local bookTip=panel("GameSmallHeaderTooltip")
local slot=CreateFrame("Button","BayzUIBagsSlot653")
local button=CreateFrame("Button","ActionButton4")
button.protected=true
local over=true
slot.UpdateTooltip=function()error("owner called")end
slot.IsMouseOver=function()return over end
slot.IsMouseMotionFocus=slot.IsMouseOver
t.SetBagItem=function()end
t.RefreshData=function()end
t.GetAnchorType=function(self)return self.anchor or "ANCHOR_RIGHT" end
t.SetAnchorType=function(self,to)self.anchor=to end
local unsafe=0
TooltipComparisonManager={tooltip=t,AnchorShoppingTooltips=function() end,Clear=function()
    if fighting then unsafe=unsafe+1 end
end}
GameTooltip_SuppressAutomaticCompareItem=function(frame)
    if fighting then unsafe=unsafe+1 end
    frame.suppressAutomaticCompareItem=true
end
for _,p in ipairs({s1,s2}) do
    local set=p.SetAlpha
    p.SetAlpha=function(self,v)
        if self.protected or self.blocked then unsafe=unsafe+1 end
        set(self,v)
    end
end
C_Container={GetContainerItemInfo=function()return {itemID=44,hyperlink="item:44"} end}
GetInventoryItemLink=function(_,id) if id==13 or id==14 or id==3 then return "item:"..id end end
C_TooltipInfo.GetInventoryItem=function(_,id) return {lines={{leftText="Worn "..id},{leftText="Stats "..id}}} end
login()
N.prefs.forceCursor=true
UIParent:SetSize(2480,930)
location="INVTYPE_TRINKET";mx,my=1600,570
local function equipment(bag)
    mx,my=1840,640
    over=true
    t:SetOwner(bag and slot or button)
    if bag then surface("GetBagItem",0,2) else surface("GetItemByID",44) end
    offer(44,{location=="INVTYPE_SHOULDER" and "어깨" or "장신구","설명","정신력 +3"},1)
    if bag then callbacks.SetBagItem(t,0,2) end
    step(2)
    live()
end
local function sides()
    local s=N.active
    return s and s.compare and s.compare:IsShown() and s.other and s.other:IsShown() and 2 or s and s.compare and s.compare:IsShown() and 1 or 0
end
local function nativeCount()
    local count=0
    for _,p in ipairs({s1,s2}) do if p:IsShown() and p:GetAlpha()>0 then count=count+1 end end
    return count
end
local function cleanup()
    over=false
    s1:Hide();s2:Hide();t:Hide();bookTip:Hide()
    step(2)
    s1.protected=false;s2.protected=false
    s1:SetAlpha(1);s2:SetAlpha(1)
    t:SetAlpha(1);t.hasMoney=nil;t.anchor=nil
    expect(not N.active and not (N.card and N.card.on))
end

local pinned=panel("ItemRefTooltip")
local other=panel("ItemRefShoppingTooltip1")
other:SetOwner(pinned);other:SetAlpha(.7);other:Show()
local function manager()
    callbacks.AnchorShoppingTooltips(TooltipComparisonManager)
end
local failures={}
local phase
local function check(value,wanted,label)
    if value==wanted then eq(value,wanted,label);return end
    local message=table.concat({dungeon and "party" or "field",fighting and "combat" or "rest",phase,
        label,tostring(value).." expected "..tostring(wanted)}," / ")
    failures[#failures+1]=message
end
local function pair(custom,native)
    check(sides().."+"..nativeCount(),custom.."+"..native,"custom+native")
    eq(other:GetAlpha(),.7,"pinned comparison changed")
    eq(t:GetAlpha(),N.active.parked and 1 or 0)
end
local function move()
    local main=live()
    local first,second=N.active.compare,N.active.other
    local x,y,ax,bx=main.x,main.y,first and first.x,second and second.x
    mx,my=mx+7,my-4
    step(1,.001)
    eq(main.x,x+7);eq(main.y,y-4)
    if ax and first:IsShown() then eq(first.x,ax+7) end
    if bx and second:IsShown() then eq(second.x,bx+7) end
end
for _,inside in ipairs({false,true}) do
    dungeon=inside
    for _,locked in ipairs({false,true}) do
        fighting=locked
        fire(locked and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        equipment(true)
        eq(N.active.parked==true,not locked)

        phase="late Show"
        s1:SetOwner(t);s2:SetOwner(s1);s1:Show();s2:Show()
        pair(2,0)
        phase="manager"
        s1:SetAlpha(1);s2:SetAlpha(1);manager()
        pair(2,0)
        phase="after move"
        move();pair(2,0)
        phase="after hide"
        s1:Hide();s2:Hide();step(2)
        pair(2,0);move();eq(s1:GetAlpha(),1);eq(s2:GetAlpha(),1)
        cleanup()

        equipment(false)
        phase="slot 2"
        s2:SetOwner(t);s2:Show();manager()
        pair(locked and 0 or 2,locked and 1 or 0)
        move();pair(locked and 0 or 2,locked and 1 or 0)
        cleanup()

        for i,p in ipairs({s1,s2}) do
            equipment(true)
            phase="protected "..i
            s1:SetOwner(t);s2:SetOwner(s1);p.protected=true;s1:Show();s2:Show()
            pair(0,2)
            manager();pair(0,2)
            move();pair(0,2)
            p.protected=false;step(1);pair(2,0)
            cleanup()
        end

        location="INVTYPE_SHOULDER"
        equipment(true)
        phase="single shoulder"
        s1:SetOwner(t);s1:Show();manager()
        pair(1,0);move();pair(1,0)
        s1:Hide();step(1);eq(s1:GetAlpha(),1)
        cleanup()
        location="INVTYPE_TRINKET"

        if locked then
            phase="protected anchor"
            equipment(false)
            s1:SetOwner(t);s2:SetOwner(s1);s1:Show();s2:Show();manager()
            pair(0,2);move();pair(0,2)
            cleanup()
            phase="unidentified second"
            equipment(true)
            s1:SetOwner(t);s2:SetOwner(nil);s1:Show();s2:Show();manager()
            pair(0,2);move();pair(0,2)
            cleanup()
        end

        equipment(false)
        phase="non-default alpha"
        s1:SetOwner(t);s1:SetAlpha(.8);s1:Show();pair(0,1);manager()
        pair(0,1);eq(s1:GetAlpha(),.8)
        move();pair(0,1)
        s1:SetOwner(pinned);step(2)
        eq(sides(),2,"unrelated window displaced comparison")
        eq(s1:GetAlpha(),.8);eq(other:GetAlpha(),.7);move()
        cleanup()

        for i,p in ipairs({s1,s2}) do
            phase="refused alpha "..i
            equipment(true)
            local refused=0
            local original=p.SetAlpha
            p.SetAlpha=function()refused=refused+1 end
            s1:SetOwner(t);s2:SetOwner(s1);s1:Show();s2:Show();manager()
            pair(0,2);step(15)
            pair(0,2);check(refused,1,"opacity attempts")
            p.SetAlpha=original;s2:Hide();s1:Hide();step(2)
            pair(2,0)
            cleanup()
        end
        phase="spell"
        t:SetOwner(button);surface("GetAction",4)
        offer(77,{"회복","회복 효과"},3,"spell:77")
        live();move()
        t:SetAlpha(1);callbacks.Show(t)
        check(t:GetAlpha(),0,"spell opacity after Show")
        t:SetAlpha(1);t:dispatch("OnUpdate",.001)
        check(t:GetAlpha(),0,"spell opacity after native update")
        step(1);live();cleanup()
        t:SetOwner(button);surface("GetAction",4)
        offer(77,{"회복",secret},3,"spell:77")
        step(3)
        check(t:GetAnchorType(),"ANCHOR_CURSOR","private spell cursor")
        expect(not N.active and t:IsShown() and t:GetAlpha()==1)
        cleanup()
        bookTip:SetOwner(button);bookTip.anchor="ANCHOR_NONE";bookTip:Show()
        check(bookTip:GetAnchorType(),"ANCHOR_CURSOR","independent small hover")
        cleanup()
    end
end
eq(A.metrics.errors,0)
eq(unsafe,0,"protected write, suppression or clear in lockdown")
expect(#failures==0,table.concat(failures,"\n"))
report="world/party x combat/rest: late dual trinkets, shoulder, protected/ambiguous/secondary, partial or refused opacity, pinned owner, action and spellbook"
