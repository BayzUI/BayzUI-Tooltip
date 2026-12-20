local t=GameTooltip
local A=BayzUI_Tooltip
local function must(yes,why) assert(yes and A.metrics.errors==0,why.." "..(N.lastError or "")) end
local args
function t:GetPrimaryTooltipInfo() return args end
local function at(getter,arg,topic,id,label)
    args={getterName=getter,getterArgs=arg}
    offer(id,{label,"원문"},topic)
end
local function freeze()
    local b=N.card
    return table.concat({b.width,b.height,b.x,b.y,b.shows,b.hides or 0,b.points,b.sizes},":")
end
local function hold(start,msg)
    must(N.card.on and N.card.pool[1].left.on and N.card.edges[1].on and freeze()==start,msg)
end
local function close() t:Hide();step(1);must(not N.pump.on and not N.card.on and not N.active and t:GetAlpha()==1,"release") end
local cases={
    {"GetBagItem",{0,1},1,271625},
    {"GetMerchantItem",{1},1,271625},
    {"GetInventoryItem",{"player",9},1,271625},
    {"GetHyperlink",{"item:271625"},1,271625},
    {"GetItemByID",{271625},1,271625},
    {"GetUnit",{"mouseover"},2,5},
    {"GetSpellByID",{17},3,17},
    {"GetQuestLogItem",{"reward",1},5,116}
}
local checks=0
location=nil;stock=3
t.token="mouseover"
C_MerchantFrame={GetItemInfo=function() return {price=300,stackCount=3} end}
C_Container={GetContainerItemInfo=function() return {stackCount=3} end}
for _,case in ipairs(cases) do
    t.owner={name=case[1]}
    at(case[1],case[2],case[3],case[4],"제목")
    local initial=freeze()
    local ticket=A.Current()
    for i=1,64 do
        if i==3 then describe({"제목","원문","사용 효과 30"}) end
        if i==6 then fighting=true;fire("PLAYER_REGEN_DISABLED") end
        if i==12 then shift=true;fire("MODIFIER_STATE_CHANGED","LSHIFT") end
        if i==16 then
            describe({"제목","원문","사용 효과 30","재사용 30초","세트 효과"})
            fire("BAG_UPDATE_DELAYED")
        end
        if i==25 then fire("PLAYER_EQUIPMENT_CHANGED",9) end
        if i==29 then shift=false;fire("MODIFIER_STATE_CHANGED","LSHIFT") end
        if i==37 then N.look.skin="contrast"; N.dirty=true end
        if i==43 then fighting=false;fire("PLAYER_REGEN_ENABLED") end
        if i==50 then
            local one=N.card.pool[1].left.text
            t:Hide()
            at(case[1],case[2],case[3],case[4],one)
        end
        if i==63 then must(A.Publish(ticket,"action","상태","정상"),"1008ms") end
        step(1,.016)
        hold(initial,case[1].." "..i)
        checks=checks+1
    end
    must(N.card.summary[1].right.text=="정상","late value")
    must(N.card.hides==nil or not N.card.mouse,"mouse")
    close()
    N.look.skin="base"
end
at("GetBagItem",{1,1},1,901,"같은 이름")
local old=A.Current()
at("GetBagItem",{1,2},1,901,"같은 이름")
must(old~=A.Current(),"slot identity")
close()
for i=1,100 do
    at("GetItemByID",{10},1,10,"A")
    local a=A.Current()
    at("GetItemByID",{20},1,20,"B")
    local b=A.Current()
    at("GetItemByID",{10},1,10,"A")
    must(not A.Publish(a,"action","과거","A") and not A.Publish(b,"action","과거","B"),"A-B-A")
    must(A.Publish(A.Current(),"action","현재","A"),"current")
    step(1);must(N.card.summary[1].left.text=="현재","last write")
