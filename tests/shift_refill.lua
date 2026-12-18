local bag=CreateFrame("Frame","BayzUIBagsWindow",UIParent)
bag:SetSize(718,690);bag:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",40,30)
local slot=CreateFrame("Button","BayzUIBagsSlot77",bag)
slot.IsMouseOver=function()return true end
slot.IsMouseMotionFocus=slot.IsMouseOver
slot.UpdateTooltip=function()error("re-entry")end
local readSlot
t.SetBagItem=function(...) if readSlot then return readSlot(...) end end
bag:Show();slot:Show()
login()
local id,place=2592,nil
C_Container={GetContainerItemInfo=function()return {itemID=id,hyperlink="item:"..id}end}
C_Item.GetItemInfoInstant=function()return id,"","",place or "",132000 end
local function rows()
    local list={"양모 옷감","제작 재료","판매 가격: 66","제조법 재료","재봉술: 3개"}
    if shift then
        list[#list+1]="  양모 붕대";list[#list+1]="  양모 장화";list[#list+1]="  양모 가방"
    else list[#list+1]="Shift: 제조법 목록 보기" end
    return list
end
local fills=0
readSlot=function(self,container,index)
    fills=fills+1
    eq(container,0);eq(index,4);eq(self.owner,slot,"source owner")
    surface("GetBagItem",0,4)
    offer(id,rows(),1)
    callbacks.SetBagItem(self,0,4)
end
local function hover()
    t:SetOwner(slot);surface("GetBagItem",0,4)
    offer(id,rows(),1)
    callbacks.SetBagItem(t,0,4)
    step(2)
end

hover();expect(not N.active.parked,"material parked")
has("Shift: 제조법 목록 보기",visible());lacks("양모 붕대",visible())
local closed=live().height
change("shift",true)
eq(fills,1,"slot read once")
has("양모 붕대",visible());has("양모 가방",visible());lacks("Shift: 제조법 목록 보기",visible())
local open=live().height
expect(open>closed,"list did not get its rows")
step(20);eq(fills,1,"held key read again");eq(live().height,open)
change("shift",false)
eq(fills,2)
has("Shift: 제조법 목록 보기",visible());lacks("양모 붕대",visible())
eq(live().height,closed,"closed list kept the open height")
change("alt",true);change("alt",false);eq(fills,2)
slot:Hide();step(1);expect(not N.active);slot:Show()

id,place,fills=13185,"INVTYPE_SHOULDER",0
hover();expect(N.active.parked,"not parked")
has("Shift: 제조법 목록 보기",visible())
closed=live().height
change("shift",true)
eq(fills,1,"parked slot read once")
step(2);expect(N.active.parked,"open source left behind")
has("양모 붕대",visible());lacks("Shift: 제조법 목록 보기",visible())
expect(live().height>closed,"parked list did not get its rows")
step(20);eq(fills,1)
change("shift",false)
eq(fills,2);step(2);expect(N.active.parked)
has("Shift: 제조법 목록 보기",visible());lacks("양모 붕대",visible())
eq(live().height,closed)

fighting=true;change("shift",true);eq(fills,2);fighting=nil
change("shift",false)
slot:Hide();step(1);expect(not N.active);slot:Show()

readSlot=function()error("slot read for another owner")end
id,place=2592,nil
local row=CreateFrame("Button","ShiftTestRow",UIParent)
row:Show()
local asks=0
t.RefreshData=function(self)
    asks=asks+1
    offer(id,rows(),1)
end
t:SetOwner(row);surface("GetItemByID",id)
offer(id,rows(),1)
step(2);live()
has("Shift: 제조법 목록 보기",visible())
change("shift",true)
eq(asks,1);has("양모 장화",visible());lacks("Shift: 제조법 목록 보기",visible())
change("shift",false)
eq(asks,2);has("Shift: 제조법 목록 보기",visible());lacks("양모 장화",visible())
t:Hide();step(1)

t.RefreshData=nil
t:SetOwner(row);surface("GetItemByID",id)
offer(id,rows(),1)
step(2)
local held=rect()
shift=true;fire("MODIFIER_STATE_CHANGED","LSHIFT");step(1)
offer(id,rows(),1);step(1)
eq(rect(),held,"unrequested rows moved the card")
shift=nil
report="shift lists: open and parked bag slots read once per key change, other owners repeat their request, unrequested rows hold, combat and other keys ignored"
