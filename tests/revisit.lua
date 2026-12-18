t.SetBagItem=function()end
login()
UIParent:SetSize(2521,994)
local active=1
local buttons,ids={}, {12344,11819}
for i=1,2 do
    local b=CreateFrame("Button","BayzUIBagsSlot"..(70+i))
    b.IsMouseOver=function() return active==i end
    b.IsMouseMotionFocus=b.IsMouseOver
    b.UpdateTooltip=function()error("refresh called on the secure owner")end
    b:Show();buttons[i]=b
end
C_Container={GetContainerItemInfo=function(_,slot)
    return {itemID=ids[slot],hyperlink="item:"..ids[slot]}
end}
GetInventoryItemLink=function(_,slot) return "item:"..slot end
C_TooltipInfo.GetInventoryItem=function(_,slot)
    return {lines={{leftText="Worn "..slot},{leftText="효과"}}}
end
local function hover(i,extra)
    active=i
    local ring=i==1
    location=ring and "INVTYPE_FINGER" or "INVTYPE_TRINKET"
    mx,my=ring and 1697 or 1766,683
    t:SetOwner(buttons[i]);surface("GetBagItem",0,i)
    local name=ring and "승천의 인장" or "재기의 숨결"
    local rows={name,"귀속 아이템",ring and "손가락" or "장신구","사용 효과: 마나 회복","BayzUI - Data Sharing"}
    if extra then
        for j=1,extra do rows[#rows+1]="보유 변경 "..j end
        rows[#rows+1]="BayzUI - Bags"
    end
    rows[#rows+1]="특성별 점수"
    rows[#rows+1]="평가 15.0"
    offer(ids[i],rows,1)
    callbacks.SetBagItem(t,0,i)
    local s=N.active
    expect(s.claimed and s.compare and s.other)
    has(name,visible())
    has("평가 15.0",full())
    if not extra or extra<=3 then has("평가 15.0",visible()) end
    local r=rect()
    stable(r,3)
    if s.visit then
        eq(s.visit.frames,3);eq(s.visit.gaps,0);eq(s.visit.changes,0)
        eq(s.visit.leaks,0);eq(s.visit.sideGaps,0)
    end
    return N.card.height
end
local base=hover(2)
local left,right=N.active.compare,N.active.other
local a,b,c=left.hides,right.hides,N.card.hides
local ring=hover(1)
local mismatches=0
for i=1,50 do
    if hover(2,3)~=base then mismatches=mismatches+1 end
    if hover(1,1)~=ring then mismatches=mismatches+1 end
end
local function diff(v,before) return (v or 0)-(before or 0) end
local hides=diff(left.hides,a)+diff(right.hides,b)
print("100 return hovers: size mismatches",mismatches,"side hide calls",hides,"main hide calls",diff(N.card.hides,c))
eq(mismatches,0);eq(hides,0);eq(N.card.hides,c)
eq(hover(2,39),base);has("보유 변경 39",full())
step(120)
expect(N.active.visit and N.active.visit.frames==123)
N.checkRuntime()
expect(BayzUIFullReadout.on);BayzUIFullReadout:Hide()
active=0;step(1);expect(not N.active and not N.card.on and not left.on and not right.on)
report="same item height and comparisons stay visible on warm transitions, full overflow text available"
