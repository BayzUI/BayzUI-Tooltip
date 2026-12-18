C_ChallengeMode,C_PlayerInfo,C_MythicPlus=nil,nil,nil
Enum.TooltipDataType.CompanionPet=51
WorldFrame=CreateFrame("Frame","WorldFrame",UIParent)
local plate=CreateFrame("Frame","NamePlate8",WorldFrame)
plate.namePlateUnitToken="nameplate8"
local button=CreateFrame("Button",nil,plate)
plate.UnitFrame=button
button.unit="nameplate8"
local units={
    {guid="Creature-0-1-2-3-9021-001",name="대법관 그림스톤",line="레벨 52 (정예) 인간형"},
    {guid="Player-01-002",name="별하늘",line="레벨 60 드루이드",player=true},
    {guid="Creature-0-1-2-3-9022-003",name="파치마리",line="아라미의 친구",owner="아라미",pet=true},
    {guid="Pet-0-1-2-3-9023-004",name="살쾡이",line="샛별의 소환수",owner="샛별"},
}
local zone,token,who,focus,amount="none",nil,nil,WorldFrame,0
local engaged=false
local function displayed(u) return u=="mouseover" or u=="nameplate8" end
IsInInstance=function()return zone~="none",zone end
GetInstanceInfo=function()return zone,zone,1 end
GetMouseFoci=function()return {focus,WorldFrame} end
C_NamePlate={GetNamePlateForUnit=function(u)if displayed(u) then return plate end end}
UnitGUID=function(u)
    if displayed(u) and who then return who.guid end
    if u=="player" then return "Player-01-001" end
    if u=="target" then return "Creature-0-1-2-3-9999-099" end
end
UnitExists=function(u)return UnitGUID(u)~=nil end
UnitIsUnit=function(u,v)return UnitExists(u) and UnitGUID(u)==UnitGUID(v) end
UnitName=function(u)
    if displayed(u) and who then return who.name end
    if u=="player" then return "내 캐릭터" end
    if u=="target" then return "이전 대상" end
end
UnitIsPlayer=function(u)return u=="player" or (displayed(u) and who and who.player==true) end
UnitIsBattlePetCompanion=function(u)return displayed(u) and who and who.pet==true end
UnitBattlePetLevel=function()return 1 end
UnitLevel=function(u)return displayed(u) and who==units[1] and 52 or 60 end
UnitClassification=function(u)return displayed(u) and who==units[1] and "elite" or "normal" end
UnitAffectingCombat=function(u)return (u=="player" and engaged) or (fighting and (u=="player" or displayed(u))) end
UnitHealth=function(u)return displayed(u) and amount or 99 end
UnitHealthMax=function()return 600 end
UnitClass=function(u)if UnitIsPlayer(u) then return "드루이드","DRUID" end end
UnitRace=function(u)if UnitIsPlayer(u) then return "나이트 엘프","NightElf" end end
TooltipUtil={GetDisplayedUnit=function()return "이전 대상","target" end}
login()
local p=N.prefs

p.offsetX,p.offsetY=12,12
expect(not N.hasChallenge() and not N.hasSkyriding())
expect(not N.prefs.anchors.challenge and not N.prefs.anchors.skyriding)
local function enter(area)
    zone=area;fire("ZONE_CHANGED_NEW_AREA");fire("PLAYER_ENTERING_WORLD");step(1)
