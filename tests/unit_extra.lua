login()
local pref=N.prefs
local permission,scans,requests,officerReads=false,0,0,0
local function unexpectedRequest() requests=requests+1 end
GuildRoster=unexpectedRequest
C_GuildInfo={GuildRoster=unexpectedRequest,CanViewOfficerNote=function() return permission end}
local officer="담당자 전용"
local member=setmetatable({guid="Player-111",memberNote="모임 안내 |T123:9|t"},{
    __index=function(_,key)
        if key=="officerNote" then officerReads=officerReads+1;return officer end
    end
})
C_Club={
    GetGuildClubId=function()return "7007" end,
    GetClubMembers=function(club)eq(club,"7007");scans=scans+1;return {1,2,3} end,
    GetMemberInfo=function(club,index)
        eq(club,"7007")
        if index==2 then return member end
        return {guid="Player-000",memberNote="동명이인"}
    end,
}
UnitClass=function()return "사제","PRIEST" end
GetGuildInfo=function()return "메아리" end
for _,k in ipairs({"showGuildMemberNote","showGuildOfficerNote","foreignMapOnly","hidePvpText","hideFrameHint","compactVitals"}) do
    expect(not pref[k],k.." default")
end
unit();lacks("모임 안내",visible());eq(scans,0);stop()
pref.showGuildMemberNote=true;pref.showGuildOfficerNote=true
unit();has("모임 안내",visible());lacks("|T123",visible());lacks("동명이인",visible())
lacks("담당자 전용",visible());eq(officerReads,0);eq(scans,1);stop()
permission=true
local r=unit();has("담당자 전용",visible());lacks("담당자 전용",full());lacks("모임 안내",full())
local noteSlot=N.active.noteStart+1
local line=N.card.pool[noteSlot].left
for i=1,40 do fire("UNIT_HEALTH","mouseover");stable(r,1) end
eq(scans,1);eq(requests,0);eq(line.hides,nil)
local reads=officerReads
permission=false;fire("UNIT_HEALTH","mouseover");stable(r,1)
eq(officerReads,reads);lacks("담당자 전용",visible());lacks("담당자 전용",line.text or "")
permission=secret;fire("UNIT_HEALTH","mouseover");stable(r,1);eq(officerReads,reads)
permission=true;officer=secret;fire("UNIT_HEALTH","mouseover");stable(r,1);lacks("관리자 메모",visible())
officer="담당자 전용";member.guid="Player-222"
fire("UNIT_HEALTH","mouseover");stable(r,1);lacks("모임 안내",visible());lacks("담당자 전용",visible())
member.guid="Player-111";stop()
unit();has("담당자 전용",visible());stop();lacks("담당자 전용",line.text or "")
fighting=true;unit();lacks("모임 안내",visible());lacks("담당자 전용",visible());stop()
fighting=false;pref.hideGuild=true;unit();lacks("모임 안내",visible());stop()
pref.hideGuild=false;pref.showGuildMemberNote=false;pref.showGuildOfficerNote=false

local targetMap=31
pref.foreignMapOnly=true
UnitIsUnit=function(a,b)return a==b end
C_Map={
    GetBestMapForUnit=function(token)if token=="player" then return 31 end return targetMap end,
    GetMapInfo=function() return {name="산등성이"} end,
}
r=unit();lacks("산등성이",archived())
targetMap=92;stable(r,1,1.2);readall("산등성이")
targetMap=secret;stable(r,1,1.2);lacks("산등성이",archived())
targetMap=31;pref.foreignMapOnly=false;stable(r,1,1.2);readall("산등성이")
stop()

PVP_ENABLED="전쟁 참여";UNIT_POPUP_RIGHT_CLICK="오른쪽 클릭으로 설정"
UnitIsPVP=function()return true end
local lines={"용사","|cffff8844전쟁 참여|r",UNIT_POPUP_RIGHT_CLICK,"전쟁 참여 보상",UNIT_POPUP_RIGHT_CLICK.." 안내"}
local function offerLines()
    surface("GetUnit","mouseover");offer(7,lines,2)
