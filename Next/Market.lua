local _,N=...
local T,num,ask=N.text,N.num,N.ask
local worker=CreateFrame("Frame")
worker:Hide()
local job,opened
N.marketRev=N.marketRev or 0
local function stamp() return ask(GetServerTime) or time() end

local function fmtNum(n)
    local v=math.floor(num(n) or 0)
    local out=tostring(v)
    while true do
        local nextStr,k=out:gsub("^(%-?%d+)(%d%d%d)","%1,%2")
        out=nextStr
        if k==0 then break end
    end
    return out
end

local cachedScope,scopeReady,cachedRealmFn,cachedFactionFn
local NEUTRAL_AH_NPCS={
    [8661]=true,
    [9857]=true,
    [9858]=true,
    [15677]=true,
    [15681]=true,
}
local NEUTRAL_AH_MAPS={
    [1434]=true,
    [1446]=true,
    [1452]=true,
}
local neutralOpen=false
local function npcCreatureID()
    local guid=N.str(ask(UnitGUID,"npc"))
    if not guid then return nil end
    local id=guid:match("^Creature%-[^%-]+%-[^%-]+%-[^%-]+%-[^%-]+%-(%d+)%-")
    return id and tonumber(id) or nil
end
local function detectNeutralAuction()
    local id=npcCreatureID()
    if id and NEUTRAL_AH_NPCS[id] then return true end
    local mapID=num(ask(C_Map and C_Map.GetBestMapForUnit,"player"))
    if mapID and NEUTRAL_AH_MAPS[mapID] then return true end
    return false
end
function N.isNeutralAuction()
    if not opened then return false end
    if neutralOpen then return true end
    if detectNeutralAuction() then neutralOpen=true;return true end
    return false
end
function N.invalidateAuctionScope()
    cachedScope,scopeReady=nil,false
end
function N.auctionScope(fresh)
    local rFn,fFn=GetRealmName,UnitFactionGroup
    if not fresh and scopeReady and rFn==cachedRealmFn and fFn==cachedFactionFn then
        return cachedScope
    end
    local realm,faction
    if type(rFn)=="function" then
        local ok,v=pcall(rFn)
        if ok then realm=N.str(v) end
    end
    if type(fFn)=="function" then
        local ok,v=pcall(fFn,"player")
        if ok then faction=N.str(v) end
    end
    if realm and faction then
        local scope=realm..":"..faction
        cachedScope,scopeReady,cachedRealmFn,cachedFactionFn=scope,true,rFn,fFn
        return scope
    end
    cachedScope,scopeReady=nil,false
    return N.str(N.read(BayzUI_Bags,"market"))
end
function N.neutralAuctionScope(fresh)
    local rFn=GetRealmName
    local realm
    if type(rFn)=="function" then
        local ok,v=pcall(rFn)
        if ok then realm=N.str(v) end
    end
    if not realm then
        local scope=N.auctionScope(fresh)
        realm=scope and scope:match("^(.-):[^:]+$")
    end
    return realm and (realm..":Neutral") or nil
end
function N.activeAuctionScope(fresh)
    if N.isNeutralAuction() then return N.neutralAuctionScope(fresh),true end
    return N.auctionScope(fresh),false
end

local scanButton, finished, scanRefontBound, cachedPriceCount, cachedNeutralCount, note
local function countSavedPrices()
    if cachedPriceCount~=nil then return cachedPriceCount end
    local tbl=N.account and N.account.auctionPrices
    if type(tbl)~="table" then return 0 end
    local c=0
    for _ in pairs(tbl) do c=c+1 end
    cachedPriceCount=c
    return c
end
local function countNeutralPrices()
    if cachedNeutralCount~=nil then return cachedNeutralCount end
    local tbl=N.account and N.account.neutralAuctionPrices
    if type(tbl)~="table" then return 0 end
    local c=0
    for _ in pairs(tbl) do c=c+1 end
    cachedNeutralCount=c
    return c
end
local function formatAge(ts)
    ts=num(ts)
    if not ts or ts<=0 then return T("기록 없음","Never") end
    local age=math.max(0,stamp()-ts)
    if age<60 then return T("방금","just now") end
    if age<3600 then return math.floor(age/60)..T("분 전","m ago") end
    if age<86400 then return math.floor(age/3600)..T("시간 전","h ago") end
    return math.floor(age/86400)..T("일 전","d ago")
