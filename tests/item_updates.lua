login()
do
    local info,detail=C_Item.GetItemInfo,C_Item.GetDetailedItemLevelInfo
    local queries=0
    C_Item.GetItemInfo=function(link)
        queries=queries+1
        return "장비",link,3,51
    end
    C_Item.GetDetailedItemLevelInfo=function(link)
        if link=="item:45:1" then return 77 end
        if link=="item:45:2" then return 0 end
        return secret
    end
    eq(N.itemLevel("item:45:1",50),77)
    eq(N.itemLevel("item:45:1"),77)
    eq(N.itemLevel("item:45:2",50),50)
    eq(queries,0,"cached base level")
    eq(N.itemLevel("item:45:3"),51)
    eq(queries,1,"fourth GetItemInfo return")
    local rows=N.inventory({place="INVTYPE_WRIST",started=GetTime()})
    local found=false
    for _,row in ipairs(rows) do
        if row[1]=="아이템 레벨" then has("51",row[2]);found=true end
    end
    expect(found,"worn level fallback")
    C_Item.GetItemInfo,C_Item.GetDetailedItemLevelInfo=info,detail
end
local available=false
C_Item.GetItemSpell=function()return "기술",22 end
C_Item.IsUsableItem=function()return available,not available end
local r=item(45,{"같은 이름","","착용 효과: 계속 유지"," ","사용 효과: 대기"})
stable(r,4,.55)
has("자원 부족")
local initial=A.metrics.paints
for i=1,48 do fire("SPELL_DATA_LOAD_RESULT",998);step(1,.01) end
eq(A.metrics.paints,initial)
GameTooltipTextLeft5.text="사용 효과: 갱신"
fire("SPELL_DATA_LOAD_RESULT",999);stable(r,1)
has("갱신",visible());has("계속 유지",visible())
GameTooltipTextRight5.text="준비";GameTooltipTextRight5:Show()
fire("SPELL_DATA_LOAD_RESULT",999);stable(r,1);has("준비")
C_Item.IsUsableItem=function()return available,false end
fire("SPELL_UPDATE_USABLE");stable(r,1);has("불가");lacks("자원 부족")
available=true
fire("SPELL_UPDATE_USABLE");stable(r,1)
lacks("가능");lacks("불가");lacks("자원 부족");has("사용 효과: 갱신",visible())
local b=N.card
local calls=0
local function watch(w)
    for k in ("SetText SetTextColor SetJustifyH SetPoint ClearAllPoints SetWidth SetHeight SetSize Show Hide"):gmatch("%S+") do
        local method=w[k]
        w[k]=function(self,...)calls=calls+1;return method(self,...) end
    end
end
for _,head in ipairs(b.groupLabels) do watch(head.font);watch(head.bar) end
for _,list in ipairs({b.moreFields,b.summary}) do
    for _,row in ipairs(list)do watch(row.left);watch(row.right) end
