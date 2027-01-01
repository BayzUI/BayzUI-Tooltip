local name, N = ...
N.name = name
N.cursorGap=0
N.anchorRevision=0
local api = { immediateHover = true, revision = 1, metrics = { opens=0, stale=0, fallback=0, errors=0, scans=0, paints=0 } }
N.api, BayzUI_Tooltip = api, api
local secret = issecretvalue
function N.public(x)
    if secret and secret(x) then return nil end
    if issecrettable and type(x)=="table" and issecrettable(x) then return nil end
    return x
end
function N.str(x)
    x = N.public(x)
    if type(x) == "string" and x ~= "" then return x end
    return nil
end
function N.num(x)
    x = N.public(x)
    if type(x) == "number" and x == x and math.abs(x) < 1e15 then return x end
    return nil
end
function N.read(t,k)
    if type(N.public(t)) == "table" then return N.public(t[k]) end
    return nil
end

function N.ask(fn,...)
    if type(fn) == "function" then
        local ok,a,b,c,d,e,f,g,h,i,j,k = pcall(fn,...)
        if ok then
            return N.public(a),N.public(b),N.public(c),N.public(d),N.public(e),
                N.public(f),N.public(g),N.public(h),N.public(i),N.public(j),N.public(k)
        end
    end
    return nil
end
function N.safe(fn,...)
    local ok,err = pcall(fn,...)
    if not ok then
        api.metrics.errors = api.metrics.errors+1
        N.lastError = string.sub(N.str(err) or "unavailable",1,220)
        if N.abort then N.abort() end
    end
    return ok
end
function N.text(ko,en)
    if N.ko then return ko end
    return en
end
function N.combat() return N.ask(InCombatLockdown)==true end
local function tableFor(t,k)
    if type(t[k])~="table" then t[k]={} end
    return t[k]
end

local filterKeys={"hideInCombat","hideInInstance","hideAlways","hideInInstanceCombat"}
local filterChoices={false,"unit","item","spell","all","worldUnit","frameUnit","actionBar","worldTip","frameTip","expBar"}
local extraFlags={"showMinimapIcon","showGuildMemberNote","showGuildOfficerNote","foreignMapOnly",
    "hidePvpText","hideFrameHint","compactVitals","showExpansionIcon","showEnchantInfo","showBattlePetLevel","hideCurrencyHint","hideDisenchant","hideManaValue"}
function N.restoreExtraFlags(dst,src)
    for _,key in ipairs(extraFlags) do dst[key]=src[key]==true end
