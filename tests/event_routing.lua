login()
local function settled()
    step(4,.55)
    expect(N.active and N.active.claimed and not N.changed and not N.dirty)
    return A.metrics.paints
end
local function burst(before,label)
    step(1,.001)
    eq(A.metrics.paints,before+1,label)
    eq(A.metrics.errors,0)
    return A.metrics.paints
end
local function unrelated()
    fire("UPDATE_MOUSEOVER_UNIT")
    fire("PLAYER_TARGET_CHANGED")
    fire("PLAYER_FLAGS_CHANGED","party4")
    fire("UNIT_HEALTH","party4")
    fire("UNIT_TARGET","party4")
    fire("UNIT_AURA","party4")
    fire("UNIT_POWER_UPDATE","party4")
    fire("SPELL_DATA_LOAD_RESULT",999)
    fire("GET_ITEM_INFO_RECEIVED",999)
    fire("ITEM_DATA_LOAD_RESULT",999)
    fire("BAG_UPDATE_COOLDOWN")
    fire("ACTIONBAR_UPDATE_COOLDOWN")
    fire("SPELL_UPDATE_COOLDOWN",999)
    fire("SPELL_UPDATE_CHARGES",999)
    fire("MODIFIER_STATE_CHANGED","LCTRL")
end

local button=CreateFrame("Button","BayzUIBagsSlot48")
local hovering=true
button.IsMouseOver=function()return hovering end
button.IsMouseMotionFocus=function()return true end
t:SetOwner(button)
surface("GetBagItem",0,2)
A.db.item.showEquipCompare=true;A.SyncEquipCompare()
location="INVTYPE_TRINKET"
mx,my=1410,810
local start,duration=0,0
local comparisons=0
local itemReady=true
C_Item.GetItemCooldown=function() return start,duration end
C_Item.GetItemSpell=function()return "치유",741 end
C_Item.IsUsableItem=function()return itemReady,not itemReady end
C_Container={GetContainerItemInfo=function()return{itemID=81,hyperlink="item:81"}end}
GetInventoryItemLink=function(_,slot) if slot==13 or slot==14 then return "item:"..slot end end
C_TooltipInfo.GetInventoryItem=function(_,slot)
    comparisons=comparisons+1
    return {lines={{leftText="장신구 "..slot},{leftText="힘 +3"}}}
end
offer(81,{"장신구","귀속","사용 효과: 치유"},1)
local before=settled()
local initial=rect()
local panel,second=N.active.compare,N.active.other
expect(N.active.parked and panel and second and panel.on and second.on)
local reads=comparisons
for i=1,181 do
    unrelated()
    fire("GROUP_ROSTER_UPDATE")
    fire("RAID_TARGET_UPDATE")
    fire("SPELL_UPDATE_USABLE")
    step(1,1/60)
    eq(A.metrics.paints,before,"unrelated item event")
end
eq(comparisons,reads);eq(rect(),initial)
expect(panel.on and second.on)
itemReady=false;fire("SPELL_UPDATE_USABLE")
before=burst(before,"item resource loss");has("자원 부족")
itemReady=true;fire("SPELL_UPDATE_USABLE")
before=burst(before,"item ready");lacks("가능");lacks("자원 부족");has("사용 효과: 치유",visible())
start,duration=GetTime(),30
for i=1,32 do fire("BAG_UPDATE_COOLDOWN");fire("ACTIONBAR_UPDATE_COOLDOWN") end
before=burst(before,"item cooldown begins")
expect(N.active.timed);has("30초")

