WorldFrame=CreateFrame("Frame","WorldFrame",UIParent)
local plate=CreateFrame("Frame","NamePlate8",WorldFrame)
plate.namePlateUnitToken="nameplate8"
plate.UnitFrame=CreateFrame("Button",nil,plate)
plate.UnitFrame.unit="nameplate8"
local bag=CreateFrame("Button","DungeonTestBag",UIParent)
local first="Creature-0-1-2-3-90123-00001"
local second="Creature-0-1-2-3-90124-00002"
local names={[first]="검은손부대 집행자",[second]="검은손부대 소환사",["Player-87"]="파티원"}
local zone,focus,mouse,plateGUID,shownName="party",WorldFrame,nil,nil,nil
local health=418
IsInInstance=function()return zone~="none",zone end
GetInstanceInfo=function()return "시험 인스턴스",zone,1 end
GetMouseFoci=function()
    if focus==WorldFrame then return {WorldFrame} end
    return {focus,WorldFrame}
end
GetMouseFocus=function()return focus end
UnitGUID=function(unit)
    if unit=="mouseover" then return mouse end
    if unit=="nameplate8" then return plateGUID end
    if unit=="player" then return "Player-1" end
end
UnitExists=function(unit)return not rawequal(UnitGUID(unit),nil) end
UnitIsVisible=UnitExists
UnitIsUnit=function(a,b)
    local aID,bID=UnitGUID(a),UnitGUID(b)
    return not issecretvalue(aID) and not issecretvalue(bID) and aID~=nil and aID==bID
end
UnitIsPlayer=function(unit)
    local id=UnitGUID(unit)
    return not issecretvalue(id) and id~=nil and id:match("^Player%-")~=nil
end
UnitName=function(unit)
    if unit=="mouseover" then return shownName end
    if unit=="nameplate8" and not issecretvalue(plateGUID) then return names[plateGUID] end
end
UnitCanAttack=function(a,b)return a=="player" and UnitExists(b) and not UnitIsPlayer(b) end
UnitHealth=function()return health end
UnitHealthMax=function()return 600 end
UnitLevel=function()return 59 end
UnitClassification=function()return "elite" end
UnitCreatureType=function()return "인간형" end
UnitReaction=function()return 2 end
C_NamePlate={GetNamePlateForUnit=function(unit)
    if unit=="nameplate8" or (unit=="mouseover" and UnitIsUnit("mouseover","nameplate8")) then return plate end
end}
t.SetBagItem=function()end
login()
local p=N.prefs
local writes=0
local original={}
for _,method in ipairs({"SetOwner","Show","Hide","SetAlpha","SetUnit","SetHyperlink","SetText"}) do
    local fn=t[method]
    original[method]=fn
    t[method]=function(self,...)
        writes=writes+1
        return fn(self,...)
    end
end
t.owner=bag;t.title="이전 가방 아이템";t.link="item:444";t.token=nil
t.data={type=1,id=444,hyperlink=t.link}
surface("GetBagItem",0,2);describe({t.title,"남아 있는 가격 정보"})
local function untouched()
    eq(writes,0,"unexpected stock tooltip mutation")
    expect(not t:IsShown());eq(t:GetAlpha(),1);eq(t:GetOwner(),bag)
    eq(t.link,"item:444");eq(t.data.id,444);eq(t:NumLines(),2)
    eq(GameTooltipTextLeft1:GetText(),"이전 가방 아이템")
    eq(A.metrics.errors,0)
end
local function hover(id,name)
    mouse=id
    shownName=name or (not issecretvalue(id) and names[id] or nil)
    fire("UPDATE_MOUSEOVER_UNIT")
    step(2)