end
N.market=N.market or {}
N.market.countSavedPrices=countSavedPrices
N.market.formatAge=formatAge
N.market.formatCount=fmtNum
N.market.clearCache=function()
    N.stopMarket()
    local db=N.account
    if type(db)=="table" then
        db.auctionPrices={}
        db.auctionTimes={}
        db.auctionQuantities={}
        db.auctionQuantityTime=nil
        db.auctionLastScan=nil
        db.auctionLastScanMarket=nil
        db.BayzUIBagsPriceScopes={}
        db.neutralAuctionPrices={}
        db.neutralAuctionTimes={}
        db.neutralAuctionQuantities={}
        db.neutralAuctionQuantityTime=nil
        db.neutralAuctionLastScan=nil
        db.neutralAuctionLastScanMarket=nil
        db.neutralAuctionScopes={}
    end
    cachedPriceCount=0
    cachedNeutralCount=0
    N.marketRev=(N.marketRev or 0)+1
    N.marketStatus=T("시세 캐시를 비웠습니다.","Price cache cleared.")
    local s=N.active
    if s then s._mktInit=nil end
    N.dirty=true
    local prices=_G.BayzUIRecipePricesV1
    if prices and prices.NotifyChanged then ask(prices.NotifyChanged) end
end
local function cooldown()
    local at=num(N.account.auctionReplicateAt)
    if not at then return 0 end
    return math.max(0,math.min(900,900-(stamp()-at)))
end
local function needsScanTick()
    if job then return true end
    if finished and GetTime()<finished then return true end
    return cooldown()>0 and C_AuctionHouse and C_AuctionHouse.ReplicateItems and not ask(IsUsingLegacyAuctionClient)
end
local scanOnUpdate
local function syncScanTick()
    if not scanButton then return end
    if scanButton:IsShown() and needsScanTick() then
        if scanButton:GetScript("OnUpdate")~=scanOnUpdate then scanButton:SetScript("OnUpdate",scanOnUpdate) end
    elseif scanButton:GetScript("OnUpdate") then
        scanButton:SetScript("OnUpdate",nil)
    end