end
local function combat(value)
    fighting=value;fire(value and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED");step(1)
end
local function fill(actor,viaPlate)
    who=actor
    t:dispatch("OnTooltipCleared")
    t.owner=viaPlate and button or UIParent
    focus=viaPlate and button or WorldFrame
    token=viaPlate and "nameplate8" or "mouseover"
    t.token="target"
    if viaPlate then surface("GetUnit",token) else surface("GetWorldCursor") end
    local code=actor.pet and 51 or 2
    t.data={type=code,guid=actor.guid}
    local body={actor.name,actor.line}
    if actor.pet then body[3]="1 레벨 동물 애완동물" end
    if fighting then body[#body+1]=secret end
    describe(body)
    post[code](t,t.data);t:Show();step(1)
end
local function card()
    local b=live()
    local s=N.active
    eq(s.kind,"unit");eq(s.unit,token);eq(s.guid,who.guid);eq(s.owner,t.owner)
    eq(N.contextSource(s),token=="mouseover" and "worldUnit" or "frameUnit")
    expect(not s.dungeonHover and not s.filtered)
    expect(not s.specialModes and not s.challengeNow and not s.flightNow)
    eq(N.sceneCombat(s),fighting or engaged);eq(N.sceneInstance(s),zone~="none")
    eq(s.petLayout==true,who.owner~=nil)
    has(who.name,b.pool[1].left.text);lacks("이전 대상",visible())
    if who.owner then has(who.owner,visible());has(who.line,full()) end
    for _,unit in ipairs(units) do
        if unit~=who then
            lacks(unit.name,visible())
            if unit.owner then lacks(unit.owner,visible()) end
        end
    end
    if who.pet then
        expect(s.companionOnly);eq(s.petOwnerText,who.owner)
        eq(s.status,nil);eq(s.vital,nil);eq(s.resource,nil)
        expect(not b.meter.on and not b.healthValue.on and not b.stage.on)
        lacks("Lv.",visible());lacks("대상",visible());lacks("전투 중",visible())
    else
        expect(not s.companionOnly)
        eq(s.status,fighting and "전투 중" or nil)
        if fighting then has("전투 중",b.live.status.text) else eq(b.live.status.text,"") end
        has(amount.." / 600",b.healthValue.text)
        eq(s.vital,amount/600);expect(b.meter.on)
    end
    inside(b)
    expect(mx<b.x or mx>b.x+b.width or my<b.y or my>b.y+b.height,"card covers cursor")
    expect(t:IsShown());eq(t:GetAlpha(),0);eq(A.metrics.errors,0)
    return b
end
local function updateHealth(value)
    amount=value;fire("UNIT_HEALTH",token);step(1)
end
local function fresh(actor,viaPlate)
    mx,my,amount=535,408,481
    fill(actor,viaPlate)
    local b=card()
    local before=rect()
    updateHealth(172);eq(rect(),before);card()

    fire("UPDATE_MOUSEOVER_UNIT");step(2);eq(rect(),before);card()
    fill(actor,viaPlate);eq(rect(),before);card()
    local x,y,width,height=b.x,b.y,b.width,b.height
    mx,my=mx+15,my-4;step(1)
    eq(b.x,x+15);eq(b.y,y-4);eq(b.width,width);eq(b.height,height)
    card();stable(rect(),4)
    mx,my=1496,910;step(1);card()
    eq(b.width,width);eq(b.height,height)
    stop()
end
local starts=0
for _,area in ipairs({"none","party","raid"}) do
    enter(area)
    for _,active in ipairs({false,true}) do
        combat(active)
        for _,actor in ipairs(units) do
            for _,viaPlate in ipairs({false,true}) do
                fresh(actor,viaPlate)
                starts=starts+1
            end
        end
    end
end
eq(starts,48)

local held=0
for _,actor in ipairs(units) do
    for _,viaPlate in ipairs({false,true}) do
        enter("none");combat(false)
        mx,my,amount=535,408,415
        fill(actor,viaPlate);card()
        local s,anchor=N.active,rect()
        local function check()
            eq(N.active,s);card();eq(rect(),anchor)
            updateHealth(amount-7);card();stable(anchor,2)
        end
        combat(true);check()
        enter("party");check()
        combat(false);check()
        enter("raid");check()
        combat(true);check()
        enter("none");check()
        combat(false);check()
        stop()
        held=held+1
    end
end
eq(held,8)

local window=CreateFrame("Frame","BayzUIQuestProgressWindow",UIParent)
window:SetSize(890,920);window:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",600,0)
for _,viaPlate in ipairs({false,true}) do
    window:Hide()
    enter("none");combat(false)
    fill(units[3],viaPlate)
    local b=card()
    expect(b.x>mx and b.x+b.width>600)
    local width,height,sizes,shows=b.width,b.height,b.sizes,b.shows
    window:Show();step(1)
    for _,area in ipairs({"none","party","raid"}) do
        enter(area)
        for _,active in ipairs({true,false}) do
            combat(active);card()
            expect(b.x+b.width<=600,"covered by quest window")
            eq(b.width,width);eq(b.height,height);eq(b.sizes,sizes);eq(b.shows,shows)
        end
    end
    window:Hide();step(1);card();stop()
end

p.forceCursor=false
for _,viaPlate in ipairs({false,true}) do
    local key=viaPlate and "frameUnit" or "worldUnit"
    local function at(x) return {[key]={position="fixed",x=x,y=.1}} end
    p.anchors={normal=at(.1),combat=at(.2),instance=at(.3),instanceCombat=at(.4)}
    enter("none");combat(false)
    fill(units[1],viaPlate)
    local b=card()
    local sizes,shows=b.sizes,b.shows
    local function check(x)
        card();eq(b.x,x);eq(b.y,92);eq(b.sizes,sizes);eq(b.shows,shows)
    end
    check(150)
    engaged=true;fire("UNIT_FLAGS","player");step(1);check(300)
    enter("party");check(600)
    combat(true);check(600)
    engaged=false;combat(false);check(450)
    enter("raid");check(450)
    combat(true);check(600)
    enter("none");check(300)
    combat(false);check(150)
    stop()
end
p.anchors={}

local function hidden()
    expect(N.active and N.active.filtered and not N.card.on)
    eq(t:GetAlpha(),0);expect(t:IsShown());eq(A.metrics.errors,0)
end
for _,viaPlate in ipairs({false,true}) do
    local key=viaPlate and "frameUnit" or "worldUnit"
    p.hiddenTypes={instanceCombat={[key]=true}}
    enter("none");combat(false)
    fill(units[1],viaPlate);card()
    local b=live()
    local w,h=b.width,b.height
    combat(true);card()
    enter("party");hidden()
    updateHealth(231);hidden()
    change("shift",true);card();eq(b.width,w);eq(b.height,h)
    change("shift",false);hidden()
    combat(false);card()
    enter("raid");combat(true);hidden()
    enter("none");card();eq(b.width,w);eq(b.height,h)
    stop()
    enter("party");fill(units[3],not viaPlate);card();stop()
end
p.hiddenTypes={}

for _,viaPlate in ipairs({false,true}) do
    enter("party");combat(true)
    fill(units[1],viaPlate);card()
    who=units[3];step(1)
    expect(not N.active and not N.card.on);eq(t:GetAlpha(),1)
    amount=96;fill(who,viaPlate);card()
    fire("PLAYER_LEAVING_WORLD");step(1)
    expect(not N.active and not N.card.on and not N.pump.on);eq(t:GetAlpha(),1)
    t:Hide();enter("none");combat(false)
    fill(units[2],viaPlate);card();stop()
end
eq(A.metrics.errors,0)
report="48 fresh unit scenes, 8 held round trips, windows, early flags, anchors, Shift, instance filtering, plate reuse, health and departure OK"