end
for i=1,100 do N.draw(N.active) end
eq(calls,0,"unchanged item field calls")
stock=5;fire("BAG_UPDATE_DELAYED");stable(r,1);has("가방 5")
expect(calls>0)
stop()
do
    local g="|A:coin-gold:12:12:0:0|a"
    local s="|A:coin-silver:12:12:0:0|a"
    local c="|A:coin-copper:12:12:0:0|a"

    local container=C_Container
    C_Container={GetContainerItemInfo=function()return {itemID=4390,stackCount=10} end}
    stock=20
    listing(4390,280)
    N.account.auctionTimes[4390]=GetServerTime()-7*3600
    surface("GetBagItem",0,3)
    local anchor=item(4390,{"철제 수류탄","요구 사항: 기계공학 (175)","판매 가격 5은","제작 시 개당 4은 40동"})
    stable(anchor,30)

    has("가방 20",visible());has("7시간 전",visible());lacks("시세 · ",visible());has("시세 · 7시간 전")
    has("2"..s.." 80"..c.." / 28"..s,visible())
    lacks(" 0"..c,visible())
    has("판매 가격 5은",visible())
    has("2은 80동 / 28은",full());lacks("|A:coin-",full())
    push("price","시세","외부 34은")
    has("외부 34은",visible());has("외부 34은",full())
    lacks("2은 80동 / 28은",full())
    stop()
    C_Container=container

    local bags,who=BayzUI_Bags,NameUtil
    local trend="|cffe87c70▼37%|r |cff8398a6(7일)|r"
    local priceLine="|cffa7b9c5시세|r 2"..s.." 80"..c.."  "..trend
    local older=280
    BayzUI_Bags={History={TrendLine=function()return priceLine end,Trend=function()return older end},
        PriceTrendText=function()return trend end}
    NameUtil={FormatUnitNameForDisplay=function()return "시험 캐릭터" end}
    local function utility()
        surface("GetItemByID",4390)
        local original=describe
        describe=function(body)
            original(body)
            GameTooltipTextRight6:SetText("|cff888888BayzUI - Bags|r")
            GameTooltipTextRight6:Show()
        end
        local r=item(4390,{"철제 수류탄","시세 외부 정보",priceLine,"다른 캐릭터   가방 2","시험 캐릭터   |cffe6f0f5가방 20|r"," "})
        describe=original
        stable(r,20)
        has("시세 외부 정보",visible());has("다른 캐릭터",visible());has("가방 20",visible())
        has("시험 캐릭터",full())
    end
    utility()
    has("2"..s.." 80"..c.." / 56"..s,visible())
    has("시세 변동",visible());has("▼37%",visible())
    lacks("시험 캐릭터",visible());lacks(priceLine,visible())
    stop()
    older=279
    utility();has(priceLine,visible());lacks("시세 변동",visible())
    stop()
    BayzUI_Bags,NameUtil=bags,who
    surface("GetMerchantItem",1)
    local cost,size=1,3
    C_MerchantFrame={GetItemInfo=function()return {price=cost,stackCount=size} end}
    item(711)
    has("<1"..c.." / 1"..c,visible())
    has("<1동 / 1동",full())
    has("16"..c.." / 48"..c,visible())
    stop()
    cost,size=10001,3
    item(712)
    has("33은 33동 / 1골 1동",full())
    has("1"..g.." 1"..c,visible())
    stop()
    cost,size=19999999998,2
    item(713)
    has("999999골 99은 99동 / 1999999골 99은 98동",full())
    has("999999|A:coin-gold:10:10:",visible())
    has("/1999999|A:coin-gold:10:10:",visible())
    has("98|A:coin-copper:10:10:",visible())
    stop()
end
do
    surface("GetMerchantItem",4)
    C_MerchantFrame={GetItemInfo=function()return {itemID=999,price=500,stackCount=50} end}
    item(33);lacks("구입");expect(not N.active.iconCount);stop()
    C_MerchantFrame.GetItemInfo=function()return {price=500,stackCount=50} end
    GetMerchantItemLink=function()return "item:999" end
    item(33);lacks("구입");expect(not N.active.iconCount);stop()
    GetMerchantItemLink=function()return "item:33" end
    item(33);has("구입");eq(N.active.iconCount,50);stop()
    local original=C_Item.GetItemInfo
    C_Item.GetItemInfo=function()return "다른 장비","item:999",4,87,1,"","",1,"INVTYPE_CHEST",1,422 end
    surface();item(33);lacks("판매");lacks("아이템 레벨");expect(not N.itemLevel("item:33"));stop()
    C_Item.GetItemInfo=original
