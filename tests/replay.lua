local tip=GameTooltip
local api=BayzUI_Tooltip
local function check(ok,where)
    if not ok or api.metrics.errors>0 then error((where or "failure").." "..(N.lastError or ""),2) end
end
fire("ADDON_LOADED","BayzUI-Tooltip")
fire("PLAYER_LOGIN")
check(post[1] and api.ShowDelay()==0,"startup")
check(N.account.general.scale==1.8 and N.account.general.hoverDelay==1.2,"legacy intact")
local function after()
    tip:Hide();step(1)
    check(not N.active and not N.pump.on and not N.card.on and tip:GetAlpha()==1,"restore")
end
local function rect()
    local b=N.card
    return table.concat({b:GetWidth(),b:GetHeight(),b.x,b.y,b.hides or 0,b.sizes,b.points},":")
end
local item=271625
offer(item,{"● 물약","○ 희귀"})
local card=N.card
check(card and card.on and not card.mouse and card.pool[1].left.text=="물약","first paint")
check(card.pool[2].left.text=="희귀","no list marker")
local g=rect()
local ticket=api.Current()
local function fixed(where)
    check(rect()==g and tip:GetAlpha()==0 and card.on and card.edges[1].on,where)
end
step(3,.016)
describe({"물약","희귀","사용 효과 "..string.rep("회복 ",20)})
step(1)
fixed("48ms")
step(12,.016)
describe({"물약","희귀","사용 효과 체력 회복","재사용 25초"})
step(1)
fixed("256ms")
check(api.Publish(ticket,"source","획득처","현재 상인",true),"source")
check(not api.Publish(ticket,"gear","비교","미확인",false),"untrusted")
step(1)
fixed("provider")
check(api.Publish(ticket,"gear","공격","26.5점  +7.5점  1위",true),"trusted")
step(1)
check(card.summary[1].right.text:find("26.5",1,true),"gear")
tip:Hide()
offer(item,{"물약","희귀","사용 효과 체력 회복","재사용 25초"})
step(1)
fixed("synchronous hide refill")
check(api.Current()==ticket,"same ticket")
alt=true; fire("MODIFIER_STATE_CHANGED","LALT");step(1);fixed("alt")
check(not N.active.compare and not N.active.detail and not (card.hint.text or ""):find("Alt",1,true),"hover only")
alt=false;fire("MODIFIER_STATE_CHANGED","LALT");step(1);fixed("alt release")
local original=api.Current()
offer(233,{"다른 링크"});step(1);offer(item,{"물약"});step(1)
check(api.Current()~=original and not api.Publish(original,"gear","과거","1위",true),"stale A B A")
offer(item,{"고정 부위"},1,"item:271625:2")
local enchant=api.Current()
offer(item,{"고정 부위"},1,"item:271625:3")
check(api.Current()~=enchant,"different enchant")
local current=api.Current()
tip.owner={}
offer(item,{"새 주인"},1,"item:271625:3")
check(current~=api.Current(),"different owner")
after()
check(not api.Publish(current,"price","가격","늦은 회신"),"closed reply")
if mode~="minimal" then
    offer(11,{"비밀 주문",secret},3)
    step(1)
    check(not N.active and tip:GetAlpha()==1,"secret native")
    after()