end
function N.visibilityChoice(value,step)
    value=N.str(value)
    local current=1
    for i=2,#filterChoices do
        if filterChoices[i]==value then current=i;break end
    end
    return filterChoices[(current-1+(step or 0))%#filterChoices+1]
end
function N.restoreVisibility(dst,src)
    for _,key in ipairs(filterKeys) do dst[key]=N.visibilityChoice(src[key]) end
end
local situations={"normal","combat","instance","instanceCombat","challenge","challengeCombat","skyriding"}
local sources={"all","worldUnit","frameUnit","worldTip","frameTip","bag","actionBar","expBar","chat","other"}
local directions={
    TOPLEFT={-1,1}, TOP={0,1}, TOPRIGHT={1,1},
    LEFT={-1,0}, CENTER={0,0}, RIGHT={1,0},
    BOTTOMLEFT={-1,-1}, BOTTOM={0,-1}, BOTTOMRIGHT={1,-1},
}
function N.hasChallenge()
    return type(C_ChallengeMode and C_ChallengeMode.IsChallengeModeActive)=="function"
end
function N.hasSkyriding()
    return type(C_PlayerInfo and C_PlayerInfo.GetGlidingInfo)=="function"
end
function N.challengeActive()
    return N.hasChallenge() and N.ask(C_ChallengeMode.IsChallengeModeActive)==true
end
function N.skyridingActive()
    if not N.hasSkyriding() then return false end
    local flying,enabled=N.ask(C_PlayerInfo.GetGlidingInfo)
    if flying==true then return true end
    if enabled~=true then return false end
    return not (N.prefs and N.prefs.airborneOnly) or N.ask(IsFlying)==true
end
local revealKeys={shift=true,ctrl=true,none=true,PADLSHOULDER=true,PADRSHOULDER=true,PADLTRIGGER=true,PADRTRIGGER=true}
local function limit(value,low,high)
    value=N.num(value)
    if value then return math.min(high,math.max(low,value)) end
end

function N.restoreContext(dst,src)
    local anchors,hidden={},{}
    for _,context in ipairs(situations) do
        local layouts=N.read(src.anchors,context)
        local flags=N.read(src.hiddenTypes,context)
        local bySource,choices={},{}
        for _,key in ipairs(sources) do
            local raw=N.read(layouts,key)
            local mode=N.str(N.read(raw,"position"))
            if mode=="fixed" or mode=="cursor" or mode=="game" or mode=="parent" then
                local point=N.str(N.read(raw,"point"))
                bySource[key]={position=mode,point=directions[point] and point or nil,
                    disabled=N.read(raw,"disabled")==true or nil,
                    x=limit(N.read(raw,"x"),0,1),y=limit(N.read(raw,"y"),0,1),
                    offsetX=limit(N.read(raw,"offsetX"),0,60),offsetY=limit(N.read(raw,"offsetY"),0,60)}
            end
            if N.read(flags,key)==true then choices[key]=true end
        end
        for _,key in ipairs({"unit","item","spell"}) do
            if N.read(flags,key)==true then choices[key]=true end
        end
        if next(bySource) then anchors[context]=bySource end
        if next(choices) then hidden[context]=choices end
    end
    dst.anchors,dst.hiddenTypes=anchors,hidden
    dst.airborneOnly=src.airborneOnly==true
    local key=N.str(src.revealKey)
    dst.revealKey=revealKeys[key] and key or "shift"
end
function N.contextFamily(s)
    local world=s.getter=="GetWorldCursor" or s.owner==UIParent or (WorldFrame and s.owner==WorldFrame)
    if s.unitText or s.kind=="unit" then return world and "worldUnit" or "frameUnit" end
    return world and "worldTip" or "frameTip"
end
function N.contextSource(s)
    if s.unitText or s.kind=="unit" then return N.contextFamily(s) end
    if s.bagView or s.getter=="GetBagItem" then return "bag" end
    if s.kind=="expBar" then return "expBar" end
    if s.getter=="GetAction" or s.getter=="GetPetAction" or s.kind=="petaction" then return "actionBar" end
    if s.chatLink then return "chat" end
    if N.contextFamily(s)=="worldTip" then return "worldTip" end
    if not s.getter and s.plain then return "other" end
    return s.owner and "frameTip" or "other"
end
local function enabledRule(rule)
    if rule and not rule.disabled then return rule end
end
local function ruleFor(rows,source,family)
    if rows then return enabledRule(rows[source]) or enabledRule(rows[family]) or enabledRule(rows.all) end
end

function N.sceneCombat(s)
    if s and s.sceneCombat~=nil then return s.sceneCombat end
    return N.combat() or N.ask(UnitAffectingCombat,"player")==true
end
function N.sceneInstance(s)
    if s and s.sceneInstance~=nil then return s.sceneInstance end
    return N.ask(IsInInstance)==true
end
function N.sceneApplies(s,rows)
    return rows and ruleFor(rows,N.contextSource(s),N.contextFamily(s))~=nil
end
function N.anchorRule(s)
    if N.prefs.forceCursor==true and N.prefs.position=="cursor" then return end
    local rows=N.prefs.anchors
    if not rows or not next(rows) then return end
    local fighting=N.sceneCombat(s)
    local source,family=N.contextSource(s),N.contextFamily(s)

    local rule=ruleFor(rows[fighting and "challengeCombat" or "challenge"],source,family)
    if rule and (s.challengeNow or (s.challengeNow==nil and N.challengeActive())) then return rule end
    rule=ruleFor(rows[fighting and "instanceCombat" or "instance"],source,family)
    if rule and N.sceneInstance(s) then return rule end
    rule=ruleFor(rows.skyriding,source,family)
    if rule and (s.flightNow or (s.flightNow==nil and N.skyridingActive())) then return rule end
    if fighting then return ruleFor(rows.combat,source,family) or ruleFor(rows.normal,source,family) end
    return ruleFor(rows.normal,source,family)
end

local function ownerRect(frame,scale)
    if type(N.public(frame))~="table" or frame==UIParent or frame==WorldFrame
        or (frame.IsForbidden and N.ask(frame.IsForbidden,frame)~=false)
        or (frame.IsProtected and N.ask(frame.IsProtected,frame)~=false)
        or (frame.IsVisible and N.ask(frame.IsVisible,frame)~=true) then return end
    local x,y,w,h
    if frame.GetRect then
        x,y,w,h=N.ask(frame.GetRect,frame)
    else
        x,y=N.ask(frame.GetLeft,frame),N.ask(frame.GetBottom,frame)
        w,h=N.ask(frame.GetWidth,frame),N.ask(frame.GetHeight,frame)
    end
    if not N.num(x) or not N.num(y) or not N.num(w) or not N.num(h) or w<=0 or h<=0 then return end
    local ratio=1
    if frame.GetEffectiveScale then
        local unit=N.num(N.ask(frame.GetEffectiveScale,frame))
        if not unit or unit<=0 then return end
        ratio=unit/scale
    end
    return x*ratio,y*ratio,w*ratio,h*ratio
end
local function placeAxis(direction,start,extent,size,gap,bound)
    if direction==0 then return start+(extent-size)*.5,0 end
    local low,high=start-gap-size,start+extent+gap
    if direction>0 then
        if high+size>bound-4 and low>=4 then return low,-1 end
        return high,1
    end
    if low<4 and high+size<=bound-4 then return high,1 end
    return low,-1
end

function N.explicitAnchor(s,rule,w,h)
    if not rule or rule.disabled or rule.position=="game" then return end
    local axes=directions[rule.point]
    if not axes and rule.position~="parent" then return end
    axes=axes or directions.RIGHT
    local cw,ch=s.width,s.height
    if rule.position=="fixed" then
        return (rule.x or .7)*w-(axes[1]+1)*.5*cw,(rule.y or .2)*h-(axes[2]+1)*.5*ch
    end
    local scale=N.num(N.ask(UIParent.GetEffectiveScale,UIParent)) or 1
    if scale<=0 then scale=1 end
    local left,bottom,ow,oh,px,py
    if rule.position=="parent" then left,bottom,ow,oh=ownerRect(s.owner,scale) end
    if not left then
        local a,b=N.ask(GetCursorPosition)
        px,py=s.mx or w*.5,s.my or h*.5
        if N.num(a) and N.num(b) then px,py=a/scale,b/scale end
        left,bottom,ow,oh=px,py,0,0
    end
    local dx,dy=rule.offsetX or N.prefs.offsetX or N.cursorGap,rule.offsetY or N.prefs.offsetY or N.cursorGap
    local x,sx=placeAxis(axes[1],left,ow,cw,dx,w)
    local y,sy=placeAxis(axes[2],bottom,oh,ch,dy,h)
    s.mx,s.my,s.dx,s.dy=px,py,dx,dy
    s.side=sx~=0 and sx or (left+ow*.5<w*.5 and 1 or -1)
    s.above=sy>0 or (sy==0 and bottom+oh*.5<h*.5)
    return x,y,px,py
end

function N.launcherPosition(x,y)
    x,y=N.num(x),N.num(y)
    if x and y then return x,y end
    return nil,nil
end
function N.load()
    local first = type(_G.BayzUI_TooltipDB)~="table"
    local acc = tableFor(_G,"BayzUI_TooltipDB")
    if first then acc.firstLayout = 1 end    -- first install only: the icon row starts at the new place
    local char = tableFor(_G,"BayzUI_TooltipPerCharDB")
    local account = tableFor(acc,"general")
    local saved = account.SavedVariablesPerCharacter and char or acc
    local g,items = tableFor(saved,"general"),tableFor(saved,"item")
    local prefs = tableFor(saved,"readerV1")
    if not prefs.position then
        prefs.position = "cursor"
        prefs.compare = items.showEquipCompare~=false
        prefs.chat = items.chatLinkHover~=false
        prefs.language = g.language or account.language or "auto"
    end

    if not prefs.cursorDefault then
        prefs.cursorDefault=true
        if prefs.position~="fixed" then prefs.position="cursor" end
    end
    if prefs.showIDs==nil then prefs.showIDs=true end
    N.restoreVisibility(prefs,prefs)
    N.restoreContext(prefs,prefs)

    if type(prefs.displayProfilesV1)=="table" then
        for index=1,24 do
            local profile=N.read(prefs.displayProfilesV1,index)
            if N.read(profile,"revealKey")=="alt" then profile.revealKey="shift" end
        end
    end

    if prefs.forceCursor==nil and prefs.position=="cursor" then
        for _,rules in pairs(prefs.anchors) do
            for _,rule in pairs(rules) do
                if not rule.disabled and rule.position~="cursor" then prefs.forceCursor=true;break end
            end
            if prefs.forceCursor then break end
        end
    end
    prefs.forceCursor=prefs.position=="cursor" and prefs.forceCursor==true
    N.restoreExtraFlags(prefs,prefs)
    N.restoreFeatures(prefs,prefs)
    prefs.launcherX,prefs.launcherY=N.launcherPosition(prefs.launcherX,prefs.launcherY)

    if not prefs.cursorGapV2 then
        if prefs.offsetX==18 and prefs.offsetY==18 then
            prefs.offsetX,prefs.offsetY=N.cursorGap,N.cursorGap
        end
        prefs.cursorGapV2=true
    end
    prefs.offsetX=limit(prefs.offsetX,0,60) or N.cursorGap
    prefs.offsetY=limit(prefs.offsetY,0,60) or N.cursorGap
    N.account, N.prefs = acc,prefs
    local unit=tableFor(saved,"unit")
    local player=tableFor(unit,"player")
    if player.showRaceName==nil then player.showRaceName=true end
    if items.showSourceInfo==nil then items.showSourceInfo=true end
    if items.showAuctionPrice==nil then items.showAuctionPrice=true end
    if prefs.position~="game" and prefs.position~="cursor" and prefs.position~="fixed" then prefs.position="cursor" end
    prefs.x,prefs.y=N.num(prefs.x),N.num(prefs.y)
    if prefs.language~="koKR" and prefs.language~="enUS" then prefs.language="auto" end
    api.db = {general=g,item=items,unit=unit}
    api.db.item.showEquipCompare = prefs.compare==true
    N.ko = prefs.language=="koKR" or (prefs.language=="auto" and GetLocale()=="koKR")

    local look = tableFor(_G,"BayzUI_DisplayPreferences")
    if not ({base=true,compact=true,contrast=true})[look.skin] then look.skin="base" end
    N.look = look
    if BayzUI_Skin then N.ask(BayzUI_Skin.Refresh) end
    if N.syncLauncher then N.syncLauncher() end
    if N.syncGameEntry then N.syncGameEntry() end
end
function api.ShowDelay() return 0 end
function api.SyncEquipCompare()
    if N.prefs then N.prefs.compare=api.db.item.showEquipCompare==true end
    if N.active then N.dirty=true end
end
local function keepsGameAnchor(row,world)
    if not row then return false end

    for source,choice in pairs(row) do
        if not choice.disabled and choice.position~="cursor" and (source=="all" or source=="expBar" or
            (source=="worldUnit" or source=="worldTip")==world) then return true end
    end
    return false
end
local function hoverFrame(frame)
    return frame and (frame==GameTooltip or frame==_G.BuffFrameTooltip
        or frame==_G.PartyMemberBuffTooltip
        or frame==_G.NamePlateTooltip or frame==_G.GameNoHeaderTooltip or frame==_G.GameSmallHeaderTooltip)
end
N.hoverFrame=hoverFrame
local function cursorAllowed(frame,owner)
    if not hoverFrame(frame) or type(N.public(owner))~="table" or not N.prefs or N.prefs.disabled
        or N.prefs.position~="cursor" or N.combat() or not N.linesEnabled() then return false end
    if (frame.IsForbidden and N.ask(frame.IsForbidden,frame)~=false)
        or (frame.IsProtected and N.ask(frame.IsProtected,frame)~=false)
        or (owner.IsForbidden and N.ask(owner.IsForbidden,owner)~=false) then return false end
    if N.prefs.forceCursor==true then return true end
    local rows=N.prefs.anchors
    if not rows or not next(rows) then return true end
    local world=owner==UIParent or owner==WorldFrame
    local fighting=N.sceneCombat()
    return not (keepsGameAnchor(rows.normal,world)
        or (fighting and keepsGameAnchor(rows.combat,world))
        or (keepsGameAnchor(rows[fighting and "instanceCombat" or "instance"],world) and N.sceneInstance())
        or (keepsGameAnchor(rows.skyriding,world) and N.skyridingActive())
        or (keepsGameAnchor(rows[fighting and "challengeCombat" or "challenge"],world) and N.challengeActive()))
end

local function followsCursor(anchor)
    return anchor=="ANCHOR_CURSOR" or anchor=="ANCHOR_CURSOR_RIGHT" or anchor=="ANCHOR_CURSOR_LEFT"
end
local function cursorAnchor(tip,requested,current)
    current=current or N.str(N.ask(tip.GetAnchorType,tip))
    if followsCursor(current) then return true end

    if tip.GetAnchorType and (not current or (not requested and current~="ANCHOR_NONE")) then return false end
    if not tip.SetAnchorType then return false end
    local ok,accepted=pcall(tip.SetAnchorType,tip,"ANCHOR_CURSOR")
    return ok and N.public(accepted)~=false
end

local function unitSide(tip,context,current)

    local side=context.unitSide or (current=="ANCHOR_CURSOR_LEFT" and current or "ANCHOR_CURSOR_RIGHT")
    local px=N.num(N.ask(GetCursorPosition))
    local scale=N.num(N.ask(UIParent.GetEffectiveScale,UIParent))
    local width=N.num(N.ask(tip.GetWidth,tip))
    local screen=N.num(N.ask(UIParent.GetWidth,UIParent))
    if px and scale and scale>0 and width and screen then
        local room=width+(context.dx or N.cursorGap)+5
        px=px/scale
        if px+room>screen and px>=room then side="ANCHOR_CURSOR_LEFT"
        elseif px<room and px+room<=screen then side="ANCHOR_CURSOR_RIGHT" end
    end
    return side
end

local sideGaps=setmetatable({},{__mode="k"})
local sideWatched=setmetatable({},{__mode="k"})
local writingSide=false
local function watchSide(tip)
    if sideWatched[tip] then return end
    sideWatched[tip]=true
    pcall(hooksecurefunc,tip,"SetOwner",function(self) sideGaps[self]=nil end)
    pcall(hooksecurefunc,tip,"SetAnchorType",function(self) if not writingSide then sideGaps[self]=nil end end)
end

function N.nativeCursor(tip,context)
    context.anchorRevision=N.anchorRevision
    context.tracking=nil
    if not hoverFrame(tip) or not N.prefs or N.prefs.disabled or not N.linesEnabled()
        or (tip.IsForbidden and N.ask(tip.IsForbidden,tip)~=false)
        or (tip.IsProtected and N.ask(tip.IsProtected,tip)~=false)
        or N.ask(tip.IsShown,tip)~=true or not tip.GetAnchorType or not tip.SetAnchorType then return end
    if not context.owner or N.ask(tip.GetOwner,tip)~=context.owner then return end
    local current=N.str(N.ask(tip.GetAnchorType,tip))
    if not current then return end
    local rule=N.anchorRule(context)
    if (rule and rule.position or N.prefs.position)~="cursor" then
        if current==(context.unitSide or "ANCHOR_CURSOR") and context.prior then
            pcall(tip.SetAnchorType,tip,context.prior)
        end
        context.prior,context.unitSide=nil,nil
        return
    end

    local worldFill=tip==GameTooltip and (context.getter=="GetWorldCursor"
        or (not context.getter and context.kind=="text" and (context.owner==UIParent or context.owner==WorldFrame)))
    if (context.kind=="unit" or worldFill) and (tip==GameTooltip or current=="ANCHOR_NONE" or followsCursor(current)) then
        local dx,dy=rule and rule.offsetX or N.prefs.offsetX,rule and rule.offsetY or N.prefs.offsetY

        dx,dy=(dx or 0)+(context.spread or 0),(dy or 0)+(context.lift or 0)
        context.dx,context.dy=dx,dy
        local side=unitSide(tip,context,current)

        local last=sideGaps[tip]
        if current==side and last and last.side==side and last.dx==dx and last.dy==dy then
            context.unitSide,context.tracking=side,true
            return
        end
        watchSide(tip)
        writingSide=true
        local ok,accepted=pcall(tip.SetAnchorType,tip,side,side=="ANCHOR_CURSOR_LEFT" and -dx or dx,dy)
        writingSide=false
        if ok and N.public(accepted)~=false and N.ask(tip.GetAnchorType,tip)==side then
            last=last or {}
            last.side,last.dx,last.dy=side,dx,dy
            sideGaps[tip]=last
            if current~=side and (not context.unitSide or current~=context.unitSide) then context.prior=current end
            context.unitSide,context.tracking=side,true
            return
        end
        sideGaps[tip]=nil

        context.unitSide=nil
        current=N.str(N.ask(tip.GetAnchorType,tip))
    end
    if followsCursor(current) then context.tracking=true;return end
    local override=tip==GameTooltip and (context.kind=="unit" or N.prefs.forceCursor==true)
    if cursorAnchor(tip,override,current) and followsCursor(N.str(N.ask(tip.GetAnchorType,tip))) then
        context.prior,context.tracking=current,true
    end
end

function N.checkNativeAnchor(tip,context)
    if not context then return end

    if context.anchorRevision~=N.anchorRevision then return N.nativeCursor(tip,context) end
    if not context.tracking then return end
    if (tip.IsForbidden and N.ask(tip.IsForbidden,tip)~=false)
        or (tip.IsProtected and N.ask(tip.IsProtected,tip)~=false) then return end
    local anchor=N.str(N.ask(tip.GetAnchorType,tip))
    if not anchor then return end
    if context.unitSide then
        if anchor==context.unitSide and unitSide(tip,context)==anchor then return end
    elseif followsCursor(anchor) then return end
    N.nativeCursor(tip,context)
end
function N.defaultCursor(tip,owner)
    if not hoverFrame(tip) or (issecretvalue and issecretvalue(owner)) then return end
    if (tip.IsForbidden and N.ask(tip.IsForbidden,tip)~=false)
        or (tip.IsProtected and N.ask(tip.IsProtected,tip)~=false) then return end
    local actual=N.ask(tip.GetOwner,tip)
    if owner~=nil and owner~=actual then return end
    if cursorAllowed(tip,actual) then cursorAnchor(tip,false) end
end
function api.FollowCursor(tip, owner)
    if tip~=GameTooltip or not cursorAllowed(tip,owner) then return false end
    if N.ask(tip.GetOwner,tip)~=owner then return (pcall(tip.SetOwner,tip,owner,"ANCHOR_CURSOR")) end
    return cursorAnchor(tip,true)
end
local nextSerial=0
function N.begin(s)
    nextSerial=nextSerial+1
    s.serial=nextSerial
    s.started=GetTime()
    s.opts={skin=N.look.skin,position=N.prefs.position}
    s.external={}
    N.active=s
    api.metrics.opens=api.metrics.opens+1
    return s
end

local topics={gear=true,source=true,price=true,craft=true,objective=true,action=true,storage=true,extra=true}
function api.Current()
    local s=N.active
    if s and not s.filtered and not N.clearing then return s.serial,s.kind,s.id,s.link,s.slot,s.unit end
end
function api.Publish(ticket,key,caption,value,verified)
    local s=N.active
    if not s or s.filtered or s.typedOnly or N.num(ticket)~=s.serial or N.clearing or not topics[N.str(key)] then
        api.metrics.stale=api.metrics.stale+1
        return false
    end
    if issecretvalue and issecretvalue(verified) then return false end
    if (key=="source" or key=="gear" or key=="craft" or key=="objective") and verified~=true then return false end
    if issecretvalue and issecretvalue(value) then return false end
    if value==nil then s.external[key]=nil
    elseif N.str(caption) and N.str(value) and #caption<=96 and #value<=2048 then
        s.external[key]={caption,value}
    else return false end
    N.dirty=true
    return true
end
function api.IsTooltipWaiting(tip)
    local s=N.active
    return (not tip or tip==GameTooltip) and s~=nil and not s.claimed and not N.clearing
end
function api:CountCachedAuctionPrices()
    local n=0
    if type(N.account.auctionPrices)=="table" then
        for _,p in pairs(N.account.auctionPrices) do if N.num(p) and p>0 then n=n+1 end end
    end
    return n
end

function api.Invalidate(kind,id,topic)
    local s=N.active
    if not s or s.kind~=kind or s.id~=id or N.clearing then return false end
    if not topics[topic] and topic~="collection" and topic~="gather" and topic~="npc" then return false end
    s.external[topic]=nil
    if s.facts then s.facts[topic]=nil end
    N.dirty=true
    return true
end
local providers,order={},{}
BayzUITooltipProviders=type(BayzUITooltipProviders)=="table" and BayzUITooltipProviders or {}
local snapshots,revision={},0
api.Provider={PENDING={}}
function api.RegisterProvider(spec)
    if type(spec)~="table" or not N.str(spec.id) or type(spec.rows)~="function" then return false end
    if not providers[spec.id] then
        if #order>=24 then return false end
        order[#order+1]=spec.id
    end
    if providers[spec.id]~=spec then
        snapshots[spec.id]=nil
        revision=revision+1
        if N.active then N.providers=true end
    end
    providers[spec.id]=spec
    return true
end
function api.Provider.Draws(slot,kind)

    local s=N.active
    if not s or s.filtered or s.typedOnly or s.kind~=kind or N.clearing then return false end
    if not s.claimed and not (s.awaitBag and slot=="bagstorage" and N.linesEnabled()) then return false end
    if s.slots and s.slots[slot] then return true end
    return slot=="bagstorage" and providers["BayzUI-Bags:storage"]~=nil and N.providers==true
end
function N.connect()
    local box=_G.BayzUITooltipProviders
    if type(box)=="table" then
        for i=1,math.min(24,#box) do api.RegisterProvider(box[i]) end
    end
end

local function answerMatches(a,s,p,version,shift,combat)
    return a and a.source==p and a.version==version and a.shift==shift and a.combat==combat
        and a.variant==s.variant and a.getter==s.getter and a.arg1==s.arg1 and a.arg2==s.arg2
end
local function answer(s,p,version,shift,combat,rows,now)
    return {rows=rows,source=p,shift=shift,combat=combat,version=version,time=now,
        variant=s.variant,getter=s.getter,arg1=s.arg1,arg2=s.arg2}
end
function N.collectProviders(s)
    if s.typedOnly then
        s.answers,s.providerRows,s.slots,s.providerJob,s.pollAt=nil,nil,nil,nil,nil
        return
    end
    if #order==0 then return end
    local now=GetTime()
    local shift=N.ask(IsShiftKeyDown)==true
    local combat=N.combat()
    local job=s.providerJob
    if not job or job.shift~=shift or job.combat~=combat or job.revision~=revision then
        job={index=1,shift=shift,combat=combat,revision=revision}
        s.providerJob=job
    end
    local ctx={kind=s.kind,id=s.id,link=s.link,tip=GameTooltip,unit=s.unit,guid=s.guid,
        shift=shift,ticket=s.serial,slot=s.slot,owner=s.owner,variant=s.variant,getter=s.getter}

    if s.dungeonHover then ctx.tip=nil end
    local started=N.num(N.ask(debugprofilestop))
    local budget=combat and 1 or 3
    s.answers=s.answers or {}
    while job.index<=#order do
        local id=order[job.index]
        job.index=job.index+1
        local p=providers[id]
        local kinds=p.kinds
        local use=kinds==s.kind
        if type(kinds)=="table" then
            use=kinds[s.kind]
            if not use then
                for j=1,#kinds do if kinds[j]==s.kind then use=true;break end end
            end
        end
        local saved=s.answers[id]
        if use and (p.combatSafe~=false or not combat) and (not p.enabled or N.ask(p.enabled,ctx)) then
            local group=snapshots[id]
            if not group then group={cache={},keys={},head=0};snapshots[id]=group end
            if p.contextVersion then s.checkVersions=true end
            local revisionValue=N.ask(p.contextVersion,ctx)
            local version=N.num(revisionValue) or N.str(revisionValue)
            if not answerMatches(saved,s,p,version,shift,combat) then saved=nil end
            local key
            if s.kind=="item" and version then
                key=tostring(s.variant or s.id)..(shift and ":S" or ":N")..(combat and ":C" or ":R")
            end
            local entry=key and group.cache[key]
            if answerMatches(entry,s,p,version,shift,combat) and now-entry.time<30 then
                saved=entry
            elseif not group.resume or group.resume<=now then
                local ok,list=pcall(p.rows,ctx)
                if N.active~=s or N.clearing then return end
                if not ok then
                    api.metrics.providerErrors=(api.metrics.providerErrors or 0)+1
                    group.errors=(group.errors or 0)+1
                    if group.errors>=3 then group.resume=now+10 end
                    list=nil
                else
                    group.errors=0
                    if (issecretvalue and issecretvalue(list)) or
                        (issecrettable and type(list)=="table" and issecrettable(list)) then
                        list,saved=nil,nil
                    end
                end
                local rows={}
                if type(list)=="table" and list~=api.Provider.PENDING then
                    for j=1,math.min(12,#list) do
                        local r=list[j]
                        local left=N.str(r) or N.str(N.read(r,"text"))
                        local right=N.str(N.read(r,"right")) or ""
                        if left and #left<=4096 and #right<=4096 then
                            rows[#rows+1]={N.clean(left),N.clean(right),N.str(N.read(r,"sourceKey"))}
                        end
                    end
                end
                if #rows>0 then
                    saved=answer(s,p,version,shift,combat,rows,now)
                    if key then
                        if not entry then
                            group.head=group.head%64+1
                            local evict=group.keys[group.head]
                            if evict then group.cache[evict]=nil end
                            group.keys[group.head]=key
                        end
                        group.cache[key]=saved
                    end
                elseif list==api.Provider.PENDING then
                    if now-(s.waitStart or s.started)<2 then job.again=true else saved=nil end
                elseif saved and not saved.missing then
                    saved=answer(s,p,version,shift,combat,saved.rows,now)
                    saved.missing=now
                    job.again=true
                elseif saved and now-saved.missing<.25 then job.again=true
                else saved=nil end
            else saved=nil end
        else saved=nil end
        s.answers[id]=saved
        if started and (N.num(N.ask(debugprofilestop)) or started)-started>=budget then break end
    end
    local rows,slots={},{}
    for i=1,#order do
        local a=s.answers[order[i]]
        if a and answerMatches(a,s,providers[order[i]],a.version,shift,combat)
            and (not combat or a.source.combatSafe~=false) then
            for j=1,#a.rows do
                if #rows==32 then break end
                rows[#rows+1]=a.rows[j]
                if a.source.slot then slots[a.source.slot]=true end
            end
        end
    end
    s.providerRows,s.slots=rows,slots
    if job.index<=#order then s.pollAt=now
    else s.providerJob=nil;s.pollAt=job.again and (now+.15) or nil end
end
function N.linesEnabled()
    local share=_G.BayzUI_Share
    return not share or N.ask(share.TooltipLinesOn)~=false
end
