checkCount=0
function expect(v,msg)
    checkCount=checkCount+1
    assert(v,(msg or "contract").." "..(N.lastError or ""))
end
function eq(v,w,msg) expect(v==w,(msg or "value").." got "..tostring(v).." expected "..tostring(w)) end
A=BayzUI_Tooltip
t=GameTooltip
D=nil
RETRIEVING_ITEM_INFO="조회 중"
Enum.TooltipDataType.MinimapMouseover=7
Enum.TooltipDataType.Currency=8
Enum.TooltipDataType.Achievement=9
Enum.TooltipDataType.Mount=10
local met=getmetatable(t).__index
function met:SetColorTexture(r,g,b,a) self.r,self.g,self.b,self.opacity=r,g,b,a end
function met:SetWordWrap(v) self.wrap=v end
function met:SetTexture(id) self.texture=id end
function met:SetUnit(token) self.modelUnit=token end
function met:ClearModel() self.modelUnit=nil end
function met:FadeOut() callbacks.FadeOut() end
function met:SetHyperlink(link)
    local id=tonumber(link:match(":(%d+)"))
    local t={currency=8,achievement=9,mount=10}
    if id then offer(id,{"링크 "..id},t[link:match("^(%a+):")] or 1,link) end
end
function met:GetPrimaryTooltipInfo() return self.info end
ChatFrame1=CreateFrame("Frame","ChatFrame1")
t.token="mouseover"
function login()
    fire("ADDON_LOADED","BayzUI-Tooltip")
    fire("PLAYER_LOGIN")
    D=BayzUI_DevAPI.addons["BayzUI-Tooltip"]
end
function surface(getter,p1,p2,p3)
    t.info=getter and {getterName=getter,getterArgs={p1,p2,p3}} or nil
end
function live()
    expect(N.active and N.active.claimed and N.card and N.card.on,"no visible card")
    expect(N.card.pool[1].left.on and N.card.pool[1].left.text~="","no title")
    if N.active.parked then expect(not t:IsShown(),"parked duplicate");eq(t:GetAlpha(),1,"source released")
    else eq(t:GetAlpha(),0,"stock double") end
    for i=1,4 do expect(N.card.edges[i].on,"lost border") end
    return N.card
end
function rect()
    local c=live()
    return table.concat({c.x,c.y,c.width,c.height,c.hides or 0,c.shows or 0,c.sizes},",")
end
function stable(r,n,dt)
    for i=1,n or 1 do step(1,dt);eq(rect(),r,"reflow frame "..i) end
end
-- A late text that needs more room may grow the card once; after that it must not move again.
function settle(r,n,dt)
    local w,h,hides,shows,sizes=r:match("^[^,]+,[^,]+,([^,]+),([^,]+),([^,]+),([^,]+),([^,]+)$")
    w,h,hides,shows,sizes=tonumber(w),tonumber(h),tonumber(hides),tonumber(shows),tonumber(sizes)
    step(1,dt)
    local c,now=live(),rect()
    if now~=r then
        expect(c.width>=w and c.height>h,"late text did not grow the card")
        eq(c.hides or 0,hides,"card hidden while growing");eq(c.shows or 0,shows,"card shown again while growing")
    end
    stable(now,n or 3,dt)
    return now
end
function visible()
    local out={}
    local c=live()
    for _,list in ipairs({c.pool,c.summary}) do
        for _,r in ipairs(list) do
            if r.left.on then out[#out+1]=r.left.text end
            if r.right.on then out[#out+1]=r.right.text end
        end
    end
    if c.moreFields then
        for _,r in ipairs(c.moreFields) do
            if r.left.on then out[#out+1]=r.left.text end
            if r.right.on then out[#out+1]=r.right.text end
        end
    end
    if c.hint.on and c.hint.text then out[#out+1]=c.hint.text end
    return table.concat(out," ")
end
function full() return table.concat(N.record(N.active),"\n") end
function has(needle,text)
    expect((text or full()):find(needle,1,true),"missing "..needle)
end
function lacks(needle,text)
    expect(not (text or full()):find(needle,1,true),"stale "..needle)
end
function stop()
    t:Hide();step(1)
    expect(not N.active and not N.pump.on and not N.monitoring,"worker")
    expect(not N.card or not N.card.on,"ghost")
    eq(t:GetAlpha(),1,"alpha restore")
end
function item(id,body,link)
    id=id or 2589
    offer(id,body or {"리넨 "..id,"설명"},1,link)
    return rect()
end
function unit(title)
    surface("GetUnit","mouseover")
    offer(7,{title or "달빛","Lv.60"},2)
    return rect()
end
function change(mod,v)
    if mod=="shift" then shift=v else alt=v end
    fire("MODIFIER_STATE_CHANGED",mod)
    step(1)
end
function equip()
    location="INVTYPE_WRIST"
    local r=item()
    change("shift",true)
    eq(rect(),r)
    expect(N.active.compare and N.active.compare.on,"compare")
    return r
end
function register(id,fn,kind,other)
    local p=other or {}
    p.id=id;p.kinds=kind or "item";p.rows=fn
    expect(A.RegisterProvider(p),"registration")
end
function push(topic,label,value)
    expect(A.Publish(A.Current(),topic,label,value,true),"publish")
    step(1)
end
function inside(b)
    expect(b.x>=0 and b.x+b.width<=UIParent.width,"horizontal bounds")
    expect(b.y>=0 and b.y+b.height<=UIParent.height,"vertical bounds")
end
function archived()
    expect(A.OpenDetails(),"full text not available")
    local text=table.concat(BayzUIFullReadout.pages)
    BayzUIFullReadout:Hide()
    return text
end
function readall(text)
    has(text,archived())
end
function fact(key,label,value,additional)
    BayzUI_Data={PeekVerifiedTooltip=function(kind,id,asked,link,shift,variant)
        if asked==key then return {label=label,value=value,verified=true,sourceKey=additional} end
    end}
end
function setlines(count,bonus)
    local list={"야수","내구도 50","야수 ("..count..")"}
    if bonus then
        for i=1,8 do list[#list+1]="부위 "..i end
        list[#list+1]="세트 효과: "..bonus
    end
    return list
end
function listing(id,price)
    N.account.auctionPrices[id]=price
    N.account.auctionTimes[id]=GetServerTime()
end
function health()
    fire("UNIT_HEALTH","mouseover")
    step(1)
end
function inspectSetup()
    requests=0
    CanInspect=function() return true end
    NotifyInspect=function() requests=requests+1 end
    GetNumTalentTabs=function() return 2 end
    GetTalentTabInfo=function(i) return i==1 and "수호" or "회복",22,i==1 and 14 or 37 end
    C_Item.GetDetailedItemLevelInfo=function()return 71 end
end
cases={}