end
do

    local db=N.account
    db.auctionLastScan=45
    db.auctionQuantities={[77]=12}
    CanSendAuctionQuery=function()return true,true end
    QueryAuctionItems=function() end
    local available,second=300,422
    GetNumAuctionItems=function()return 2,available end
    GetAuctionItemInfo=function(_,i)
        return "물품",nil,2,nil,nil,nil,1,nil,i*100,nil,nil,nil,nil,nil,nil,nil,i==1 and 421 or second,true
    end
    local function scan(event)
        fire("AUCTION_HOUSE_SHOW");expect(A:BeginAuctionHousePriceScan(true))
        fire(event);step(2);fire("AUCTION_HOUSE_CLOSED")
    end
    fire("AUCTION_HOUSE_SHOW")
    QueryAuctionItems=function()return false end
    expect(not A:BeginAuctionHousePriceScan(true))
    QueryAuctionItems=function()end
    fire("AUCTION_HOUSE_CLOSED")
    scan("AUCTION_ITEM_LIST_UPDATE")
    eq(db.auctionPrices[421],50);eq(db.auctionLastScan,45);eq(db.auctionQuantities[77],12)
    available,second=2,0
    GetAuctionItemLink=function()return "|Hspell:1|h[item:500]|h" end
    scan("AUCTION_ITEM_LIST_UPDATE")
    expect(not db.auctionPrices[500]);eq(db.auctionLastScan,45)
    second=secret
    local lookups=0
    GetAuctionItemLink=function()lookups=lookups+1;return "item:501" end
    scan("AUCTION_ITEM_LIST_UPDATE")
    eq(lookups,0);expect(not db.auctionPrices[501]);eq(db.auctionLastScan,45)
    C_AuctionHouse={
        ReplicateItems=function()return false end,
        GetNumReplicateItems=function()return 1 end,
        GetReplicateItemInfo=function()return "현대식",nil,5,nil,nil,nil,"레벨",100,10,500,nil,nil,nil,nil,nil,nil,nil,true end,
        GetReplicateItemLink=function(i)if i==0 then return "|Hitem:503:0|h[품목]|h" end end,
    }
    fire("AUCTION_HOUSE_SHOW");expect(not A:BeginAuctionHousePriceScan(true))
    expect(not db.auctionReplicateAt);fire("AUCTION_HOUSE_CLOSED")
    C_AuctionHouse.ReplicateItems=function()end
    surface();unit();step(1);local paints=A.metrics.paints
    scan("REPLICATE_ITEM_LIST_UPDATE")
    eq(A.metrics.paints,paints,"price update repainted a unit");stop()
    eq(db.auctionPrices[503],100);eq(db.auctionQuantities[503],5);eq(db.auctionLastScan,GetServerTime())
    local realm,faction=GetRealmName,UnitFactionGroup
    GetRealmName=function()return "current" end
    UnitFactionGroup=function()return "Alliance" end
    db.BayzUIBagsPriceScopes={[503]={market="other:Alliance",unit=100,time=db.auctionTimes[503]}}
    surface();item(503);lacks("시세");stop()
    db.BayzUIBagsPriceScopes[503].market="current:Alliance"
    item(503);has("시세");stop()

    local original,bagAPI=C_Item.GetItemInfo,BayzUI_Bags
    BayzUI_Bags=nil
    C_Item.GetItemInfo=function(key)return "장비",key,2,30,1,"","",1,"",1,5,4,1,2 end
    local server,side="new","Horde"
    GetRealmName=function()return server end
    UnitFactionGroup=function()return side end
    C_AuctionHouse=nil
    db.BayzUIBagsPriceScopes[901]={market="old:Horde",unit=220,time=GetServerTime()-20}
    db.auctionPrices[901]=220;db.auctionTimes[901]=GetServerTime()-20
    GetAuctionItemInfo=function(_,i)return "물품",nil,2,nil,nil,nil,1,nil,660,nil,nil,nil,nil,nil,nil,nil,900+i,true end
    scan("AUCTION_ITEM_LIST_UPDATE")
    eq(db.auctionLastScanMarket,"new:Horde")
    for id=901,902 do
        local tag=db.BayzUIBagsPriceScopes[id]
        eq(tag.market,"new:Horde");eq(tag.unit,330);eq(tag.time,db.auctionTimes[id])
        item(id);has("3은 30동");stop()
    end
    item(903);has("최근 조회에 없음");stop()
    server="old"
    for id=901,903 do item(id);lacks("시세");lacks("최근 조회에 없음");stop() end
    server,side="new","Alliance";item(901);lacks("시세");stop()
    BayzUI_Bags={market="new:Horde",Price=function()return {unit=220,time=GetServerTime()} end}
    item(901);lacks("시세");stop()
    side="Horde";item(901);has("3은 30동");lacks("2은 20동");stop()
    BayzUI_Bags=nil
    fire("AUCTION_HOUSE_SHOW");expect(A:BeginAuctionHousePriceScan(true))
    fire("AUCTION_ITEM_LIST_UPDATE");server="old";step(2);fire("AUCTION_HOUSE_CLOSED")
    eq(db.BayzUIBagsPriceScopes[901].market,"new:Horde")
    eq(db.auctionLastScanMarket,"new:Horde")
    C_Item.GetItemInfo,BayzUI_Bags=original,bagAPI
    GetRealmName,UnitFactionGroup=realm,faction
