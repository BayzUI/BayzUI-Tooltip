UIParent:SetSize(1508,782)
local bag=CreateFrame("Frame","BayzUIBagsWindow",UIParent)
bag:SetSize(718,690);bag:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",782,30)
local slot=CreateFrame("Button","BayzUIBagsSlot941",bag)
slot.IsMouseOver=function()return true end
slot.IsMouseMotionFocus=slot.IsMouseOver
slot.UpdateTooltip=function()error("re-entry")end
t.SetBagItem=function()end
bag:Show();slot:Show()
login()
location="INVTYPE_SHOULDER"
C_Container={GetContainerItemInfo=function()return {itemID=13185,hyperlink="item:13185"}end}
C_Item.GetItemInfoInstant=function(id)return 13185,"","",location,132000 end
GetInventoryItemLink=function(_,index)if index==3 then return "item:16836" end end
C_TooltipInfo.GetInventoryItem=function(_,index)
    return {id=16836,hyperlink="item:16836",lines={{leftText="장착 중인 어깨"},{leftText="방어도 136"},{leftText="정신력 +12"}}}
end
local function check()
    local b=live()
    local worn=N.active.compare
    expect(worn and worn:IsShown(),"worn shoulder missing")
    local px=mx/UIParent:GetEffectiveScale()
    eq(b.x,math.floor(px-N.prefs.offsetX-b.width),"bag window pushed card away from pointer")
    eq(worn.x+worn.width+7,b.x,"worn shoulder detached")
    inside(b);inside(worn)
end
for _,scale in ipairs({1,.8}) do
    UIParent.GetEffectiveScale=function()return scale end
    mx,my=1324*scale,520*scale
    t:SetOwner(slot);surface("GetBagItem",0,4)
    offer(13185,{"어깨보호대","귀속 아이템","어깨","방어도 65","내구도 50 / 50"},1)
    callbacks.SetBagItem(t,0,4)
    check()
    step(2);expect(N.active.parked);check()
    local b,w=live(),N.active.compare
    local bh,bs,wh=b.hides,b.sizes,w.hides
    for i=1,80 do
        mx=(1280+i)*scale
        if i%10==0 then fire("BAG_UPDATE_DELAYED") end
        step(1);check()
    end
    eq(b.hides,bh);eq(b.sizes,bs);eq(w.hides,wh)
    local count=b.points
    step(30);eq(b.points,count,"stationary position rewritten")
    slot:Hide();step(1);expect(not N.active);slot:Show()
end
report="1508x782 bag, equipped shoulder, first paint and parked, 2 scales, 160 moves and 60 stationary frames"