end
local function card(id)
    local b=N.card
    expect(b and b.on,"dungeon NPC card missing two frames after UPDATE_MOUSEOVER_UNIT")
    expect(N.active and N.active.kind=="unit");eq(N.active.guid,id)
    expect(b.pool[1].left.on);has(names[id],b.pool[1].left.text)
    has("Lv.59",b.pool[1].right.text)
    local body=table.concat(N.record(N.active),"\n")
    lacks("가방 아이템",body);lacks("남아 있는 가격",body);lacks("444",body)
    untouched()
    return b
end
local function absent(reason)
    expect(not (N.card and N.card.on),reason)
    untouched()
end
local function leave()
    hover(nil)
    absent("stale NPC after leave")
    expect(not N.active and not N.pump.on,"left dungeon hover worker running")
end

mouse,shownName=first,names[first];fire("UPDATE_MOUSEOVER_UNIT")
mouse,shownName=second,names[second];step(2)
absent("queued creature identity changed")
mouse,shownName=first,names[first];fire("UPDATE_MOUSEOVER_UNIT")
mouse,shownName=nil,nil;fire("UPDATE_MOUSEOVER_UNIT");step(2)
absent("left before first frame")
mouse,shownName=first,names[first];fire("UPDATE_MOUSEOVER_UNIT")
focus=bag;step(2);absent("pointer moved into UI before first frame");leave()
focus=WorldFrame

local realName,reads=UnitName,0
UnitName=function(token)
    if token=="mouseover" then reads=reads+1 end
    return realName(token)
end
mouse,shownName=first,nil;fire("UPDATE_MOUSEOVER_UNIT");step(2)
absent("unresolved NPC name");eq(reads,1)
shownName=names[first];fire("UNIT_NAME_UPDATE","player");step(5)
absent("unrelated name event");eq(reads,1)
fire("UNIT_NAME_UPDATE","mouseover");step(1)
card(first);leave()
mouse,shownName=second,nil;fire("UPDATE_MOUSEOVER_UNIT");step(1)
mouse,shownName=first,names[first];fire("UNIT_NAME_UPDATE","mouseover");step(1)
absent("old name event replaced an unrelated NPC");leave()
mouse,shownName=first,nil;fire("UPDATE_MOUSEOVER_UNIT");step(1)
step(2,.51);expect(not N.pump.on and not N.active,"unresolved name wait did not expire")
shownName=names[first];fire("UNIT_NAME_UPDATE","mouseover");step(1);absent("late name outside wait")
leave()
mouse,shownName=first,secret;fire("UPDATE_MOUSEOVER_UNIT");step(1)
expect(not N.pump.on,"private name started retry");leave()
UnitName=realName

hover(first)
local b=card(first)
eq(N.active.id,90123);has("418 / 600",b.healthValue.text)
local shows,hides,sizes=b.shows,b.hides,b.sizes
local function follows(dx,dy)
    local x,y,w,h=b.x,b.y,b.width,b.height
    local px,py=GetCursorPosition()
    mx,my=px+dx,py+dy
    step(1)
    eq(b.x,x+dx,"NPC cursor x");eq(b.y,y+dy,"NPC cursor y")
    eq(b.width,w);eq(b.height,h)
end
follows(20,5)
for i=1,8 do hover(first);card(first) end
eq(b.shows,shows);eq(b.hides,hides);eq(b.sizes,sizes)
fighting=true;fire("PLAYER_REGEN_DISABLED");step(2);card(first);follows(-20,-5)
health=157;fire("UNIT_HEALTH","mouseover");step(2)
has("157 / 600",card(first).healthValue.text)
hover(second);card(second);lacks(names[first],b.pool[1].left.text);eq(N.active.id,90124)
leave()

