local _,N=...
local T,ask,num,str,field=N.text,N.ask,N.num,N.str,N.read

local gold="|A:coin-gold:12:12:0:0|a"
local silver="|A:coin-silver:12:12:0:0|a"
local copper="|A:coin-copper:12:12:0:0|a"
local function money(v)
    if not num(v) or v<=0 then return end
    if v<1 then return "<1"..copper,T("<1동","<1c"),30 end
    v=math.floor(v)
    local g,s,c=math.floor(v/10000),math.floor(v/100)%100,v%100
    local display,plain,width="","",0
    if g>0 then
        display,plain=g..gold,g..T("골","g")
        width=12+7*#tostring(g)
    end
    if s>0 then
        local gap=g>0 and " " or ""
        display,plain=display..gap..s..silver,plain..gap..s..T("은","s")
        width=width+12+4*#gap+(s>=10 and 14 or 7)
    end
    if c>0 then
        local gap=(g>0 or s>0) and " " or ""
        display,plain=display..gap..c..copper,plain..gap..c..T("동","c")
        width=width+12+4*#gap+(c>=10 and 14 or 7)
    end
    return display,plain,width
end
local function ahRatioBadge(ah,vendor)
    if not num(ah) or not num(vendor) or vendor<=0 or ah<vendor*2 then return nil,nil end
    local ratio=ah/vendor
    local mult=ratio>=100 and string.format("%.0f×",ratio) or string.format("%.1f×",ratio)
    local text=T("경매장 ","AH ")..mult
    local hex=ratio>=5 and "|cffffd83a" or "|cff60cea3"
    return "  "..hex..text.."|r","  "..text
