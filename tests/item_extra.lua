Enum.TooltipDataLineType={ItemEnchantmentPermanent=15}
Enum.TooltipDataType.BattlePet=26
Enum.TooltipDataType.CompanionPet=27
Enum.TooltipDataType.Outfit=28
Enum.TooltipDataType.EnhancedConduit=29
Enum.TooltipDataType.AzeriteEssence=30
CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION="설정을 보려면 클릭하세요."
local logos,lookups=0,0
local expansion=0
EXPANSION_NAME0="기본 게임"
GetExpansionDisplayInfo=function(id)
    logos=logos+1
    eq(id,0)
    return {logo=90811}
end
C_Item.GetItemInfo=function(id)
    return "장비",id,3,42,1,"","",1,"INVTYPE_WRIST",12345,40,1,1,1,expansion
end
C_TransmogCollection={
    GetItemInfo=function()return 921,1430 end,
    PlayerHasTransmogItemModifiedAppearance=function(id)return id==1430 end,
    GetSourceItemID=function(source)lookups=lookups+1;eq(source,1430);return 32 end
}
local canBattle=true
C_PetJournal={GetPetInfoBySpeciesID=function()
    return "친구",911,1,7,"출처","이야기",false,canBattle
end}
login()
local p=N.prefs
p.showIDs=true
do
    local suffix=":777:::::-91::::::12:Player-1234-00ABCDEF:8"
    local token="item:32"..suffix
    for _,prefix in ipairs({"","|cff1144ee","|cnIQ4:"}) do
        local value=prefix.."|H"..token.."|h[원본 장비]|h|r"
        local id,rest=N.itemPayload(value)
        eq(id,32);eq(rest,suffix);eq(N.itemToken(value),token);eq(N.itemLinkID(value),32)
    end
    eq(N.itemLinkID(token),32);eq(N.itemToken("item:3"),"item:3")
    for _,bad in ipairs({"|Hquest:1|h[item:32]|h","item:32x","item:32:1|Hitem:3|h","item:0","foo item:32",secret}) do
        expect(not N.itemLinkID(bad));expect(not N.itemToken(bad))
    end
    local data={hyperlink=token:gsub("ABCDEF","ABCBAB"),lines={{type=15,leftText="제작 효과"}}}
    local shown={kind="item",detail=true,id=32,link=token,data=data}
    p.showEnchantInfo=true
    expect(not N.enchantValue(shown,"777"))
    data.hyperlink="|cnIQ4:|H"..token.."|h[장비]|h"
    eq(N.enchantValue(shown,"777"),"777   제작 효과")
    p.showEnchantInfo=false