end
local function progress()
    local j=job
    if j then
        if N.combat() then return 0,T("전투 종료 대기 중","Waiting for combat"),"combat" end
        if not j.total then
            local seen=j.counts[#j.counts] or 0
            return 0,T("매물 목록 받는 중 · ","Receiving listings · ")..fmtNum(seen),"active"
        end
        local denom=math.max(1,j.total)
        if j.index<=j.total then
            local frac=math.max(0,math.min(1,(j.index-1)/denom))
            local pct=math.floor(frac*100+.5)
            return frac,string.format(T("시세 읽는 중 %d%% · %s / %s","Reading prices %d%% · %s / %s"),
                pct,fmtNum(j.index-1),fmtNum(j.total)),"active"
        end
        if j.pending and #j.pending>0 then
            local pending=math.max(0,#j.pending-j.pi+1)+#j.still
            local frac=math.max(0,math.min(1,1-pending/denom))
            local pct=math.floor(frac*100+.5)
            return frac,string.format(T("시세 수집 중 %d%% · 대기 %s","Collecting prices %d%% · pending %s"),
                pct,fmtNum(pending)),"active"
        end
        return 1,T("시세 저장 중...","Saving prices..."),"active"
    end
    if finished and GetTime()<finished then
        return 1,N.marketStatus or T("시세 갱신 완료","Prices refreshed"),"done"
    end
    local left=cooldown()
    if left>0 and C_AuctionHouse and C_AuctionHouse.ReplicateItems and not ask(IsUsingLegacyAuctionClient) then
        return 1-left/900,string.format(T("다음 수집 %d:%02d · 15분 주기","Next scan %d:%02d · 15m cooldown"),
            math.floor(left/60),left%60),"cooldown"
    end
    return 0,N.isNeutralAuction() and T("중립 경매장 시세 갱신","Refresh neutral AH prices")
        or T("경매장 시세 갱신","Refresh auction prices"),"idle"
end

local function styleScanLabel(label)
    local look=rawget(_G,"BayzUILook")
    if type(look)=="table" and type(look.Text)=="function" then
        pcall(look.Text,label,"outline")
    end
end
local function applyScanTone(button,state)
    if button.toneState==state then return end
    button.toneState=state
    local c=button.accentColor or {.40,.83,.71}
    local fr,fg,fb,fa
    local sr,sg,sb
    local lr,lg,lb=.94,.97,.99
    if state=="active" then
        fr,fg,fb,fa=c[1]*.36,c[2]*.48,c[3]*.44,.90
        sr,sg,sb=c[1],c[2],c[3]
    elseif state=="done" then
        fr,fg,fb,fa=.17,.45,.30,.88
        sr,sg,sb=.38,.86,.58
    elseif state=="cooldown" then
        fr,fg,fb,fa=.14,.22,.30,.80
        sr,sg,sb=.42,.56,.68
        lr,lg,lb=.78,.85,.90
    elseif state=="combat" then
        fr,fg,fb,fa=.40,.26,.09,.84
        sr,sg,sb=.98,.74,.32
        lr,lg,lb=1,.86,.48
    else
        fr,fg,fb,fa=c[1]*.30,c[2]*.38,c[3]*.36,.75
        sr,sg,sb=c[1],c[2],c[3]
    end
    if button.fill.SetVertexColor then button.fill:SetVertexColor(fr,fg,fb,fa)
    else button.fill:SetColorTexture(fr,fg,fb,fa) end
    if button.fillEdge then button.fillEdge:SetColorTexture(sr,sg,sb,state=="active" and .78 or .45) end
    if button.stripe then button.stripe:SetColorTexture(sr,sg,sb,.95) end
    button.label:SetTextColor(lr,lg,lb,1)
end
local function paintScan(button)
    local fraction,label,state=progress()
    applyScanTone(button,state)
    local trackW=button.trackWidth or 304
    local width=state=="idle" and 0 or math.max(2,math.min(trackW,math.floor(trackW*fraction+.5)))
    if button.widthNow~=width then
        button.widthNow=width
        if width<=0 then
            button.fill:Hide()
            if button.fillEdge then button.fillEdge:Hide() end
        else
            button.fill:SetWidth(width)
            button.fill:Show()
            if button.fillEdge then button.fillEdge:SetWidth(width);button.fillEdge:Show() end
        end
    end
    if label~=button.lastLabel then button.lastLabel=label;button.label:SetText(label) end
end
local function hideHint(button)
    if GameTooltip and ask(GameTooltip.IsOwned,GameTooltip,button) then GameTooltip:Hide() end
end
local function hasExternalScanHost()
    local host=rawget(_G,"BayzUIBagsAuctionPanel")
    if type(host)=="table" and host.scanHost==true and type(host.IsShown)=="function" then
        local ok,shown=pcall(host.IsShown,host)
        if ok and shown then return true end
    end
    return false
end
local function notifyExternalScanHost()
    local host=rawget(_G,"BayzUIBagsAuctionPanel")
    if type(host)=="table" and type(host.RefreshScanBar)=="function" then
        pcall(host.RefreshScanBar)
    end
end
local function showScan()
    if hasExternalScanHost() then
        if scanButton and scanButton:IsShown() then scanButton:Hide() end
        return
    end
    local parent=AuctionHouseFrame
    if not parent or (AuctionFrame and ask(AuctionFrame.IsShown,AuctionFrame)) then parent=AuctionFrame end
    if not parent or ask(parent.IsForbidden,parent)==true then return end
    if not scanButton then
        local b=CreateFrame("Button","BayzUITooltipAHScanButton",parent)
        scanButton=b
        b:SetSize(312,26)
        local look=rawget(_G,"BayzUILook")
        local color=look and look.Accent and look.Accent("BayzUI-Tooltip") or {.64,.88,.38}
        b.accentColor=color
        b.trackWidth=304
        b:SetClampedToScreen(true)
        b:EnableMouse(true)
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        local bg=b:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints(b)
        bg:SetColorTexture(.071,.094,.122,.96)
        if look and type(look.WindowRim)=="function" then
            pcall(look.WindowRim,b,color)
        else
            local topR=b:CreateTexture(nil,"BORDER")
            topR:SetPoint("TOPLEFT",b,"TOPLEFT",0,0)
            topR:SetPoint("TOPRIGHT",b,"TOPRIGHT",0,0)
            topR:SetHeight(1)
            topR:SetColorTexture(color[1],color[2],color[3],.65)
            local botR=b:CreateTexture(nil,"BORDER")
            botR:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",0,0)
            botR:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",0,0)
            botR:SetHeight(1)
            botR:SetColorTexture(.20,.28,.35,.9)
            local leftR=b:CreateTexture(nil,"BORDER")
            leftR:SetPoint("TOPLEFT",b,"TOPLEFT",0,-1)
            leftR:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",0,1)
            leftR:SetWidth(1)
            leftR:SetColorTexture(.20,.28,.35,.9)
            local rightR=b:CreateTexture(nil,"BORDER")
            rightR:SetPoint("TOPRIGHT",b,"TOPRIGHT",0,-1)
            rightR:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",0,1)
            rightR:SetWidth(1)
            rightR:SetColorTexture(.20,.28,.35,.9)
        end
        local stripe=b:CreateTexture(nil,"ARTWORK")
        stripe:SetPoint("TOPLEFT",b,"TOPLEFT",1,-1)
        stripe:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",1,1)
        stripe:SetWidth(3)
        stripe:SetColorTexture(color[1],color[2],color[3],.95)
        b.stripe=stripe
        local track=b:CreateTexture(nil,"BORDER")
        track:SetPoint("TOPLEFT",b,"TOPLEFT",5,-3)
        track:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-3,3)
        track:SetColorTexture(.043,.059,.078,.95)
        b.track=track
        b.fill=b:CreateTexture(nil,"ARTWORK")
        b.fill:SetPoint("TOPLEFT",track,"TOPLEFT",0,0)
        b.fill:SetPoint("BOTTOMLEFT",track,"BOTTOMLEFT",0,0)
        b.fill:SetTexture((look and look.FILL) or "Interface\\Buttons\\WHITE8X8")
        b.fill:SetWidth(1)
        b.fill:Hide()
        b.fillEdge=b:CreateTexture(nil,"ARTWORK")
        if b.fillEdge.SetDrawLayer then b.fillEdge:SetDrawLayer("ARTWORK",2) end
        b.fillEdge:SetPoint("TOPLEFT",b.fill,"TOPLEFT",0,0)
        b.fillEdge:SetHeight(1)
        b.fillEdge:Hide()
        local glow=b:CreateTexture(nil,"HIGHLIGHT")
        glow:SetAllPoints(track)
        glow:SetColorTexture(1,1,1,.09)
        b.label=N.label(b,"GameFontHighlightSmall")
        b.label:SetPoint("LEFT",track,"LEFT",8,0)
        b.label:SetPoint("RIGHT",track,"RIGHT",-8,0)
        b.label:SetJustifyH("CENTER")
        b.label:SetJustifyV("MIDDLE")
        b.label:SetWordWrap(false)
        styleScanLabel(b.label)
        if not scanRefontBound and look and type(look.OnRefont)=="function" then
            scanRefontBound=true
            look.OnRefont("BayzUI-Tooltip-Market",function()
                if scanButton and scanButton.label then styleScanLabel(scanButton.label) end
            end)
        end
        b:SetScript("OnClick",function(self,btn)
            if btn=="RightButton" then
                if job then
                    N.stopMarket()
                    note(T("시세 수집을 중단했습니다.","Price scan stopped."),false)
                    paintScan(self)
                end
                return
            end
            if not opened or job then return end
            N.api:BeginAuctionHousePriceScan(false)
            paintScan(self)
        end)
        b:SetScript("OnEnter",function(self)
            if not GameTooltip or not GameTooltip.AddLine then return end
            local c=self.accentColor or {.64,.88,.38}
            local _,statusText=progress()
            local left=cooldown()
            local isNeutral=N.isNeutralAuction()
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText(isNeutral and T("BayzUI 중립 경매장 시세 수집","BayzUI Neutral AH Price Scanner")
                or T("BayzUI 경매장 시세 수집","BayzUI Auction Price Scanner"),c[1],c[2],c[3])
            GameTooltip:AddLine(statusText,.94,.97,.99,true)
            if isNeutral then
                GameTooltip:AddLine(T("진영 경매장과 분리 저장됩니다","Stored separately from faction AH"),1,.84,.42,true)
            end
            local addPair=GameTooltip.AddDoubleLine
            if addPair then
                local savedCount=isNeutral and countNeutralPrices() or countSavedPrices()
                local lastScan=isNeutral and (N.account and N.account.neutralAuctionLastScan) or (N.account and N.account.auctionLastScan)
                addPair(GameTooltip,T("저장된 품목","Cached items"),fmtNum(savedCount)..T("개",""),.69,.78,.84,1,1,1)
                addPair(GameTooltip,T("최근 전체 수집","Last full scan"),formatAge(lastScan),.69,.78,.84,.92,.95,.98)
                if left>0 then
                    addPair(GameTooltip,T("재사용 대기","Cooldown"),string.format("%d:%02d",math.floor(left/60),left%60),.69,.78,.84,1,.82,.42)
                else
                    addPair(GameTooltip,T("전체 수집 상태","Full scan status"),T("지금 가능 (15분 주기)","Ready (15m cooldown)"),.69,.78,.84,.55,.92,.58)
                end
            end
            if job then
                GameTooltip:AddLine(T("우클릭: 진행 중인 시세 수집 중단","Right-Click: Stop current scan"),1,.72,.42,true)
            else
                GameTooltip:AddLine(T("좌클릭: 경매장 전체 시세 갱신","Left-Click: Refresh all auction prices"),.76,.84,.88,true)
            end
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",hideHint)
        b:SetScript("OnHide",function(self)
            hideHint(self)
            self:SetScript("OnUpdate",nil)
        end)
        local elapsed=0
        scanOnUpdate=function(self,dt)
            elapsed=elapsed+dt
            if elapsed<(job and .1 or 1) then return end
            elapsed=0
            paintScan(self)
            if not needsScanTick() then self:SetScript("OnUpdate",nil) end
        end
    elseif scanButton:GetParent()~=parent then scanButton:SetParent(parent) end
    scanButton:SetFrameLevel((num(ask(parent.GetFrameLevel,parent)) or 0)+10)
    scanButton:ClearAllPoints()
    scanButton:SetPoint("BOTTOMRIGHT",parent,"TOPRIGHT",0,4)
    paintScan(scanButton)
    scanButton:Show()
    syncScanTick()
end
note=function(text,quiet)
    N.marketStatus=text
    if not job or job.full then finished=GetTime()+6 end
    if not quiet and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("BayzUI  "..text) end
    syncScanTick()
    notifyExternalScanHost()
end
function N.stopMarket()
    worker:Hide()
    job=nil
    syncScanTick()
    notifyExternalScanHost()
end
local function decode(modern,index)
    local ah=C_AuctionHouse
    if modern and not (ah and ah.GetReplicateItemInfo) then return nil end
    local fn=modern and ah.GetReplicateItemInfo or GetAuctionItemInfo
    local ok,_,_,qty,_,_,_,kind,_,old,new,_,_,_,_,_,_,id,complete
    if modern then
        ok,_,_,qty,_,_,_,kind,_,old,new,_,_,_,_,_,_,id,complete=pcall(fn,index-1)
    else
        ok,_,_,qty,_,_,_,kind,_,old,new,_,_,_,_,_,_,id,complete=pcall(fn,"list",index)
    end

    if not ok or (issecretvalue and (issecretvalue(complete) or issecretvalue(id)
        or (not modern and issecretvalue(kind)))) then return nil end
    local incomplete=(N.public(complete)==false)
    local cost
    if not modern and num(kind) then cost=num(old) else cost=num(new) end
    id=num(id)
    if not id or id==0 then
        if modern and ah.GetReplicateItemLink then
            id=N.itemLinkID(ask(ah.GetReplicateItemLink,index-1))
        elseif not modern and not incomplete then
            id=N.itemLinkID(ask(GetAuctionItemLink,"list",index))
        end
    end

    local validID=id and id>=1 and id%1==0 and id<2147483648
    local validQty=num(qty) and qty>=1 and qty%1==0
    local validCost=cost and cost>=0 and cost%1==0
    if validID and validQty and validCost then
        if cost>0 then return id,math.ceil(cost/qty),qty end
        if not incomplete then return false end
        return nil,id
    end
    if incomplete and modern and validID then return nil,id end
    return nil
end
local COMMUNITY_TOP_LIMIT=40
function N.communityPrice(id)
    id=num(id)
    if not id or id<=0 then return nil end
    local share=_G.BayzUI_Share
    if type(share)~="table" or type(share.GetCommunityPrice)~="function" then return nil end
    local ok,a,b,c=pcall(share.GetCommunityPrice,id)
    if not ok or a==nil then return nil end
    local price,reporters,updatedAt
    if type(a)=="table" then
        price=num(N.read(a,"price") or N.read(a,"unit") or N.read(a,"median") or N.read(a,"p") or N.read(a,1))
        reporters=num(N.read(a,"reporters") or N.read(a,"count") or N.read(a,"n") or N.read(a,"voters") or N.read(a,2)) or 1
        updatedAt=num(N.read(a,"time") or N.read(a,"t") or N.read(a,"updatedAt") or N.read(a,"at") or N.read(a,3))
        local age=num(N.read(a,"age"))
        if not updatedAt and age then updatedAt=stamp()-age end
    else
        price=num(a)
        reporters=num(b) or 1
        updatedAt=num(c)
    end
    if not price or price<=0 then return nil end
    reporters=math.max(1,math.floor(reporters))
    return math.floor(price+.5),reporters,updatedAt
end
function N.communityPriceLabel(reporters)
    local n=math.max(1,math.floor(num(reporters) or 1))
    return T("커뮤니티 시세 ("..n.."명)","Community ("..n..")")
end
function N.reportMarketSnapshot(minMap,qtyMap)
    local share=_G.BayzUI_Share
    if type(share)~="table" or type(share.ReportMarketSnapshot)~="function" then return 0 end
    if type(minMap)~="table" then return 0 end
    local list={}
    for id,rawPrice in pairs(minMap) do
        local itemID,unit=num(id),num(rawPrice)
        if itemID and itemID>0 and itemID%1==0 and unit and unit>0 then
            local q=type(qtyMap)=="table" and num(qtyMap[itemID] or qtyMap[id]) or 1
            list[#list+1]={id=itemID,price=math.floor(unit+.5),qty=math.max(1,math.floor(q or 1))}
        end
    end
    if #list==0 then return 0 end
    table.sort(list,function(a,b)
        if a.qty~=b.qty then return a.qty>b.qty end
        if a.price~=b.price then return a.price>b.price end
        return a.id<b.id
    end)
    local entries={}
    local cap=math.min(#list,COMMUNITY_TOP_LIMIT)
    for i=1,cap do
        local row=list[i]
        entries[i]={row.id,row.price,row.qty,id=row.id,itemID=row.id,price=row.price,unit=row.price,qty=row.qty}
    end
    pcall(share.ReportMarketSnapshot,entries)
    return #entries
end

local function done(j)
    local db=N.account
    local complete=j.full and j.missing==0 and next(j.qty)
    if complete then
        if j.neutral then
            db.neutralAuctionQuantities,db.neutralAuctionQuantityTime,db.neutralAuctionLastScan=j.qty,j.at,j.at
            db.neutralAuctionLastScanMarket=j.market
        else
            db.auctionQuantities,db.auctionQuantityTime,db.auctionLastScan=j.qty,j.at,j.at
            db.auctionLastScanMarket=j.market
        end
    end
    N.api.metrics.scans=N.api.metrics.scans+1
    if j.saved>0 or complete then
        N.marketRev=(N.marketRev or 0)+1
        if j.neutral then cachedNeutralCount=nil else cachedPriceCount=nil end
    end
    local snapMin,snapQty,snapNeutral,snapSaved,snapMarket=j.min,j.qty,j.neutral,j.saved,j.market
    local function finishNotify()
        if not snapNeutral and snapSaved>0 and next(snapMin) then N.reportMarketSnapshot(snapMin,snapQty) end
        local prices=_G.BayzUIRecipePricesV1
        if not snapNeutral and snapSaved>0 and prices and prices.NotifyChanged then ask(prices.NotifyChanged) end
    end
    local function finishBags()
        local bags=_G.BayzUI_Bags
        if bags and bags.Auction then
            if snapNeutral then
                if bags.Auction.SyncNeutralPrices then ask(bags.Auction.SyncNeutralPrices) end
            elseif not bags.market or bags.market==snapMarket then
                ask(bags.Auction.SyncPrices)
            end
        end
    end
    local s=N.active
    if s then s._mktInit=nil end
    if s and s.kind=="item" and not s.special and not N.prefs.hidePrices
        and (complete or j.min[s.id]) then N.dirty=true end
    if C_Timer and C_Timer.After then
        C_Timer.After(0.05,function() N.safe(finishNotify) end)
        C_Timer.After(0.14,function() N.safe(finishBags) end)
    else
        finishNotify()
        finishBags()
    end

    if j.neutral then
        if j.missing==0 then
            note(T("중립 시세 갱신 완료 · ","Neutral prices updated · ")..fmtNum(j.saved)..T("건"," items"),j.quiet and not j.full)
        else
            note(T("중립 시세 갱신 ","Neutral prices ")..fmtNum(j.saved)..T("건 · 미확인 "," · pending ")..fmtNum(j.missing),j.quiet and not j.full)
        end
    elseif j.missing==0 then
        note(T("시세 갱신 완료 · ","Prices updated · ")..fmtNum(j.saved)..T("건"," items"),j.quiet and not j.full)
    else
        note(T("시세 갱신 ","Prices ")..fmtNum(j.saved)..T("건 · 미확인 "," · pending ")..fmtNum(j.missing),j.quiet and not j.full)
    end
    N.stopMarket()
end

local POLL,STEADY,NODATA,WAIT,RETRY,STALLS,PASSES=0.35,2,15,60,0.2,4,30

local BUDGET,READING=4,180
local function poll(j)
    local now=GetTime()
    if now<j.pollAt then return end
    j.pollAt=now+POLL
    local count=num(ask(C_AuctionHouse and C_AuctionHouse.GetNumReplicateItems)) or 0
    local seen=j.counts
    seen[#seen+1]=count
    local steady=count>0 and #seen>=STEADY
    for i=#seen-STEADY+1,#seen do if steady and seen[i]~=count then steady=false end end
    local waited=now-j.began
    if steady or (waited>=WAIT and count>0) then
        if count>1000000 or count%1~=0 then N.stopMarket();return end
        j.total=count;j.deadline=now+READING
        note(T("전체 시세 읽는 중: ","Reading full prices: ")..count..T("건"," rows"),j.quiet and not j.full)
    elseif waited>=NODATA and count<=0 then
        note(T("경매장 응답 없음","No answer from the auction house"),j.quiet and not j.full)
        N.stopMarket()
    end
end
local function retry(j,start)
    local now=GetTime()
    if now<(j.retryAt or 0) then return true end
    local list,still=j.pending,j.still
    local reqItem=j.modern and C_Item and C_Item.RequestLoadItemDataByID or nil
    local requested=j.requested
    local reqCount=0
    while j.pi<=#list do
        local i=list[j.pi]
        local id,cost,qty=decode(j.modern,i)
        if id then
            j.min[id]=math.min(j.min[id] or cost,cost)
            j.qty[id]=(j.qty[id] or 0)+qty
        elseif id==nil then
            still[#still+1]=i
            if reqItem and cost and reqCount<200 and requested and not requested[cost] then
                requested[cost]=true
                reqCount=reqCount+1
                pcall(reqItem,cost)
            end
        end
        j.pi=j.pi+1
        if start and debugprofilestop()-start>=BUDGET then return true end
    end
    j.passes=j.passes+1
    j.stalls=(#still<#list) and 0 or j.stalls+1
    if #still==0 or j.stalls>=STALLS or j.passes>=PASSES then
        j.missing=j.missing+#still
        j.pending=nil
        return false
    end
    local delay=RETRY*(1+math.min(j.stalls,3)*.5)
    j.pending,j.still,j.pi,j.retryAt=still,{},1,now+delay
    return true
end
local function process()
    local j=job
    if not j then worker:Hide();return end
    if GetTime()>j.deadline then
        if not (j.total and not j.cut) then
            note(T("시세 응답 시간 초과","Price scan timed out"),j.quiet and not j.full); N.stopMarket();return
        end

        j.cut=true
        j.missing=j.missing+math.max(0,j.total-j.index+1)+(j.pending and #j.pending or 0)
        j.index,j.pending=j.total+1,nil
        j.deadline=GetTime()+READING
    end
    if N.combat() then return end
    if not j.total then
        if j.poll then poll(j) end
        return
    end
    local curMarket=N.activeAuctionScope(true)
    if j.market~=curMarket then
        note(T("서버 또는 진영 변경으로 조회 중단","Market changed. Scan stopped."),j.quiet)
        N.stopMarket()
        return
    end
    local start=ask(debugprofilestop)
    local reqItem=j.modern and C_Item and C_Item.RequestLoadItemDataByID or nil
    local requested=j.requested
    local passReq=0
    for _=1,12000 do
        if j.index<=j.total then
            local id,cost,qty=decode(j.modern,j.index)
            if id then
                j.min[id]=math.min(j.min[id] or cost,cost)
                j.qty[id]=(j.qty[id] or 0)+qty
            elseif id==nil then
                j.pending[#j.pending+1]=j.index
                if reqItem and cost and passReq<60 and requested and not requested[cost] then
                    requested[cost]=true
                    passReq=passReq+1
                    pcall(reqItem,cost)
                end
            end
            j.index=j.index+1
        elseif j.pending and #j.pending>0 then
            if retry(j,start) then break end
        else
            local id,price=next(j.min,j.last)
            if not id then done(j);return end
            local db=N.account
            if j.neutral then
                local scopes=db.neutralAuctionScopes
                local prior=N.read(scopes,id)
                if j.market and type(scopes)=="table" then
                    local scope=type(prior)=="table" and prior or {}
                    scope.market,scope.unit,scope.time=j.market,price,j.at
                    scopes[id]=scope
                end
                db.neutralAuctionPrices[id],db.neutralAuctionTimes[id]=price,j.at
                j.saved=j.saved+1
            else
                local scopes=db.BayzUIBagsPriceScopes
                local prior=N.read(scopes,id)
                if not j.market and N.read(prior,"market") then

                    j.missing=j.missing+1
                else
                    if j.market then
                        local scope=type(prior)=="table" and prior or {}
                        scope.market,scope.unit,scope.time=j.market,price,j.at
                        scopes[id]=scope
                    end
                    db.auctionPrices[id],db.auctionTimes[id]=price,j.at
                    j.saved=j.saved+1
                end
            end
            j.last=id
        end
        if start and debugprofilestop()-start>=BUDGET then break end
    end
    N.marketStatus=T("경매장  ","Auction  ")..math.min(j.total,j.index-1).." / "..j.total
end
worker:SetScript("OnUpdate",function()
    if not pcall(process) then N.stopMarket();N.api.metrics.errors=N.api.metrics.errors+1 end
end)
local function waiting(modern,quiet,full)
    local now=GetTime()
    local activeMarket,isNeutral=N.activeAuctionScope(true)
    job={index=1,at=stamp(),deadline=now+((modern and full) and WAIT+30 or 40),modern=modern,quiet=quiet,full=full,
        min={},qty={},missing=0,saved=0,market=activeMarket,neutral=isNeutral,
        pending={},still={},requested={},pi=1,passes=0,stalls=0,
        poll=modern and full,counts={},began=now,pollAt=now+POLL}
    local db=N.account
    if isNeutral then
        if type(db.neutralAuctionPrices)~="table" then db.neutralAuctionPrices={} end
        if type(db.neutralAuctionTimes)~="table" then db.neutralAuctionTimes={} end
        if job.market and type(db.neutralAuctionScopes)~="table" then db.neutralAuctionScopes={} end
    else
        if type(db.auctionPrices)~="table" then db.auctionPrices={} end
        if type(db.auctionTimes)~="table" then db.auctionTimes={} end
        if job.market and type(db.BayzUIBagsPriceScopes)~="table" then db.BayzUIBagsPriceScopes={} end
    end
    worker:Show()
    syncScanTick()
end

function N.api:IsNeutralAuctionHouse()
    return N.isNeutralAuction()
end
function N.api:AuctionPriceScanState()
    return job~=nil,opened and N.marketStatus or nil
end
function N.api:AuctionScanProgress()
    local fraction,label,state=progress()
    local isNeutral=N.isNeutralAuction()
    local savedCount=isNeutral and countNeutralPrices() or countSavedPrices()
    local lastScan=isNeutral and (N.account and N.account.neutralAuctionLastScan or nil)
        or (N.account and N.account.auctionLastScan or nil)
    return fraction,label,state,savedCount,lastScan,cooldown(),job~=nil,opened and true or false,isNeutral
end
function N.api:StopAuctionHousePriceScan(quiet)
    if not job then return false end
    N.stopMarket()
    note(T("시세 수집을 중단했습니다.","Price scan stopped."),quiet)
    if scanButton and scanButton:IsShown() then paintScan(scanButton) end
    return true
end
function N.api:SyncExternalScanHost()
    if not opened then
        if scanButton then scanButton:Hide() end
        return
    end
    if hasExternalScanHost() then
        if scanButton and scanButton:IsShown() then scanButton:Hide() end
        return
    end
    N.safe(showScan)
end
function N.api:StopOwnedPriceScan(owner)
    if owner and job and job.owner==owner then N.stopMarket() end
end
function N.api:BeginAuctionHousePriceScan(quiet,owner)
    if not opened or job or N.combat() then
        note(T("경매장을 열고 진행 중인 작업이 끝난 후 시도하세요.","Open the auction house and wait for the current scan."),quiet)
        return false
    end
    local ah=C_AuctionHouse
    local modern=ah and ah.ReplicateItems and ah.GetNumReplicateItems and ah.GetReplicateItemInfo and not ask(IsUsingLegacyAuctionClient)
    local ok,accepted=false,nil
    if modern then
        local left=cooldown()
        if left>0 then
            note(T("전체 시세 조회는 15분에 한 번: 다음 조회까지 ","Full price scan every 15 min: next in ")
                ..math.floor(left/60)..T("분 ","m ")..(left%60)..T("초","s"),quiet)
            return false
        end
        waiting(true,quiet,true)
        ok,accepted=pcall(ah.ReplicateItems)
    elseif QueryAuctionItems and GetNumAuctionItems and GetAuctionItemInfo then
        local can,all=ask(CanSendAuctionQuery,"list")
        if can and all then
            waiting(false,quiet,true)
            ok,accepted=pcall(QueryAuctionItems,"",nil,nil,0,nil,nil,true,false,nil)
        end
    end

    if not ok or N.public(accepted)==false then
        N.stopMarket();note(T("지금은 전체 시세 조회 불가","Full scan unavailable"),quiet);return false
    end
    if job then job.owner=owner end
    if modern then N.account.auctionReplicateAt=stamp() end
    note(T("경매장 자료를 받는 중","Waiting for auction data"),quiet)
    return true
end

function N.auctionEvent(event)
    if event=="AUCTION_HOUSE_SHOW" then
        opened=true;neutralOpen=detectNeutralAuction();N.marketStatus=nil
        finished=nil
        N.invalidateAuctionScope()
        cachedPriceCount=nil;cachedNeutralCount=nil
        N.safe(showScan)
        notifyExternalScanHost()
        return
    end
    if event=="AUCTION_HOUSE_CLOSED" then
        opened=false;neutralOpen=false
        if scanButton then scanButton:Hide() end
        N.stopMarket()
        return
    end
    if not opened or not job then return end
    local modern=event=="REPLICATE_ITEM_LIST_UPDATE"
    if not modern and event~="AUCTION_ITEM_LIST_UPDATE" then return end

    if job and (job.modern~=modern or job.total or job.poll) then return end
    local total,available
    if modern then total=ask(C_AuctionHouse and C_AuctionHouse.GetNumReplicateItems)
    else total,available=ask(GetNumAuctionItems,"list") end
    if not num(total) or total<=0 or total%1~=0 or total>1000000 then return end
    if num(available) and available~=total then job.full=false end
    job.total=total;job.deadline=GetTime()+120
end