hover(first);card(first);leave()
fighting=false;fire("PLAYER_REGEN_ENABLED")
focus=UIParent;hover(second);card(second);leave()
zone="raid";focus=WorldFrame;hover(first);card(first);leave()
zone="party"
local getFoci=GetMouseFoci
GetMouseFoci=nil;hover(second);card(second);leave()
GetMouseFoci=getFoci
hover(first);card(first)
shownName="검은손부대 정찰병";fire("UNIT_NAME_UPDATE","mouseover");step(1,.06)
has(shownName,b.pool[1].left.text);lacks(names[first],b.pool[1].left.text)
mouse,shownName=nil,nil;step(1,.06);absent("left unit without a mouseover event")
UnitPlayerControlled=function()return true end
hover(first);absent("player-controlled creature");leave()
UnitPlayerControlled=function()return false end
local attack=UnitCanAttack
UnitCanAttack=function()return false end
hover(first);card(first);leave();UnitCanAttack=attack
zone="party";focus=plate;plateGUID=second;hover(second);card(second)
plateGUID=first;hover(second);absent("recycled plate belongs to a different creature")
leave()
plateGUID=first;focus=plate.UnitFrame;hover(first);card(first)
focus=bag;step(1,.06);absent("stale world card over bag button")
leave()

local calls=0
register("DungeonHoverTest",function()calls=calls+1;return {"추가 안내"} end,"unit")
focus=WorldFrame;p.revealKey="shift";p.hideInInstance="worldUnit"
hover(first);absent("instance world unit setting")
step(10,.12);eq(calls,0,"provider queried while hidden")
change("shift",true);step(1);card(first)
expect(calls>0,"provider not awakened by Shift")
local revealed=calls
change("shift",false);step(1);absent("Shift release")
step(10,.12);eq(calls,revealed,"provider queried after Shift release")
leave();p.hideInInstance=nil
p.hideInInstanceCombat="worldUnit";fighting=true;fire("PLAYER_REGEN_DISABLED")
hover(first);absent("combat instance world unit setting")
change("shift",true);step(1);card(first);change("shift",false);step(1);absent("combat Shift release")
leave();fighting=false;fire("PLAYER_REGEN_ENABLED");p.hideInInstanceCombat=nil
for _,kind in ipairs({"none","pvp","arena","scenario"}) do
    zone=kind;hover(first);absent("unsupported instance type "..kind);leave()
end
zone="party";focus=bag;hover(first);absent("world behind unrelated UI");leave()
focus=secret;hover(first);absent("restricted focus at top of stack");leave()
local forbiddenReads=0
focus=setmetatable({IsForbidden=function()return true end},{__index=function()
    forbiddenReads=forbiddenReads+1;error("forbidden frame lookup")
end})
hover(first);absent("forbidden frame");eq(forbiddenReads,0);leave()
focus=WorldFrame;hover("Player-87");absent("player is not a dungeon NPC");leave()
hover("Pet-0-1-2-3-90123-00001","소환수");absent("pet treated as an NPC");leave()
hover("Creature-invalid","잘못된 식별자");absent("unverified creature ID");leave()
hover(secret,"제한된 유닛");absent("secret GUID");leave()
hover(first,secret);absent("secret name");hover(first);card(first);leave()
hover(first);card(first);hover(secret,"제한된 유닛");absent("secret replaced a public NPC");leave()
focus=plate;plateGUID=secret;hover(first);absent("restricted plate");leave()
plateGUID=first;plate:Hide();hover(first);absent("hidden plate");leave();plate:Show()
focus=WorldFrame;p.disabled=true;hover(first);absent("disabled");leave();p.disabled=false
for _,key in ipairs({"protected","blocked"}) do
    t[key]=true;hover(first);absent("restricted native tooltip");leave();t[key]=nil
end
hover(first);card(first);zone="none";fire("ZONE_CHANGED_NEW_AREA");step(2)
absent("old dungeon card after zone change");leave();zone="party"
plateGUID=first
focus=CreateFrame("Button",nil,plate.UnitFrame)
focus.auraInstanceID=123
hover(first);absent("aura button over nameplate");leave()
focus.unit="nameplate8"
hover(first);absent("aura with inherited plate token");leave()
focus=CreateFrame("Button",nil,UIParent)
focus.unit="nameplate8"
hover(first);absent("unrelated widget with the same nameplate token");leave()
focus=WorldFrame;hover(first);card(first)
shownName=secret;fire("UNIT_NAME_UPDATE","mouseover");step(1)
absent("same GUID stopped exposing its name")
hover(first);card(first);leave()