end
local r=item(32,{"시험 장비","손목","방어도"},"item:32:777:0")
t.data.lines={{leftText="시험 장비"},{type=30,leftText="보석"},{type=15,leftText="효과 +12",rightText="힘"}}
local lines=t.data.lines
eq(lookups,1)
local record=archived()
has("마법부여 ID",record);has("기본 게임",record);lacks("효과 +12",record);eq(logos,0)
has("1430 / 32",record);lacks("마법부여 ID",visible());lacks("1430 / 32",visible())
stop()
p.showEnchantInfo=true;p.showExpansionIcon=true
local callback=post[1]
post[1]=function(tip,data)data.lines=lines;callback(tip,data)end
logos,lookups=0,0
r=item(32,{"시험 장비","손목","방어도"},"item:32:777:0")
post[1]=callback
stable(r,1)
has("|T90811:16:24|t 기본 게임",visible());has("효과 +12  힘",visible());lacks("777",visible());lacks("보석")
stable(r,120)
eq(logos,1);eq(lookups,1)
readall("777   효과 +12  힘")
p.hideIcon=true
fire("BAG_UPDATE_DELAYED");stable(r,1);lacks("|T90811",visible());readall("기본 게임")
p.hideIcon=false
local s=N.active
s.data.hyperlink="item:32:778:0"
expect(not N.enchantValue(s,"777"))
s.data.hyperlink="item:32:777:0";s.data.lines[3].leftText=secret
expect(not N.enchantValue(s,"777"))
s.data.lines[3].leftText="효과 +12";s.data.lines[3].type=30
expect(not N.enchantValue(s,"777"))
expansion=-3
fire("ITEM_DATA_LOAD_RESULT",32);stable(r,1)
record=archived();lacks("기본 게임",record);lacks("ID -3",record)
stop()
item(33,{"불일치","손목"},"item:33:0")
step(1);record=archived();lacks("형상 출처 / 아이템 ID",record);lacks("형상 수집 완료",record);lacks("마법부여 ID",record);stop()
expansion=0;GetExpansionDisplayInfo=function()return {logo=secret} end
item(32,{"장비","손목"},"item:32:777:0")
step(1);readall("기본 게임");lacks("|T90811",visible())
local retry=0
GetExpansionDisplayInfo=function()retry=retry+1;return {logo=90811} end
for i=1,20 do N.summarize(N.active) end
eq(retry,0,"cold logo polled on every refresh")
step(1,.6);N.summarize(N.active);has("|T90811")
for i=1,20 do N.summarize(N.active) end
eq(retry,1,"warm logo should be cached");stop()
p.showBattlePetLevel=true
offer(37,{"전투 애완동물"},26,"battlepet:37:11:2:199:42:50")
has("애완동물 레벨",visible());has("11",visible());stop()
offer(37,{"다른 종"},26,"battlepet:49:11:2:199:42:50");lacks("애완동물 레벨");stop()
offer(37,{"동료"},27,"battlepet:37:11:2:199:42:50");lacks("애완동물 레벨");stop()
canBattle=false
offer(37,{"동료"},26,"battlepet:37:11:2:199:42:50");lacks("애완동물 레벨");stop()
canBattle=true;p.showBattlePetLevel=false
offer(37,{"전투 애완동물"},26,"battlepet:37:11:2:199:42:50");lacks("애완동물 레벨");stop()

