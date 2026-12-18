Enum.TooltipDataLineType={ItemEnchantmentPermanent=15}
login()
local function once(text)
    local all=visible()
    local first,last=all:find(text,1,true)
    expect(first and not all:find(text,last+1,true),"missing or repeated "..text)
end
local function quiet()
    expect(not N.active.detail,"entered the text reader on hover")
    lacks("Alt",visible())
end
do
    local link="item:88:7:0:34"
    location="INVTYPE_WRIST"
    N.prefs.showEnchantInfo=true
    local sockets={}
    C_Item.GetItemGem=function(k,i)
        sockets[#sockets+1]=i
        if i==2 and k==link then return "비취","item:789" end
    end
    local callback=post[1]
    post[1]=function(tip,data)
        data.lines={{leftText="장비"},{type=15,leftText="힘 +4"}}
        callback(tip,data)
    end
    N.sources[88]="시험 몬스터"
    listing(88,260)
    local r=item(88,{"장비","손목","정신력 +3"},link)
    quiet();once("힘 +4");once("비취")
    eq(#sockets,1);eq(sockets[1],2)
    stable(r,25);eq(#sockets,1,"idle socket queries")
    lacks("마법부여 ID",visible());lacks("789",visible())
    push("gear","장비 평가","+2.0")
    eq(rect(),r)
    for _,name in ipairs({"장비 평가","시험 몬스터","아이템 레벨","보유 수량","판매"}) do once(name) end

    has("시세 · ");lacks("시세 · ",visible())
    local all=archived()
    has("마법부여 ID",all);has("7   힘 +4",all)
    has("비취  ID 789",all);quiet()
    stop()
    item(88,{"장비","손목","|cff00ff00마법부여: 힘 +4|r","비취"},link)
    once("힘 +4");once("비취");stop()
    N.prefs.showEnchantInfo=false
    item(88,{"장비","손목","다른 형태"},"item:88:8:0:0")
    lacks("힘 +4",visible());lacks("비취",visible());stop()
    post[1]=callback
    C_Item.GetItemGem=nil
end
do
    local waypoint,stepID,region="계곡 마을",44,17
    C_QuestLog={
        GetQuestDifficultyLevel=function()return 42 end,
        GetSuggestedGroupSize=function()return 4 end,
        GetNextWaypointText=function()return waypoint end,
        GetQuestObjectives=function()return {{text="감시탑 2/3",finished=false}} end,
    }
    C_QuestLine={GetQuestLineInfo=function()
        return {currentQuestLineQuestID=stepID,questLineID=88,questLineName="숲속 이야기"}
    end}
    GetQuestUiMapID=function(id)if id==44 then return 17 end end
    C_Map={GetMapInfo=function()return {mapID=region,name="북쪽 골짜기"} end}
    offer(44,{"오래된 성벽","수행 중"},5,"quest:44")
    quiet();once("감시탑 2/3");once(waypoint);once("숲속 이야기");once("권장 인원")
    lacks("북쪽 골짜기",visible());lacks("연계 ID",visible())
    readall("연계 ID    88")
    local r=rect()
    waypoint=nil;fire("QUEST_LOG_UPDATE");stable(r,1)
    once("북쪽 골짜기");lacks("계곡 마을",visible())
    for _,bad in ipairs({45,secret}) do
        stepID,region=bad,bad;fire("QUEST_LOG_UPDATE");stable(r,1)
        lacks("숲속 이야기",visible());lacks("북쪽 골짜기",visible())
    end
    stop()
    stepID=44
    offer(44,{"오래된 성벽","|cffffcc00감시탑 2/3|r","숲속 이야기"},5,"quest:44")
    once("감시탑 2/3");once("숲속 이야기");stop()
    waypoint="계곡 마을"
    C_QuestLog.GetQuestTagInfo=function()return {tagName="정예"} end
    C_QuestLog.GetQuestObjectives=function()
        return {{text="감시탑 2/3",finished=false},{text="조사 완료",finished=true},
            {text="표본 0/4",finished=false},{text="귀환 0/1",finished=false}}
    end
    offer(44,{"오래된 성벽","수행 중"},5,"quest:44")
    once("감시탑 2/3");once("표본 0/4");once("귀환 0/1");once(waypoint);once("숲속 이야기")
    lacks("조사 완료",visible());readall("퀘스트 레벨");stop()
end
do
    clock=10
    local charges={currentCharges=1,maxCharges=2,cooldownStartTime=10,cooldownDuration=8}
    C_Spell.GetSpellCharges=function()return charges end
    C_Spell.IsSpellUsable=function()return true,false end
    surface("GetAction",4)
    offer(51,{"회복","생명력을 회복합니다."},3,"spell:51")
    quiet();once("1 / 2");once("다음 충전");once("8초")
    local r=rect()
    charges.currentCharges=0;fire("SPELL_UPDATE_CHARGES",51);stable(r,1)
    once("0 / 2");once("재사용");once("8초");lacks("다음 충전",visible())
    charges.currentCharges=secret;fire("SPELL_UPDATE_CHARGES",51);stable(r,1)
    lacks("8초",visible());lacks("충전",visible());stop()

    charges.currentCharges=2
    C_Spell.GetSpellInfo=function(id)return {name="치유",spellID=id,iconID=9} end
    offer(52,{"치유","접촉 기술"},3,"spell:52")
    r=rect();once("2 / 2")
    charges.currentCharges=1;fire("SPELL_UPDATE_CHARGES",52);stable(r,1)
    once("1 / 2");once("다음 충전");once("8초");stop()
    surface()
end
do
    C_MountJournal={
        GetMountInfoByID=function()return "밤하늘",12,55,false,true,nil,nil,nil,nil,nil,false end,
        GetMountInfoExtraByID=function()return nil,"긴 배경 이야기","고원 상인" end,
    }
    offer(22,{"밤하늘","탈것"},10,"mount:22")
    once("고원 상인");lacks("긴 배경 이야기",visible());readall("긴 배경 이야기");stop()
    N.prefs.hideSource=true
    offer(22,{"밤하늘","탈것"},10,"mount:22")
    lacks("고원 상인",visible());stop()
    N.prefs.hideSource=false
    local probes=0
    GetAchievementInfo=function(id)return id,"방문자",5,false,nil,nil,nil,nil,nil,55,"칭호" end
    GetAchievementNumCriteria=function()return 3 end
    GetAchievementCriteriaInfo=function(_,i)probes=probes+1;return "탐험 과제 "..i,nil,i==1 end
    offer(54,{"방문자","탐험"},9,"achievement:54")
    once("1 / 3");once("칭호");lacks("탐험 과제",visible());stop()
    fighting=true;probes=0
    offer(54,{"방문자","탐험"},9,"achievement:54")
    eq(probes,0);once("칭호");stop()
    fighting=false
end
eq(A.metrics.errors,0)
report="hover names and priority, quest chain and map, live charges, sources, achievement summary and explicit reader"