step(1,.001);before=A.metrics.paints
for i=1,20 do fire("ACTIONBAR_UPDATE_COOLDOWN");step(1,.001) end
eq(A.metrics.paints,before,"unchanged active item cooldown")
start,duration=0,0
fire("BAG_UPDATE_COOLDOWN")
before=burst(before,"item cooldown ends")
expect(not N.active.timed)
fire("SPELL_DATA_LOAD_RESULT",741)
before=burst(before,"item use spell")
fire("GET_ITEM_INFO_RECEIVED",81);fire("ITEM_DATA_LOAD_RESULT",81)
before=burst(before,"item data pair")
fire("PLAYER_EQUIPMENT_CHANGED",13)
before=burst(before,"equipment invalidation")
expect(comparisons>reads)
hovering=false;step(1);expect(not N.active and not panel.on and not second.on)

t:SetOwner(owner);surface(nil);location=nil
C_Item.GetItemSpell=nil
offer(82,{"물약","","|cff00ff00착용 효과: 치유|r","","사용 효과: 해제"},1)
before=settled()
fire("SPELL_DATA_LOAD_RESULT",999)
step(1,.001);eq(A.metrics.paints,before,"unchanged effects")
GameTooltipTextLeft5.text="사용 효과: 해제 (3분 후)"
fire("SPELL_DATA_LOAD_RESULT",999)
before=burst(before,"second effect after blanks");has("3분 후")
GameTooltipTextRight5.text="재사용 대기";GameTooltipTextRight5:Show()
fire("SPELL_DATA_LOAD_RESULT",998)
before=burst(before,"right effect text");has("재사용 대기")
fire("SPELL_DATA_LOAD_RESULT",997)
step(1,.001);eq(A.metrics.paints,before,"repeat after right effect")
stop()

UnitIsUnit=function(a,b)return a==b or (a=="party1" and b=="mouseover") end
unit()
before=settled()
for i=1,40 do
    unrelated()
    fire("PLAYER_EQUIPMENT_CHANGED",13)
    fire("BAG_UPDATE_DELAYED")
    fire("SPELL_UPDATE_USABLE")
    step(1,.001)
end
eq(A.metrics.paints,before,"unrelated unit event")
hp=270
fire("UNIT_HEALTH","party1");fire("UNIT_MAXHEALTH","mouseover")
before=burst(before,"unit alias");eq(N.active.vital,.45)
fire("GROUP_ROSTER_UPDATE")
before=burst(before,"party membership")
fire("PLAYER_FLAGS_CHANGED","mouseover")
before=burst(before,"unit flags")
guid="Player-222"
fire("UPDATE_MOUSEOVER_UNIT");step(1)
expect(not N.active and not N.card.on)
t:Hide()
guid=nil

surface("GetSpellByID",81)
offer(81,{"회복"},3)
before=settled()
for i=1,40 do
    unrelated()
    fire("GROUP_ROSTER_UPDATE");fire("PLAYER_EQUIPMENT_CHANGED",13);fire("UNIT_HEALTH","mouseover")
    step(1,.001)
end
eq(A.metrics.paints,before,"unrelated spell event")
usable=true
fire("SPELL_UPDATE_USABLE")
before=burst(before,"global spell usability");has("가능")
C_Spell.GetSpellCharges=function()return {currentCharges=1,maxCharges=2} end
fire("SPELL_UPDATE_CHARGES",81)
before=burst(before,"spell charges");has("1 / 2")
fire("SPELL_UPDATE_COOLDOWN",999,81)
before=burst(before,"spell base ID")
fire("SPELL_DATA_LOAD_RESULT",81)
before=burst(before,"spell data")
stop()

surface("GetUnitAuraByAuraInstanceID","player",19)
offer(90,{"축복"},4)
before=settled()
fire("UNIT_POWER_UPDATE","player");fire("UNIT_HEALTH","player")
fire("SPELL_UPDATE_USABLE");fire("UNIT_AURA","party4")
step(1,.001);eq(A.metrics.paints,before,"aura is not a unit or spell card")
fire("UNIT_AURA","player")
burst(before,"aura stacks")
stop()
eq(A.metrics.errors,0)
report="181 unrelated frames: 0 equipment paints; unit, spell, aura and cooldown routing OK"