local hint=CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION
local lines={"화폐","이전 설명","|cff11ccdd"..hint.."|r","비슷한 문장 "..hint}
p.hideCurrencyHint=true
offer(7,lines,8,"currency:7");eq(#N.active.body,3);has("이전 설명");has("비슷한 문장");eq(t.lines,4);stop()
offer(7,lines,1,"item:7");eq(#N.active.body,4);stop()
p.hideCurrencyHint=false;offer(7,lines,8,"currency:7");eq(#N.active.body,4);stop()
local purse={currencyID=7,quality=4,quantity=2,maxQuantity=100,totalEarned=91,
    useTotalEarnedForMaxQty=true,quantityEarnedThisWeek=5,maxWeeklyQuantity=40,isAccountWide=true}
C_CurrencyInfo={GetCurrencyInfo=function()return purse end}
offer(7,lines,8,"currency:7");step(1)
eq(N.active.quality,4);has("91 / 100",visible());has("추가 가능    9");lacks("2 / 100");has("5 / 40",visible());readall("계정 전체")
p.hideOwned=true;fire("CURRENCY_DISPLAY_UPDATE",7);step(1)
lacks("누적 획득");lacks("추가 가능");lacks("이번 주");has("계정 전체",visible())
p.hideOwned=false;stop();purse.currencyID=8
offer(7,lines,8,"currency:7");lacks("누적 획득");stop()
GetAchievementInfo=function(id)return id,"외부 업적",5,true,12,9,26,nil,nil,343,"칭호" end
GetAchievementCategory=function()return 24 end
GetCategoryInfo=function(id) if id==24 then return "탐색",25 end return "원정",24 end
GetAchievementNumCriteria=function()return 2 end
local unlocked=false
GetAchievementCriteriaInfo=function(_,i)
    if i==1 then return "첫째",nil,true end
    return "둘째",nil,unlocked,5,12
end
offer(711,{"링크 원문","다른 사람의 결과"},9,"achievement:711")
step(1);record=archived();has("원정 / 탐색",record);has("2026-12-09",record);has("내 달성 조건    1 / 2",record);has("5 / 12",record)
has("다른 사람의 결과",visible());has("칭호",visible());lacks("2026-12-09",visible())
unlocked=secret;fire("ACHIEVEMENT_EARNED",711);step(1)
record=archived();lacks("내 달성 조건",record);lacks("둘째",record);stop()
C_PetJournal.GetPetAbilityListTable=function()return {{abilityID=156},{abilityID=secret},{abilityID=0}} end
C_PetJournal.GetPetAbilityInfo=function(id) if id==156 then return "날갯짓",300 end end
offer(37,{"전투 애완동물"},26,"battlepet:37:11:2:199:42:50");step(1)
eq(N.active.quality,2);readall("날갯짓  156");lacks("날갯짓  156",visible());lacks("애완동물 레벨");stop()
local function link(value,kind)
    surface("GetHyperlink",value)
    offer(nil,{"공개 링크","기존 설명"},kind or 28,value)
    step(1);has("기존 설명");return N.active
end
eq(link("battlepetabil:156:0:0").icon,300);has("애완동물 기술 ID    156");stop()
link("battlepetabil:37");lacks("애완동물 기술 ID");stop()
local mixed=false
C_TransmogCollection.GetSourceInfo=function(id)
    return {sourceID=id,itemID=32,quality=mixed and id==1431 and 4 or 3,isCollected=true}
end
C_TransmogCollection.GetAppearanceSourceInfo=function()return {icon=655} end
C_TransmogCollection.GetIllusionInfo=function()return {icon=811,isCollected=false} end
C_TransmogCollection.GetIllusionStrings=function()return "빛","|cff00ff66|Htransmogillusion:41|h[빛]|h|r","보상" end
local a=link("transmogappearance:1430");eq(a.icon,655);eq(a.quality,3);has("1430 / 32");stop()
surface("GetHyperlink","|Htransmogappearance:1430|h[item:1430]|h")
offer(1430,{"형상","이름"},1,"|Htransmogappearance:1430|h[item:1430]|h")
step(1);expect(N.active.special);has("1430 / 32");lacks("판매");stop()
a=link("transmogillusion:41");eq(a.icon,811);eq(a.linkTint[2],1);has("환영 ID    41");stop()
a=link("transmogillusion:42");expect(not a.linkTint);lacks("환영 ID");stop()
C_TransmogSets={
    GetSetInfo=function(id)return {setID=id,name="새벽",collected=false} end,
    GetSetPrimaryAppearances=function()return {{appearanceID=1430,collected=true},{appearanceID=1431,collected=false}} end}
a=link("transmogset:72");eq(a.quality,3);has("형상 세트 ID    72");has("1 / 2");stop()
mixed=true
a=link("transmogset:72");expect(not a.quality);stop()
local active=true
C_MythicPlus={IsMythicPlusActive=function()return active end,
    GetRewardLevelForDifficultyLevel=function(level)if level==7 then return 155,144 end end}
C_ChallengeMode={GetMapUIInfo=function()return "예시",45,1507,177 end,
    GetAffixInfo=function(id)if id==29 then return "시험 속성","설명" end end}
link("keystone:300:45:7:29");has("예시  +7",visible());has("25:07",visible());readall("주간 보상 레벨    155")
has("완료 144",visible());has("주간 155",visible());has("시험 속성",visible());stop()
link("keystone:300:77:7:29");lacks("25:07");stop()
active=false;link("keystone:300:45:7:29");lacks("쐐기돌");stop()
local tier=2
C_Soulbinds={GetConduitHyperlink=function()return "conduit:34:2" end,
    GetConduitSpellID=function()return 51 end,GetConduitQuality=function()return 4 end,
    GetConduitCollectionData=function()return {conduitID=34,conduitRank=tier,conduitItemLevel=52}end}
a=link("conduit:34:2",29);eq(a.quality,4);has("도관 아이템 레벨    52");has("도관 ID    34");stop()
tier=3;link("conduit:34:2",29);lacks("도관 아이템 레벨");stop()
link("conduit:34:5",29);lacks("도관 ID");stop()
C_AzeriteEssence={GetEssenceHyperlink=function()return "|cff0055ee|Hazessence:44:3|h[정수]|h|r" end,
    GetEssenceInfo=function()return {ID=44,icon=606}end}
a=link("azessence:44:3",30);eq(a.icon,606);eq(a.linkTint[1],0);has("정수 ID    44");stop()
fighting=true;link("azessence:44:3",30);lacks("정수 ID");stop();fighting=false
p.showIDs=false;link("transmogillusion:41");lacks("환영 ID");stop();p.showIDs=true
surface()
C_Spell.GetMawPowerLinkBySpellID=function()return "mawpower:13" end
C_Spell.GetMawPowerRarityInfoBySpellID=function()return 2,"rarity" end
offer(31,{"주문"},3,"mawpower:13");has("나락 능력 ID    13");stop()
offer(31,{"주문"},3,"mawpower:14");lacks("나락 능력 ID");stop()
offer(31,{"주문"},3,"spell:31");lacks("나락 능력 ID");stop()
Enum.TooltipDataLineType.RuneforgeLegendaryPowerDescription=10
C_LegendaryCrafting={GetRuneforgePowerInfo=function()return {name="힘",runeforgePowerID=543} end}
LEGENDARY_ORANGE_COLOR={r=1,g=.45,b=0}
owner.GetPowerID=function()return 543 end
offer(31,{"주문"},3,"spell:31");lacks("룬벼리기 능력 ID")
t.data.lines={{type=10,leftText="힘"}}
fire("SPELL_UPDATE_USABLE");step(1);has("룬벼리기 능력 ID    543");eq(N.active.linkTint[1],1);stop()
owner.GetPowerID=nil
local function glyph(getter,arg)
    surface(getter,arg,1)
    offer(nil,{"검증 문양","기존 설명"},28,"glyph:0:333")
    step(1);has("기존 설명")
end
glyph("GetHyperlink","glyph:0:333");lacks("문양 ID");stop()
local returned,title=333,"검증 문양"
C_GlyphInfo={GetGlyphInfoByID=function(id)
    if id==333 then return title,1,true,990,811,"|Hglyph:0:"..returned.."|h[검증 문양]|h" end
end}
glyph("GetHyperlink","glyph:0:333");has("문양 ID    333");readall("주문 ID    811");eq(N.active.icon,990);stop()
returned=444;glyph("GetGlyphByID",333);lacks("문양 ID");stop()
returned=333;title="다른 문양";glyph("GetGlyphByID",333);lacks("문양 ID");stop()
title="검증 문양"
glyph("GetGlyph",2);lacks("문양 ID");stop()
local socket=333
GetGlyphSocketInfo=function(index,group)
    if index==2 and group==1 then return true,1,2,811,990,socket end
end
glyph("GetGlyph",2);has("문양 ID    333");stop()
socket=secret;glyph("GetGlyph",2);lacks("문양 ID");stop()
socket=444;glyph("GetGlyph",2);lacks("문양 ID");stop()
fighting=true;glyph("GetGlyphByID",333);lacks("문양 ID");stop()
fighting=false

local cases={}
local keyLink="keystone:300:45:7:29"
cases[325]=function()
    active=true
    p.hideKeyReward=true
    link(keyLink);record=archived();lacks("주간 보상 레벨",record);lacks("완료 보상 레벨",record)
    lacks("보상 레벨",visible());has("25:07",visible());stop()
    p.hideKeyReward=false;p.hideItemLevel=true
    link(keyLink);record=archived();has("주간 보상 레벨    155",record);has("완료 보상 레벨    144",record)
    has("완료 144",visible());has("주간 155",visible());stop()
    p.hideItemLevel=false
end
cases[326]=function()
    p.hideKeyTime=true;link(keyLink);lacks("25:07");has("시험 속성");stop()
    p.hideKeyTime=false
    C_Item.IsItemKeystoneByID=function(id)return id==300 end
    C_MythicPlus.GetOwnedKeystoneLevel=function()return 7 end
    C_MythicPlus.GetOwnedKeystoneChallengeMapID=function()return 45 end
    local bags=C_Container
    C_Container={GetContainerItemInfo=function()return {itemID=300,hyperlink="item:300:7"} end}
    surface("GetBagItem",0,2)
    item(300,{"실제 열쇠","설명"},"item:300:7");has("25:07");lacks("시험 속성");stop()
    item(300,{"다른 열쇠","설명"},"item:300:1");lacks("25:07");stop()
    local calls=0
    C_Item.IsItemKeystoneByID=function()calls=calls+1;return false end
    item(301,{"일반 물품","설명"},"item:301:7")
    for i=1,10 do N.summarize(N.active) end
    eq(calls,1);lacks("25:07");stop()
    C_Container=bags;C_Item.IsItemKeystoneByID=nil
end
cases[327]=function()
    local calls=0
    C_ChallengeMode.GetAffixInfo=function(id)
        calls=calls+1
        if id==29 then return "시험 속성","속성 설명",655 end
    end
    p.hideKeyAffix=true;link(keyLink);lacks("시험 속성");eq(calls,0);stop()
    p.hideKeyAffix=false;link(keyLink..":29:0:0:31");readall("|T655:14:14|t 시험 속성  속성 설명")
    has("|T655:14:14|t 시험 속성",visible());lacks("속성 설명",visible());stop()
    p.hideIcon=true;link(keyLink);record=archived();has("속성 설명",record);lacks("|T655",record);stop();p.hideIcon=false
end
cases[328]=function()
    p.rewriteKeystone=true
    local card=link(keyLink)
    eq(card.body[1][2],"");eq(card.body[2][2],"")
    eq(card.faceBody[1][2],"제한 25:07");eq(card.faceBody[2][2],"완료 144  주간 155")
    has("제한 25:07",visible());has("주간 155",visible())
    local frame=rect()
    local view,header=card.faceBody,card.faceBody[1]
    N.summarize(card)
    expect(card.faceBody==view and card.faceBody[1]==header)
    card.body[2][2]="원래 정보"
    N.summarize(card)
    eq(card.faceBody[2][2],"원래 정보")
    p.rewriteKeystone=false;N.summarize(card);expect(not card.faceBody)
    eq(rect(),frame);stop()
end
cases[333]=function()
    surface()
    p.noMawID=true;offer(31,{"주문"},3,"mawpower:13")
    expect(N.active.special);lacks("나락 능력 ID");stop()
    p.noMawID=false;offer(31,{"주문"},3,"mawpower:13");has("나락 능력 ID    13");stop()
    C_Spell.GetMawPowerRarityInfoBySpellID=function()return 2,secret end
    offer(31,{"주문"},3,"mawpower:13");lacks("나락 능력 ID");stop()
end
cases[339]=function()
    socket=333
    C_Spell.GetSpellSubtext=function(id)if id==811 then return "2레벨" end end
    p.noGlyphID=true;glyph("GetGlyph",2);lacks("문양 ID");readall("주문 ID    811  2레벨")
    eq(N.active.icon,990);stop()
    p.noGlyphID=false;glyph("GetGlyphByID",333);has("문양 ID    333");stop()
    p.showIDs=false;glyph("GetGlyph",2);lacks("문양 ID");lacks("주문 ID",archived());eq(N.active.icon,990);stop()
    p.showIDs=true;C_Spell.GetSpellSubtext=nil
end
cases[351]=function()
    local petLink="|cff1155aa|HbattlePetAbil:157:1234:66:77|h[눈보라]|h|r"
    C_PetBattles={GetAbilityInfoByID=function(id)return 157,"눈보라",666 end}
    local name,file=N.petAbility(157)
    eq(name,"눈보라");eq(file,666)
    local card=link(petLink)
    eq(card.icon,666);eq(card.linkTint[2],85/255);has("애완동물 기술 ID    157");stop()
    link("battlePetAbil:157:wrong");lacks("애완동물 기술 ID");stop()
    surface("GetHyperlink",petLink);offer(nil,{"다른 기술"},28,"battlePetAbil:156:0");step(1)
    lacks("애완동물 기술 ID");stop()
    surface("GetHyperlink",petLink);offer(nil,{"비공개 기술"},28,secret);step(1)
    lacks("애완동물 기술 ID");stop()
    p.noPetAbilityID=true
    eq(link(petLink).icon,666);lacks("애완동물 기술 ID");stop()
    local pane={kind="text",petAbilityID=157}
    local count=0
    local function show(label,value)
        count=count+1;eq(label,"애완동물 기술 ID");eq(value,157)
    end
    expect(N.specialLink(pane,show));eq(count,0);eq(pane.icon,666)
    surface();offer(37,{"전투 애완동물"},26,"battlepet:37:11:2:199:42:50")
    lacks("애완동물 기술 ID");stop()
    p.noPetAbilityID=false
    expect(N.specialLink(pane,show));eq(count,1)
    pane.petAbilityID=158;N.specialLink(pane,show);eq(count,1);expect(not pane.icon)
    expect(not N.petAbility(secret));fighting=true;expect(not N.petAbility(157));fighting=false
end
local function wardrobePane(kind,id)
    local pane={kind="text",wardrobeKind=kind,wardrobeID=id}
    local rows={}
    local function show(label,value)rows[label]=value end
    expect(N.specialLink(pane,show));expect(pane.special)
    return pane,rows
end
cases[352]=function()
    local art=C_TransmogCollection.GetAppearanceSourceInfo
    local original=C_Item.GetItemInfo
    C_Item.GetItemInfo=function(key)return "장비",key,5,1,1,"","",1,"",422 end
    C_TransmogCollection.GetAppearanceSourceInfo=function()return {icon=254,itemLink="item:32:66"} end
    local card=link("transmogappearance:1430")
    eq(card.quality,5);eq(card.icon,422);stop()
    p.noAppearanceBorder=true
    C_TransmogCollection.GetAppearanceSourceInfo=function()return 1,2,3,254,nil,"item:32:66" end
    card=link("transmogappearance:1430");expect(not card.quality);has("1430 / 32");stop()
    p.noAppearanceBorder=false
    local pane=wardrobePane("transmogappearance",1430);eq(pane.quality,5)
    C_Item.GetItemInfo=function()return "다른 변형","item:32:909",5,1,1,"","",1,"",422 end
    pane=wardrobePane("transmogappearance",1430);eq(pane.quality,3);eq(pane.icon,254)
    C_TransmogCollection.GetAppearanceSourceInfo=function()return {icon=254,itemLink="item:999"} end
    card=link("transmogappearance:1430");expect(not card.quality);lacks("형상 출처");stop()
    C_TransmogCollection.GetAppearanceSourceInfo=art;C_Item.GetItemInfo=original
end
cases[353]=function()
    p.noAppearanceID=true
    local card=link("transmogappearance:1430");eq(card.quality,3);lacks("1430 / 32");stop()
    surface();item(32,{"장비","내용"},"item:32:777:0");lacks("형상 출처",archived());stop()
    p.noAppearanceID=false
    item(32,{"장비","내용"},"item:32:777:0");readall("1430 / 32");lacks("1430 / 32",visible());stop()
    local _,rows=wardrobePane("transmogappearance",1430)
    eq(rows["형상 출처 / 아이템 ID"],"1430 / 32")
end
cases[354]=function()
    p.noIllusionBorder=true
    local card=link("transmogillusion:41");expect(not card.linkTint);has("환영 ID");stop()
    p.noIllusionBorder=false
    local pane=wardrobePane("transmogillusion",41)
    eq(pane.linkTint[3],102/255);eq(pane.icon,811)
end
cases[355]=function()
    p.noIllusionID=true
    local card=link("transmogillusion:41");eq(card.linkTint[2],1);lacks("환영 ID");has("보상");stop()
    p.noIllusionID=false
    local _,rows=wardrobePane("transmogillusion",41);eq(rows["환영 ID"],41)
end
cases[356]=function()
    local palette=ITEM_QUALITY_COLORS
    ITEM_QUALITY_COLORS={[4]={r=.5,g=.3,b=1}}
    local pane,rows=wardrobePane("transmogset",72)
    eq(rows["형상 수집"],"1 / 2");eq(pane.icon,655);eq(pane.linkTint[1],.5);expect(not pane.quality)
    p.noWardrobeSetBorder=true
    local card=link("transmogset:72");expect(not card.linkTint and not card.quality);has("1 / 2");stop()
    p.noWardrobeSetBorder=false
    local source=C_TransmogCollection.GetSourceInfo
    C_TransmogCollection.GetSourceInfo=function(id)if id==1430 then return source(id) end end
    card=link("transmogset:72");expect(not card.linkTint and not card.quality);has("1 / 2");stop()
    C_TransmogCollection.GetSourceInfo=source;ITEM_QUALITY_COLORS=palette
end
cases[357]=function()
    p.noWardrobeSetID=true
    local collection=C_TransmogCollection
    C_TransmogCollection=nil
    link("transmogset:72");lacks("형상 세트 ID");has("1 / 2");stop()
    p.noWardrobeSetID=false;p.hideOwned=true
    link("transmogset:72");has("형상 세트 ID    72");lacks("1 / 2");stop()
    p.hideOwned=false;C_TransmogCollection=collection
end
local function typed(getter,id,rank,ref,kind,line)
    surface(getter,id,rank)
    offer(nil,{"게시 자료",line or "기본 설명"},kind,ref)
    step(1)
    return N.active
end
cases[358]=function()
    tier=2
    local card=typed("GetEnhancedConduit",34,2,"conduit:34:2",29)
    eq(card.quality,4);eq(card.icon,134400);has("도관 ID    34");stop()
    p.noConduitBorder=true
    card=typed("GetConduit",34,2,"conduit:34:2",29)
    expect(not card.quality and not card.linkTint);has("도관 ID");stop()
    p.noConduitBorder=false
    card=typed("GetEnhancedConduit",34,2,"conduit:34:3",29)
    expect(not card.quality);lacks("도관 ID");stop()
end
cases[359]=function()
    p.hideConduitLevel=true
    link("conduit:34:2",29);lacks("도관 아이템 레벨");has("도관 ID");stop()
    p.hideConduitLevel=false
    ITEM_LEVEL="아이템 레벨 %d"
    typed("GetConduit",34,2,"conduit:34:2",29,"|cff11ddff아이템 레벨 52|r")
    lacks("도관 아이템 레벨");has("아이템 레벨 52");stop()
    ITEM_LEVEL=nil
    p.hideItemLevel=true
    link("conduit:34:2",29);has("도관 아이템 레벨    52");stop()
    p.hideItemLevel=false
end
cases[360]=function()
    p.noConduitID=true
    typed("GetConduit",34,2,"conduit:34:2",29);lacks("도관 ID");has("도관 아이템 레벨");stop()
    p.noConduitID=false
    typed("GetConduit",35,2,"conduit:34:2",29);lacks("도관 ID");stop()
    link("conduit:34:2",29);has("도관 ID    34");stop()
end
cases[361]=function()
    p.noEssenceBorder=true
    local card=typed("GetAzeriteEssence",44,nil,"azessence:44:3",30)
    expect(not card.linkTint and not card.quality);has("정수 ID    44");stop()
    p.noEssenceBorder=false
    card=typed("GetAzeriteEssence",44,3,"azessence:44:3",30)
    eq(card.linkTint[2],85/255);stop()
    local palette,original=ITEM_QUALITY_COLORS,C_AzeriteEssence.GetEssenceHyperlink
    ITEM_QUALITY_COLORS={[4]={r=.8,g=.3,b=1}}
    C_AzeriteEssence.GetEssenceHyperlink=function()return "azessence:44:3" end
    card=link("azessence:44:3",30);eq(card.quality,4);stop()
    C_AzeriteEssence.GetEssenceHyperlink=original;ITEM_QUALITY_COLORS=palette
end
cases[362]=function()
    local open=true
    C_AzeriteEssence.GetMilestones=function()return {{slot=0,ID=17,unlocked=open}} end
    C_AzeriteEssence.GetMilestoneEssence=function(id)if id==17 then return 44 end end
    p.noEssenceID=true
    local card=typed("GetAzeriteEssenceSlot",0,nil,"azessence:44:3",30)
    eq(card.icon,606);lacks("정수 ID");stop()
    p.noEssenceID=false
    typed("GetAzeriteEssenceSlot",0,nil,"azessence:44:3",30);has("정수 ID    44");stop()
    local original=C_AzeriteEssence.GetEssenceInfo
    C_AzeriteEssence.GetEssenceInfo=function()return {ID=44,icon=606,rank=1} end
    typed("GetAzeriteEssenceSlot",0,nil,"azessence:44:3",30);lacks("정수 ID");stop()
    C_AzeriteEssence.GetEssenceInfo=original
    open=false
    typed("GetAzeriteEssenceSlot",0,nil,"azessence:44:3",30);lacks("정수 ID");stop()
    open=secret
    typed("GetAzeriteEssenceSlot",0,nil,"azessence:44:3",30);lacks("정수 ID");stop()
end
local function powerPane(titleText,id)
    local pane={kind="text",body={{titleText,""}},owner=owner,runeforgeID=id}
    local rows={}
    N.specialLink(pane,function(label,value)rows[label]=value end)
    return pane,rows
end
cases[363]=function()
    owner.GetPowerID=function()return 543 end
    C_LegendaryCrafting.GetRuneforgePowerInfo=function()
        return {name="힘",iconFileID=337,runeforgePowerID=543}
    end
    p.noRuneforgeBorder=true
    local pane,rows=powerPane("힘",543)
    expect(pane.special and not pane.linkTint);eq(pane.icon,337);eq(rows["룬벼리기 능력 ID"],543)
    p.noRuneforgeBorder=false
    pane=powerPane("|cffff8811힘|r",543)
    eq(pane.linkTint[2],.45)
    pane=powerPane("다른 주문",543);expect(not pane.special)
    pane=powerPane("힘",544);expect(not pane.special)
    pane=powerPane("힘",secret);expect(not pane.special)
    owner.IsProtected=function()return true end
    pane=powerPane("힘",543);expect(not pane.special);owner.IsProtected=nil
end
cases[364]=function()
    p.noRuneforgeID=true
    local pane,rows=powerPane("힘",543)
    expect(not rows["룬벼리기 능력 ID"]);eq(pane.linkTint[1],1)
    surface();offer(31,{"주문"},3,"spell:31")
    t.data.lines={{type=10,leftText="힘"}}
    fire("SPELL_UPDATE_USABLE");step(1);lacks("룬벼리기 능력 ID");eq(N.active.linkTint[1],1);stop()
    p.noRuneforgeID=false
    pane,rows=powerPane("힘",543);eq(rows["룬벼리기 능력 ID"],543)
    fighting=true;pane,rows=powerPane("힘",543);expect(not pane.special);fighting=false
    owner.GetPowerID=function()return secret end
    pane=powerPane("힘",543);expect(not pane.special)
    owner.GetPowerID=nil
end
local total=0
itemCoverage={}
for id=325,364 do
    if cases[id] then
        local ok,why=pcall(cases[id])
        expect(ok,"#"..id.." "..tostring(why))
        itemCoverage[id]=true
        total=total+1
    end
end
eq(total,20)

surface()
UnitGUID=function()return "Creature-0-1-2-3-90123-00001" end
unit();step(1);eq(N.active.id,90123);N.dirty=nil
GetNumLootItems=function()return 3 end
GetLootSlotLink=function(i)
    if i==1 then return "item:90123" end
    if i==2 then return "|Hspell:221|h[item:20]|h" end
    return "|cnIQ4:|Hitem:234:0|h[보상]|h|r"
end
GetRealZoneText=function()return "소굴" end
N.observe("LOOT_READY")
expect(not N.dirty);expect(not N.sources[20]);has("소굴",N.sources[234]);has("소굴",N.sources[90123])
local old=UnitGUID
BayzUI_Data={PeekVerifiedTooltip=function(kind,id,key)
    if key=="npc" then return {verified=true,label="개체",value="확인된 몬스터"} end
end}
N.summarize(N.active);has("확인된 몬스터")
UnitGUID=function()return "Creature-0-1-2-3-90124-00002" end
N.checkedFacts(N.active,function()error("stale NPC observation") end)
UnitGUID=old;stop()
surface();item(90123);step(1);N.dirty=nil
N.observe("LOOT_READY");expect(not N.dirty,"unchanged source dirtied the item")
GetRealZoneText=function()return "두 번째 장소" end
N.observe("LOOT_READY");expect(N.dirty);stop()
eq(A.metrics.errors,0)
report="20 isolated item switches plus optional links, inactive APIs, collection identity, achievement progress, pet abilities and currency limits OK"