end
do
    C_UnitAuras={GetAuraDataByIndex=function()return {spellId=31,applications=4}end}
    surface("GetUnitBuff","player",1);offer(31,{"강화 효과"},4,"spell:31");step(1)
    eq(N.active.iconCount,4)
    C_UnitAuras.GetAuraDataByIndex=function()return {spellId=32,applications=2}end
    N.summarize(N.active);expect(not N.active.iconCount);lacks("중첩");stop()
end
do
    local now=GetTime()
    local charges={currentCharges=0,maxCharges=2,cooldownStartTime=now,cooldownDuration=8}
    local metadata={spellID=901,name="회복",iconID=110,maxRange=35}
    local cooldown={startTime=0,duration=0}
    local ready,low=true,false
    C_Spell.GetSpellCharges=function()return charges end
    C_Spell.IsSpellUsable=function()return ready,low end
    C_Spell.GetSpellCooldown=function()return cooldown end
    C_Spell.GetSpellInfo=function()return metadata end
    local skill={kind="spell",id=901,getter="GetSpellByID",arg1=901,external={},body={{"회복",""}}}
    local function textOf(view)
        N.summarize(view)
        return table.concat(N.record(view),"\n")
    end
    local text=textOf(skill)
    has("충전    0 / 2",text);has("재사용    8초",text);lacks("가능",text)
    expect(skill.timed);eq(skill.spellUsable,true);eq(skill.spellLow,false)
    charges.currentCharges=1
    text=textOf(skill);has("다음 충전    8초",text);has("가능",text);expect(skill.timed)
    charges.currentCharges=secret
    text=textOf(skill);lacks("가능",text);lacks("충전",text);expect(not skill.timed)
    charges.currentCharges=0;charges.cooldownStartTime=secret
    text=textOf(skill);has("불가",text);lacks("8초",text)
    charges=nil;cooldown.startTime=secret
    text=textOf(skill);lacks("가능",text);lacks("재사용",text)
    ready,low=secret,secret
    text=textOf(skill);lacks("사용",text);expect(skill.spellUsable==nil and skill.spellLow==nil)
    metadata={spellID=902,iconID=220,maxRange=77}
    text=textOf(skill);lacks("77미터",text);expect(not skill.icon)
    metadata={spellID=secret,iconID=220,maxRange=77}
    text=textOf(skill);lacks("77미터",text);expect(not skill.icon)
    metadata={spellID=901,iconID=110,maxRange=35}
    skill.data={hyperlink="spell:902"}
    text=textOf(skill);lacks("35미터",text);expect(not skill.icon)
    skill.data=nil;metadata=nil
    text=textOf(skill);lacks("사거리",text);expect(not skill.icon)
    local pet={kind="petaction",id=3,getter="GetPetAction",arg1=3,external={},body={{"도발",""}},data={}}
    local id=990
    GetPetActionInfo=function()return "도발",111,false,false,true,true,id end
    GetPetActionCooldown=function()return now,10,1 end
    text=textOf(pet);has("주문 ID    990",text);has("재사용    10초",text)
    lacks("\nID    3",text);eq(pet.petSpellID,990);expect(pet.timed)
    id=991
    text=textOf(pet);lacks("자동 시전",text);lacks("주문 ID",text);expect(not pet.timed and not pet.icon and not pet.petSpellID)
    pet.data={hyperlink="spell:990"}
    text=textOf(pet);lacks("재사용",text);expect(not pet.petSpellID)
    pet.data={hyperlink="spell:991"}
    charges={currentCharges=0,maxCharges=2,cooldownStartTime=now,cooldownDuration=11}
    text=textOf(pet);has("재사용    11초",text);eq(pet.petSpellID,991)
    GetPetActionInfo=function()return secret end
    text=textOf(pet);lacks("재사용",text);expect(not pet.timed and not pet.icon and not pet.petSpellID)
end
surface();unit();stop();eq(A.metrics.errors,0)
report="live effects and item states, no redundant field writes, price icons with exact lot and plain reader text OK"
