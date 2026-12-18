Enum.TooltipDataType.CompanionPet=51
WorldFrame=CreateFrame("Frame","WorldFrame",UIParent)
local plate=CreateFrame("Frame","NamePlate8",WorldFrame)
local button=CreateFrame("Button",nil,plate)
plate.namePlateUnitToken,button.unit="nameplate8","nameplate8"
local actors={
    {"Creature-0-1-2-3-9021-001","대법관 그림스톤","레벨 52 (정예) 인간형",1},
    {"Creature-0-1-2-3-9010-002","다르곤","음료수 상인",5},
    {"Creature-0-1-2-3-9011-003","길잡이 루나","서부 관문 조사  1/2",5},
    {"Pet-0-1-2-3-9023-004","살쾡이","샛별의 소환수",5,"샛별"},
    {"Creature-0-1-2-3-9022-005","파치마리","가람의 친구",5,"가람",51},
}
local actor,zone,focus
IsInInstance=function()return zone~="none",zone end
C_NamePlate={GetNamePlateForUnit=function()return plate end}
GetMouseFoci=function()return {focus,WorldFrame} end
local function displayed(token)return token=="mouseover" or token=="nameplate8" end
UnitGUID=function(u)
    if displayed(u) and actor then return actor[1] end
    if u=="player" then return "Player-0-001" end
    if u=="pet" then return actors[4][1] end
end
UnitIsUnit=function(a,b)return UnitGUID(a)~=nil and UnitGUID(a)==UnitGUID(b) end
UnitExists=function(u)return UnitGUID(u)~=nil end
UnitIsPlayer=function(u)return u=="player" end
UnitName=function(u)if u=="player" then return "샛별" elseif actor and displayed(u) then return actor[2] end end
UnitClassification=function()return actor==actors[1] and "elite" or "normal" end
UnitIsBattlePetCompanion=function(u)return displayed(u) and actor==actors[5] end
UnitPlayerControlled=function(u)return displayed(u) and actor and actor[5]~=nil end
UnitReaction=function()return actor and actor[4] end
UnitHealth=function()return 351 end
UnitHealthMax=function()return 735 end
UnitLevel=function()return 52 end
t.RefreshData=function()end
t.NineSlice=CreateFrame("Frame",nil,t)
login()
N.prefs.offsetX,N.prefs.offsetY=12,12
UIParent:SetSize(1508,782)
local cases=0
local function confirm()
    local c=N.card
    expect(N.active and N.active.claimed and N.active.kind=="unit" and c and c.on)
    expect(c.pool[1].left.on)
    eq(N.sceneCombat(N.active),fighting)
    eq(N.sceneInstance(N.active),zone~="none")
    if N.active.dungeonHover then
        expect(not t:IsShown());eq(t:GetAlpha(),1)
    else
        eq(live(),c)
    end
    eq(N.active.guid,actor[1]);has(actor[2],c.pool[1].left.text)
    eq(c.mouse,false)
    eq(N.active.petLayout==true,actor[5]~=nil)
    if actor==actors[5] then
        expect(N.active.companionOnly)
        expect(not c.stage.on and not c.meter.on and not c.healthValue.on)
        eq(N.active.vital,nil);eq(N.active.resource,nil)
        if N.active.dungeonHover then eq(N.active.petOwnerText,nil)
        else eq(N.active.petOwnerText,actor[5]) end
    else
        expect(not N.active.companionOnly)
        has("351 / 735",c.healthValue.text);expect(c.meter.on)
    end
    if not N.active.dungeonHover then
        eq(t:GetAlpha(),0)
        if actor[5] then has(actor[5],visible()) else has(actor[3],full()) end
    end
    local text={}
    for _,list in ipairs({c.pool,c.summary,c.moreFields or {}}) do
        for _,row in ipairs(list) do
            if row.left.on then text[#text+1]=row.left.text end
            if row.right.on then text[#text+1]=row.right.text end
        end
    end
    text=table.concat(text," ")
    for _,other in ipairs(actors) do
        if actor~=other then
            lacks(other[2],text)
            if other[5] then lacks(other[5],text) end
        end
    end
    inside(c)
    expect(c.x-mx>=12 or mx-c.x-c.width>=12,"centred on mouse")
    return c
end
local function check()
    local c=confirm()
    local x,y,w,h=c.x,c.y,c.width,c.height
    mx,my=mx+9,my-6;step(1);confirm()
    eq(c.x,x+9);eq(c.y,y-6);eq(c.width,w);eq(c.height,h)
    mx=1496;step(1);confirm()
    mx=14;step(1);confirm()
    cases=cases+1
end
local results={}
for _,area in ipairs({"none","party","raid"}) do
    zone=area;fire("ZONE_CHANGED_NEW_AREA")
    for _,on in ipairs({false,true}) do
        fighting=on;fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        local before=cases
        for _,route in ipairs({"world","plate","refresh","missing"}) do
            for index,row in ipairs(actors) do
                actor=row;mx,my=660,401
                focus=route=="world" and WorldFrame or button
                if route=="missing" then
                    fire("UPDATE_MOUSEOVER_UNIT");step(2,.06)
                    expect(N.active and N.active.dungeonHover,"no plate")
                else
                    t.owner=route=="world" and UIParent or button
                    t.token=route=="world" and "mouseover" or "nameplate8"
                    surface(route=="world" and "GetWorldCursor" or "GetUnit",t.token)
                    if route~="refresh" or index==1 then t:dispatch("OnTooltipCleared") end
                    t.data={type=actor[6] or 2,guid=actor[1]}
                    describe({actor[2],actor[3]})
                    if route=="refresh" and index>1 then callbacks.RefreshData(t)
                    else post[t.data.type](t,t.data);t:Show() end
                    step(1)
                end
                check()
            end
            actor=nil;t:Hide();fire("UPDATE_MOUSEOVER_UNIT");step(2,.06)
            expect(not N.active and not N.card.on and not N.pump.on)
        end
        results[#results+1]=zone..(on and " combat " or " rest ")..(cases-before)
    end
end

actor=actors[5];focus=WorldFrame;mx,my=660,401
for _,invalid in ipairs({"가\001람","가\127람","가\194\128람","가|T1:1|t람"}) do
    t.owner=UIParent;t.token="mouseover"
    surface("GetWorldCursor")
    t:dispatch("OnTooltipCleared")
    t.data={type=51,guid=actor[1]}
    describe({actor[2],invalid.."의 친구"})
    post[51](t,t.data);t:Show();step(1)
    has(actor[2],live().pool[1].left.text);eq(N.active.petOwnerText,nil)
    lacks(invalid,visible())
    stop()
end
eq(cases,120);eq(A.metrics.errors,0)
report="120 actor hovers, 5 units x world/plate/refresh/no fill x 6 scenes. "..table.concat(results,", ")
