Enum.TooltipDataType.CompanionPet=51
local critter="Creature-0-1-2-3-90123-001"
local demon="Creature-0-1-2-3-90124-002"
local hunter="Pet-0-1-2-3-90125-003"
local beast="Creature-0-1-2-3-90126-004"
local current,unitName,controlled,wild,flag,limit
local calls=0
local function displayed(u)return u=="mouseover" or u=="nameplate8" end
UnitGUID=function(u)
    if displayed(u) then return current end
    if u=="player" then return "Player-1-234" end
    if u=="pet" and controlled then return current end
end
UnitExists=function(u)return UnitGUID(u)~=nil end
UnitName=function(u)
    if u=="player" then return "노을" end
    if displayed(u) then return unitName end
end
UnitIsUnit=function(a,b)return UnitGUID(a)~=nil and UnitGUID(a)==UnitGUID(b) end
UnitIsPlayer=function(u)return u=="player" end
UnitIsWildBattlePet=function(u)return displayed(u) and wild end
UnitIsBattlePetCompanion=function(u)return displayed(u) and flag end
UnitBattlePetLevel=function()calls=calls+1;return 12 end
UnitHealth=function()calls=calls+1;return 342 end
UnitHealthMax=function()calls=calls+1;return 500 end
UnitPower=function()calls=calls+1;return limit==0 and 0 or 12 end
UnitPowerMax=function()calls=calls+1;return limit end
UnitPowerType=function()return 0,"MANA" end
UnitCastingInfo=function()calls=calls+1 end
C_UnitAuras={GetAuraDataByIndex=function()calls=calls+1 end}
local plate=CreateFrame("Button","NamePlate8",UIParent)
plate.unit="nameplate8"
login()
t.owner=plate;t.token="nameplate8"
surface("GetUnit","nameplate8")
local function send(body,code)
    t:dispatch("OnTooltipCleared")
    t.data={type=code or 2,guid=current}
    describe(body);post[t.data.type](t,t.data);t:Show();step(2)
end
local function label(name,owner)
    local b=live()
    local s=N.active
    expect(s.companionOnly and s.petUnit and s.petLayout)
    eq(s.ownerName or s.petOwnerText,owner)
    eq(s.faceBody[1][1],name);eq(#s.faceBody,1);eq(s.faceBody[1][2],"")
    eq(s.vital,nil);eq(s.resource,nil);eq(s.status,nil);eq(s.castName,nil)
    expect(not s.figure and not s.live and not b.meter.on and not b.healthValue.on)
    expect(not b.stage.on and not b.portrait.on and not (b.model and b.model.on))
    expect(not (b.live and (b.live.track.on or b.live.effects.on or b.live.status.on or b.live.amount.on)))
    has(name,visible());if owner then has(owner,visible()) end
    for _,v in ipairs({"Lv.","레벨","생명력","대상","0 / 0","ID ","/bzt"}) do lacks(v,visible()) end
    inside(b)
end
local function combatPet()
    local b=live()
    expect(N.active.petUnit and not N.active.companionOnly)
    has("노을",visible());has("342 / 500",b.healthValue.text);expect(b.meter.on)
    if limit>0 then
        has("12 / 100",b.live.amount.text);expect(not N.active.noPowerPool)
    else
        expect(N.active.noPowerPool and not b.live.amount.on and not b.live.power.on)
        eq(N.active.resource,nil)
    end
end
for _,locked in ipairs({false,true}) do
    fighting=locked;fire(locked and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    for _,id in ipairs({hunter,demon}) do
        current,controlled,wild,flag,limit=id,true,false,true,100
        unitName=id==hunter and "살쾡이" or "임프"
        send({unitName,"노을의 소환수","레벨 60"});combatPet()
        limit=0;fire("UNIT_MAXPOWER","nameplate8");fire("UNIT_POWER_UPDATE","nameplate8");step(1);combatPet()
        current,unitName,controlled=critter,"파치마리",false
        local before=calls
        send({unitName,"|cff77ff88아라미의 친구|r","1 레벨 동물 애완동물"},51)
        label(unitName,"아라미");lacks("노을",visible())
        local previous=rect()
        for i=1,8 do fire("UNIT_HEALTH","nameplate8");fire("UNIT_AURA","nameplate8");stable(previous,1) end
        eq(calls,before,"combat work in a companion label")
        send({unitName,secret});label(unitName,nil);lacks("아라미",visible())
        send({secret,"<가람의 친구>"});label(unitName,"가람")
        send({unitName,"가람의 친구","시냇물의 친구"});label(unitName,nil)
        for _,bad in ipairs({"나|T123:1|t비","나\001비","나\127비","나\194\128비"}) do
            send({unitName,bad.."의 친구"});label(unitName,nil);lacks(bad,visible())
        end
        unitName=secret;send({secret,secret});expect(not N.active and not N.card.on);eq(t:GetAlpha(),1)
        stop()
    end
end

fighting=false;fire("PLAYER_REGEN_ENABLED")
current,unitName,wild,flag=beast,"산토끼",true,false
send({unitName,"애완동물 레벨 12"});live()
expect(N.active.petUnit and not N.active.companionOnly);has("Lv.12",visible());stop()
wild=false;UnitIsBattlePetCompanion=nil
current,unitName=critter,"파치마리"
send({unitName,"두리의 친구"},51);label(unitName,"두리");stop()
send({unitName,"두리의 친구","1 레벨 동물 애완동물"});label(unitName,"두리");stop()
send({unitName,"두리의 친구"});live();expect(not N.active.companionOnly);stop()

current,unitName,controlled,limit=hunter,"살쾡이",true,100
local selfFlag=secret
local same=UnitIsUnit
local names=UnitName
GetNumGroupMembers=function()return 1 end
IsInRaid=function()return true end
UnitIsUnit=function(a,b)
    if a=="player" and b=="raid1" then return selfFlag end
    if a=="raid1target" and displayed(b) then return true end
    return same(a,b)
end
UnitName=function(u)if u=="raid1" then return "시냇물" end;return names(u) end
send({unitName,"노을의 소환수"});combatPet()
eq(N.active.watchCount,0);eq(N.active.watchNames,nil);lacks("시냇물",visible())
selfFlag=false;step(35)
eq(N.active.watchCount,1);has("시냇물",N.active.watchNames)
stop()
eq(A.metrics.errors,0)
report="companion-only names, public owner validation, no resources or models, combat pets and wild pets isolated"