end
tip.protected=true;offer(23,{"보호된 창"});step(1)
check(tip:GetAlpha()==1 and not N.active,"protected")
tip.protected=false;after()
tip.blocked=true;offer(24,{"금지"});step(1)
check(tip:GetAlpha()==1 and not N.active,"forbidden")
tip.blocked=false;after()
tip:SetAlpha(.76)
offer(22,{"외부 스킨"});step(1)
check(not N.active and tip:GetAlpha()==.76,"foreign")
tip:SetAlpha(1);after()
local small=CreateFrame("GameTooltip");post[1](small,{id=1});check(not N.active,"scanner excluded")
local list={"긴 링크"}
for j=1,55 do list[j+1]="원문 "..j end
offer(item,list);step(1)
check(api.OpenDetails() and BayzUIFullReadout.on,"all text")
local full=BayzUIFullReadout
check(table.concat(full.pages):find("원문 55",1,true),"all lines")
full:dispatch("OnGamePadButtonDown","PADRSHOULDER")
check(full.index==2,"page")
full:dispatch("OnGamePadButtonDown","PAD2")
check(not full.on and not full.data,"reader release")
after()
SlashCmdList.BAYZUIREADOUT("")
local win=BayzUIReadoutPreferences
check(win and win.on and win.pad,"options")
win:dispatch("OnGamePadButtonDown","PADDDOWN")
win:dispatch("OnGamePadButtonDown","PAD1")
check(N.look.skin=="compact","skin")
fighting=true;fire("PLAYER_REGEN_DISABLED");check(not win.pad,"combat input")
fighting=false;fire("PLAYER_REGEN_ENABLED");check(win.pad,"pad recovery")
fire("GAME_PAD_ACTIVE_CHANGED",false);check(not win.pad,"device lost")
win:dispatch("OnGamePadButtonDown","PAD1");check(not N.prefs.disabled,"disconnect while pressed")
fire("GAME_PAD_ACTIVE_CHANGED",true);check(win.pad and not N.prefs.disabled,"no delayed action")
win:dispatch("OnGamePadButtonDown","PAD2");check(not win.on,"pad back")
if mode=="normal" then
    local calls=0
    local fetched=false
    local waits=0
    api.RegisterProvider({id="wait",kinds="item",slot="price",rows=function(ctx)
        if ctx.id~=989 then return end
        waits=waits+1
        if not fetched then return api.Provider.PENDING end
        return {{text="판매",right="123"}}
    end})
    offer(989,{"정보"});step(1)
    g=rect();fetched=true;step(11);fixed("late status")
    check(N.active.slots.price and waits==2,"pending provider")
    after()
    function GetNumLootItems() return 1 end
    function GetLootSlotLink() return "item:283" end
    function GetRealZoneText() return "던전" end
    fire("LOOT_READY")
    offer(283,{"전리품"});step(1)
    check(card.summary[1].right.text=="전리품 · 던전","real observation")
    after()
    for j=1,300 do
        GetLootSlotLink=function() return "item:"..(j+9000) end
        fire("LOOT_READY")
    end
    local n=0;for id in pairs(N.sources) do n=n+1 end
    check(n==256 and not N.sources[283],"source cache limit")
    local q=0
    BayzUI_Data={PeekVerifiedTooltip=function(kind,id,k)
        if k=="source" then return {verified=false,label="획득처",value="미확인"} end
    end}
    BayzUI_BestGear={PeekTooltipComparison=function(link)
        q=q+1
        return {verified=true,spec="방어",score=30,delta=8,rank=1,rankingComplete=false}
    end}
    location="INVTYPE_WRIST"
    offer(312,{"손목띠"});step(1)
    check(q>0 and card.summary[1].right.text=="30.0  +8.0","no premature rank")
    check(not table.concat(N.record(N.active)):find("미확인",1,true),"unknown hidden")
    BayzUI_Data=nil;BayzUI_BestGear=nil;location=nil;after()
    offer(312,{"손목띠","힘 5","세트 효과"})
    step(1);g=rect()
    offer(312,{"손목띠","힘 5"});step(1);fixed("partial refill")
    check(card.pool[3].left.on and card.pool[3].left.text=="세트 효과","partial native body")
    after()
    api.RegisterProvider({id="storage",slot="bagstorage",kinds="item",rows=function(ctx)
        calls=calls+1;return {{text="길드",right="창고"}}
    end})
    offer(item,{"재료"});check(calls==0,"no provider on first line");step(1)
    check(calls==1 and api.Provider.Draws("bagstorage","item"),"storage")
    stock=2;fighting=true;fire("PLAYER_REGEN_DISABLED");fire("BAG_UPDATE_DELAYED");step(1)
    check(card.summary[1].right.text:find("가방 2",1,true),"bag combat")
    after()
    tip.token="mouseover";cast="회복"
    offer(2,{"달빛"},2);step(1)
    check(card.summary[1].right.text=="회복","cast")
    cast=nil;hp=120;fire("UNIT_HEALTH","mouseover");fire("UNIT_SPELLCAST_STOP","mouseover");step(1)
    check(math.abs(N.active.vital-.2)<.001 and card.summary[1].right.text=="파수꾼","unit change")
    guid="Player-222";step(1);check(not N.active,"unit recycled")
    after()
    offer(14,{"회복"},3);step(1);usable=true;fire("SPELL_UPDATE_USABLE");step(1)
    check(card.summary[1].right.text=="가능","spell usability")
    after()
    C_QuestLog={GetQuestObjectives=function() return {{text="사과 2 / 3",finished=false}} end}
    offer(116,{"퀘스트"},5);step(1)
    check(card.summary[1].right.text=="사과 2 / 3","quest")
    after();fighting=false;fire("PLAYER_REGEN_ENABLED")
    C_UnitAuras={GetAuraDataByIndex=function(u,i) return {spellId=64,sourceUnit="mouseover",applications=3} end}
    function tip:GetPrimaryTooltipInfo() return {getterName="GetUnitBuff",getterArgs={"player",4}} end
    offer(64,{"힘"},4);step(1)
    check(card.summary[1].right.text=="달빛 별" and card.summary[2].right.text=="3","aura")
    after();tip.GetPrimaryTooltipInfo=nil
    function CanSendAuctionQuery() return true,true end
    function QueryAuctionItems() end
    function GetNumAuctionItems() return 2 end
    function GetAuctionItemInfo(_,i) return "제목",nil,2,nil,nil,nil,1,nil,i*100,nil,nil,nil,nil,nil,nil,nil,421,true end
    fire("AUCTION_HOUSE_SHOW")
    check(api:BeginAuctionHousePriceScan(true),"start auction")
    fire("AUCTION_ITEM_LIST_UPDATE");step(2)
    check(N.account.auctionPrices[421]==50 and N.account.auctionQuantities[421]==4,"auction unit price")
    fire("AUCTION_HOUSE_CLOSED")
