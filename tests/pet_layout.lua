login()
local p=N.prefs
local count=0
UnitClass=function()return "드루이드","DRUID" end
UnitLevel=function()return 60 end
UnitCreatureFamily=function()return "살쾡이" end
UnitIsPlayer=function()return false end
UnitName=function(u) if u=="mouseover" then return "살쾡이" end end
UnitIsUnit=function(a,b) return a==b end
UnitPowerType=function()return 2,"FOCUS" end
UnitPower=function()return 100 end
UnitPowerMax=function()return 100 end
UnitHealth=function()return 5082 end
UnitHealthMax=function()return 5082 end
UnitSelectionColor=function()return 0,0,1 end
C_UnitAuras={GetAuraDataByIndex=function(u,i,filter)
    if filter=="HELPFUL" and i<=count then return {name="효과"..i,icon=i,applications=1} end
end}
local function pet()
    guid="Pet-0-1-2-3-90123-00001"
    surface("GetUnit","mouseover")
    offer(7,{"살쾡이","제나냥꾼의 소환수","레벨 60"},2)
    return rect()
end
for _,skin in ipairs({"base","compact","contrast"}) do
    N.look.skin=skin
    p.largePets=true
    pet()
    local wide,high=N.card.width,N.card.height
    eq(N.active.figure,92)
    stop()
    p.largePets=false
    local anchor=pet()
    local s,b=N.active,N.card
    expect(s.petLayout and b.width>=230 and b.width<=270 and b.width<wide)
    expect(b.height<=high)
    eq(s.figure,64)
    eq(b.bandStart,s.figure-6)
    expect(b.rim.x<b.pool[1].left.x and b.rim.x>51)
    expect(b.model and b.model.width==54)
    has("살쾡이",visible());has("제나냥꾼",visible());has("대상",visible());has("60",visible())
    local details=archived()
    has("제나냥꾼의 소환수",details);has("5082 / 5082",details)
    local healthY=s.healthY
    expect(-b.live.amount.y>healthY and -b.live.effects.y>-b.live.amount.y)
    count=15;fire("UNIT_AURA","mouseover");stable(anchor,4)
    change("alt",true);stable(anchor,3);expect(not s.detail and not s.compare);change("alt",false)
    fighting=true;fire("PLAYER_REGEN_DISABLED");stable(anchor,3)
    fighting=false;fire("PLAYER_REGEN_ENABLED");stable(anchor,3)
    count=0;fire("UNIT_AURA","mouseover");stable(anchor,3)
    eq(s.healthY,healthY);eq(b.width,s.width)
    print("pet",skin,wide,high,"->",b.width,b.height,"health",s.healthY,"power",-b.live.amount.y,"effects",-b.live.effects.y)
    stop()
    guid="Creature-0-1-2-3-90123-00001"
    unit("살쾡이");expect(not N.active.petLayout and N.card.width==wide)
    eq(N.active.figure,92);eq(N.card.model.width,82)
    stop()
end
p.model=false
pet();expect(N.card.width>=230 and N.card.width<=270 and not N.active.figure and not N.card.stage.on);stop()
p.model=true
N.look.skin="base"
guid="Player-128"
local lookups=0
C_PlayerInfo={GetPlayerMythicPlusRatingSummary=function(u)
    lookups=lookups+1
    return {currentSeasonScore=1024,runs={{bestRunLevel=15,finishedSuccess=false},{bestRunLevel=8,finishedSuccess=true}}}
end}
p.ratingMode="both"
unit("모험가")
eq(lookups,1);has("1024  (+8)",visible());step(12);eq(lookups,1)
p.ratingMode="best";fire("UNIT_HEALTH","mouseover");step(1);has("+8",visible());lacks("1024",visible())
stop()
guid="Creature-0-1-2-3-1234-00001"
UnitCanAttack=function()return true end
C_MythicPlus={IsMythicPlusActive=function()return true end}
C_ChallengeMode={GetActiveChallengeMapID=function()return 543 end,GetActiveKeystoneInfo=function()return 10,{5} end}
MDT={mapInfo={{mapID=543}},dungeonEnemies={{{id=1234,teemingCount=3,count=2}}},dungeonTotalCount={{normal=46,teeming=60}}}
unit("도전");has("적 병력 (MDT)",visible());has("3  (5.00%)",visible())
stop()
MDT.mapInfo[1].mapID=544
unit("도전");lacks("적 병력 (MDT)",visible());lacks("적 병력 (MDT)");stop()
eq(A.metrics.errors,0)
report="pet separate size, model and owner, resource order, combat and auras stable"