hover(first);card(first)
for method,fn in pairs(original) do t[method]=fn end
local oldSession,oldSize,oldHides=N.active,b.sizes,b.hides
t.owner=WorldFrame;t.token="mouseover";surface("GetWorldCursor")
offer(7,{names[first],"레벨 59 인간형 (정예)","모험 목표"},2);step(2)
expect(N.card and N.card.on);eq(N.active.guid,first)
expect(not t:IsShown() or t:GetAlpha()==0,"both native and custom NPC cards visible")
eq(N.active,oldSession);eq(b.sizes,oldSize);eq(b.hides,oldHides)
has("모험 목표",table.concat(N.record(N.active),"\n"))
follows(25,-10);follows(-25,10)
hover(first);eq(N.active,oldSession);eq(b.sizes,oldSize);eq(b.hides,oldHides)
expect(not t:IsShown() or t:GetAlpha()==0,"repeated mouseover re-exposed native card")
mouse,shownName=nil,nil;t:Hide();fire("UPDATE_MOUSEOVER_UNIT");step(2)
expect(not N.card.on);eq(t:GetAlpha(),1)

focus=WorldFrame;hover(first);expect(N.card.on)
t.owner=bag;t.protected=true;t:Show();step(2)
expect(t:IsShown() and not N.card.on);eq(t:GetAlpha(),1);eq(t:GetOwner(),bag)
hover(second);expect(not N.card.on);eq(t:GetAlpha(),1)
t:Hide();t.protected=false;mouse,shownName=nil,nil;step(2)
t.owner=bag;focus=bag;surface("GetItemByID",447)
offer(447,{"실제 아이템","다른 소유자"},1,"item:447");step(2)
hover(second)
expect(N.active and N.active.kind=="item" and N.active.id==447 and N.card.on,"bag tooltip displaced by NPC")
has("실제 아이템",N.card.pool[1].left.text)

focus=WorldFrame;fire("UPDATE_MOUSEOVER_UNIT");t:Hide();step(1)
expect(N.active and N.active.dungeonHover and N.active.guid==second and N.card.on,"item leave lost dungeon event")
mouse=nil;fire("UPDATE_MOUSEOVER_UNIT");step(1)
location="INVTYPE_TRINKET"
C_Item.GetItemInfoInstant=function()return 447,"","",location,132000 end
local slot=CreateFrame("Button","BayzUIBagsSlot533",UIParent)
local over=true
slot.IsMouseOver=function()return over end
slot.IsMouseMotionFocus=slot.IsMouseOver
slot.UpdateTooltip=function()end
slot:Show()
C_Container={GetContainerItemInfo=function()return {itemID=447,hyperlink="item:447"} end}
focus=slot;t:SetOwner(slot);surface("GetBagItem",0,11)
offer(447,{"실제 가방","장비","설명"},1,"item:447")
callbacks.SetBagItem(t,0,11);step(2)
expect(N.active and N.active.parked and not t:IsShown(),"expected parked bag")
hover(first);expect(N.active and N.active.parked,"NPC behind slot replaced the bag")
follows(9,9);follows(-9,-9)
over=false;focus=WorldFrame;fire("UPDATE_MOUSEOVER_UNIT");step(1)
expect(N.active and N.active.dungeonHover and N.active.guid==first and N.card.on,"parked bag lost dungeon event")
mouse=nil;fire("UPDATE_MOUSEOVER_UNIT");step(1)
expect(not N.active and not N.pump.on);eq(A.metrics.errors,0)
report="party and raid NPCs without GameTooltip, nameplates, combat, identity switches, reveal rules and native handoff"