end
offerLines();eq(#N.active.body,5);stop()
pref.hidePvpText=true;pref.hideFrameHint=true
offerLines();eq(#N.active.body,3);eq(N.active.status,nil)
has("전쟁 참여 보상",full());has(UNIT_POPUP_RIGHT_CLICK.." 안내",full())
eq(GameTooltipTextLeft2.text,lines[2]);eq(GameTooltipTextLeft3.text,lines[3])
GameTooltipTextRight2.text="유지할 값";GameTooltipTextRight2:Show()
eq(N.capture(N.active),"ok");eq(N.active.body[2][1],"");eq(N.active.body[2][2],"유지할 값")
stop();surface();item(77,lines);eq(#N.active.body,5);stop()

pref.compactVitals=true
hp=57254;UnitHealthMax=function()return 1200000 end
local power=1460
UnitPower=function()return power end;UnitPowerMax=function()return 3000 end
UnitPowerType=function()return 0,"MANA" end
r=unit();eq(N.card.healthValue.text,"57.3k / 1.2M")
has("1.5k / 3k",N.card.live.amount.text);has("57254 / 1200000",full())
hp=secret;power=secret;fire("UNIT_HEALTH","mouseover");stable(r,1)
eq(N.active.resource,nil);eq(N.active.healthString,nil);expect(not N.card.healthValue.on)
hp=57254;power=500;pref.compactVitals=false;fire("UNIT_HEALTH","mouseover");stable(r,1)
eq(N.card.healthValue.text,"57254 / 1200000");has("500 / 3000",N.card.live.amount.text)
stop();eq(A.metrics.errors,0);eq(requests,0)

UnitIsUnit=function(a,b)return a==b or (a=="player" and b=="mouseover") end
UnitClass=function()return "드루이드","DRUID" end
UnitRace=function()return "타우렌","Tauren" end
UnitFactionGroup=function()return "Horde","호드" end
UnitIsAFK=function() return true end
local average,reads=64.3,0
GetAverageItemLevel=function()reads=reads+1;return 88,average end
pref.hideTalent=true
r=unit("시험자")
local first=N.card.pool[1].right.text
for _,icon in ipairs({"Class_DRUID","Race_Tauren","FactionHorde","Lv.42"}) do has(icon,first) end
for _,text in ipairs({"드루이드","타우렌","호드","88.0"}) do lacks(text,visible()) end
has("아이템 레벨  64.3",visible());has("자리 비움",N.card.live.status.text)
for i=1,30 do fire("UNIT_HEALTH","mouseover");stable(r,1) end
eq(reads,1,"redundant equipment scans")
average=65.2;fire("PLAYER_EQUIPMENT_CHANGED",12);stable(r,1)
has("아이템 레벨  65.2",visible());eq(reads,2)
average=secret;cold=true;fire("PLAYER_EQUIPMENT_CHANGED",9);stable(r,1);lacks("65.2",visible())
fire("GET_ITEM_INFO_RECEIVED",888);stable(r,1);eq(reads,3)
cold=false;fire("ITEM_DATA_LOAD_RESULT",9000);stable(r,1)
has("아이템 레벨  50.0",visible());eq(reads,4)
stop();pref.hideItemLevel=true;unit();lacks("아이템 레벨",visible());eq(reads,4);stop()
pref.hideItemLevel=false
UnitIsUnit=function(a,b)return a==b end
CanInspect=function()return true end
NotifyInspect=function()requests=requests+1 end
C_PaperDollInfo={GetInspectItemLevel=function(u)eq(u,"mouseover");return 71.4 end}
r=unit("파티원");stable(r,2,.2);eq(requests,1);lacks("71.4",visible())
fire("INSPECT_READY","Player-unrelated");stable(r,1);lacks("71.4",visible())
fire("INSPECT_READY",UnitGUID("mouseover"));stable(r,1)
has("아이템 레벨  71.4",visible());eq(requests,1);stop()

do
    step(1,4)
    local level,spec=72.5,"야성"
    C_PaperDollInfo.GetInspectItemLevel=function()return level end
    GetNumTalentTabs=function()return 1 end
    GetTalentTabInfo=function()return spec,123,35 end
    pref.hideTalent=false
    guid="Player-42"
    local start=GetTime()
    local function at(seconds)step(1,start+seconds-GetTime())end
    unit("가람");at(.34);eq(requests,2)
    at(.36);fire("INSPECT_READY",guid);step(1)
    has("72.5",visible());has("야성",visible());stop()
    at(.71);local same=unit("가람")
    has("72.5",visible());has("야성",visible())
    change("alt",true);expect(not N.active.detail and not N.active.compare);change("alt",false);eq(requests,2)
    at(3.33);eq(requests,2);eq(rect(),same)
    at(3.35);eq(requests,3)
    level,spec=75.1,"회복"
    fire("INSPECT_READY","Player-43");step(1);lacks("75.1",visible())
    fire("INSPECT_READY",guid);stable(same,1)
    has("75.1",visible());has("회복",visible());lacks("72.5",visible())
    change("alt",true);expect(not N.active.detail and not N.active.compare);change("alt",false);eq(requests,3)
    local knownClass=UnitClass
    UnitClass=function()return secret,secret end
    fighting=true;fire("PLAYER_REGEN_DISABLED");stable(same,1)
    lacks("75.1",visible());lacks("회복",visible());eq(N.active.profile,nil)
    UnitClass=knownClass;fighting=false;fire("PLAYER_REGEN_ENABLED");stable(same,1)
    has("75.1",visible());has("회복",visible());eq(requests,3);stop()
    pref.hideTalent=true;unit("가람");has("75.1",visible());lacks("회복",visible());stop()
    pref.hideItemLevel=true;unit("가람");lacks("75.1",visible());eq(N.active.inspectAt,nil);stop()
    pref.hideTalent=false;unit("가람");has("회복",visible());lacks("75.1",visible());stop()
    pref.hideItemLevel=false;pref.partyInspect=true
    unit("가람");lacks("75.1",visible());lacks("회복",visible());eq(N.active.inspectAt,nil);stop()
    pref.partyInspect=false;fighting=true
    unit("가람");lacks("75.1",visible());eq(N.active.inspectAt,nil);stop();fighting=false
    InspectFrame=CreateFrame("Frame")
    unit("가람");lacks("75.1",visible());eq(N.active.inspectAt,nil);stop();InspectFrame:Hide()
    guid="Player-43";unit("나래");lacks("75.1",visible());lacks("회복",visible())
    expect(N.active.inspectAt);stop()
    at(6.4);eq(requests,3,"queued request survived a leave")
    guid="Player-42";at(10);unit("가람");lacks("75.1",visible());lacks("회복",visible())
    at(10.4);eq(requests,4)
    InspectFrame:Show();fire("INSPECT_READY",guid);step(1);lacks("75.1",visible())
    stop();InspectFrame=nil
end

local enemy="Creature-0-1-2-3-90123-00001"
local friend="Creature-0-1-2-3-90124-00002"
local boss="Creature-0-1-2-3-90125-00003"
local ids={mouseover=enemy,nameplate8=enemy,boss1=boss,target=friend,player="Player-123"}
UnitGUID=function(token)return ids[token] end
UnitName=function(token)if ids[token]==enemy then return "검은손부대 집행자" end end
UnitTokenFromGUID=function(id)if id==enemy then return "nameplate8" end end
TooltipUtil={GetDisplayedUnit=function()return "이전 유닛","target" end}
t.token="target";t.owner=UIParent
surface("GetWorldCursor")
local s=N.subject(t,"unit",{guid=enemy})
eq(s.unit,"mouseover");eq(s.id,90123)
eq(N.subject(t,"unit",{guid=secret}),nil)
eq(N.subject(t,"unit",{unitToken=secret}),nil)
eq(N.subject(t,"unit",{lines={{unitToken=secret}}}),nil)
surface("GetUnit",secret)
eq(N.subject(t,"unit",{}),nil)
eq(N.subject(t,"unit",{guid=enemy}).guid,enemy)
surface("GetWorldCursor")
ids.mouseover=friend
eq(N.subject(t,"unit",{guid=enemy}).unit,"nameplate8")
ids.nameplate8=secret
eq(N.subject(t,"unit",{guid=enemy}),nil)
ids.nameplate8=enemy
UnitTokenFromGUID=nil
t.owner=CreateFrame("Frame","MockNameplate")
t.owner.namePlateUnitToken="nameplate8"
eq(N.subject(t,"unit",{guid=enemy}).unit,"nameplate8")
t.owner=UIParent
surface("GetUnit","boss1")
eq(N.subject(t,"unit",{guid=boss}).unit,"boss1")
ids.boss1=nil
eq(N.subject(t,"unit",{guid=boss}),nil)
ids.boss1=boss;ids.mouseover=enemy
surface("GetWorldCursor")
describe({})
eq(N.capture(s),"ok");eq(s.body[1][1],"검은손부대 집행자")
do
    local unknown,original=UNKNOWN,UnitName
    UNKNOWN="임시 이름"
    describe({"|cffffffff"..UNKNOWN.."|r","모험 목표"})
    eq(N.capture(s),"ok");eq(s.body[1][1],"검은손부대 집행자");eq(s.body[2][1],"모험 목표")
    UnitName=function()return UNKNOWN end
    eq(N.capture(s),"wait");eq(s.body[1][1],"검은손부대 집행자")
    UNKNOWN,UnitName=unknown,original
end

UnitIsAFK=nil;UnitIsPVP=nil
UnitFactionGroup=function()return "Horde","호드" end
UnitCreatureType=function()return "인간형" end
UnitClassification=function(token)return token=="boss1" and "worldboss" or "elite" end
UnitLevel=function(token)return token=="boss1" and -1 or 59 end
UnitReaction=function()return 2 end
FACTION_STANDING_LABEL2="적대적"
UnitAffectingCombat=function()return true end
UnitPowerType=function()return 0,"MANA" end
MANA="마나";power=83
C_UnitAuras={GetAuraDataByIndex=function(_,i,f)
    if f=="HELPFUL" and i==1 then return {icon=987,name="방패",applications=2} end
end}
offer(7,{"검은손부대 집행자","검은손부대","레벨 59 인간형 (정예)","호드","처치 목표 1/3"},2)
local npcRect=rect()
eq(N.active.unit,"mouseover");eq(N.active.id,90123)
has("Lv.59",N.card.pool[1].right.text);has("정예",N.card.pool[1].right.text)
has("검은손부대",visible());has("처치 목표 1/3",visible());has("적대적",visible())
for _,word in ipairs({"인간형","호드","정예","59"}) do
    local _,times=visible():gsub(word,"")
    eq(times,1,"duplicate "..word)
end
has("레벨 59 인간형 (정예)",full());eq(t.lines,5)
has("전투 중",N.card.live.status.text);has("마나  83 / 3000",N.card.live.amount.text)
has("|T987:17:17|t2",N.card.live.effects.text);expect(N.card.meter.on)
fighting=true;fire("PLAYER_REGEN_DISABLED");stable(npcRect,1)
hp=secret;power=secret;fire("UNIT_HEALTH","mouseover");stable(npcRect,1)
eq(N.active.resource,nil);eq(N.active.healthString,nil);eq(A.metrics.errors,0)
fighting=false;stop()
surface("GetUnit","boss1");offer(7,{"우두머리 시험","레벨 ?? (우두머리)"},2)
has("Skull",N.card.pool[1].right.text);has("Lv.??",N.card.pool[1].right.text)
has("우두머리",N.card.pool[1].right.text);stop()
surface("GetUnit","target")
UnitClassification=function()return "normal" end
UnitFactionGroup=function()return nil end
UnitReaction=function()return 5 end
FACTION_STANDING_LABEL5="약간 우호적"
offer(7,{"상인","<방어구 상인>","토륨 대장조합"},2)
eq(N.active.guid,friend);has("약간 우호적",visible());has("토륨 대장조합",visible());has("<방어구 상인>",visible())
stop();eq(A.metrics.errors,0)
do

    t.token="mouseover"
    ids.mouseover=enemy
    hp,power=84,50
    local methods=getmetatable(t).__index
    methods.SetCooldown=function(self,_,duration)self.duration=duration end
    N.card.noTimers=nil
    pref.auraRows,pref.auraSize,pref.auraGap=3,20,4
    local total,owned,scans=33,false,0
    local colors={DRUID={r=1,g=.5,b=0}}
    RAID_CLASS_COLORS=colors
    UnitIsPlayer=function(token)return token=="party1" or token=="player" end
    UnitReaction=function()return 2 end
    UnitName=function(token)
        if token=="mouseovertarget" then return "하수인" end
        if token=="party1" then return "해오름" end
        if token=="player" then return "모래" end
        if token=="mouseover" then return "검은손부대 집행자" end
    end
    GetNumGroupMembers=function()return 3 end
    UnitIsUnit=function(a,b)return a==b or (b=="mouseover" and (a=="party1target" or a=="party2target")) end
    C_UnitAuras.GetAuraDataByIndex=function(_,i,f)
        scans=scans+1
        if i>total then return end
        local buff=f=="HELPFUL"
        return {name="효과"..i,icon=(buff and 800 or 100)+i,sourceUnit=i==3 and "player" or "party1",
            spellId=(buff and 800 or 100)+i,auraInstanceID=i,duration=45,expirationTime=GetTime()+42}
    end
    C_MountJournal={GetMountFromSpell=function(id)if id==801 then return 42 end end,
        GetMountInfoByID=function()return "흰말",801,876,nil,nil,nil,nil,nil,nil,nil,owned end,
        GetMountInfoExtraByID=function()return 1,"설명","말 상인" end}
    C_TooltipInfo.GetUnitAuraByAuraInstanceID=function(_,id)
        eq(id,1);return {lines={{leftText="흰말"},{leftText="이동 속도가 60%만큼 증가합니다."}}}
    end
    pref.mountMissingOnly,pref.showMountSpeed=true,true
    local r=unit("검은손부대 집행자")
    local s,b=N.active,N.card
    eq(#s.effects,66);eq(s.auraRows,3);eq(s.effects[1].icon,101)
    eq(b.timers[1].texture.width,20)
    eq(b.timers[1+s.auraCols].texture.y-b.timers[1].texture.y,-26)
    local shown=0
    for _,a in ipairs(b.timers) do if a.texture.on then shown=shown+1 end end
    eq(b.live.effects.text,"+"..(66-shown));expect(shown>s.auraCols*2)
    expect(-b.live.effects.y+b.live.effects.height<=-b.hint.y)
    has("|cffff4f42하수인|r",visible())
    local firstScans=scans
    fire("UNIT_HEALTH","mouseover");stable(r,1);eq(scans,firstScans)
    pref.auraPriority="own";fire("UNIT_AURA","mouseover");stable(r,1)
    eq(s.effects[1].icon,103);eq(s.effects[2].icon,803)
    pref.auraPriority="buff";total=1;fire("UNIT_AURA","mouseover");stable(r,1)
    eq(s.effects[1].icon,801);eq(b.timers[1].icon,801);expect(not b.timers[3].texture.on)
    eq(s.watchCount,2);has("|cffff8000해오름|r",s.watchNames);has("선택한 파티원 (2)",visible())
    has("|cffff8000해오름|r",s.effects[1].caster)
    has("흰말  60%",visible());readall("말 상인")
    owned=true;fire("UNIT_AURA","mouseover");stable(r,1);lacks("말 상인",archived())
    owned=secret;fire("UNIT_AURA","mouseover");stable(r,1);lacks("말 상인",archived())
    C_TooltipInfo.GetUnitAuraByAuraInstanceID=nil
    C_TooltipInfo.GetUnitAura=function(token,index,filter)
        eq(token,"mouseover");eq(index,1);eq(filter,"HELPFUL")
        return {spellID=801,lines={{leftText="흰말"},{leftText="이동 속도 60% 및 비행 속도 100% 증가"}}}
    end
    pref.plainCaster=true;fire("UNIT_AURA","mouseover");stable(r,1)
    has("흰말  60% / 100%",visible());eq(s.effects[1].caster,"해오름");pref.plainCaster=false
    pref.hideMountIcon,pref.hideMountName,pref.hideMountLore=true,true,true
    fire("UNIT_AURA","mouseover");stable(r,1)
    lacks("흰말",visible());lacks("|T876:",visible());lacks("탈것 설명",archived());has("60% / 100%",visible())
    pref.hideMount=true;fire("UNIT_AURA","mouseover");stable(r,1)
    eq(s.mount,nil);lacks("탈것 ID",archived());has("효과1",visible())
    pref.hideMount,pref.hideMountIcon,pref.hideMountName,pref.hideMountLore=false,false,false,false
    local phase="cast"
    UnitCastingInfo=function()if phase=="cast" then return "별빛",nil,1,GetTime()*1000-300,GetTime()*1000+700,nil,"Cast-A" end end
    UnitChannelInfo=function()if phase=="channel" then return "집중",nil,2,GetTime()*1000-300,GetTime()*1000+700 end end
    local function signal(ev,id)fire("UNIT_SPELLCAST_"..ev,"mouseover",id);stable(r,1)end
    signal("START","Cast-A");eq(s.castState,"cast");eq(b.live.cast.g,.73)
    signal("FAILED","Cast-B");eq(s.castState,"cast")
    phase=nil;signal("SUCCEEDED","Cast-A");eq(s.castState,"success");eq(b.live.cast.g,.94)
    signal("STOP","Cast-A");eq(s.castState,"success");stable(r,1,.42);expect(not b.live.cast.on)
    phase="channel";signal("CHANNEL_START","Cast-C");eq(s.castState,"channel");eq(b.live.cast.b,1)
    signal("SUCCEEDED","Cast-C");eq(s.castState,"channel")
    phase=nil;signal("INTERRUPTED","Cast-C");eq(s.castState,"failed");eq(b.live.cast.g,.24)
    signal("CHANNEL_STOP","Cast-C");eq(s.castState,"failed");stable(r,1,.42);expect(not b.live.cast.on)
    phase="channel";signal("CHANNEL_START","Cast-D");signal("SUCCEEDED","Cast-D")
    phase=nil;signal("CHANNEL_STOP","Cast-D");expect(not b.live.cast.on,"cancelled channel cannot count as a success")
    UnitChannelInfo=function() if phase=="empower" then return "충전",nil,3,GetTime()*1000-300,GetTime()*1000+700,false,false,77,true,3 end end
    phase="empower";signal("EMPOWER_START","Cast-E");eq(s.castState,"charging");expect(s.castProgress<.4)
    phase=nil;signal("EMPOWER_STOP","Cast-E")
    stop();eq(A.metrics.errors,0)
    pref.auraRows,pref.auraSize,pref.auraGap,pref.auraPriority=1,17,2,"debuff"
    C_UnitAuras.GetAuraDataByIndex=function()end
end
do

    ids.mouseover=ids.player
    UnitName=function()return "시험자" end
    UnitIsUnit=function(a,b)return ids[a]~=nil and ids[a]==ids[b] end
    UnitIsPlayer=function()return true end
    GetAverageItemLevel=function()return 92,61.7 end
    local blocked=false
    GetInventoryItemLink=function(_,slot)
        if slot==1 then return "item:701" end
        if slot==2 then return blocked and secret or "item:702" end
    end
    ITEM_QUALITY_COLORS={[4]={r=.5,g=0,b=1}}
    C_Item.GetItemInfo=function(link)
        return "장비",link,4,65,60,"방어구","",1,link=="item:701" and "INVTYPE_HEAD" or "INVTYPE_NECK"
    end
    pref.gearScore,pref.hideTalent,pref.hideItemLevel="curve",true,false
    local r=unit("시험자")
    has("61.7",visible());has("장비 점수 (곡선식)  |cff8acfff101|r",visible())
    eq(N.active.gearQuality,4);lacks("|cff8000ff101|r",visible())
    blocked=true;fire("PLAYER_EQUIPMENT_CHANGED",2);stable(r,1);lacks("장비 점수",visible());has("61.7",visible())
    blocked=false;stop()
    pref.gearScore,pref.hideItemLevel,pref.noGearColor="segment",true,true
    unit("시험자");lacks("61.7",visible());has("장비 점수 (구간식)  115",visible());stop()
    ids.mouseover="Player-991";step(1,4)
    r=unit("타인");lacks("장비 점수",visible());stable(r,1,.4)
    fire("INSPECT_READY",ids.mouseover);stable(r,1)
    has("장비 점수 (구간식)  115",visible());lacks("아이템 레벨",visible());stop()
    pref.gearScore="curve";unit("타인");lacks("115",visible());stop()
    eq(A.metrics.errors,0)
end
do
    ids.mouseover=ids.player
    ids.mouseovertarget=ids.player
    pref.hideTalent,pref.hideItemLevel,pref.gearScore=false,false,"off"
    pref.nameType,pref.guildRankFormat,pref.targetYouText="realm","both","you"
    pref.keepClassText,pref.talentClassColor=true,true
    pref.levelTint,pref.sameGuildTint,pref.raceTint="gold","gold","class"
    pref.reactionText,pref.reactionTint,pref.reactionIcon="show","reaction",true
    pref.factionText,pref.factionTint="show","faction"
    pref.headerIconSize,pref.headerIconMax,pref.headerIconSide=14,5,"left"
    pref.headerIconX,pref.headerIconY=2,-1
    pref.reverseHeaderIcons,pref.combatIcon,pref.hideRaidIcon=true,true,true
    pref.talentFormat="name"
    UnitPVPName=function()return "숲의 수호자 봄" end
    UnitFullName=function()return "봄","강" end
    UnitName=function(token)return token=="mouseovertarget" and "본인" or "봄" end
    UnitFactionGroup=function()return "Horde","호드" end
    GetGuildInfo=function()return "메아리","수습",4 end
    GetTalentTabInfo=function()return "회복",123,35 end
    GetRaidTargetIndex=function()return 3 end
    local active=true
    UnitAffectingCombat=function()return active end
    local r=unit("기본 이름")
    local left=N.card.pool[1].left
    has("봄-강",left.text);has("Class_DRUID:14:14:2:-1",left.text);has("UI-StateIcon",left.text)
    expect(left.text:find("FactionHorde",1,true)<left.text:find("Class_DRUID",1,true))
    has("Ability_DualWield",left.text);has("|cffffd66",N.card.pool[1].right.text)
    has("메아리>  수습 (4)",visible());has("|cffff8000타우렌|r",visible())
    has("드루이드",visible());has("호드",visible());has("|cffff4f42적대적|r",visible())
    has("|cffff8000회복|r",visible());lacks("35",visible())
    lacks("Icon_3",N.card.live.status.text);lacks("본인",visible())
    active=false;fire("UNIT_FLAGS","mouseover");stable(r,1);lacks("UI-StateIcon",left.text)
    stop()
    pref.nameType,pref.guildRankFormat,pref.targetYouText="title","hidden","name"
    pref.talentFormat,pref.hideClassIcon,pref.hideRaceIcon,pref.hideFactionIcon="points",true,true,true
    pref.reactionText,pref.factionText,pref.keepClassText="hide","hide",false
    pref.headerIconSide,pref.reactionIcon,pref.combatIcon="right",false,false
    unit("기본 이름");has("숲의 수호자 봄",visible());has("본인",visible())
    for _,v in ipairs({"호드","수습","적대적","드루이드","회복","Class_DRUID","FactionHorde","Race_Tauren"}) do lacks(v,visible()) end
    has("|cffff800035|r",visible());stop()
    ids.mouseover="Player-Remote"
    local near=false
    CheckInteractDistance=function(_,index)eq(index,1);return near end
    pref.hideDistantTalent=true;step(1,4)
    local before=requests
    r=unit("타인");stable(r,2,.6);eq(requests,before);lacks("특성",visible());lacks("아이템 레벨",visible())
    near=true;stable(r,1,.6);stable(r,1,.1);eq(requests,before+1)
    fire("INSPECT_READY",ids.mouseover);stable(r,1);has("아이템 레벨",visible())
    near=false;stable(r,1,.6);lacks("아이템 레벨",visible());lacks("특성",visible());stop()
    ids.mouseover=enemy;pref.nameType="native";pref.rankFormat="short";pref.levelTint="auto"
    UnitClassification=function()return "elite" end
    unit("경비병");has("Lv.59  +",visible());lacks("적대적",visible());stop()
    pref.rankFormat="hidden";unit("경비병");lacks("정예",visible());lacks("Lv.59  +",visible());stop()
    UnitClassification=function()return "normal" end
    pref.rankFormat="full";unit("경비병");has("일반",visible());stop();eq(A.metrics.errors,0)
end
do
    pref.rankFormat="auto"
    local ranks={minus="rankMinus",trivial="rankTrivial",normal="rankNormal",elite="rankElite",
        worldboss="rankWorldboss",rare="rankRare",rareelite="rankRareelite"}
    for rank,key in pairs(ranks) do
        UnitClassification=function()return rank end
        pref[key]="별칭"..rank
        unit("경비병");has(pref[key],N.card.pool[1].right.text);stop()
        pref[key]=""
    end
    UnitClassification=function()return "elite" end
    pref.rankElite="|T999:100|t";unit("경비병");has("정예",visible());lacks("|T999:",visible());stop()
    pref.rankElite=""
    ids.mouseover=ids.player;ids.mouseovertarget=ids.player
    pref.nameType,pref.targetYouText,pref.targetYouLabel="rp","you","나에게 집중"
    pref.factionPvpOnly,pref.hideFactionIcon,pref.hideTalentIcon=true,false,true
    pref.hideGuildRealm,pref.hideGender,pref.restrictedIcon=true,true,true
    pref.headerIconMax=3
    local on=false
    UnitIsPVP=function()return on end
    GetGuildInfo=function()return "메아리","수습",4,"다른 왕국" end
    UnitSex=function()return 3 end
    local probes=0
    local function forbidden()probes=probes+1;error("network or implicit cache request") end
    msp={Request=forbidden,char=setmetatable({["봄-강"]={field={NA="|cffeeeeee별의 숲|r"}},["봄"]={field={NA="다른 섭"}}},{__index=forbidden})}
    local r=unit("기본 이름");local title=N.card.pool[1]
    has("별의 숲",title.left.text);has("나에게 집중",visible())
    lacks("FactionHorde",title.right.text);lacks("|T123:",visible());eq(probes,0)
    on=true;fire("UNIT_FACTION","mouseover");stable(r,1);has("FactionHorde",title.right.text)
    hp=secret;fire("UNIT_HEALTH","mouseover");stable(r,1)
    has("PetBattle-LockIcon",title.right.text);has("표시 제한");eq(N.active.healthString,nil)
    hp=40;fire("UNIT_HEALTH","mouseover");stable(r,1);lacks("PetBattle-LockIcon",title.right.text)
    local details=archived();lacks("길드 서버",details);lacks("성별",details)
    msp.char["봄-강"]=nil;stable(r,1,.6);eq(probes,0);eq(title.left.text,"기본 이름")
    msp.char["봄-강"]={field={NA=secret}};stable(r,1,.6);eq(title.left.text,"기본 이름")
    msp.char["봄-강"].field.NA="|Hitem:400|h가짜|h";stable(r,1,.6);eq(title.left.text,"기본 이름")
    pref.hideUnitTarget=true;fire("UNIT_TARGET","mouseover");stable(r,1);lacks("나에게 집중")
    pref.hideUnitTarget=false;pref.targetYouLabel=string.rep("한",18)
    fire("UNIT_TARGET","mouseover");stable(r,1);has(string.rep("한",16));lacks(string.rep("한",17));stop()
    msp=nil
end
do
    pref.nameType,pref.rankFormat,pref.targetYouLabel="native","auto",""
    pref.hideGender,pref.hideUnitTarget,pref.restrictedIcon=false,false,false
    ids.mouseover="Pet-0-2-3-99";ids.mouseovertarget=enemy
    UnitIsPlayer=function()return false end
    UnitIsUnit=function(a,b)return a==b or (a=="partypet1" and b=="mouseover") end
    UnitCreatureFamily=function()return "늑대" end
    UnitClassification=function()return "normal" end
    UnitName=function(u)
        if u=="party1" then return "사냥꾼" end
        if u=="mouseovertarget" then return "경비병" end
        if u=="mouseover" then return "회색발" end
    end
    surface("GetUnit","mouseover")
    local raw={"회색발","사냥꾼의 야수","사냥꾼의 야수","레벨 59 야수","Lv.59","늑대","세부 능력 원문"}
    offer(7,raw,2)
    local r=rect()
    expect(N.isPetUnit(N.active));eq(#N.active.faceBody,1);eq(#N.active.body,#raw)
    eq(N.active.top[1],"주인");eq(N.active.next[1],"대상")
    has("경비병",visible());lacks("생명력",visible());lacks("세부 능력 원문",visible())
    for _,label in ipairs({"회색발","사냥꾼","늑대","Lv.59"}) do
        local _,n=visible():gsub(label,"");eq(n,1,"duplicate pet label "..label)
    end
    local details=archived();stable(r,2);has("세부 능력 원문",details);has("레벨 59 야수",details);has("생명력",details)
    stop()
    UnitIsUnit=function(a,b)return a==b end
    offer(7,raw,2);eq(N.active.top[2],"사냥꾼");stop()
    unit("회색발");eq(N.active.top[1],"대상");lacks("주인",visible());lacks("생명력",visible());stop()
    expect(N.isPetUnit({unit="raidpet9",guid=enemy}))
    expect(N.isPetUnit({unit="partypet2",guid=enemy}))
    expect(not N.isPetUnit({unit="mouseover",guid=enemy}))
    expect(not N.isPetUnit({unit="pet",guid=secret}))
    eq(A.metrics.errors,0)
end
unitExtraReport="guild privacy, exact hints, map IDs, vitals order, header icons, equipped average and inspect levels, NPC identity and rows, aura grid, casts, target colors, mounts, equipment scores, unit style and range, roleplay cache, custom labels, restricted values, compact pets"

do
    ids.mouseover="Player-441"
    UnitIsPlayer=function(u)return u=="mouseover" end
    local calls,summary=0,nil
    C_PlayerInfo={GetPlayerMythicPlusRatingSummary=function(unit)
        eq(unit,"mouseover");calls=calls+1;return summary
    end}
    C_ChallengeMode={GetDungeonScoreRarityColor=function(n)
        if n==2134 then return {r=1,g=.75,b=.25} end
    end}
    pref.ratingMode="both"
    local r=unit("도전자");eq(calls,1);lacks("쐐기돌 평점",visible())
    summary={currentSeasonScore=2134,runs={
        [1]={finishedSuccess=false,bestRunLevel=22},
        [2]={finishedSuccess=true,bestRunLevel=8},
        [4]={finishedSuccess=true,bestRunLevel=11}}}
    stable(r,1,.41);eq(calls,2);has("|cffffbf402134|r  (+11)",visible());lacks("+22",visible())
    for i=1,12 do fire("UNIT_HEALTH","mouseover");stable(r,1) end
    eq(calls,2,"score was polled per health event")
    local function mode(key)pref.ratingMode=key;fire("UNIT_HEALTH","mouseover");stable(r,1) end
    mode("score");has("2134",visible());lacks("+11",visible())
    mode("best");has("최고 성공 단수",visible());has("+11",visible());lacks("2134",visible())
    mode("off");lacks("최고 성공 단수",visible());lacks("쐐기돌 평점",visible())
    summary.runs[2].bestRunLevel=secret;mode("both");has("2134",visible());lacks("+11",visible())
    summary.runs[2].bestRunLevel=12;summary.currentSeasonScore=secret
    stable(r,1,1.1);has("+12",visible());lacks("2134",visible())
    local prior=calls
    fighting=true;fire("PLAYER_REGEN_DISABLED");stable(r,1);lacks("+12",visible());lacks("+12");eq(calls,prior)
    summary={currentSeasonScore=1780,runs={{finishedSuccess=false,bestRunLevel=18}}}
    fighting=false;fire("PLAYER_REGEN_ENABLED");stable(r,1);has("1780",visible());lacks("+12",visible());lacks("+18",visible())
    C_PlayerInfo=nil;fire("UNIT_HEALTH","mouseover");stable(r,1);lacks("1780",visible());lacks("1780")
    stop();eq(A.metrics.errors,0)
end
unitExtraReport=unitExtraReport..", dungeon rating modes and transitions"
dungeonCoverage={[8]="ratingMode.on",[9]="ratingMode.format"}

do
    ids.mouseover=enemy
    local map,active,attack,affixes=43,true,true,{}
    local lookups,requests=0,0
    C_MythicPlus={IsMythicPlusActive=function()return active end}
    C_ChallengeMode={GetActiveChallengeMapID=function()return map end,
        IsChallengeModeActive=function()return active end,
        GetActiveKeystoneInfo=function()lookups=lookups+1;return 12,affixes end}
    UnitCanAttack=function(a,b)return a=="player" and b=="mouseover" and attack end
    local name="적 병력 (MDT)"
    local r=unit("하수인");lacks(name,visible());lacks(name);eq(lookups,0)
    local function refresh(dt)fire("UNIT_FLAGS","mouseover");stable(r,1,dt)end
    MDT={mapInfo={[12]={mapID=43},[17]={mapID=87}},
        dungeonEnemies={[12]={{id=90124,count=33},{id=90123,count=7,teemingCount=9}},[17]={{id=90123,count=2}}},
        dungeonTotalCount={[12]={normal=80,teeming=120},[17]={normal=40}}}
    refresh();has(name,visible());has("7  (8.75%)",visible());eq(lookups,1)
    for i=1,8 do refresh() end
    eq(lookups,1)
    affixes={2,5};refresh(.4);has("9  (7.50%)");lacks("8.75%")
    affixes={secret};refresh(.4);lacks(name)
    affixes={};map=87;refresh();has("2  (5.00%)")
    MDT.dungeonEnemies[17][1].id=90122;refresh(.4);lacks(name)
    MDT.dungeonEnemies[17][2]={id=90123,count=8};refresh(.4);has("8  (20.00%)")
    active=false;refresh();lacks(name)
    active=true;map=secret;refresh();lacks(name)
    map=43;attack=false;refresh();lacks(name)
    attack=true;pref.hideForces=true;refresh();lacks(name)
    pref.hideForces=false;refresh();has("7  (8.75%)")
    local amount=4
    C_ScenarioInfo={GetUnitCriteriaProgressValues=function(u)
        eq(u,"mouseover");requests=requests+1;return amount,3.125
    end}
    MDT=nil;refresh();lacks(name);eq(requests,0)
    local uiLoads=0
    MythicDungeonToolsAPI={GetEnemyForces=function()uiLoads=uiLoads+1 end}
    refresh();has("4  (3.12%)");eq(requests,1);eq(uiLoads,0)
    amount=secret;refresh(.4);lacks(name)
    fighting=true;fire("PLAYER_REGEN_DISABLED");stable(r,1,.4);lacks(name);eq(requests,2)
    amount=5;fighting=false;fire("PLAYER_REGEN_ENABLED");stable(r,1)
    has("5  (3.12%)");eq(uiLoads,0)
    MythicDungeonToolsAPI=nil;refresh();lacks(name)
    local prev=IsInInstance
    IsInInstance=function()return true,"raid" end
    refresh(.4);lacks("적 병력")
    IsInInstance=function()return true,"party" end
    refresh(.4);has("적 병력");lacks(name);has("5  (3.12%)")
    amount=secret;refresh(.4);lacks("적 병력")
    amount=6;active=false;refresh(.4);lacks("적 병력")
    IsInInstance=prev
    stop();eq(A.metrics.errors,0)
end
unitExtraReport=unitExtraReport..", map-bound and native MDT forces"
dungeonCoverage[10]="hideForces"

do
    ids.mouseover,ids.nameplate8=enemy,enemy
    IsInInstance=function()return true,"party" end
    UnitExists=function(u)return ids[u]~=nil end
    UnitIsPlayer=function()return false end
    UnitPlayerControlled=function()return secret end
    expect(not N.dungeonNPC(),"private control flag treated as NPC")
    UnitPlayerControlled=function()return false end
    UnitIsPlayer=function()return secret end
    expect(not N.dungeonNPC(),"private player flag treated as NPC")
    UnitIsPlayer=function()return false end
    eq(N.dungeonNPC(),enemy)
    WorldFrame=CreateFrame("Frame","WorldFrame",UIParent)
    local plate=CreateFrame("Frame",nil,WorldFrame)
    plate.namePlateUnitToken="nameplate8"
    local child=CreateFrame("Button",nil,plate)
    local focus=child
    GetMouseFoci=function()return {focus,WorldFrame} end
    C_NamePlate={GetNamePlateForUnit=function()return plate end}
    eq(N.dungeonFocus(enemy),plate)
    for _,key in ipairs({"auraInstanceID","auraIndex","spellID","unit","namePlateUnitToken"}) do
        child[key]=secret
        expect(not N.dungeonFocus(enemy),"restricted focus field "..key)
        child[key]=nil
    end
    focus=CreateFrame("Button",nil,UIParent)
    focus.namePlateUnitToken="nameplate8"
    C_NamePlate.GetNamePlateForUnit=function()end
    expect(not N.dungeonFocus(enemy),"copied nameplate token")
    C_NamePlate=nil
    expect(not N.dungeonFocus(enemy),"legacy UI button accepted as nameplate")
    focus=child;eq(N.dungeonFocus(enemy),plate)
    UNKNOWN,UNKNOWNOBJECT,RETRIEVING_ITEM_INFO,SEARCHING_FOR_ITEMS="unknown","object","loading","searching"
    local title
    UnitName=function(u)if u=="mouseover" then return title end end
    for _,value in ipairs({secret,"   ",UNKNOWN,UNKNOWNOBJECT,RETRIEVING_ITEM_INFO,SEARCHING_FOR_ITEMS}) do
        title=value;expect(not N.dungeonName(),"temporary name accepted")
    end
    title="검은손부대 집행자"
    local s=N.dungeonSubject(t,enemy,plate)
    eq(s.body[1][1],title)
    local calls=0
    pref.ownAuras,pref.hideBuffs=false,false
    C_UnitAuras={GetAuraDataByIndex=function(u,i,filter)
        calls=calls+1
        if u=="nameplate8" and i==1 and filter=="HELPFUL" then return {name="방패",icon=123} end
    end}
    local function refresh()N.unitInfo(s,function()end) end
    refresh();eq(#s.effects,0)
    s.dungeonHover,s.unit=nil,"nameplate8"
    refresh();eq(#s.effects,1);eq(s.effects[1].name,"방패")
    local previous=calls
    for i=1,12 do refresh() end
    eq(calls,previous,"aura list scanned for unchanged token")
    s.unit="mouseover";refresh();eq(#s.effects,0)
    eq(A.metrics.errors,0)
end
unitExtraReport=unitExtraReport..", dungeon focus privacy and public aura handoff"

do
    local old,new="item:451:9:alpha","item:451:9:beta"
    t.owner=UIParent;t.link=nil;surface("GetItemByID",451)
    local a=N.subject(t,"item",{id=451,hyperlink=old})
    local b=N.subject(t,"item",{id=451,hyperlink="|cnIQ4:|H"..new.."|h[장비]|h|r"})
    eq(a.variant,old);eq(b.variant,new);expect(not N.same(a,b))
    expect(N.same(a,N.subject(t,"item",{id=451,hyperlink="item:451"})))
    expect(N.same(a,N.subject(t,"item",{id=451})))
    eq(N.subject(t,"item",{id=451,hyperlink="item:452"}),nil)
    local link,info=new,{id=450,lines={{leftText="이전 장비"},{leftText="이전 수치"}}}
    GetInventoryItemLink=function(_,slot)if slot==1 then return link end end
    C_TooltipInfo.GetInventoryItem=function()return info end
    C_TooltipInfo.GetHyperlink=function()return nil end
    local s={kind="item",link="item:123",id=123,place="INVTYPE_HEAD",started=GetTime()}
    local rows=N.inventory(s)
    eq(rows[1].id,451);expect(rows[1].pending and s.compareRetry);lacks("이전 장비",rows[1][1])
    info.id,info.hyperlink=451,old
    rows=N.inventory(s);expect(rows[1].pending);eq(#rows,1)
    info={id=451,hyperlink=new,lines={{leftText="현재 장비"},{rightText="현재 수치"}}}
    rows=N.inventory(s);eq(rows[1][1],"현재 장비");eq(rows[2][2],"현재 수치")
    s.compareRows=rows
    local lookups=0
    C_TooltipInfo.GetHyperlink=function()lookups=lookups+1 end
    for _,private in ipairs({secret,{id=secret,lines=info.lines},{id=451,hyperlink=secret,lines=info.lines},
        {id=451,lines=secret},{id=451,lines={{leftText=secret}}}}) do
        info=private
        eq(N.inventory(s),nil,"restricted equipment supplied stale rows")
    end
    eq(lookups,0,"queried a second source after a restricted response")
    info=nil;link=old
    rows=N.inventory(s);expect(rows[1].pending);eq(#rows,1)
    s.compareRows=nil;info={id=451,hyperlink=old,lines={{leftText="첫 장비"}}}
    rows=N.inventory(s);eq(rows[1][1],"첫 장비")
    expect(rows[1].pending and s.wornPending and s.compareRetry,"title-only equipment stopped loading")
    s.compareRows=rows;info.lines[2]={leftText="지연된 장비 정보"}
    rows=N.inventory(s);eq(rows[2][1],"지연된 장비 정보");expect(not rows[1].pending)
    link=nil;eq(N.inventory(s),nil)
    C_Container={GetContainerItemInfo=function()return {itemID=451,hyperlink=new,itemName="동일 이름"} end}
    local bag={kind="item",tip=t,owner=UIParent,id=451,link=new,variant=new,bagView=true,
        getter="GetBagItem",arg1=0,arg2=1,started=GetTime(),
        data={id=451,hyperlink=old,lines={{leftText="동일 이름"},{leftText="이전 수치"}}}}
    describe({"동일 이름"})
    C_TooltipInfo.GetBagItem=function()
        return {id=451,hyperlink=new,lines={{leftText="동일 이름"},{leftText="새 수치"}}}
    end
    eq(N.capture(bag),"ok");eq(bag.body[2][1],"새 수치")
end
unitExtraReport=unitExtraReport..", restricted class transition, late NPC title and exact equipped variants"
do
    local mine,party,member=0,0,true
    ids.mouseover="Player-111"
    UnitIsUnit=function(a,b)
        if a=="player" and b=="mouseover" then mine=mine+1 end
        return false
    end
    UnitInParty=function()party=party+1;return member end
    UnitInRaid=function()return nil end
    UnitClass=function()return "사제","PRIEST" end
    pref.partyInspect,pref.hideItemLevel,pref.hideTalent=true,false,false
    local s={kind="unit",unit="mouseover",body={{"파티원",""}},guid=ids.mouseover,started=GetTime()}
    N.active=s
    for i=1,30 do N.unitInfo(s,function()end) end
    eq(mine,30);eq(party,30)
    s.gearLevel,s.levelInfo="71.4","71.4"
    member=false
    N.unitInfo(s,function()end)
    eq(s.gearLevel,nil);eq(s.inspectAt,nil);eq(party,31)
    N.active=nil
end
unitExtraReport=unitExtraReport..", restricted packets and per-refresh party scope"

do
    pref.partyInspect,pref.hideAlways,pref.revealKey=false,"worldUnit","shift"
    pref.hideDistantTalent=false
    t.owner=UIParent;t.token="mouseover";t.link=nil
    UnitName=function()return "시험 유닛" end
    UnitIsPlayer=function()return true end
    CanInspect=function()return true end
    local sent,reads=0,0
    NotifyInspect=function()sent=sent+1 end
    C_PaperDollInfo.GetInspectItemLevel=function()reads=reads+1;return 73.2 end
    for i=1,2 do
        step(1,4)
        ids.mouseover="Player-"..(700+i)
        shift=true;unit("시험 유닛");step(1,.35);eq(sent,i*2-1)
        change("shift",false);expect(N.active.filtered and not N.active.inspection)
        if i==1 then fire("INSPECT_READY",ids.mouseover) end
        step(1,i==1 and .25 or 3.5);eq(reads,i-1);eq(sent,i*2-1)
        change("shift",true);step(1,.1)
        if i==1 then eq(sent,1,"global inspect throttle bypassed on reveal") end
        if i==1 then step(2,1.55) else step(1,.3) end
        eq(sent,i*2);expect(N.active.inspection)
        fire("INSPECT_READY",ids.mouseover);step(1)
        eq(reads,i);has("73.2",visible())
        change("shift",false);change("shift",true);step(1,.1);eq(sent,i*2)
        stop()
    end
    shift=false;pref.hideAlways=false
    eq(A.metrics.errors,0)
end
unitExtraReport=unitExtraReport..", delayed inspect release and same-slot handoff"

do
    t.owner=UIParent
    local stale,queries=0,0
    TooltipUtil={GetDisplayedSpell=function()stale=stale+1;return "이전 주문",99 end}
    GetActionInfo=function(slot)
        queries=queries+1
        if slot==4 then return "spell",227 end
        if slot==5 then return "item",300 end
        if slot==6 then return "macro",9 end
        if slot==7 then return "spell",0,"pet" end
        if slot==8 then return "spell",secret end
        if slot==9 then return "spell",229 end
    end
    local function spell(getter,index,bank,packet)
        surface(getter,index,bank)
        return N.subject(t,"spell",packet or {})
    end
    eq(spell("GetAction",5,nil,{id=215}).id,215)
    eq(spell("GetAction",4,nil,{spellID=secret}),nil)
    eq(spell("GetAction",4,nil,{id=secret}),nil)
    eq(spell("GetAction",secret),nil);eq(queries,0)
    local first=spell("GetAction",4)
    eq(first.id,227);eq(first.slot,4)
    for slot=5,8 do eq(spell("GetAction",slot),nil) end
    local nextSkill=spell("GetAction",9)
    eq(nextSkill.id,229);expect(not N.same(first,nextSkill))
    Enum.SpellBookItemType={Spell=1,Flyout=3}
    C_SpellBook={GetSpellBookItemInfo=function(slot,bank)
        eq(bank,0)
        if slot==8 then return {itemType=3,actionID=1234} end
        return {itemType=1,spellID=slot==7 and 228 or secret,actionID=1234}
    end}
    local book=spell("GetSpellBookItem",7,0)
    eq(book.id,228);eq(book.slot,7);eq(book.arg2,0)
    eq(spell("GetSpellBookItem",7,secret),nil)
    eq(spell("GetSpellBookItem",8,0),nil);eq(spell("GetSpellBookItem",9,0),nil)
    C_SpellBook=nil
    GetSpellBookItemInfo=function(slot,bank)if bank=="spell" then return "SPELL",240 end end
    eq(spell("GetSpellBookItem",7,"spell").id,240)
    eq(spell("GetSpellByID",450,nil,{spellID=455}).id,455)
    eq(spell("GetSpellByID",450,nil,{id=456,spellID=455}).id,456)
    local direct=spell("GetSpellByID",450)
    eq(direct.id,450);eq(stale,0)
    C_Spell.GetSpellInfo=function(id)eq(id,450);return {name="회복",spellID=id} end
    describe({});eq(N.capture(direct),"ok");eq(direct.body[1][1],"회복")
    describe({"회복","본래 설명"});eq(N.capture(direct),"ok");eq(direct.body[2][1],"본래 설명")
    describe({secret});eq(N.capture(direct),"native")
    TooltipUtil=nil;t.GetSpell=function()return "현재 주문",533 end
    eq(spell(nil).id,533);eq(A.metrics.errors,0)
end
unitExtraReport=unitExtraReport..", action and spellbook identities, cold titles and restricted handoff"