end
close()
at("GetMerchantItem",{1},1,271625,"판매")
step(1)
local silverCoin="|A:coin-silver:12:12:0:0|a"
local copperCoin="|A:coin-copper:12:12:0:0|a"
must(N.card.summary[1].right.text=="1"..silverCoin.." / 3"..silverCoin,"merchant lot")
must(table.concat(N.record(N.active),"\n"):find("1은 / 3은",1,true),"merchant reader lot")
close()
at("GetBagItem",{1,1},1,271625,"가방")
step(1)
must(N.card.summary[2].right.text:gsub(":10:10:",":12:12:"):find("1"..silverCoin.." 80"..copperCoin.." / 5"..silverCoin.." 40"..copperCoin,1,true),"auction lot")
must(table.concat(N.record(N.active),"\n"):find("1은 80동 / 5은 40동",1,true),"auction reader lot")
local s=N.active
local rect=freeze()
N.prefs.position="game";mx=1300;my=880;step(1)
must(s.opts.position=="cursor" and N.card.width==s.width and N.card.height==s.height,"deferred layout")
close()
N.prefs.position="cursor"
t.owner=owner
at("GetHyperlink",{"item:720"},1,720,"완성된 제목")
RETRIEVING_ITEM_INFO="조회 중"
offer(720,{RETRIEVING_ITEM_INFO});step(1)
must(N.card.pool[1].left.text=="완성된 제목","loading regression")
close()
at("GetItemByID",{700},1,700,"긴 행")
describe({"긴 행",string.rep("상세 정보 ",1000)})
step(1)
must(A.OpenDetails(),"full text binding")
local list=BayzUIFullReadout.pages
must(#list>1 and table.concat(list):find(string.rep("상세 정보 ",999),1,true),"long line content")
BayzUIFullReadout:Hide()
close()
C_Container.GetContainerItemInfo=function() return {itemID=456,itemName="가방 물약",stackCount=3} end
args={getterName="GetBagItem",getterArgs={0,3}}
offer(456,{RETRIEVING_ITEM_INFO})
must(N.card.pool[1].left.text=="가방 물약","cold slot label")
local coldRect=freeze()
describe({"가방 물약","유효기간 60분"})
step(1)

must(N.card.on and N.card.pool[2].left.text=="유효기간 60분","cold body row")
must(freeze()~=coldRect,"cold settle")
local settled=freeze()
step(3);hold(settled,"cold settled once")
t.hasMoney=1;step(1)
must(N.card.summary[1].left.text=="판매","bag price while selling")
t.hasMoney=nil
close()
args={getterName="GetBagItem",getterArgs={0,2}}
offer(457,{RETRIEVING_ITEM_INFO})
must(N.card.pool[1].left.text~= "가방 물약","wrong slot")
describe({"정식 이름"})
step(4,.016)
must(N.card.pool[1].left.text=="정식 이름","silent title update")
step(18,.016)
describe({"갱신된 이름"})
step(50,.016)
must(N.card.pool[1].left.text=="갱신된 이름","same line count, late")
close()
t.hasMoney=true
at("GetSpellByID",{17},3,17,"금액이 붙은 주문")
step(1)
must(not N.active and t:GetAlpha()==1 and not N.card.on,"native money")
t.hasMoney=nil
close()
at("GetItemByID",{138},1,138,"재료")
must(A.Publish(A.Current(),"source","획득처","동일",true),"source input")
must(A.Publish(A.Current(),"extra","획득처","동일"),"extra input")
step(1)
local _,dup=table.concat(N.record(N.active),"\n"):gsub("획득처    동일","")
must(dup==1,"unique rows")
close()

at("GetItemByID",{271625},1,271625,"갱신")
step(1)
local field=N.card.summary[1].right
must(field.on and N.active.sectionsY,"item section")
local toggles=field.hides or 0
for i=1,24 do N.dirty=true;step(1) end
must(field.on and (field.hides or 0)==toggles,"static item summary was hidden")
close()

do
    local oldData,oldCollection=BayzUI_Data,C_TransmogCollection
    local calls,observed=0,nil
    local record={id=411,kind="item",place="INVTYPE_HEAD",link="item:411:0",external={}}
    local function observe(title,value,rank)
        if title=="수집 상태" then
            must(observed==nil and rank==0,"duplicate appearance")
            observed=value
        end
    end
    C_TransmogCollection={
        GetItemInfo=function(link) calls=calls+1;return 33,link=="item:411:0" and 44 or 55 end,
        PlayerHasTransmogItemModifiedAppearance=function(source) return source==44 end
    }
    BayzUI_Data=nil
    N.checkedFacts(record,observe)
    must(observed and observed:find("형상 수집 완료",1,true),"known appearance")
    observed=nil;N.checkedFacts(record,observe)
    must(observed and calls==1,"appearance cache")
    record.link="item:411:1";observed=nil;N.checkedFacts(record,observe)
    must(observed and observed:find("형상 미수집",1,true) and calls==2,"source changed")
    record.link="item:411:2";observed=nil;fighting=true;N.checkedFacts(record,observe)
    must(not observed and calls==2,"no new appearance query during combat")
    fighting=false;C_TransmogCollection.PlayerHasTransmogItemModifiedAppearance=function() return nil end
    N.checkedFacts(record,observe);must(not observed,"unknown appearance")
    BayzUI_Data={PeekVerifiedTooltip=function(_,_,key)
        if key=="collection" then return {verified=true,label="수집 상태",value="확인된 결과"} end
    end}
    N.checkedFacts(record,observe);must(observed=="확인된 결과","verified collection")
    N.prefs.hideOwned=true;observed=nil;N.checkedFacts(record,observe)
    must(not observed,"collection hidden");N.prefs.hideOwned=nil
    BayzUI_Data,C_TransmogCollection=oldData,oldCollection
end
SlashCmdList.BAYZUIREADOUT("stats")
must(table.concat(BayzUIFullReadout.pages):find("1000회",1,true),"bounded timing samples")
BayzUIFullReadout:Hide()
local oldColor=BayzUI_TooltipDB.general.scale
fire("PLAYER_LOGIN")
must(oldColor==1.8 and BayzUI_TooltipDB.general.scale==oldColor and N.prefs==BayzUI_TooltipDB.readerV1,"settings")
report="8 surfaces / "..checks.." stable frames, 100 A-B-A, delayed data, price lots, long reader OK"
