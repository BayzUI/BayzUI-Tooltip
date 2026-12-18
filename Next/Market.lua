local _,N=...
local T,num,ask=N.text,N.num,N.ask
local worker=CreateFrame("Frame")
worker:Hide()
local job,opened
local function stamp() return ask(GetServerTime) or time() end

function N.auctionScope()
    local realm,faction=N.str(ask(GetRealmName)),N.str(ask(UnitFactionGroup,"player"))
    if realm and faction then return realm..":"..faction end
    return N.str(N.read(BayzUI_Bags,"market"))
end

local scanButton, finished
local function cooldown()
    local at=num(N.account.auctionReplicateAt)
    if not at then return 0 end
    return math.max(0,math.min(900,900-(stamp()-at)))
end
local function progress()
    local j=job
    if j then
        if N.combat() then return 0,T("전투 종료 대기 중","Waiting for combat to end") end
        if not j.total then
            local seen=j.counts[#j.counts] or 0
            return 0,T("매물 목록 받는 중 · ","Receiving auctions · ")..seen
        end
        if j.index<=j.total then
            return (j.index-1)/j.total,T("매물 읽는 중 · ","Reading auctions · ")..(j.index-1).." / "..j.total
        end
        if j.pending and #j.pending>0 then
            local pending=math.max(0,#j.pending-j.pi+1)+#j.still
            return 1-pending/j.total,T("아이템 정보 대기 · ","Loading items · ")..pending
        end
        return 1,T("시세 저장 중","Saving prices")
    end
    if finished and GetTime()<finished then return 1,N.marketStatus end
    local left=cooldown()
    if left>0 and C_AuctionHouse and C_AuctionHouse.ReplicateItems and not ask(IsUsingLegacyAuctionClient) then
        return 1-left/900,string.format(T("다음 전체 수집까지 %d:%02d · 15분에 한 번","Next scan in %d:%02d · 15 min interval"),
            math.floor(left/60),left%60)
    end
    return 0,T("경매장 시세 갱신","Refresh auction prices")
end

local function paintScan(button)
    local fraction,label=progress()
    local width=math.max(1,math.min(296,math.floor(296*fraction+.5)))
    if button.widthNow~=width then button.widthNow=width;button.fill:SetWidth(width) end
    if label~=button.lastLabel then button.lastLabel=label;button.label:SetText(label) end
end
local function hideHint(button)
    if GameTooltip and ask(GameTooltip.IsOwned,GameTooltip,button) then GameTooltip:Hide() end
end
local function showScan()
    local parent=AuctionHouseFrame
    if not parent or (AuctionFrame and ask(AuctionFrame.IsShown,AuctionFrame)) then parent=AuctionFrame end
    if not parent or ask(parent.IsForbidden,parent)==true then return end
    if not scanButton then
        local b=CreateFrame("Button","BayzUITooltipAHScanButton",parent)
        scanButton=b
        b:SetSize(300,23)
        local look=_G.BayzUILook
        local color=look and look.Accent and look.Accent("BayzUI-Tooltip") or {.35,.78,1}
        b:SetClampedToScreen(true)
        b:EnableMouse(true)
        b:RegisterForClicks("LeftButtonUp")
        local border=b:CreateTexture(nil,"BACKGROUND")
        border:SetAllPoints(b)
        border:SetColorTexture(.04,.055,.08,1)
        local base=b:CreateTexture(nil,"BORDER")
        base:SetPoint("TOPLEFT",b,"TOPLEFT",2,-2)
        base:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-2,2)
        base:SetColorTexture(.07+color[1]*.15,.07+color[2]*.15,.07+color[3]*.15,1)
        b.fill=b:CreateTexture(nil,"ARTWORK")
        b.fill:SetPoint("LEFT",base,"LEFT",0,0)
        b.fill:SetHeight(19)
        b.fill:SetColorTexture(color[1]*.55,color[2]*.55,color[3]*.55,1)
        local glow=b:CreateTexture(nil,"HIGHLIGHT")
        glow:SetAllPoints(base)
        glow:SetColorTexture(1,1,1,.14)
        b.label=N.label(b,"GameFontHighlightSmall")
        b.label:SetPoint("CENTER",b,"CENTER",0,0)
        b.label:SetWidth(290)
        b.label:SetJustifyH("CENTER")
        b.label:SetWordWrap(false)
        b:SetScript("OnClick",function(self)
            if not opened or job then return end
            N.api:BeginAuctionHousePriceScan(false)
            paintScan(self)
        end)
        b:SetScript("OnEnter",function(self)
            if not GameTooltip or not GameTooltip.AddLine then return end
            GameTooltip:SetOwner(self,"ANCHOR_TOP")
            GameTooltip:SetText(T("경매장 시세 갱신","Refresh auction prices"))
            GameTooltip:AddLine(T("전체 시세는 15분에 한 번 조회할 수 있습니다.","Full scans are available every 15 minutes."),1,1,1,true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave",hideHint)
        b:SetScript("OnHide",hideHint)
        local elapsed=0
        b:SetScript("OnUpdate",function(self,dt)
            elapsed=elapsed+dt
            if elapsed<(job and .1 or 1) then return end
            elapsed=0
            paintScan(self)
        end)
    elseif scanButton:GetParent()~=parent then scanButton:SetParent(parent) end
    scanButton:SetFrameLevel((num(ask(parent.GetFrameLevel,parent)) or 0)+10)
    scanButton:ClearAllPoints()
    scanButton:SetPoint("BOTTOMRIGHT",parent,"TOPRIGHT",0,3)
    paintScan(scanButton)
    scanButton:Show()
end
local function note(text,quiet)
    N.marketStatus=text
    if not job or job.full then finished=GetTime()+6 end
    if not quiet and DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("BayzUI  "..text) end
end
function N.stopMarket()
    worker:Hide()
    job=nil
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
        or (not modern and issecretvalue(kind)))) or N.public(complete)==false then return nil end
    local cost
    if not modern and num(kind) then cost=num(old) else cost=num(new) end
    id=num(id)
    if not id or id==0 then
        local link
        if modern then link=ask(ah.GetReplicateItemLink,index-1)
        else link=ask(GetAuctionItemLink,"list",index) end
        id=N.itemLinkID(link)
    end

    if not id or id<1 or id%1~=0 or id>=2147483648 or not num(qty) or qty<1 or qty%1~=0
        or not cost or cost<0 or cost%1~=0 then return nil end
    if cost==0 then return false end
    return id,math.ceil(cost/qty),qty
end
local function done(j)
    local db=N.account
    local complete=j.full and j.missing==0 and next(j.qty)
    if complete then
        db.auctionQuantities,db.auctionQuantityTime,db.auctionLastScan=j.qty,j.at,j.at
        db.auctionLastScanMarket=j.market
    end
    N.api.metrics.scans=N.api.metrics.scans+1
    local prices=_G.BayzUIRecipePricesV1
    if j.saved>0 and prices and prices.NotifyChanged then ask(prices.NotifyChanged) end
    local s=N.active
    if s and s.kind=="item" and not s.special and not N.prefs.hidePrices
        and (complete or j.min[s.id]) then N.dirty=true end
    local bags=_G.BayzUI_Bags
    if bags and bags.Auction and (not bags.market or bags.market==j.market) then ask(bags.Auction.SyncPrices) end

    note(T("시세 갱신 ","Prices ")..j.saved..T("건 · 미확인 "," · pending ")..j.missing,j.quiet and not j.full)
    N.stopMarket()
end

local POLL,STEADY,NODATA,WAIT,RETRY,STALLS,PASSES=0.5,3,15,60,0.5,6,120

local BUDGET,READING=6,600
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
    while j.pi<=#list do
        local i=list[j.pi]
        local id,cost,qty=decode(j.modern,i)
        if id then
            j.min[id]=math.min(j.min[id] or cost,cost)
            j.qty[id]=(j.qty[id] or 0)+qty
        elseif id==nil then still[#still+1]=i end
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
    j.pending,j.still,j.pi,j.retryAt=still,{},1,now+RETRY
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
    if j.market~=N.auctionScope() then
        note(T("서버 또는 진영 변경으로 조회 중단","Market changed. Scan stopped."),j.quiet)
        N.stopMarket()
        return
    end
    local start=ask(debugprofilestop)
    for _=1,5000 do
        if j.index<=j.total then
            local id,cost,qty=decode(j.modern,j.index)
            if id then
                j.min[id]=math.min(j.min[id] or cost,cost)
                j.qty[id]=(j.qty[id] or 0)+qty
            elseif id==nil then j.pending[#j.pending+1]=j.index end
            j.index=j.index+1
        elseif j.pending and #j.pending>0 then
            if retry(j,start) then break end
        else
            local id,price=next(j.min,j.last)
            if not id then done(j);return end
            local db=N.account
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
    job={index=1,at=stamp(),deadline=now+((modern and full) and WAIT+30 or 40),modern=modern,quiet=quiet,full=full,
        min={},qty={},missing=0,saved=0,market=N.auctionScope(),
        pending={},still={},pi=1,passes=0,stalls=0,
        poll=modern and full,counts={},began=now,pollAt=now+POLL}
    local db=N.account
    if type(db.auctionPrices)~="table" then db.auctionPrices={} end
    if type(db.auctionTimes)~="table" then db.auctionTimes={} end
    if job.market and type(db.BayzUIBagsPriceScopes)~="table" then db.BayzUIBagsPriceScopes={} end
    worker:Show()
end

function N.api:AuctionPriceScanState()
    return job~=nil,opened and N.marketStatus or nil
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
        opened=true;N.marketStatus=nil
        finished=nil
        N.safe(showScan)
        return
    end
    if event=="AUCTION_HOUSE_CLOSED" then
        opened=false;N.stopMarket()
        if scanButton then scanButton:Hide() end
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