end
cold=true;offer(131,{"이름만"});step(1);g=rect()
cold=false;fire("ITEM_DATA_LOAD_RESULT",131);step(1);fixed("cold data")
after()
location="INVTYPE_WRIST"
offer(222,{"손목띠","힘 6"});step(1);g=rect()
for i=1,100 do
    shift=true;fire("MODIFIER_STATE_CHANGED","LSHIFT");step(1)
    if mode~="minimal" then check(N.active.compare and N.active.compare.on,"equipped") end
    fixed("compare")
    if mode=="normal" then
        ShoppingTooltip1=ShoppingTooltip1 or CreateFrame("GameTooltip")
        ShoppingTooltip1:Show();step(1)
        check(not N.active.compare and ShoppingTooltip1:GetAlpha()==1,"no duplicate shopping")
        ShoppingTooltip1:Hide();step(1)
        check(N.active.compare and N.active.compare.on,"shopping replacement")
    end
    shift=false;fire("MODIFIER_STATE_CHANGED","LSHIFT");step(1);fixed("uncompare")
end
after()
mx,my=1498,918
offer(419,{"가장자리"});step(1)
check(N.active.x+N.active.width<=1500 and N.active.y+N.active.height<=920,"screen edges")
local saveWidth,saveHeight=N.active.width,N.active.height
for i=1,100 do
    mx=i*14;my=i*8;step(1)
    check(N.active.width==saveWidth and N.active.height==saveHeight and not N.card.mouse,"moving cursor")
end
local paints=api.metrics.paints
for i=1,60000 do fire("UNIT_HEALTH","party4") end
step(2);check(api.metrics.paints==paints,"unrelated unit flood")
after()
check(not N.pump.on and not N.monitoring,"idle unregistered")
local start=#frames
local function batch()
    for i=1,1000 do
        offer(i,{"이름"..i,"두 번째"})
        check(card.pool[1].left.text=="이름"..i and card.on,"latency "..i)
        step(1);after()
    end
end
batch();collectgarbage("collect")
local before=collectgarbage("count")
batch();collectgarbage("collect")
local growth=collectgarbage("count")-before
check(#frames==start and growth<40,"growth "..growth)
report=string.format("immediate 2000/2000 | shift 100 | frame growth %d | Lua GC delta %.2f KiB | errors %d",#frames-start,growth,api.metrics.errors)
