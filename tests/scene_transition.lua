local zone,focus,own="none",nil,false
local boss="Creature-0-1-2-3-9021-0001"
local companion="Creature-0-1-2-3-9022-0002"
local pet="Pet-0-1-2-3-9023-0003"
local current,plateGuid=boss,boss
WorldFrame=CreateFrame("Frame","WorldFrame",UIParent)
local plate=CreateFrame("Frame","NamePlate8",WorldFrame)
plate.namePlateUnitToken="nameplate8"
local child=CreateFrame("Button",nil,plate)
child.unit="nameplate8"
local other=CreateFrame("Button","Unrelated",UIParent)
other.unit="nameplate8"
C_NamePlate={GetNamePlateForUnit=function(u)if u=="mouseover" or u=="nameplate8" then return plate end end}
GetMouseFoci=function()return {focus,WorldFrame} end
UnitGUID=function(u)
    if u=="mouseover" then return current end
    if u=="nameplate8" then return plateGuid end
    if u=="pet" and own then return pet end
end
UnitIsUnit=function(a,b)return UnitGUID(a)~=nil and UnitGUID(a)==UnitGUID(b) end
UnitExists=function(u)return UnitGUID(u)~=nil end
UnitName=function(u)
    local id=UnitGUID(u)
    if id==boss then return "대법관 그림스톤" end
    if id==companion then return "파치마리" end
    if id==pet then return "살쾡이" end
end
UnitPlayerControlled=function()return current~=boss end
UnitIsPlayer=function()return false end
UnitIsBattlePetCompanion=function()return current==companion end
UnitBattlePetLevel=function()return 1 end
IsInInstance=function()return zone~="none",zone end
local where,writes="ANCHOR_NONE",0
t.GetAnchorType=function()return where end
t.SetAnchorType=function(_,value)where=value;writes=writes+1 end
t.NineSlice=CreateFrame("Frame",nil,t)
login()
local p=N.prefs
p.forceCursor=false
t.owner=UIParent
mx,my=525,397
local function changeZone(area)
    zone=area;fire("ZONE_CHANGED_NEW_AREA");step(2)
end
local function combat(on)
    fighting=on;fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED");step(1)
end
local function hover(id)
    current=id
    fire("UPDATE_MOUSEOVER_UNIT");step(2)
end
local function clear()
    expect(not N.active and not N.pump.on and not (N.card and N.card.on))
end
local function leave()
    hover(nil);clear()
end
local function filled(rows,guid)
    t:dispatch("OnTooltipCleared")
    t.data={type=2,guid=guid}
    surface("GetWorldCursor")
    describe(rows)
    post[2](t,t.data);t:Show();step(2)
end
for _,area in ipairs({"none","party","raid"}) do
    changeZone(area)
    for _,locked in ipairs({false,true}) do
        combat(locked)
        for _,id in ipairs({boss,companion,pet}) do
            focus,plateGuid,own=child,id,id==pet
            hover(id)
            local s=N.active
            expect(s and s.dungeonHover and N.card.on and not t.on)
            eq(s.guid,id);eq(s.petLayout==true,id~=boss);eq(s.sceneInstance,area~="none")
            eq(N.sceneCombat(s),locked);has(UnitName("mouseover"),N.card.pool[1].left.text)
            local serial,x,size,hides=s.serial,N.card.x,N.card.sizes,N.card.hides
            mx=mx+4;step(1);eq(N.card.x,x+4)
            filled({UnitName("mouseover"),secret,"추가 설명"},id)
            live();eq(N.active.serial,serial);expect(not s.dungeonHover)
            has("추가 설명");eq(N.card.sizes,size);eq(N.card.hides,hides)
            stop();leave()
        end
        focus,plateGuid=other,boss;hover(boss);clear();leave()
        focus,plateGuid=child,pet;hover(boss);clear();leave()
    end
end
changeZone("none");focus=WorldFrame;hover(boss);clear();leave()
focus,plateGuid,own=child,pet,false;hover(pet);clear();leave()
focus,plateGuid,current=WorldFrame,boss,boss

p.anchors={normal={worldUnit={position="game"}},combat={worldUnit={position="cursor"}},
    instance={worldUnit={position="cursor"}},instanceCombat={worldUnit={position="game"}}}
combat(false)
where,writes="ANCHOR_NONE",0
filled({secret,secret},secret);clear();eq(where,"ANCHOR_NONE")
combat(true);clear();eq(where,"ANCHOR_CURSOR_RIGHT")
changeZone("party");clear();eq(where,"ANCHOR_NONE")
combat(false);clear();eq(where,"ANCHOR_CURSOR_RIGHT")
changeZone("none");clear();eq(where,"ANCHOR_NONE")
eq(writes,4)
step(100);eq(writes,4)
p.anchors={}
describe({"대법관 그림스톤","인간형"});t.data.guid=boss
combat(true);live();eq(N.active.guid,boss)
local r=rect()
stable(r,80)
describe({"대법관 그림스톤","전투 종료 후 정보"})
combat(false);eq(rect(),r);has("전투 종료 후 정보")
t.data.guid=secret;describe({"대법관 그림스톤","공개 설명"})
combat(true);live();eq(N.active.kind,"unittext");eq(N.active.guid,nil);lacks("전투 종료 후 정보")
t.data.guid=boss
combat(false);live();eq(N.active.guid,boss)
stop();clear()
eq(A.metrics.errors,0)
report="18 no-fill plate handoffs, stale focus rejected, field/party native anchors and restricted-to-public recovery"
