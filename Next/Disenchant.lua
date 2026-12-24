local _,N=...
local ask,num,str=N.ask,N.num,N.str

local WORDS={
    koKR={title="마력 추출 예상",best="추출 이득",ah="경매 이득",vendor="상점 이득",toggle="마력 추출 예상 재료값"},
    enUS={title="Disenchant est.",best="disenchant",ah="auction",vendor="vendor",toggle="Disenchant value estimate"},
    deDE={title="Entzaubern ca.",best="entzaubern",ah="Auktion",vendor="Händler",toggle="Geschätzter Entzauberungswert"},
    frFR={title="Désenchant. est.",best="désenchanter",ah="enchères",vendor="marchand",toggle="Valeur de désenchantement estimée"},
    esES={title="Desencantar est.",best="desencantar",ah="subasta",vendor="vendedor",toggle="Valor estimado al desencantar"},
    ruRU={title="Распыление ~",best="распылить",ah="аукцион",vendor="торговец",toggle="Оценка распыления"},
    zhCN={title="分解估值",best="分解更赚",ah="拍卖更赚",vendor="卖店更赚",toggle="分解材料估值"},
    zhTW={title="分解估值",best="分解較賺",ah="拍賣較賺",vendor="賣店較賺",toggle="分解材料估值"},
}
local function word(key)
    local lang=N.prefs and N.prefs.language
    if lang~="koKR" and lang~="enUS" then lang=ask(GetLocale) end
    if lang=="esMX" then lang="esES" end
    return (WORDS[lang] or WORDS.enUS)[key]
end
N.disenchantWord=word
N.disenchantWords=WORDS

local AH_KEEP=.95
local MAX_UNPRICED=10

local blocked
local function isBlocked(id)
    if not blocked then
        blocked={}
        local at=0
        for step in N.disenchantBlocked:gmatch("%d+") do
            at=at+tonumber(step)
            blocked[at]=true
        end
        N.disenchantBlocked=nil
    end
    return blocked[id]==true
end

local function odds(id,quality,level,class)
    id,quality,level,class=num(id),num(quality),num(level),num(class)
    if not id or not level or level<5 or (class~=2 and class~=4) then return nil end
    local kinds=N.disenchantOdds[quality]
    if not kinds or isBlocked(id) then return nil end
    local rows=kinds["*"] or kinds[class==2 and "w" or "a"]
    for i=1,#rows do
        if level<=rows[i][1] then return rows[i] end
    end
    return nil
end

local prices,pricesAt,pricesRev={},-999,nil
local function materialPrice(id)
    local now=ask(GetTime) or 0
    if now-pricesAt>15 or now<pricesAt or pricesRev~=N.marketRev then
        for k in pairs(prices) do prices[k]=nil end
        pricesAt,pricesRev=now,N.marketRev
    end
    local known=prices[id]
    if known==nil then
        known=num((N.api.GetMarketPrice(id))) or false
        prices[id]=known
    end
    return known or nil
end

function N.disenchantValue(id,quality,level,class)
    local row=odds(id,quality,level,class)
    if not row then return nil end
    local total,unpriced=0,0
    for i=2,#row do
        local m=row[i]
        local unit=materialPrice(m[1])
        if unit then total=total+unit*(m[2]/100)*(m[3]+m[4])/2
        else unpriced=unpriced+m[2] end
    end
    if unpriced>MAX_UNPRICED or total<=0 then return nil,row end
    return total,row,unpriced>0
end

function N.disenchantVerdict(value,auction,vendor)
    local keep=value*AH_KEEP
    local ah,shop=(num(auction) or 0)*AH_KEEP,num(vendor) or 0
    if ah<=0 and shop<=0 then return nil end
    if keep>ah and keep>shop then return "best" end
    return ah>=shop and "ah" or "vendor"
end

local function materialName(id)
    return str(ask(C_Item and C_Item.GetItemNameByID,id)) or str((ask(C_Item and C_Item.GetItemInfo or GetItemInfo,id)))
        or ("ID "..id)
end

function N.disenchantFacts(id,quality,level,auction,vendor,detail,price,add)
    if N.prefs.hidePrices or N.prefs.hideDisenchant or N.api.db.item.showAuctionPrice==false then return end
    local _,_,_,_,_,class=ask(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,id)
    local value,row,partial=N.disenchantValue(id,quality,level,class)
    if value then
        local verdict=N.disenchantVerdict(value,auction,vendor)
        local shown,plain
        if verdict then
            plain="  "..word(verdict)
            shown="  "..(verdict=="best" and "|cff60cea3" or "|cff9aa7b2")..word(verdict).."|r"
        end
        price(word("title")..(partial and " +" or ""),value,shown,plain)
    end
    if detail and row then
        for i=2,#row do
            local m=row[i]
            local count=m[3]==m[4] and tostring(m[3]) or (m[3].."-"..m[4])
            add(materialName(m[1]),string.format("%g%% · ×%s",m[2],count),0)
        end
    end
end
