t.SetBagItem=function()end
t.ProcessInfo=function()end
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
local function swap(i,direct)
    active=i
    local ring=i==1
    local name=ring and "승천의 인장" or "재기의 숨결"
    local slots=ring and 11 or 13
    location=ring and "INVTYPE_FINGER" or "INVTYPE_TRINKET"
    mx,my=ring and 1697 or 1766,683
    t:SetOwner(buttons[i]);surface("GetBagItem",0,i)
    offer(ids[i],{name,"귀속 아이템",ring and "손가락" or "장신구","효과"},1)
    if direct then
        callbacks.ProcessInfo(t,{getterName="GetBagItem",getterArgs={0,3-i}})
        callbacks.ProcessInfo(t,{getterName="GetBagItem",getterArgs={0,i},append=true})
        callbacks.ProcessInfo(t,{getterName="GetInventoryItem",getterArgs={0,i}})
        expect(not N.active.measured,"foreign or appended info claimed")
        callbacks.ProcessInfo(t,t.info)
        expect(N.active.measured,"direct ProcessInfo was deferred")
        local paints=A.metrics.paints
        if i==1 then callbacks.SetBagItem(t,0,i) end
        eq(A.metrics.paints,paints,"painted twice")
    else
        callbacks.SetBagItem(t,0,i)
    end

    local s=N.active
    expect(s and s.measured and s.claimed,"no synchronous bag paint")
    eq(s.id,ids[i]);eq(s.owner,buttons[i]);has(name,visible())
    lacks(ring and "재기의 숨결" or "승천의 인장",visible())
    expect(s.compare and s.compare.on and s.other and s.other.on,"missing comparison")
    has("Worn "..slots,s.compare.rows[1].text)
    has("Worn "..(slots+1),s.other.rows[1].text)
    local r=rect()
    step(1);eq(rect(),r);expect(s.parked,"source still active")
end
for i=1,100 do swap(1);swap(2) end
for i=1,50 do swap(1,true);swap(2,true) end

local oldLeft,oldRight=N.active.compare,N.active.other
active=1;mx=1697;location="INVTYPE_FINGER"
t:SetOwner(buttons[1]);surface("GetBagItem",0,1)
offer(12344,{"조회 중"},1)
callbacks.SetBagItem(t,0,1)
step(1)
expect(not N.card.on,"old tooltip remained visible while the next bag item was loading")
expect(not oldLeft.on and not oldRight.on,"old worn comparison while loading")
expect(t.on and t:GetAlpha()==1,"loading fallback invisible")
describe({"승천의 인장","귀속 아이템","손가락","효과"})
step(1);has("승천의 인장",visible());lacks("재기의 숨결",visible())
has("Worn 11",N.active.compare.rows[1].text);has("Worn 12",N.active.other.rows[1].text)
active=0;step(1);expect(not N.active and not N.card.on)
eq(A.metrics.errors,0)
report="200/200 SetBagItem and 100/100 ProcessInfo events, both worn titles plus main correct on SetBagItem return, stable next frame + cold switch"