end
local function addPrice(add,label,rank,unit,amount,total,badgeDisplay,badgePlain)
    local display,plain,width=money(unit)
    if not display then return end
    if amount>1 then

        local lot,lotText,lotWidth=money(total or unit*amount)
        if lot then
            display,plain=display.." / "..lot,plain.." / "..lotText
            width=width+lotWidth+12
            if width>176 then

                display=display:gsub(" ",""):gsub(":12:12:",":10:10:")
            end
        end
    end
    if badgeDisplay then
        if width+(badgePlain and #badgePlain*6 or 48)>176 then
            display=display:gsub(":12:12:",":10:10:")
        end
        display=display..badgeDisplay
        plain=plain..(badgePlain or "")
    end
    add(label,display,rank,plain)
end
local function remain(start,duration,rate)
    if num(start) and num(duration) and duration>0 and start>0 then

        local left=math.ceil(start+duration/((num(rate) and rate>0) and rate or 1)-GetTime()-0.001)
        if left>0 then return left end
    end
end
function N.itemSeconds(id)
    local a,b=ask(C_Item and C_Item.GetItemCooldown or GetItemCooldown,id)
    if type(a)=="table" then b=field(a,"duration");a=field(a,"startTime") end
    return remain(a,b)
end
local function sameItem(key,returned)

    if not str(returned) or returned==key then return true end
    local id=num(key) or N.itemLinkID(key)
    return not id or N.itemLinkID(returned)==id
end

function N.itemLevel(link,base,observed)
    local key=str(link) or num(link)
    if type(key)=="string" and (observed or key:find("item:%d+:")) then
        local actual=num(ask(C_Item and C_Item.GetDetailedItemLevelInfo or GetDetailedItemLevelInfo,key))
        if actual and actual>0 then return actual end
    end
    local level=num(base)
    if level and level>0 then return level end
    if key then
        local _,shown,_,fallback=ask(_G.BayzUICatalogV1 and _G.BayzUICatalogV1.info,key)
        if not fallback then
            _,shown,_,fallback=ask(C_Item and C_Item.GetItemInfo or GetItemInfo,key)
        end
        if not sameItem(key,shown) then return nil end
        level=num(fallback)
        if level and level>0 then return level end
    end
    return nil
end
local function stock(s)
    local get=C_Item and C_Item.GetItemCount or GetItemCount
    local view=N.prefs.stockView
    local bankShown=BankFrame and ask(BankFrame.IsShown,BankFrame)==true or false
    local rev=N.bagRev or 0
    if s.serial and s._stockInit and s._stockID==s.id and s._stockView==view
        and s._stockRev==rev and s._stockBank==bankShown and s._stockFn==get then
        return s._stockText
    end
    local bags=num(ask(get,s.id,false))
    s._bagCount=bags
    local text
    if bags then
        local total=num(ask(get,s.id,true))
        local bank=total and total>=bags and total-bags
        if bags>0 or (bank and bank>0) then
            if view=="bag" then text=bags>0 and T("가방 ","Bags ")..bags or nil
            elseif view=="bank" then text=bank and bank>0 and T("은행 ","Bank ")..bank or nil
            else
                if bank==0 and not bankShown then bank=nil end
                text=T("가방 ","Bags ")..bags..(bank and "   "..T("은행 ","Bank ")..bank or "")
            end
        end
    end
    if s.serial then
        s._stockInit,s._stockID,s._stockView,s._stockRev,s._stockBank,s._stockFn,s._stockText=
            true,s.id,view,rev,bankShown,get,text
    end
    return text
end
local function merchant(s)
    if s.getter~="GetMerchantItem" or not num(s.arg1) or s.arg1<1 or s.arg1%1~=0 then return end
    local info=ask(C_MerchantFrame and C_MerchantFrame.GetItemInfo,s.arg1)
    local id=field(info,"itemID")
    if id~=nil and id~=s.id then return end
    local ref=str(ask(GetMerchantItemLink,s.arg1))
    if ref and N.itemLinkID(ref)~=s.id then return end
    local price,count=num(field(info,"price")),num(field(info,"stackCount"))
    if not price then
        local _,_,p,q=ask(GetMerchantItemInfo,s.arg1)
        price,count=num(p),num(q)
    end
    if price and price>=0 and (not count or (count>=1 and count%1==0)) then return price,count or 1 end
end
local STALE_MARKET_AGE=48*3600
local VENDOR_STOCK_MAX_AGE=30*60

local function readCommunityPrice(id)
    if type(N.communityPrice)=="function" then return N.communityPrice(id) end
    local share=_G.BayzUI_Share
    if type(share)~="table" or type(share.GetCommunityPrice)~="function" then return nil end
    local ok,a,b,c=pcall(share.GetCommunityPrice,id)
    if not ok or a==nil then return nil end
    local price,reporters,updatedAt
    if type(a)=="table" then
        price=num(field(a,"price") or field(a,"unit") or field(a,"median") or field(a,"p") or field(a,1))
        reporters=num(field(a,"reporters") or field(a,"count") or field(a,"n") or field(a,"voters") or field(a,2)) or 1
        updatedAt=num(field(a,"time") or field(a,"t") or field(a,"updatedAt") or field(a,"at") or field(a,3))
        local age=num(field(a,"age"))
        if not updatedAt and age then updatedAt=(ask(GetServerTime) or time())-age end
    else
        price=num(a)
        reporters=num(b) or 1
        updatedAt=num(c)
    end
    if not price or price<=0 then return nil end
    return math.floor(price+.5),math.max(1,math.floor(reporters)),updatedAt
end

local function liveVendorStock(id)
    id=num(id)
    if not id or id<=0 then return nil end
    local share=_G.BayzUI_Share
    if type(share)~="table" or type(share.GetLiveVendorStock)~="function" then return nil end
    local ok,raw=pcall(share.GetLiveVendorStock,id)
    if not ok or type(raw)~="table" then return nil end
    local nowTs=ask(GetServerTime) or time()
    local best,bestAge,bestQty=nil,nil,nil
    local function consider(rec)
        if type(rec)~="table" then return end
        local qty=num(field(rec,"stock") or field(rec,"numAvailable") or field(rec,"qty") or field(rec,"count") or field(rec,"remaining"))
        if not qty or qty<=0 then return end
        local seenAt=num(field(rec,"seenAt") or field(rec,"t") or field(rec,"time") or field(rec,"at"))
        local age=num(field(rec,"age"))
        if not age and seenAt and seenAt>0 then age=math.max(0,nowTs-seenAt) end
        if not age or age<0 or age>=VENDOR_STOCK_MAX_AGE then return end
        if not best or age<bestAge then best,bestAge,bestQty=rec,age,qty end
    end
    if raw[1] and type(raw[1])=="table" then
        for i=1,#raw do consider(raw[i]) end
    else
        consider(raw)
    end
    if not best then return nil end
    local npcID=num(field(best,"npcID") or field(best,"npcId"))
    local npcName=str(field(best,"npcName") or field(best,"npc") or field(best,"name"))
    if not npcName and npcID and type(share.SourceName)=="function" then
        npcName=str(ask(share.SourceName,"n"..npcID))
    end
    npcName=npcName or (npcID and ("NPC #"..npcID)) or T("상인","Vendor")
    local qty=math.floor(bestQty or 1)
    local layer=num(field(best,"layer") or field(best,"z") or field(best,"zoneUID"))
    local mins=math.floor((bestAge or 0)/60)
    local ageStr=bestAge<60 and T("방금","now") or (mins..T("분 전","m ago"))
    local metaKo,metaEn
    if layer and layer>0 then
        metaKo=string.format("(재고 %d · 위상 #%d · %s)",qty,math.floor(layer),ageStr)
        metaEn=string.format("(Qty %d · Layer #%d · %s)",qty,math.floor(layer),ageStr)
    else
        metaKo=string.format("(재고 %d · %s)",qty,ageStr)
        metaEn=string.format("(Qty %d · %s)",qty,ageStr)
    end
    local meta=T(metaKo,metaEn)
    local label=T("한정 재고 발견","Limited stock")
    local value=string.format("|cffffd83a%s|r |cff60cea3%s|r",npcName,meta)
    local plainText=label..": "..npcName.." "..meta
    local fullLine=string.format("|cff60cea3%s:|r |cffffd83a%s|r |cff60cea3%s|r",label,npcName,meta)
    return label,value,plainText,fullLine
end
N.liveVendorStock=liveVendorStock
function N.api.GetLiveVendorStockLine(a,b)
    local raw=(a==N.api) and b or a
    local _,_,plainText,fullLine=liveVendorStock(raw)
    return fullLine,plainText
end

local function marketQuote(id,allowUntimed)
    id=num(id)
    if not id or id<=0 then return nil,nil,false,false,nil end
    local bags=_G.BayzUI_Bags
    local db=N.account
    local scope=db and field(db.BayzUIBagsPriceScopes,id) or nil
    local quoted=str(field(scope,"market"))
    local bagKey=str(field(bags,"market"))
    local full=db and str(db.auctionLastScanMarket) or nil
    local localDB=_G.BayzUICatalogV1
    local here=(localDB or quoted or bagKey or full) and N.auctionScope()

    local quoteMarket=quoted or full or bagKey
    local providerMarket=bagKey or quoteMarket
    local foreign=providerMarket and providerMarket~=here
    local current=not foreign and ask(field(bags,"Price"),id,true)
    if field(current,"community")==true then current=nil end
    local from=num(field(current,"time"))
    local unit=num(field(current,"unit"))
    if db and (not quoteMarket or quoteMarket==here) then
        local at=num(field(db.auctionTimes,id))
        local price=num(field(db.auctionPrices,id))
        if price and price>0 then
            if at and (not unit or not from or (quoted and at>=from)) then
                unit,from=price,at
            elseif allowUntimed and not unit then
                unit=price
            end
        end
    end
    if localDB and type(localDB.price)=="function" then
        local price,stamp=localDB.price(id,here)
        if price and (not from or stamp>=from) then unit,from,foreign=price,stamp,false end
    end
    if (not unit or unit<=0) and not foreign then
        local bagsApi=_G.BayzUI_BagsAPI
        local apiPrice,apiMeta=ask(field(bagsApi,"GetItemMarketPrice"),id)
        apiPrice=num(apiPrice)
        if apiPrice and apiPrice>0 and field(apiMeta,"community")~=true then
            unit=apiPrice
            from=from or (ask(GetServerTime) or time())
        end
    end
    local nowTs=ask(GetServerTime) or time()
    local localMissing=not unit or unit<=0 or (not allowUntimed and not from)
    local localStale=(not localMissing) and from and from>0 and (nowTs-from)>STALE_MARKET_AGE
    if localMissing or localStale then
        local cUnit,cReporters,cTime=readCommunityPrice(id)
        if cUnit and cUnit>0 then
            return cUnit,cTime or nowTs,false,true,cReporters or 1
        end
    end
    if localMissing then
        return nil,nil,(full and full~=here) or (quoted and quoted~=here),false,nil
    end
    return unit,from,foreign,false,nil
end
local function neutralMarket(id)
    if not (N.isNeutralAuction and N.isNeutralAuction()) then return nil,nil end
    id=num(id)
    if not id or id<=0 then return nil,nil end
    local db=N.account
    local scope=N.neutralAuctionScope and N.neutralAuctionScope() or nil
    local unit,at
    local bags=_G.BayzUI_Bags
    if type(bags)=="table" and type(bags.NeutralPrice)=="function" then
        local q=ask(bags.NeutralPrice,id)
        unit,at=num(field(q,"unit")),num(field(q,"time"))
    end
    if db and type(db.neutralAuctionPrices)=="table" then
        local sc=field(db.neutralAuctionScopes,id)
        local qm=str(field(sc,"market")) or str(db.neutralAuctionLastScanMarket)
        if not qm or not scope or qm==scope then
            local p=num(field(db.neutralAuctionPrices,id))
            local t=num(field(db.neutralAuctionTimes,id))
            if p and p>0 and (not unit or (t and (not at or t>=at))) then
                unit,at=p,t
            end
        end
    end
    if not unit or unit<=0 then return nil,nil end
    local tag
    if at and at>0 then
        local age=math.max(0,(ask(GetServerTime) or time())-at)
        tag=age<60 and T("방금","now") or age<3600 and math.floor(age/60)..T("분 전","m")
            or age<86400 and math.floor(age/3600)..T("시간 전","h") or math.floor(age/86400)..T("일 전","d")
    end
    return unit,tag
end
local function market(s)
    local serial=s.serial
    local mRev=N.marketRev or 0
    local nowTick=serial and GetTime() or nil
    local dbPrice=N.account and field(N.account.auctionPrices,s.id)
    local bagsRef=_G.BayzUI_Bags
    local shareRef=_G.BayzUI_Share
    if serial and s._mktInit and s._mktID==s.id and s._mktRev==mRev
        and s._mktDbPrice==dbPrice and s._mktBags==bagsRef and s._mktShare==shareRef
        and (nowTick-(s._mktAt or -999))<15 then
        return s._mktUnit,s._mktTag,s._mktForeign,s._mktComm,s._mktReporters
    end
    local unit,from,foreign,community,reporters=marketQuote(s.id,false)
    local rUnit,rTag,rForeign,rComm,rRep
    if not unit or not from then
        rUnit,rTag,rForeign,rComm,rRep=nil,nil,foreign,false,nil
    elseif community then
        local n=math.max(1,math.floor(reporters or 1))
        local tag=type(N.communityPriceLabel)=="function" and N.communityPriceLabel(n)
            or T("커뮤니티 시세 ("..n.."명)","Community ("..n..")")
        rUnit,rTag,rForeign,rComm,rRep=unit,tag,false,true,n
    else
        local age=math.max(0,(ask(GetServerTime) or time())-from)
        local tag=age<60 and T("방금","now") or age<3600 and math.floor(age/60)..T("분 전","m")
            or age<86400 and math.floor(age/3600)..T("시간 전","h") or math.floor(age/86400)..T("일 전","d")
        rUnit,rTag,rForeign,rComm,rRep=unit,tag,foreign,false,nil
    end
    if serial then
        s._mktInit,s._mktID,s._mktRev,s._mktDbPrice,s._mktBags,s._mktShare,s._mktAt=
            true,s.id,mRev,dbPrice,bagsRef,shareRef,nowTick
        s._mktUnit,s._mktTag,s._mktForeign,s._mktComm,s._mktReporters=rUnit,rTag,rForeign,rComm,rRep
    end
    return rUnit,rTag,rForeign,rComm,rRep
end
function N.api.GetMarketPrice(a,b)
    local raw=(a==N.api) and b or a
    raw=N.public(raw)
    local id=type(raw)=="number" and raw or (type(raw)=="string" and tonumber(raw) or nil)
    if not id or id<=0 or id~=math.floor(id) then return nil end
    local unit,from,foreign,community,reporters=marketQuote(id,true)
    if not unit or foreign then return nil end
    local rounded=math.floor(unit+.5)
    if community then
        return rounded,{community=true,reporters=reporters or 1,unit=rounded,time=from}
    end
    return rounded,{community=false,unit=rounded,time=from}
end

local function trendFor(s,price)
    local bags=_G.BayzUI_Bags
    if not bags or not price then return end
    local history=field(bags,"History")
    local text=str(ask(field(bags,"PriceTrendText"),s.id))
    if not text or num(ask(field(history,"Trend"),s.id))~=price then return end
    local line=s.bagTagIndex and str(ask(field(history,"TrendLine"),s.id))
    return text,line and N.clean(line)
end
local function inspectItem(key)
    local cat=_G.BayzUICatalogV1 and _G.BayzUICatalogV1.info
    if cat then
        local ok,_,shown,q,l,req,_,_,stack,place,tex,sell,_,_,binding,expansion,setID,material=pcall(cat,key)
        if ok and q~=nil and sameItem(key,shown) then return num(q),num(l),num(req),num(stack),str(place),N.public(tex),num(sell),num(binding),
            num(expansion),num(setID),N.public(material) end
    end
    local fn=(C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not fn then return end
    local ok,_,shown,q,l,req,_,_,stack,place,tex,sell,_,_,binding,expansion,setID,material=pcall(fn,key)
    if ok and sameItem(key,shown) then return num(q),num(l),num(req),num(stack),str(place),N.public(tex),num(sell),num(binding),
        num(expansion),num(setID),N.public(material) end
end

local function plain(text)
    if text:find("|",1,true) then
        text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|T.-|t",""):gsub("|A.-|a","")
    end
    return (text:gsub("%s+",""):gsub("([^%d]):","%1"))
end
local function inBody(s,label,value)

    local body=s.faceBody or s.body
    if not body then return false end
    if s.notedBody~=s.body or s.notedFace~=body or s.notedBag~=s.foldedBag or s.notedTrend~=s.foldedTrend
        or s.notedFold~=s.foldedBody then
        local seen={}
        for i=1,#body do
            local row=body[i]
            local left,right=plain(str(row[1]) or ""),plain(str(row[2]) or "")
            if left~="" then seen[left]=true end
            if right~="" then seen[left..right]=true end
        end
        s.notedBody,s.notedFace,s.notedFields=s.body,body,seen
        s.notedBag,s.notedTrend,s.notedFold=s.foldedBag,s.foldedTrend,s.foldedBody
    end
    local key=plain(value)
    return s.notedFields[plain(label)..key] or (#key>2 and not tonumber(key) and s.notedFields[key])
end

local function fittings(s,add)
    if not s.place or not str(s.link) then return end
    local id,tail=N.itemPayload(s.link)
    if not id or id~=s.id then return end
    local enchant=tail:match("^:(%d+)$") or tail:match("^:(%d+):")
    if tonumber(enchant) and tonumber(enchant)>0 then
        local text=N.enchantValue and N.enchantValue(s,enchant)
        if s.detail then add(T("마법부여 ID","Enchant ID"),text or enchant,0)
        elseif text then add(T("마법부여","Enchant"),text,23) end
    end
    local gem=C_Item and C_Item.GetItemGem or GetItemGem
    local gemID=C_Item and C_Item.GetItemGemID
    if not s.detail then

        if not gem then return end
        local rest=tail:match("^:[^:]*(.*)$")
        local names
        for i=1,4 do
            if not rest or rest=="" then break end
            local key,more=rest:match("^:(%d*)(.*)$")
            rest=more
            if tonumber(key) and tonumber(key)>0 then

                local locked=N.combat()
                if not s.gemNames or s.gemLink~=s.link or s.gemData~=s.data or s.gemLocked~=locked then
                    s.gemLink,s.gemData,s.gemLocked,s.gemNames=s.link,s.data,locked,{}
                end
                local name=s.gemNames[i] or str(ask(gem,s.link,i))
                s.gemNames[i]=name
                if name and not inBody(s,T("보석","Gems"),name) then
                    names=names or {}
                    names[#names+1]=name
                end
            end
        end
        if names then add(T("보석","Gems"),table.concat(names," · "),22) end
        return
    end
    if not gem and not gemID then return end
    for i=1,4 do
        local name,link=ask(gem,s.link,i)
        local gid=N.itemLinkID(link) or num(ask(gemID,s.link,i))
        if gid and (gid<=0 or gid%1~=0) then gid=nil end
        if str(name) or gid then
            local value=str(name) or ""
            if gid then value=value..(value~="" and "  " or "").."ID "..gid end
            add(T("보석 ","Gem ")..i,value,0)
        end
    end
end
local function item(s,add)
    local key=s.link or s.id
    local quality,level,requires,stack,loc,tex,bid,binding,expansion,setID,material
    local catFn=_G.BayzUICatalogV1 and _G.BayzUICatalogV1.info
    local itemFn=C_Item and C_Item.GetItemInfo or GetItemInfo
    local infoRev=N.itemInfoRev or 0
    if s.serial and s._inspectKey==key and s._inspectRev==infoRev
        and s._inspectFn==catFn and s._inspectItemFn==itemFn and s._inspectData then
        local d=s._inspectData
        quality,level,requires,stack,loc,tex,bid,binding,expansion,setID,material=
            d[1],d[2],d[3],d[4],d[5],d[6],d[7],d[8],d[9],d[10],d[11]
    else
        quality,level,requires,stack,loc,tex,bid,binding,expansion,setID,material=inspectItem(key)
        if s.serial and quality~=nil then
            s._inspectKey,s._inspectRev,s._inspectFn,s._inspectItemFn=key,infoRev,catFn,itemFn
            s._inspectData={quality,level,requires,stack,loc,tex,bid,binding,expansion,setID,material}
        end
    end
    local prefs=N.prefs
    if binding then s.binding=binding end
    if bid then s.sell=bid end
    bid=bid or s.sell
    if not str(loc) then
        local _,_,_,place,icon=ask(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,key)
        loc,tex=place,tex or icon
    end
    if s.getter=="GetInventoryItem" and str(s.arg1) and num(s.arg2) then
        local equipped=ask(GetInventoryItemTexture,s.arg1,s.arg2)
        if str(equipped) or (num(equipped) and equipped>0) then tex=equipped end
    end
    s.icon=(num(tex) and tex>0 and tex) or str(tex) or s.icon
    local slot=str(loc)
    if slot and slot~=s.place and N.equipmentSlot(slot)
        and ask(C_Item and C_Item.IsEquippableItem or IsEquippableItem,key)~=false then
        s.equipment=true;s.place=slot
    end
    s.quality=num(quality) or s.quality
    if s.place and not prefs.hideItemLevel then
        s.level=N.itemLevel(key,level,s.getter=='GetBagItem' or s.getter=='GetInventoryItem') or s.level
        if s.level then add(T("아이템 레벨","Item level"),s.level,48) end
    end
    local entry=N.read(s.owner,"bzEntry") or N.read(s.owner,"entry")
    local amount
    if not field(entry,"id") or field(entry,"id")==s.id then amount=num(field(entry,"count")) end
    local bound=s.binding==1
    if s.getter=="GetBagItem" then
        local info=ask(C_Container and C_Container.GetContainerItemInfo,s.arg1,s.arg2)
        if not field(info,"itemID") or field(info,"itemID")==s.id then
            amount=num(field(info,"stackCount")) or amount
            if field(info,"isBound")~=nil then s.bound=field(info,"isBound")==true end
        end
        bound=bound or s.bound
    end
    local price,qty=merchant(s)
    if price then
        amount=qty
        if not prefs.hidePrices then
            addPrice(add,qty>1 and T("구입 · 개당 / 묶음","Buy · each / lot") or T("구입","Buy"),90,price/qty,qty,price)
        end
        if not prefs.hideSource then add(T("획득처","Source"),N.playerName("npc") or T("현재 상인","Current vendor"),39) end
    end
    s.iconCount=amount and amount>1 and amount or nil
    if s.detail and s.iconCount and not prefs.hideStack then
        add(T("묶음 수량","Stack quantity"),s.iconCount,0)
    end
    local settings=N.api.db.item
    local showMarket=not prefs.hidePrices and settings.showAuctionPrice~=false and not bound and not s.external.price
    local ah,age,otherMarket,isCommunity,trend,trendLine
    if showMarket then
        ah,age,otherMarket,isCommunity=market(s)
        if not otherMarket and not isCommunity then trend,trendLine=trendFor(s,ah) end
    end
    if s.place and s.bagView or s.bagTagIndex then
        N.bagSections(s,trendLine)
        if s.dropLine and not prefs.hideSource and settings.showSourceInfo~=false and not s.external.source then
            add(T("드롭","Drop"),s.dropLine,76)
        end
    elseif s.itemFace then
        s.faceBody,s.bagSection,s.dropLine,s.moreBagLines=nil,nil,nil,nil
    end
    local showStock=not prefs.stockOnShift or ask(IsShiftKeyDown)
    if showStock and not prefs.hideOwned and settings.showBagCount~=false and (not s.external.storage or prefs.stockView=="bag" or prefs.stockView=="bank") then
        local count=stock(s)
        if s.bagView and s.place then
            local bags=_G.BayzUI_Bags
            local kind=ask(bags and bags.Locks and bags.Locks.Kind,s.id)
            if prefs.stockView~="bank" and prefs.stockView~="bag" then count=count or s.nativeStock end
            if kind=="char" or kind=="account" then
                local label=kind=="char" and T("잠김","Locked") or T("계정 잠김","Account lock")
                count=(count and count.."    " or "").."|TInterface\\PetBattles\\PetBattle-LockIcon:12:12:0:0|t |cffffd166"..label.."|r"
            end
            if count then add(T("보유 수량","Owned"),count,75) end
        elseif s.bagSection then
            if prefs.stockView~="bag" and prefs.stockView~="bank" then count=count or s.nativeStock end
            if count then add(T("보유 수량","Owned"),count,s.place and 25 or 55) end
        elseif count and count:gsub("%s+"," ")~=s.nativeStock then
            add(T("보유 수량","Owned"),count,s.place and 25 or 55)
        end
    end
    if showMarket then
        local lot=amount or s._bagCount or num(ask(C_Item and C_Item.GetItemCount or GetItemCount,s.id,false)) or 1
        if ah then
            local badgeDisplay,badgePlain=ahRatioBadge(ah,bid)
            local mLabel=isCommunity and age or (T("시세 · ","Market · ")..age)
            addPrice(add,mLabel,s.place and 35 or 54,ah,lot,nil,badgeDisplay,badgePlain)
            if trend then add(T("시세 변동","Price trend"),trend,31) end
        elseif not otherMarket and s.binding and num(N.account.auctionLastScan) and (ask(GetServerTime) or time())-N.account.auctionLastScan<3600 then
            add(T("시세","Market"),T("최근 조회에 없음","No recent listing"),30)
        end
        if N.isNeutralAuction and N.isNeutralAuction() then
            local nUnit,nTag=neutralMarket(s.id)
            if nUnit then
                local nLabel=nTag and (T("중립 경매장 · ","Neutral AH · ")..nTag) or T("중립 경매장","Neutral AH")
                addPrice(add,nLabel,s.place and 34 or 53,nUnit,lot)
            end
        end
    end
    if not prefs.hidePrices and num(bid) and bid>0 then
        addPrice(add,T("판매","Sell"),s.sale and 101 or 32,bid,amount or 1)
    end
    if s.place and not s.external.price then
        N.disenchantFacts(s.id,quality,s.level or level,not bound and not otherMarket and ah or nil,bid,s.detail,
            function(label,value,shown,text) addPrice(add,label,33,value,1,nil,shown,text) end,add)
    end
    if not prefs.hideStack and num(stack) and stack>1 then add(T("겹침 한도","Stack limit"),stack,0) end

    local knownMaxCharges = s.id==9449 and 3 or nil
    if knownMaxCharges and not inBody(s,T("충전","Charges"),tostring(knownMaxCharges)) then
        local getCount = C_Item and C_Item.GetItemCount or GetItemCount
        local held = num(ask(getCount, s.id, false, false)) or 0
        local liveCharges = held==1 and num(ask(getCount, s.id, false, true)) or nil
        if liveCharges and liveCharges>=0 and liveCharges<=knownMaxCharges then
            add(T("충전 횟수","Charges"), liveCharges.." / "..knownMaxCharges, 62)
        else
            add(T("충전 횟수","Charges"), knownMaxCharges..T("회"," charges"), 62)
        end
    end
    fittings(s,add)
    N.itemExtras(s,add,expansion)
    if s.detail then
        if setID and setID>0 then add(T("세트 ID","Set ID"),setID,0) end
        if material==true then add(T("분류","Type"),T("제작 재료","Crafting reagent"),0) end
    end
    local lvl=num(ask(UnitLevel,"player"))
    if num(requires) and lvl and requires>lvl then add(T("요구 레벨","Required"),requires,90) end

    if lvl and lvl<60 and s.binding==1 and s.place and s.place~="" and _G.BayzUI_BestGear and type(_G.BayzUI_BestGear.PeekTooltipComparison)=="function" then
        local okC, cmp = pcall(_G.BayzUI_BestGear.PeekTooltipComparison, s.link or s.id)
        if okC and type(cmp)=="table" and cmp.unscored and not cmp.usable then
            add(T("전리품 참고","Loot note"), T("레벨링 귀속 장비 · 타 직업 주력", "Leveling BoP · other class primary"), 28)
        end
    end
    if settings.showDualName~=false and _G.BayzUI_Data then
        local other=GetLocale()=="koKR" and "enUS" or "koKR"
        local dataLib=_G.BayzUI_Data
        local otherName
        if s.serial and s._dualID==s.id and s._dualLoc==other and s._dualLib==dataLib and s._dualName then
            otherName=s._dualName
        else
            if type(dataLib.GetName)=="function" then
                otherName=str(ask(dataLib.GetName,"item",s.id,other,false))
            end
            if not otherName and type(dataLib.Peek)=="function" then
                local names=ask(dataLib.Peek,"Names-"..other,"item")
                otherName=str(field(names,s.id))
            end
            if s.serial and otherName then
                s._dualID,s._dualLoc,s._dualLib,s._dualName=s.id,other,dataLib,otherName
            end
        end
        s.otherName=otherName
        add(other,s.otherName,0)
    end
    if not s.dropLine and not prefs.hideSource and settings.showSourceInfo~=false and not s.external.source and not price and N.sources[s.id] then
        add(T("획득처","Source"),N.sources[s.id],76)
    elseif not prefs.hideSource and s.id==274030 and settings.showSourceInfo~=false and not s.external.source then
        add(T("획득처","Source"),T("하이잘 정상·지하굴 장비 마력 추출","Disenchant Hyjal / Barrow Deeps loot"),76)
    end
    if not prefs.hideSource and settings.showSourceInfo~=false then
        local vLabel,vVal,vPlain
        local shareRef=_G.BayzUI_Share
        local nowTick=s.serial and GetTime() or nil
        if s.serial and s._vStockInit and s._vStockID==s.id and s._vStockShare==shareRef
            and nowTick<(s._vStockUntil or 0) then
            vLabel,vVal,vPlain=s._vStockLabel,s._vStockVal,s._vStockPlain
        else
            vLabel,vVal,vPlain=liveVendorStock(s.id)
            if s.serial then
                s._vStockInit,s._vStockID,s._vStockShare,s._vStockUntil=true,s.id,shareRef,nowTick+2
                s._vStockLabel,s._vStockVal,s._vStockPlain=vLabel,vVal,vPlain
            end
        end
        if vLabel and vVal then add(vLabel,vVal,85,vPlain) end
    end
    local seconds=N.itemSeconds(s.id)
    s.itemSeconds=seconds
    s.timed=seconds~=nil
    if seconds then
        add(T("재사용","Cooldown"),seconds..T("초","s"),105)
    else
        local usable,resource=ask(C_Item and C_Item.IsUsableItem or IsUsableItem,key)
        local ability,spell=ask(C_Item and C_Item.GetItemSpell or GetItemSpell,key)
        s.eventSpell=num(spell) or s.eventSpell
        s.useAbility=str(ability)~=nil
        s.itemUsable,s.itemResource=usable,resource
        if s.useAbility and usable==false then
            add(T("사용","Use"),resource and T("자원 부족","Resource") or T("불가","Unavailable"),82)
        end
    end
end

local function chargeState(s,add,id,priority)
    local get=C_Spell and C_Spell.GetSpellCharges or GetSpellCharges
    if not get then return end
    local ok,raw,limit,start,duration,rate=pcall(get,id)
    if not ok or (issecretvalue and issecretvalue(raw)) then return nil,nil,true end
    if raw==nil then return end
    local available,cap
    if type(raw)=="table" then
        available,cap=num(field(raw,"currentCharges")),num(field(raw,"maxCharges"))
        start,duration,rate=field(raw,"cooldownStartTime"),field(raw,"cooldownDuration"),field(raw,"chargeModRate")
    else
        available,cap=num(raw),num(limit)
    end
    if not available or available<0 or available%1~=0 or (cap and (cap<1 or cap%1~=0 or available>cap)) then
        return nil,nil,true
    end
    add(T("충전","Charges"),cap and (available.." / "..cap) or available,priority)
    local nextCharge
    if cap and available<cap then
        nextCharge=remain(start,duration,rate)
        if nextCharge then
            s.timed=true

            add(T("다음 충전","Next charge"),nextCharge..T("초","s"),available>0 and 79 or 0)
        end
    end
    return available,nextCharge
end
local function exhausted(add,left,recharge)
    local delay=math.max(left or 0,recharge or 0)
    if delay>0 then add(T("재사용","Cooldown"),delay..T("초","s"),96)
    else add(T("사용","Use"),T("불가","Unavailable"),91) end
end
local function spell(s,add)
    local id=s.id
    s.icon,s.timed=nil,false
    s.spellUsable,s.spellLow=nil,nil
    if not num(id) or id<1 or id%1~=0 then return end
    local info=ask(C_Spell and C_Spell.GetSpellInfo,id)
    local found=field(info,"spellID") or field(info,"spellId")
    if (found and found~=id) or (s.shownSpell and s.shownSpell~=id)
        or (s.getter=="GetSpellByID" and num(s.arg1) and s.arg1~=id)
        or (issecretvalue and type(info)=="table" and (issecretvalue(info.spellID) or issecretvalue(info.spellId))) then
        s.iconCount,s.special=nil,true
        return
    end
    if s.kind=="aura" then

        s.iconCount=nil
        local a,filter=C_UnitAuras,s.arg3
        if s.getter=="GetUnitBuff" then filter="HELPFUL" end
        if s.getter=="GetUnitDebuff" then filter="HARMFUL" end
        local fn=s.getter and s.getter:find("Instance",1,true) and a and a.GetAuraDataByAuraInstanceID
        local aura
        if fn then aura=ask(fn,s.arg1,s.arg2)
        elseif a then aura=ask(a.GetAuraDataByIndex,s.arg1,s.arg2,filter) end
        if field(aura,"spellId")==id and (not s.guid or s.guid==ask(UnitGUID,s.arg1)) then
            local caster=str(field(aura,"sourceUnit"))
            if not N.prefs.hideCaster and caster and N.api.db.unit.showAuraCaster~=false then
                local name
                local priv=N.privacy and N.privacy()
                if priv then
                    local isPlayer,isPet=N.privacyUnitKind(caster)
                    if isPlayer or isPet then
                        local raw=N.rawPlayerName and N.rawPlayerName(caster)
                        if raw then
                            local base=str(ask(UnitName,caster)) or raw
                            local display,changed=N.privacyTransform(priv,"TransformPrimary",caster,base,isPet)
                            name=changed and (display~="" and display or nil) or raw
                        end
                    else
                        name=N.rawPlayerName and N.rawPlayerName(caster) or N.playerName(caster)
                    end
                else
                    name=N.playerName(caster)
                end
                if name and not N.prefs.plainCaster then name=N.coloredUnit(caster,name) end
                if name then add(T("시전자","Caster"),name,97) end
            end
            local stacks=num(field(aura,"applications"))
            s.iconCount=stacks and stacks>1 and stacks or nil
            if not N.prefs.hideStack and stacks and stacks>1 then add(T("중첩","Stacks"),stacks,93) end
            add(T("해제 유형","Dispel type"),str(field(aura,"dispelName")),68)
            local finish=num(field(aura,"expirationTime"))
            if finish and finish>GetTime() then add(T("남은 시간","Remaining"),math.ceil(finish-GetTime())..T("초","s"),90) end
        end
    end
    s.icon=num(field(info,"iconID"))
    local max,min=num(field(info,"maxRange")),num(field(info,"minRange"))
    if max and max>0 then
        local function fmtRange(v)
            local r=math.floor(v*10+.5)/10
            return (string.format("%.1f",r):gsub("%.0$",""))
        end
        local minText=(min and min>0) and fmtRange(min) or nil
        add(T("사거리","Range"),(minText and (minText.."–") or "")..fmtRange(max)..T("미터"," yd"),50)
    end
    local rank=str(ask(C_Spell and C_Spell.GetSpellSubtext or GetSpellSubtext,id))
    if not rank and GetSpellInfo then local _,r=ask(GetSpellInfo,id);rank=str(r) end
    add(T("주문 등급","Spell rank"),rank,42)
    if s.kind=="spell" then N.manaFacts(id,add) end
    local cast=num(field(info,"castTime"))
    if cast and cast>0 and s.kind~="aura" then
        local seconds=string.format("%.2f",cast*.001):gsub("0+$",""):gsub("%.$","")
        add(T("시전 시간","Cast"),seconds..T("초","s"),45)
    end
    if s.kind=="aura" then return end
    local ok,low=ask(C_Spell and C_Spell.IsSpellUsable or IsUsableSpell,id)
    s.spellUsable,s.spellLow=ok,low
    local get=C_Spell and C_Spell.GetSpellCooldown or GetSpellCooldown
    local start,duration,enabled,rate=ask(get,id)
    if type(start)=="table" then
        local cd=start
        start,duration,enabled,rate=field(cd,"startTime"),field(cd,"duration"),field(cd,"isEnabled"),field(cd,"modRate")
    end
    local unavailable=enabled==false or enabled==0 or (get and (not num(start) or not num(duration)))
    local left=not unavailable and remain(start,duration,rate) or nil
    s.timed=left~=nil
    local available,recharge,hidden=chargeState(s,add,id,80)
    if available==0 then return exhausted(add,left,recharge) end
    if left and not available then
        add(T("재사용","Cooldown"),left..T("초","s"),96)
    else
        if ok==false or ok==0 then
            add(T("사용","Use"),(low==true or low==1) and T("자원 부족","Resource") or T("불가","Unavailable"),91)
        elseif (ok==true or ok==1) and not unavailable and not hidden and
            (info or not (C_Spell and C_Spell.GetSpellInfo)) then

            add(T("사용","Use"),T("가능","Ready"),recharge and 74 or 91)
        end
    end
end
local function quest(s,add)
    local q=C_QuestLog
    if not q or not num(s.id) or s.id<=0 then return end
    local level=num(ask(q.GetQuestDifficultyLevel,s.id))
    s.questLevel=level
    if level and level>0 then
        local player=num(ask(UnitLevel,"player"))
        local diff=player and player>0 and ("  ("..string.format("%+d",level-player)..")") or ""
        add(T("퀘스트 레벨","Quest level"),level..diff,48)
    end
    local group=num(ask(q.GetSuggestedGroupSize,s.id))
    if group and group>1 then add(T("권장 인원","Group size"),group,51) end
    local tag=ask(q.GetQuestTagInfo,s.id)
    add(T("유형","Type"),str(field(tag,"tagName")),41)
    local waypoint=str(ask(q.GetNextWaypointText,s.id))
    if waypoint then
        add(T("다음 경유지","Next waypoint"),waypoint,83)
    elseif C_Map and C_Map.GetMapInfo then

        local map=num(ask(GetQuestUiMapID,s.id))
        if map and map>0 and map%1==0 then
            local info=ask(C_Map.GetMapInfo,map)
            if field(info,"mapID")==map then add(T("퀘스트 지역","Quest area"),str(field(info,"name")),72) end
        end
    end
    local total,elapsed=ask(q.GetTimeAllowed,s.id)
    s.timed=num(total) and num(elapsed) and total>elapsed and elapsed>=0 or false
    if s.timed then
        local left=math.ceil(total-elapsed)
        add(T("남은 시간","Remaining"),string.format("%d:%02d",math.floor(left/60),left%60),96)
    end
    if C_QuestLine then
        local info=ask(C_QuestLine.GetQuestLineInfo,s.id)
        local name,step=str(field(info,"questLineName")),num(field(info,"currentQuestLineQuestID"))
        local n=num(field(info,"questLineID"))
        if name and (not step or step==s.id) and not (issecretvalue and issecretvalue(info.currentQuestLineQuestID)) then
            add(T("연계 퀘스트","Quest line"),name,57)
            if s.detail and n and n>0 then add(T("연계 ID","Quest line ID"),n,0) end
        end
    end
    local list=ask(q.GetQuestObjectives,s.id)
    local todo=0
    if type(list)=="table" then
        for i=1,math.min(#list,16) do
            local text=str(field(list[i],"text"))
            if text and field(list[i],"finished")==false then
                todo=todo+1
                add(T("목표 ","Goal ")..todo,text,todo==1 and 93 or todo<=3 and 82 or 35)
            end
        end
    end
    if ask(q.IsFailed,s.id) then add(T("진행","Progress"),T("실패","Failed"),99)
    elseif ask(q.IsComplete,s.id) then add(T("진행","Progress"),T("보고 가능","Ready to turn in"),98)
    elseif ask(q.IsQuestFlaggedCompleted,s.id) then add(T("진행","Progress"),T("완료 기록","Completed"),63) end
end
local externalKeys={"action","gear","objective","source","storage","craft","price","extra"}
local rank={action=110,gear=100,objective=99,source=85,storage=75,craft=71,price=70,extra=60}

local function linkFacts(s,add)
    if not num(s.id) or s.id<=0 then return end
    if s.kind=="currency" then
        local c=ask(C_CurrencyInfo and C_CurrencyInfo.GetCurrencyInfo,s.id)
        if field(c,"currencyID") and field(c,"currencyID")~=s.id then return end
        if field(c,"isHeader") or field(c,"isTypeUnused") then return end
        local count,limit=num(field(c,"quantity")),num(field(c,"maxQuantity"))
        s.icon=num(field(c,"iconFileID"))
        s.quality=num(field(c,"quality"))
        local lifetime=field(c,"useTotalEarnedForMaxQty")
        if count and not N.prefs.hideOwned then
            add(T("보유","Owned"),count..(not lifetime and limit and limit>0 and (" / "..limit) or ""),64)
            if limit and limit>0 then
                local earned=count
                if lifetime then
                    earned=num(field(c,"totalEarned"))
                    if earned then add(T("누적 획득","Lifetime earned"),earned.." / "..limit,65) end
                end
                if earned then add(T("추가 가능","Capacity"),math.max(0,limit-earned),60) end
            end
        end
        local cap=num(field(c,"maxWeeklyQuantity"))
        local now=num(field(c,"quantityEarnedThisWeek"))
        if cap and cap>0 and now and not N.prefs.hideOwned then add(T("이번 주","This week"),now.." / "..cap,63) end
        if field(c,"isAccountWide")==true then add(T("공유","Scope"),T("계정 전체","Account-wide"),61) end
    elseif s.kind=="achievement" then
        local id,_,points,done,month,day,year,description,flags,icon,reward=ask(GetAchievementInfo,s.id)
        if id~=s.id then return end
        s.icon=num(icon) or str(icon)
        if type(done)=="boolean" then add(T("내 기록","Personal"),done and T("달성","Earned") or T("미완료","Incomplete"),70) end
        if num(points) then add(T("점수","Points"),points,52) end
        local category=num(ask(GetAchievementCategory,s.id))
        if category and category>0 then
            add(T("분류 ID","Category ID"),category,0)
            local name,parent=ask(GetCategoryInfo,category)
            if str(name) and s.detail then
                local visited={[category]=true}
                for i=1,6 do
                    if not num(parent) or parent<=0 or visited[parent] then break end
                    visited[parent]=true
                    local label,above=ask(GetCategoryInfo,parent)
                    if not str(label) then break end
                    name,parent=label.." / "..name,above
                end
            end
            add(T("분류","Category"),str(name),0)
        end
        add(T("보상","Reward"),str(reward),64)
        if s.detail or (done==false and not N.combat()) then
            if s.detail and done==true and num(month) and month>=1 and month<=12 and num(day) and day>=1 and day<=31
                and num(year) and year>=0 then
                add(T("달성일","Earned on"),string.format("%d-%02d-%02d",year<100 and 2000+year or year,month,day),0)
            end

            local total=num(ask(GetAchievementNumCriteria,s.id))
            if total and total>0 and total%1==0 and total<=(s.detail and 64 or 8) and GetAchievementCriteriaInfo then
                local count,known=0,true
                for i=1,total do
                    local label,_,ok,current,needed=ask(GetAchievementCriteriaInfo,s.id,i)
                    if type(ok)~="boolean" then known=false
                    elseif ok then count=count+1 end
                    if s.detail and str(label) and type(ok)=="boolean" then
                        local value=ok and T("달성","Done") or T("미완료","Incomplete")
                        if not ok and num(needed) and needed>1 and num(current) then value=current.." / "..needed end
                        add(T("내 조건 ","My goal ")..i.."  "..label,value,0)
                    end
                end
                if known then add(T("내 달성 조건","My criteria"),count.." / "..total,68) end
            end
        end
    elseif s.kind=="mount" then
        local name,id,icon,active,usable,source,favorite,factionOnly,side,hidden,owned=ask(C_MountJournal and C_MountJournal.GetMountInfoByID,s.id)
        if not str(name) then return end
        s.icon=num(icon) or str(icon)
        if num(id) then add(T("주문 ID","Spell ID"),id,0) end
        if not N.prefs.hideOwned and type(owned)=="boolean" then add(T("수집","Collected"),owned and T("보유","Yes") or T("미보유","No"),66) end
        if type(usable)=="boolean" then add(T("사용","Use"),usable and T("가능","Ready") or T("불가","Unavailable"),70) end
        if s.detail or not N.prefs.hideSource then
            local _,lore,where=ask(C_MountJournal.GetMountInfoExtraByID,s.id)
            if not N.prefs.hideSource then add(T("획득처","Source"),str(where),58) end
            if s.detail then add(T("설명","Lore"),str(lore),0) end
        end
    end
end

local function actionFacts(s,add)
    s.icon,s.timed,s.petSpellID,s.petAuto,s.petCharges=nil,false,nil,nil,nil
    if s.kind=="petaction" then s.special=true end
    local slot=num(s.arg1)
    if not slot or slot<1 or slot%1~=0 then return end
    if s.kind=="totem" and s.getter=="GetTotem" then
        local exists,_,start,duration,icon,rate,spellID=ask(GetTotemInfo,slot)
        if exists~=true then return end
        s.icon=num(icon)
        local left=num(ask(GetTotemTimeLeft,slot)) or remain(start,duration,rate)
        s.timed=left and left>0 or false
        if s.timed then add(T("남은 시간","Remaining"),math.ceil(left)..T("초","s"),90) end
        if num(spellID) and spellID>0 then add(T("주문 ID","Spell ID"),spellID,0) end
    elseif s.kind=="petaction" and s.getter=="GetPetAction" then
        local name,texture,token,active,toggle,auto,spellID=ask(GetPetActionInfo,slot)
        if not str(name) then return end
        local id=num(spellID)
        if id and (id<1 or id%1~=0) then id=nil end

        if s.petPacket~=s.data then s.petPacket,s.petKnownID=s.data,nil end
        if (num(s.id) and s.id>0 and s.id~=slot and s.id~=id) or (s.shownSpell and s.shownSpell~=id) then return end
        if s.petKnownID and s.petKnownID~=id then return end
        s.petKnownID,s.petSpellID=id,id
        if token and str(texture) then texture=N.public(_G[texture]) end
        s.icon=num(texture) or str(texture)
        s.petAuto=toggle and type(auto)=="boolean"
        if s.petAuto then add(T("자동 시전","Auto-cast"),auto and T("켬","On") or T("끔","Off"),81) end
        if id then add(T("주문 ID","Spell ID"),id,0) end
        local start,duration,enabled,rate=ask(GetPetActionCooldown,slot)
        local left=enabled~=false and enabled~=0 and remain(start,duration,rate) or nil
        s.timed=left~=nil
        if id then
            local available,recharge=chargeState(s,add,id,80)
            s.petCharges=available~=nil
            if available==0 then return exhausted(add,left,recharge) end
            if available then return end
        end
        if left then add(T("재사용","Cooldown"),left..T("초","s"),95) end
    end
end
local function collectionFacts(s,add)
    if s.kind=="instancelock" then
        local link=str(field(s.data,"hyperlink")) or (s.getter=="GetHyperlink" and str(s.arg1))
        if not link then return end
        local map,diff=link:match("instancelock:[^:|]+:(%d+):(%d+):")
        if not map or not diff then return end
        local difficulty=num(tonumber(diff))
        if difficulty and difficulty>0 then add(T("난이도","Difficulty"),str(ask(GetDifficultyInfo,difficulty)),66) end
        if num(tonumber(map)) and tonumber(map)>0 then add(T("지도 ID","Map ID"),map,0) end
        return
    end
    local id=num(s.id)
    if not id or id<=0 then return end
    if s.kind=="toy" then
        local itemID,_,icon=ask(C_ToyBox and C_ToyBox.GetToyInfo,id)
        if itemID~=id then return end
        s.icon=num(icon)
        local owns=ask(PlayerHasToy,id)
        if not N.prefs.hideOwned and type(owns)=="boolean" then add(T("수집","Collected"),owns and T("보유","Yes") or T("미보유","No"),70) end
    elseif s.kind=="equipmentset" then
        local name,icon,set,equipped,total,worn,bag,missing=ask(C_EquipmentSet and C_EquipmentSet.GetEquipmentSetInfo,id)
        if not str(name) or set~=id then return end
        s.icon=num(icon) or str(icon)
        if num(total) and total>0 and num(worn) then add(T("착용","Worn"),worn.." / "..total,66) end
        if num(missing) and missing>0 then add(T("없는 장비","Missing"),missing,82) end
    elseif s.kind=="flyout" then
        local name,_,count=ask(GetFlyoutInfo,id)
        if str(name) and num(count) then add(T("주문 수","Spells"),count,60) end
    elseif s.kind=="macro" then
        local name,icon=ask(GetMacroInfo,id)
        if str(name) then s.icon=num(icon) or str(icon) end
    elseif s.kind=="recipe" then
        local linked=C_TradeSkillUI and ((C_TradeSkillUI.IsTradeSkillLinked and ask(C_TradeSkillUI.IsTradeSkillLinked)==true)
            or (C_TradeSkillUI.IsTradeSkillGuild and ask(C_TradeSkillUI.IsTradeSkillGuild)==true))
        if linked then return end
        local info=ask(C_TradeSkillUI and C_TradeSkillUI.GetRecipeInfo,id)
        if field(info,"recipeID")~=id then return end
        s.icon=num(field(info,"icon"))
        local known=field(info,"learned")
        if type(known)=="boolean" then add(T("제조법","Recipe"),known and T("배움","Learned") or T("미습득","Unknown"),65) end
    elseif s.kind=="battlepet" or s.kind=="companionpet" then
        local name,icon,_,_,source,lore,_,canBattle=ask(C_PetJournal and C_PetJournal.GetPetInfoBySpeciesID,id)
        if not str(name) then return end
        s.icon=num(icon)
        if N.petLevel and canBattle==true then N.petLevel(s,add) end
        if not N.prefs.hideSource then add(T("획득처","Source"),str(source),58) end
        add(T("설명","Lore"),str(lore),0)
        local count,cap=ask(C_PetJournal.GetNumCollectedInfo,id)
        if not N.prefs.hideOwned and num(count) and num(cap) then add(T("수집","Collected"),count.." / "..cap,66) end
    end
end

local roster
local function memberFor(api,club,guid)
    local now=GetTime()
    if not roster or roster.club~=club or now>=roster.untilTime then
        local ids=ask(api.GetClubMembers,club)
        roster={club=club,ids=type(ids)=="table" and ids or {},next=1,byGUID={},untilTime=now+30}
    end
    local index=roster.byGUID[guid]
    if index then
        local info=ask(api.GetMemberInfo,club,index)
        if field(info,"guid")==guid then return info end
        return
    end
    while roster.next<=math.min(#roster.ids,1000) do
        local id=field(roster.ids,roster.next)
        roster.next=roster.next+1
        if num(id) or str(id) then
            local info=ask(api.GetMemberInfo,club,id)
            local key=str(field(info,"guid"))
            if key then roster.byGUID[key]=id end
            if key==guid then return info end
        end
    end
end
local function noteText(value)
    if not str(value) then return end

    return str(value:gsub("[|\1-\31\127]"," "):gsub("%s+"," "):gsub("^ ",""):gsub(" $",""))
end
local function notes(s)
    local p,api=N.prefs,C_Club
    if p.hideGuild or not (p.showGuildMemberNote or p.showGuildOfficerNote) or not api
        or s~=N.active or not s.guid:match("^Player%-") or N.combat()
        or ask(UnitGUID,s.unit)~=s.guid then return end
    local officer=p.showGuildOfficerNote and ask(C_GuildInfo and C_GuildInfo.CanViewOfficerNote)==true
    if not p.showGuildMemberNote and not officer then return end
    local ownGuild=str(ask(GetGuildInfo,"player"))
    if not ownGuild or str(ask(GetGuildInfo,s.unit))~=ownGuild then return end
    local club=ask(api.GetGuildClubId)
    if not (num(club) or str(club)) then return end
    local record=memberFor(api,club,s.guid)
    if not record then return end
    local public=p.showGuildMemberNote and noteText(field(record,"memberNote"))
    local private=officer and noteText(field(record,"officerNote"))
    return public,private
end

function N.purgeGuildNotes(s)
    if not s or not s.guildView then return end
    if s.faceBody==s.guildView then s.faceBody=s.guildBase end
    for i=s.noteStart,#s.guildView do
        local row=N.card and N.card.pool[i]
        if row and row.left.bzText==s.guildView[i][1] then
            row.left:SetText("")
            row.left.bzText=nil
            row.left:Hide()
        end
    end
    s.guildBase,s.guildView,s.noteStart=nil,nil,nil
end
local function addNotes(s)
    local public,private=notes(s)
    if not public and not private then N.purgeGuildNotes(s);return end
    local base=s.faceBody or s.body
    if not base then return end
    local a=public and T("길드원 메모  ","Member note  ")..public
    local b=private and T("관리자 메모  ","Officer note  ")..private
    local view=s.guildView
    if view and s.noteStart==#base+1
        and view[s.noteStart][1]==(a or b) and #view==#base+(a and b and 2 or 1)
        and (not a or not b or view[#view][1]==b) then
        for i=1,#base do view[i]=base[i] end
        s.guildBase,s.faceBody=s.faceBody,view
        return
    end
    N.purgeGuildNotes(s)
    view={}
    for i=1,#base do view[i]=base[i] end
    s.noteStart=#base+1
    if a then view[#view+1]={a,"",.68,.88,.81} end
    if b then view[#view+1]={b,"",1,.81,.51} end
    s.guildBase,s.guildView,s.faceBody=s.faceBody,view,view
end
local function otherMap(s)
    if not N.prefs.foreignMapOnly or s.unit=="player" or ask(UnitIsUnit,"player",s.unit) then return true end
    if s.mapTime~=s.checkedMapTime then
        s.checkedMapTime=s.mapTime
        local get=C_Map and C_Map.GetBestMapForUnit
        local mine,theirs=num(ask(get,"player")),num(ask(get,s.unit))
        s.otherMap=mine and theirs and mine>0 and theirs>0 and mine~=theirs
    end
    return s.otherMap
end
local function shortNumber(n)
    if n<1000 then return tostring(n) end
    local scale,suffix=1000,"k"
    if n>=999950000 then scale,suffix=1e9,"B"
    elseif n>=999950 then scale,suffix=1e6,"M" end
    return string.format("%.1f",n/scale):gsub("%.0$","")..suffix
end
local function shortMeter(text)
    if not str(text) then return end
    local a,b=text:match("^(%d+) / (%d+)$")
    if not a then return text end
    return shortNumber(tonumber(a)).." / "..shortNumber(tonumber(b))
end
local function splitLeadingIcons(text)
    if type(text)~="string" then return "","" end
    local i=1
    while true do
        local _,finish=text:find("^|T[^|]*|t%s*",i)
        if not finish then break end
        i=finish+1
    end
    return text:sub(1,i-1),text:sub(i)
end
local function stripColors(text)
    if type(text)~="string" then return "" end
    return (text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^%s+",""):gsub("%s+$",""))
end
local function findPetOwnerUnit(u)
    if not str(u) then return nil end
    if u=="pet" or ask(UnitIsUnit,"pet",u)==true then return "player" end
    if u:match("^partypet%d+$") or u:match("^raidpet%d+$") then return u:gsub("pet","") end
    if type(GetNumGroupMembers)~="function" or type(UnitIsUnit)~="function" then return nil end
    local raid=ask(IsInRaid)
    local n=math.min(40,num(ask(GetNumGroupMembers)) or 0)
    local limit=raid and n or math.min(4,n-1)
    for i=1,limit do
        local petToken=(raid and "raidpet" or "partypet")..i
        if ask(UnitIsUnit,petToken,u)==true then
            return (raid and "raid" or "party")..i
        end
    end
    return nil
end
local function findPetSubtitleLine(body,ownerName)
    if type(body)~="table" then return nil,nil end
    for i=2,math.min(#body,10) do
        local text=str(field(body[i],1))
        if text then
            local value=stripColors(text):gsub("^<([^<>]+)>$","%1")
            local who,tail=value:match("^(.+)(의%s+애완동물)$")
            if not who then who,tail=value:match("^(.+)(의%s+친구)$") end
            if not who then who,tail=value:match("^(.+)(의%s+소환수)$") end
            if not who then who,tail=value:match("^(.+)(의%s+야수)$") end
            if not who then who,tail=value:match("^(.+)(의%s+하수인)$") end
            if not who then who,tail=value:match("^(.+)('s%s+Companion)$") end
            if not who then who,tail=value:match("^(.+)('s%s+Pet)$") end
            if not who then who,tail=value:match("^(.+)('s%s+Minion)$") end
            if who then
                if not ownerName or stripColors(who)==ownerName then
                    return value,tail
                end
            else
                local ownerTag=value:match("^주인%s*:%s*(.+)$") or value:match("^Owner%s*:%s*(.+)$")
                if ownerTag and (not ownerName or stripColors(ownerTag)==ownerName) then
                    return value,nil
                end
            end
        end
    end
    return nil,nil
end
local function rebuildTopRows(s)
    s.top,s.next=nil,nil
    for i=1,s.used do
        local row=s.rows[i]
        local p=row and row.rank or 0
        if p>0 then
            if not s.top or p>s.top.rank then s.next,s.top=s.top,row
            elseif not s.next or p>s.next.rank then s.next=row end
        end
    end
end
local function removeUnitRows(s,dropLabels)
    if not s.rows or s.used<=0 then return end
    local write=0
    for i=1,s.used do
        local row=s.rows[i]
        if row and not dropLabels[row[1]] then
            write=write+1
            s.rows[write]=row
        end
    end
    if write~=s.used then
        for i=write+1,s.used do s.rows[i]=nil end
        s.used=write
        rebuildTopRows(s)
    end
end
local function updateUnitRow(s,label,newValue)
    if not s.rows or s.used<=0 then return end
    for i=1,s.used do
        local row=s.rows[i]
        if row and row[1]==label then row[2]=newValue end
    end
end
local function rewriteWatchers(s,priv)
    if not s.watchCount or s.watchCount<=0 or not s.rows or s.used<=0 then return end
    local prefix=T("선택한 파티원","Targeted by")
    local targetRow
    for i=1,s.used do
        local row=s.rows[i]
        if row and row.rank==46 and row[1]:find(prefix,1,true)==1 then
            targetRow=row
            break
        end
    end
    if not targetRow or type(GetNumGroupMembers)~="function" or type(UnitIsUnit)~="function" then return end
    local raid=ask(IsInRaid)
    local n=math.min(40,num(ask(GetNumGroupMembers)) or 0)
    local limit=raid and n or math.min(4,n-1)
    local names
    local count=0
    local detail=s.detail==true
    for i=1,limit do
        local party=(raid and "raid" or "party")..i
        if ask(UnitIsUnit,party.."target",s.unit)==true and ask(UnitIsUnit,"player",party)==false then
            count=count+1
            if detail or count<=2 then
                local raw=detail and N.rawPlayerName(party) or str(ask(UnitName,party))
                if raw then
                    local base=str(ask(UnitName,party)) or raw
                    local display,changed=N.privacyTransform(priv,"TransformPrimary",party,base,false)
                    local shown=changed and display or raw
                    if shown~="" then
                        names=names or {}
                        names[#names+1]=N.coloredUnit(party,shown)
                    end
                end
            end
        end
    end
    if names and #names>0 then
        s.watchNames=table.concat(names,", ")
        targetRow[1]=prefix.." ("..s.watchCount..")"
        targetRow[2]=s.watchNames
    else
        s.watchNames=nil
        targetRow[1]=prefix
        targetRow[2]=tostring(s.watchCount)
    end
end
local function isGuildText(text,rawGuild,rawGuildRealm)
    if not rawGuild or type(text)~="string" or text=="" then return false end
    local clean=stripColors(text)
    if clean==rawGuild or clean=="<"..rawGuild..">" or clean:find("<"..rawGuild.."> ",1,true)==1 then
        return true
    end
    if rawGuildRealm and rawGuildRealm~="" then
        if clean=="<"..rawGuild.."-"..rawGuildRealm..">" or clean==rawGuild.."-"..rawGuildRealm
            or clean:find("<"..rawGuild.."-"..rawGuildRealm..">",1,true)==1 then
            return true
        end
    end
    return false
end
local function applyUnitPrivacy(s)
    local priv=N.privacy and N.privacy()
    if not priv then
        if s.privacySig~=nil then
            s.privacySig,s.privacyView,s.privacyBase=nil,nil,nil
            s.plan=nil
        end
        return false
    end
    local u=s.unit
    if not str(u) then return false end
    rewriteWatchers(s,priv)
    local isPlayer,isPet=N.privacyUnitKind(u,s.guid,s)
    if not isPlayer and not isPet then
        if s.privacySig~=nil then
            s.privacySig,s.privacyView,s.privacyBase=nil,nil,nil
            s.plan=nil
        end
        return false
    end
    local base=s.faceBody or s.body
    if type(base)~="table" or not base[1] then return false end
    local _,titleTail=splitLeadingIcons(base[1][1])
    local rawName=str(ask(UnitName,u)) or stripColors(titleTail)
    local displayName,nameChanged=N.privacyTransform(priv,"TransformPrimary",u,rawName,isPet)
    local rawGuild,rawGuildRealm
    local displayGuild,guildChanged=nil,false
    local rawOwner,rawSubLine,rawSubTail,displayOwner,ownerChanged=nil,nil,nil,nil,false
    local ownerUnit
    if isPlayer then
        local g,_,_,gr=ask(GetGuildInfo,u)
        rawGuild,rawGuildRealm=str(g),str(gr)
        if not rawGuild then
            for i=2,math.min(#base,4) do
                local clean=stripColors(base[i][1])
                local gTag=clean:match("^<([^<>]+)>$")
                if gTag and gTag~="" then rawGuild=gTag;break end
            end
        end
        if rawGuild then
            displayGuild,guildChanged=N.privacyTransform(priv,"TransformSecondary",u,rawGuild,false)
        end
    elseif isPet then
        ownerUnit=findPetOwnerUnit(u)
        rawOwner=(ownerUnit and N.rawPlayerName(ownerUnit)) or s.petOwnerText
        rawSubLine,rawSubTail=findPetSubtitleLine(s.body,s.petOwnerText or rawOwner)
        local subInput=rawSubLine
        local syntheticTail
        if not subInput and rawOwner then
            syntheticTail=N.ko and "의 소환수" or "'s Pet"
            subInput=rawOwner..syntheticTail
        end
        if subInput then
            local subOut,changed=N.privacyTransform(priv,"TransformSecondary",u,subInput,true)
            if changed then
                ownerChanged=true
                if subOut=="" then
                    displayOwner=""
                else
                    local tail=rawSubTail or syntheticTail
                    if tail and #subOut>#tail and subOut:sub(-#tail)==tail then
                        displayOwner=subOut:sub(1,-#tail-1)
                    else
                        displayOwner=subOut
                    end
                end
            end
        end
    end
    if not nameChanged and not guildChanged and not ownerChanged then
        if isPet and ownerUnit and rawOwner then
            updateUnitRow(s,T("주인","Owner"),rawOwner)
        end
        if s.privacySig~=nil then
            s.privacySig,s.privacyView,s.privacyBase=nil,nil,nil
            s.plan=nil
        end
        return false
    end
    local view={}
    local row1=base[1]
    if nameChanged then
        local badges=splitLeadingIcons(row1[1])
        local newTitle=displayName=="" and badges:gsub("%s+$","") or (badges..displayName)
        view[1]={newTitle,row1[2],row1[3],row1[4],row1[5],row1[6],row1[7],row1[8]}
    else
        view[1]=row1
    end
    for i=2,#base do
        local row=base[i]
        local text=row[1] or ""
        local skip=false
        local replaced
        if isPlayer and guildChanged then
            local tabard,rest=text:match("^(|TInterface\\Icons\\INV_Shirt_GuildTabard_01:[^|]+|t%s*)(.*)$")
            if tabard then
                if displayGuild=="" then
                    skip=true
                else
                    local colorCode=rest:match("^(|c%x%x%x%x%x%x%x%x)")
                    local wrapped=(displayGuild:sub(1,1)=="<" and displayGuild:sub(-1)==">") and displayGuild or ("<"..displayGuild..">")
                    if colorCode then wrapped=colorCode..wrapped.."|r" end
                    replaced={tabard..wrapped,"",row[3],row[4],row[5],row[6],row[7],row[8]}
                end
            elseif isGuildText(text,rawGuild,rawGuildRealm) then
                if displayGuild=="" then
                    skip=true
                else
                    local wrapped=(displayGuild:sub(1,1)=="<" and displayGuild:sub(-1)==">") and displayGuild or ("<"..displayGuild..">")
                    replaced={wrapped,row[2],row[3],row[4],row[5],row[6],row[7],row[8]}
                end
            end
        elseif isPet and ownerChanged and rawSubLine then
            local clean=stripColors(text):gsub("^<([^<>]+)>$","%1")
            if clean==rawSubLine then
                if displayOwner=="" then
                    skip=true
                else
                    local subText=rawSubTail and (displayOwner..rawSubTail) or displayOwner
                    replaced={subText,row[2],row[3],row[4],row[5],row[6],row[7],row[8]}
                end
            end
        end
        if not skip then view[#view+1]=replaced or row end
    end
    s.privacyBase=s.faceBody
    s.privacyView=view
    s.faceBody=view
    if s.companionOnly and isPet and ownerChanged then
        s.privacyOwnerSaved=true
        s.privacyOwnerRaw=s.petOwnerText
        s.privacyOwnerBody=s.companionBody
        s.petOwnerText=(displayOwner~="" and displayOwner) or nil
    end
    local drop={}
    local hasDrop=false
    if nameChanged then
        if displayName=="" then
            drop[T("이름","Name")]=true;hasDrop=true
        else
            updateUnitRow(s,T("이름","Name"),displayName)
        end
        if isPlayer then
            drop[T("서버","Realm")]=true;hasDrop=true
        end
    end
    if isPlayer and guildChanged then
        drop[T("길드 계급","Guild rank")]=true
        drop[T("길드 서버","Guild realm")]=true
        hasDrop=true
        if displayGuild=="" then
            drop[T("길드","Guild")]=true
        else
            updateUnitRow(s,T("길드","Guild"),displayGuild)
        end
    elseif isPet then
        if ownerChanged then
            if displayOwner=="" then
                drop[T("주인","Owner")]=true;hasDrop=true
            else
                updateUnitRow(s,T("주인","Owner"),displayOwner)
            end
        elseif ownerUnit and rawOwner then
            updateUnitRow(s,T("주인","Owner"),rawOwner)
        end
    end
    if hasDrop then removeUnitRows(s,drop) end
    if s.detail==true and type(s.body)=="table" and s.body[1] then
        local cleanBody={}
        if nameChanged then
            cleanBody[1]={displayName,s.body[1][2],s.body[1][3],s.body[1][4],s.body[1][5],s.body[1][6],s.body[1][7],s.body[1][8]}
        else
            cleanBody[1]=s.body[1]
        end
        for i=2,#s.body do
            local row=s.body[i]
            local skip=false
            local replaced
            if isPlayer and guildChanged and isGuildText(row[1],rawGuild,rawGuildRealm) then
                if displayGuild=="" then skip=true
                else
                    local wrapped=(displayGuild:sub(1,1)=="<" and displayGuild:sub(-1)==">") and displayGuild or ("<"..displayGuild..">")
                    replaced={wrapped,row[2],row[3],row[4],row[5],row[6],row[7],row[8]}
                end
            elseif isPet and ownerChanged and rawSubLine then
                local clean=stripColors(row[1]):gsub("^<([^<>]+)>$","%1")
                if clean==rawSubLine then
                    if displayOwner=="" then skip=true
                    else replaced={(rawSubTail and (displayOwner..rawSubTail) or displayOwner),row[2],row[3],row[4],row[5],row[6],row[7],row[8]} end
                end
            end
            if not skip then cleanBody[#cleanBody+1]=replaced or row end
        end
        s.body=cleanBody
    end
    local sig=table.concat({
        nameChanged and ("1:"..displayName) or "0",
        guildChanged and ("1:"..(displayGuild or "")) or "0",
        ownerChanged and ("1:"..(displayOwner or "")) or "0",
        tostring(#view),
    },"\031")
    if s.privacySig~=sig then
        s.privacySig=sig
        s.plan=nil
    end
    return isPlayer and guildChanged
end
local function unitCard(s,add)
    if s.guildView and s.faceBody==s.guildView then s.faceBody=s.guildBase end
    if s.privacyView and s.faceBody==s.privacyView then s.faceBody=s.privacyBase end
    if s.privacyOwnerSaved then
        if s.companionBody==s.privacyOwnerBody then s.petOwnerText=s.privacyOwnerRaw end
        s.privacyOwnerSaved,s.privacyOwnerRaw,s.privacyOwnerBody=nil,nil,nil
    end
    N.unitInfo(s,add)
    local suppressGuildNotes=applyUnitPrivacy(s)
    if s.companionOnly then return end
    if N.prefs.compactVitals then
        s.healthString=shortMeter(s.healthString)
        s.resource=shortMeter(s.resource)
    end
    if suppressGuildNotes then N.purgeGuildNotes(s)
    else addNotes(s) end
    if not s.privacySig and s.unit and s.isPlayer then
        local gf = rawget(_G, "BayzUI_GroupFinder")
        if type(gf) == "table" and type(gf.GetCompanionSummary) == "function" then
            local okC, compTxt = pcall(gf.GetCompanionSummary, s.unit, s.name)
            if okC and str(compTxt) and compTxt ~= "" then
                add(T("동행", "History"), compTxt, 1)
            end
        end
    end
end
local handlers={unit=unitCard,item=item,spell=spell,aura=spell,quest=quest,
    currency=linkFacts,achievement=linkFacts,mount=linkFacts,totem=actionFacts,petaction=actionFacts,
    toy=collectionFacts,equipmentset=collectionFacts,flyout=collectionFacts,macro=collectionFacts,
    recipe=collectionFacts,battlepet=collectionFacts,companionpet=collectionFacts,instancelock=collectionFacts}
local function insert(s,label,value,p,moneyText)
    if num(value) then value=tostring(value) end
    if not str(value) or not str(label) then return end
    if s.kind=="unit" then
        if N.prefs.foreignMapOnly and value==s.region and label==T("위치","Location") and not otherMap(s) then return end
        if N.prefs.hidePvpText and label==T("상태","Status") and value==s.status then
            if value=="PvP" then s.status=nil;return end
            local mark=value:match("^(|T.-|t) PvP$")
            if mark then s.status=mark;value=mark end
        end
    end
    label,value=N.clean(label),N.clean(value)
    if label=="" or value=="" then return end
    if p>0 and not s.detail and s.kind~="unit" and inBody(s,label,value) then p=0 end
    for i=1,s.used do
        local seen=s.rows[i]
        if seen[1]==label and seen[2]==value then return end
        if s.kind=="quest" and p>0 and seen.rank>0 and seen[2]==value then p=0 end
    end
    local count=s.used+1
    local row=s.rows[count] or {}
    row[1],row[2],row.rank,row.moneyText=label,value,p,moneyText
    s.rows[count],s.used=row,count
    if p>0 then
        if not s.top or p>s.top.rank then s.next,s.top=s.top,row
        elseif not s.next or p>s.next.rank then s.next=row end
    end
end
function N.summarize(s)
    s.rows=s.rows or {}
    s.add=s.add or function(label,v,p,moneyText) insert(s,label,v,p,moneyText) end
    s.top,s.next,s.used=nil,nil,0
    if not N.linesEnabled() then N.purgeGuildNotes(s);return end
    if s.unitText or s.mapPin then return end
    if N.collectionSource and (s.kind=="text" or s.kind=="item") then
        s.wardrobeKind,s.wardrobeID=N.collectionSource(s)
    end
    local special=N.specialLink and N.specialLink(s,s.add)
    s.typedOnly=special==true
    local f=handlers[s.kind]
    if f and not special then f(s,s.add) end
    if s.companionOnly then s.typedOnly=true;return end
    if not N.prefs.hideIcon and num(s.icon) and s.icon>0 then s.add(T("아이콘 ID","Icon ID"),s.icon,0) end
    N.checkedFacts(s,s.add)

    if s.typedOnly then return end
    for i=1,#externalKeys do
        local k=externalKeys[i]
        local e=s.external[k]
        if e and (k~="source" or (not N.prefs.hideSource and N.api.db.item.showSourceInfo~=false))
            and (k~="storage" or (not N.prefs.hideOwned and (not N.prefs.stockOnShift or ask(IsShiftKeyDown))
                and N.prefs.stockView~="bag" and N.prefs.stockView~="bank")) and (k~="price" or not N.prefs.hidePrices)
            then insert(s,e[1],e[2],rank[k]) end
    end
    if N.prefs.showIDs and not special and not s.special and not s.next and num(s.id) and s.id>0 then
        s.idSummary=s.idSummary or {"ID",tostring(s.id),rank=1}
        if s.top then s.next=s.idSummary else s.top=s.idSummary end
    end
    if s.providerRows and #s.providerRows>0 then
        local native={}
        if s.body then
            for i=1,#s.body do
                local line=s.body[i]
                native[line[1].."\031"..line[2]]=true
            end
        end
        for i=1,#s.providerRows do
            local l=s.providerRows[i]
            if (not l[3] or l[3]~=s.primarySource) and not native[l[1].."\031"..l[2]] then
                if l[2]~="" then insert(s,l[1],l[2],0)
                elseif l[1]~="" then insert(s,T("추가","More"),l[1],0) end
            end
        end
    end
end

local function family(s,e)
    local name=e[1]
    if name==T("획득처","Source") or e.rank==76 or e.rank==85 or e.rank==57 then return 2 end
    if name==T("보유 수량","Owned") or name==T("보유","Owned") or e.rank==75 then return 3 end
    if e.rank==31 or e.rank==32 or e.rank==33 or e.rank==35 or e.rank==54 or e.rank==70 or e.rank==101
        or name:find(T("구입","Buy"),1,true)==1 then return 4 end
    return 1
end
local function factOffset(width)
    return math.floor(math.min(96,math.max(72,width*.31)))
end
-- 획득처처럼 긴 값은 한 줄에 다 들어가지 않으면 두 줄로 쓴다
local function tallFact(s,row)
    local seen=s.tallText
    if not seen then seen={};s.tallText=seen end
    local value=row[2]
    if seen[value]==nil then
        seen[value]=N.textSpan(value)>s.room-factOffset(s.room)-2
    end
    return seen[value]
end
function N.factsGrew(s)
    if s.bagView then return false end
    local seen=s.tallText or {}
    for i=1,s.used do
        local row=s.rows[i]
        if row.rank>0 and seen[row[2]]==nil and tallFact(s,row) then return true end
    end
    return false
end
local function selectFacts(s,limit)
    local pick=s.picks or {}
    s.picks=pick
    local height,count,extras=0,0,0
    local seen=s.selectedFamilies or {}
    s.selectedFamilies=seen
    for i=1,4 do seen[i]=nil end
    local function include(v)
        if not v or v==s.idSummary or count>=7 then return end
        local group=family(s,v)
        if group==4 and v[1]==T("판매","Sell") and s.hasVendorPrice and not s.sale then return end
        local extra=v~=s.top and v~=s.next
        if extra and extras>=5 then return end
        local nextHeight=height+16+(seen[group] and 0 or 14)
        if nextHeight>limit then return end
        v.tall=nil
        count=count+1
        if extra then extras=extras+1 end
        pick[count]=v
        v.group=group
        seen[group]=true
        height=nextHeight
    end
    include(s.top);include(s.next)
    for i=1,s.used do
        local row=s.rows[i]
        if row~=s.top and row~=s.next and (row.rank>=25 or row[1]==T("수집 상태","Collection")) then include(row) end
    end

    for i=1,s.used do
        local row=s.rows[i]
        if row~=s.top and row~=s.next and row.rank>0 and row.rank<25 then include(row) end
    end
    s.pickCount=count

    for i=1,count do
        if height+14<=limit and tallFact(s,pick[i]) then pick[i].tall=true;height=height+14 end
    end
    return height
end
function N.prepareItemRows(s,limit)
    if not N.linesEnabled() then return 0 end

    s.hasVendorPrice=nil
    for _,line in ipairs(s.body) do
        local _,stop=line[1]:find(T("판매 가격","Sell Price"),1,true)
        if stop and (line[1]:sub(stop+1)..line[2]):find("%d") then s.hasVendorPrice=true;break end
    end
    local used=selectFacts(s,limit)
    if used==0 then return 0 end
    for i=1,s.used do
        if s.rows[i].rank>0 then tallFact(s,s.rows[i]) end
    end

    if s.place and s.level and not N.prefs.hideItemLevel and not s.external.gear
        and s.selectedFamilies[3] then
        used=math.min(limit,used+16)
    end

    if s.pickCount<2 or (used<60 and s.top and s.next) then used=math.min(60,limit) end
    s.sectionHeight=used
    return used
end
local function hideField(region)
    if region:IsShown() then region:Hide() end
end
local function sectionName(i)
    if i==1 then return T("정보","Info") elseif i==2 then return T("획득","Source")
    elseif i==3 then return T("보유","Owned") else return T("시세","Value") end
end
local function at(font,b,x,y,width,h)
    if font.sectionX==x and font.sectionY==y and font.sectionW==width and font.sectionH==h and font.sectionOwner==b.sectionSerial then return end
    N.placeText(font,b,x,y,width,h,h>16)
    font.sectionX,font.sectionY,font.sectionW,font.sectionH,font.sectionOwner=x,y,width,h,b.sectionSerial
end
function N.paintItemRows(b,s,x,y,width)
    local active=s.kind=="item" and y and s.sectionHeight
    local groups=b.groupLabels
    if not active and not groups then return end
    if not groups then
        groups={}
        b.groupLabels,b.moreFields=groups,{}

        for i=1,4 do
            local head={font=N.label(b,"GameFontHighlightSmall"),bar=b:CreateTexture(nil,"ARTWORK")}
            head.bar:SetColorTexture(.68,.76,.79,.48)
            groups[i]=head
        end
        for i=1,5 do b.moreFields[i]={left=N.label(b),right=N.label(b)} end
    end
    local showField=N.paintLabel
    local extra=0
    if active then
        if not b.sectionSerial then
            for _,row in ipairs(b.summary) do row.right:SetJustifyH("LEFT") end
        end
        b.sectionSerial=s.serial
        selectFacts(s,s.sectionHeight)
        local first,second=false,false
        local marketLead=T("시세 · ","Market · ")
        local lower=y+s.sectionHeight
        local offset=factOffset(width)
        for i=1,4 do
            local head=groups[i]
            if s.selectedFamilies[i] then
                if s.bagView and s.place and (i==3 or i==4 and not s.selectedFamilies[3]) then
                    local size=i==3 and s.selectedFamilies[4] and 28 or 14
                    for k=1,s.pickCount do if s.picks[k].group>=i then size=size+(s.picks[k].tall and 30 or 16) end end
                    y=math.max(y,lower-size)
                end
                local span=N.ko and 28 or 46
                at(head.font,b,x,y+1,span,13)
                showField(head.font,sectionName(i),.66,.74,.78)
                if head.serial~=s.serial or head.y~=y or head.span~=span then
                    head.bar:ClearAllPoints()
                    head.bar:SetPoint("TOPLEFT",b,"TOPLEFT",x+span,-y-7)
                    head.bar:SetSize(math.max(1,width-span),1)
                    head.serial,head.y,head.span=s.serial,y,span
                end
                if not head.bar:IsShown() then head.bar:Show() end
                y=y+14
                for j=1,s.pickCount do
                    local e=s.picks[j]
                    if e.group==i then
                        local row
                        if e==s.top then row=b.summary[1];first=true
                        elseif e==s.next then row=b.summary[2];second=true
                        else
                            extra=extra+1
                            row=b.moreFields[extra]
                        end
                        if s.bagView then
                            if i==2 and (e.rank==76 or e.rank==85) then s.dropY=y end
                            if i==3 then s.stockY=y end
                        end
                        at(row.left,b,x+2,y,offset-6,16)
                        at(row.right,b,x+offset,y,width-offset-2,e.tall and 30 or 16)

                        local caption=e[1]
                        if i==4 and caption:sub(1,#marketLead)==marketLead and #caption>#marketLead then
                            caption=caption:sub(#marketLead+1)
                        end
                        showField(row.left,caption,.78,.85,.89)
                        if e[1]==T("아이템 레벨","Item level") then showField(row.right,e[2],1,.83,.25)
                        elseif i==2 then showField(row.right,e[2],1,.80,.44)
                        elseif e.rank>=80 then showField(row.right,e[2],.68,.91,.39)
                        else showField(row.right,e[2],N.palette("itemInfo",.97,.98,1)) end
                        if s.bagView and i>=2 and ask(row.right.IsTruncated,row.right) then s.moreBagLines=true end
                        y=y+(e.tall and 30 or 16)
                    end
                end
            elseif head then hideField(head.font);hideField(head.bar) end
        end

        if not first then hideField(b.summary[1].left);hideField(b.summary[1].right) end
        if not second then hideField(b.summary[2].left);hideField(b.summary[2].right) end
    elseif b.sectionSerial then
        b.sectionSerial=nil
        for _,head in pairs(groups) do hideField(head.font);hideField(head.bar) end
        for _,row in ipairs(b.summary) do row.right:SetJustifyH("RIGHT") end
    end
    for i=extra+1,#b.moreFields do
        local e=b.moreFields[i]
        hideField(e.left);hideField(e.right)
    end
end

local pinnedRows={}
local pinnedTag="BayzUI - Tooltip"
function N.pinnedItem(frame,data)
    if frame~=ItemRefTooltip or not N.prefs or N.prefs.disabled or not N.linesEnabled() then return end
    if issecretvalue and type(data)=="table" and (issecretvalue(data.id) or issecretvalue(data.hyperlink)) then return end
    if not frame.AddDoubleLine or not frame.AddLine or (frame.IsForbidden and ask(frame.IsForbidden,frame)~=false) then return end
    local id=num(field(data,"id"))
    local name=str(ask(frame.GetName,frame))
    if not id or id<=0 or not name then return end
    local link=str(field(data,"hyperlink"))
    if link and N.itemLinkID(link)~=id then link=nil end
    local key=link or id

    local seen,tagLine,dropped,tagged={},nil,false,false
    for i=1,math.min(60,num(ask(frame.NumLines,frame)) or 0) do
        local left,right=_G[name.."TextLeft"..i],_G[name.."TextRight"..i]
        local l=left and ask(left.IsShown,left)~=false and str(ask(left.GetText,left)) or ""
        local r=right and ask(right.IsShown,right)~=false and str(ask(right.GetText,right)) or ""
        if r==pinnedTag then tagLine=right end
        tagged=r:find("BayzUI - ",1,true)==1
        if l:find(T("드롭:","Drop:"),1,true)==1 then dropped=true end
        l,r=plain(l),plain(r)
        if l~="" then seen[l]=true end
        if r~="" then seen[l..r]=true end
    end
    local prefs,settings=N.prefs,N.api.db.item
    local used=0
    local function add(label,value)
        if num(value) then value=tostring(value) end
        if not str(label) or not str(value) then return end
        local shown=plain(value)
        if seen[plain(label)..shown] or (#shown>2 and not tonumber(shown) and seen[shown]) then return end
        used=used+1
        local row=pinnedRows[used] or {}
        row[1],row[2]=label,value
        pinnedRows[used]=row
    end
    local quality,level,_,_,loc,_,bid,binding=inspectItem(key)
    if not str(loc) then
        local _,_,_,place=ask(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,key)
        loc=place
    end
    local subject={id=id,link=link}
    if str(loc) and N.equipmentSlot(loc) and not prefs.hideItemLevel then
        local actual=N.itemLevel(key,level)
        if actual then add(T("아이템 레벨","Item level"),actual) end
    end
    if not dropped and not prefs.hideSource and settings.showSourceInfo~=false and N.sources[id] then
        add(T("획득처","Source"),N.sources[id])
    end
    if not prefs.hideSource and settings.showSourceInfo~=false then
        local vLabel,vVal=liveVendorStock(id)
        if vLabel and vVal then add(vLabel,vVal) end
    end
    if not prefs.hideOwned and settings.showBagCount~=false then
        add(T("보유 수량","Owned"),stock(subject))
    end
    local auction
    if not prefs.hidePrices and settings.showAuctionPrice~=false and binding~=1 then
        local unit,age,other,isCommunity=market(subject)
        if unit and not other then
            local badgeDisplay,badgePlain=ahRatioBadge(unit,bid)
            local mLabel=isCommunity and age or (T("시세 · ","Market · ")..age)
            addPrice(add,mLabel,0,unit,1,nil,badgeDisplay,badgePlain)
            auction=unit
        end
    end
    if str(loc) and N.equipmentSlot(loc) then
        N.disenchantFacts(id,quality,N.itemLevel(key,level) or level,auction,bid,false,
            function(label,value,shown,text) addPrice(add,label,0,value,1,nil,shown,text) end,add)
    end
    if used==0 then return end

    if tagLine then pcall(tagLine.SetText,tagLine,"")
    elseif not tagged then pcall(frame.AddLine,frame," ") end
    for i=1,used do
        local row=pinnedRows[i]
        pcall(frame.AddDoubleLine,frame,row[1],row[2],.69,.78,.84,1,1,1)
    end
    pcall(frame.AddDoubleLine,frame," ",pinnedTag,0,0,0,.5,.5,.5)
    local sizer=_G.BayzUITooltipTagSizer
    if type(sizer)=="table" and type(sizer.Refit)=="function" then pcall(sizer.Refit,frame) end

    if ask(frame.IsShown,frame)==true then pcall(frame.Show,frame) end
end
