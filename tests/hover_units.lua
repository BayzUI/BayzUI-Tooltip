login()
local p=N.prefs
local player,npc,pet="Player-12","Creature-0-1-2-3-90123-001","Pet-0-1-2-3-90124-002"
local id,area,group=player,"none",true
local squared,checked,rating=144,true,1823
local spells,scans,checks,groups,scores,requests={},0,0,0,0,0
local names={party1="누리",party2="가람",party3="바다",player="해솔"}
local aim=3
IsInInstance=function()return area~="none",area end
UnitGUID=function(u)if u=="mouseover" then return id elseif u=="player" then return "Player-99" end end
UnitName=function(u)
    if u=="mouseover" then return id==npc and "집행자" or id==pet and "살쾡이" or "샛별" end
    return names[u]
end
UnitIsUnit=function(a,b)
    if a==b then return true end
    if b~="mouseover" then return false end
    if a=="partypet2" then return id==pet end
    local j=tonumber(a:match("^party(%d+)target$"))
    return j and j<=aim or false
end
UnitInParty=function(u)return u=="mouseover" and group end
UnitDistanceSquared=function(u)checks=checks+1;return squared,checked end
GetNumGroupMembers=function()groups=groups+1;return group and 4 or 0 end
C_PlayerInfo={GetPlayerMythicPlusRatingSummary=function(u)
    scores=scores+1
    return {currentSeasonScore=rating,runs={{bestRunLevel=9,finishedSuccess=true}}}
end}
C_UnitAuras={GetAuraDataByIndex=function(u,i,kind)
    scans=scans+1
    if spells[kind] then return spells[kind][i] end
end}
local function fact(label,rank)
    local s,found=N.active,nil
    expect(not s.detail and not s.compare,"unexpected separate detail")
    for i=1,s.used do
        local row=s.rows[i]
        if row[1]==label then
            expect(not found,"duplicate "..label)
            eq(row.rank,rank,label)
            found=row[2]
        end
    end
    if rank then expect(found,"missing "..label) else eq(found,nil,label) end
    return found
end
local function refresh(dt)
    fire("UNIT_HEALTH","mouseover");step(1,dt);live()
end
local function effects()
    fire("UNIT_AURA","mouseover");step(1);live()
end
local function areaChange(kind)
    area=kind;fire("ZONE_CHANGED_NEW_AREA");step(1);live()
end
p.ratingMode="both"
local anchor=unit("샛별")
eq(fact("거리",44),"12미터");eq(fact("쐐기돌 평점",47),"1823  (+9)")
eq(fact("선택한 파티원 (3)",46),"누리, 가람")
has("12미터",visible());has("1823  (+9)",visible());has("누리, 가람",visible());lacks("바다",visible())
eq(fact("생명력",0),"390 / 600");has("390 / 600",N.card.healthValue.text)
eq(checks,1);eq(groups,1);eq(scores,1)
local previous=scans
for _=1,10 do refresh();eq(rect(),anchor) end
eq(checks,1);eq(groups,1);eq(scores,1);eq(scans,previous)
readall("누리, 가람, 바다");eq(rect(),anchor);lacks("바다",visible())
for _,invalid in ipairs({{0,true},{144,false},{secret,true},{144,secret},{-1,true}}) do
    squared,checked=invalid[1],invalid[2]
    refresh(.55);fact("거리")
end
squared,checked=225,true
refresh(.55);eq(fact("거리",44),"15미터")
local before=checks
areaChange("party");refresh(.55);fact("거리");eq(checks,before)
areaChange("none");eq(fact("거리",44),"15미터")
fighting=true;before=checks
local scoreCount=scores
fire("PLAYER_REGEN_DISABLED");refresh(.55)
fact("쐐기돌 평점");fact("거리");eq(scores,scoreCount);eq(checks,before)
fighting=false;fire("PLAYER_REGEN_ENABLED");step(1)
eq(fact("거리",44),"15미터");has("1823",fact("쐐기돌 평점",47))
p.hideTargetedBy=true;p.ratingMode="off";group=false
before=checks;scoreCount=scores
refresh(.55);fact("거리");fact("선택한 파티원 (3)");fact("쐐기돌 평점")
eq(checks,before);eq(scores,scoreCount)
stop()

id,group,aim=npc,true,0
p.hideTargetedBy=false
spells.HARMFUL={
    {name=secret,icon=1},{name="부패",icon=2,applications=3,expirationTime=GetTime()+.4},
    {name="부패",icon=3,expirationTime=GetTime()+.4},
    {name="어둠",icon=4,expirationTime=GetTime()-1},
}
spells.HELPFUL={{name="보호막",icon=5,sourceUnit="player"},{name="가속",icon=6}}
anchor=unit("집행자")
eq(fact("활성 효과",45),"부패 · 보호막");has("부패",visible())
eq(N.active.effects[1].count,3);lacks("×3",visible())
lacks("가속",visible());readall("가속");lacks("가속",visible())
previous=scans
for _=1,8 do refresh();eq(rect(),anchor) end
eq(scans,previous)
refresh(.45);eq(fact("활성 효과",45),"보호막 · 가속");eq(scans,previous)
p.ownAuras=true;effects();eq(fact("활성 효과",45),"보호막")
p.hideBuffs=true;effects();fact("활성 효과")
p.hideBuffs,p.ownAuras=false,false
spells.HARMFUL={{name="출혈",icon=7,applications=4}}
p.hideStack=true;effects();eq(fact("활성 효과",45),"출혈 · 보호막");eq(N.active.effects[1].count,nil)
p.hideStack=false;p.hideDebuffs=true;effects();eq(fact("활성 효과",45),"보호막 · 가속")
aim=2;fire("GROUP_ROSTER_UPDATE");step(1);eq(fact("선택한 파티원 (2)",46),"누리, 가람")
stop()

spells={};aim=0
local amount,active=5,true
C_ScenarioInfo={GetUnitCriteriaProgressValues=function(u)requests=requests+1;return amount,4.5 end}
C_MythicPlus={IsMythicPlusActive=function()return active end}
C_ChallengeMode={IsChallengeModeActive=function()return active end,GetActiveChallengeMapID=function()return 42 end}
UnitCanAttack=function(a,b)return a=="player" and b=="mouseover" end
area="party"
unit("집행자");eq(fact("적 병력",47),"5  (4.50%)");has("적 병력",visible());eq(requests,1)
for _=1,8 do refresh() end
eq(requests,1)
amount=secret;refresh(.4);fact("적 병력");eq(requests,2)
fighting=true;fire("PLAYER_REGEN_DISABLED");refresh(.5);fact("적 병력");eq(requests,2)
amount=6;fighting=false;fire("PLAYER_REGEN_ENABLED");step(1);eq(fact("적 병력",47),"6  (4.50%)")
p.hideForces=true;refresh();fact("적 병력")
p.hideForces=false;active=false;refresh(.5);fact("적 병력");eq(requests,3)
stop()
id=pet
unit("살쾡이");eq(fact("주인",62),"가람");has("가람",visible());fact("적 병력");fact("거리")
stop()
eq(A.metrics.errors,0)
report="automatic public unit facts, aura expiry, filters, roster and owner, field distance and dungeon cache OK"
