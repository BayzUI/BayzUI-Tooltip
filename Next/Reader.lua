local _,N=...
local T,ask=N.text,N.ask
local page,settingsWin
local focus,section,detached

local function setFocus(win,i)
    if not win or not win.actions or #win.actions==0 then return end
    local n=#win.actions
    focus=(i-1)%n+1
    for j,b in ipairs(win.actions) do
        if focus==j then
            if not b.selected:IsShown() then b.selected:Show() end
        elseif b.selected:IsShown() then b.selected:Hide() end
    end
end
local function inputBlocked()
    return ask(GetCurrentKeyBoardFocus) or ask(EditBoxHasFocus)
end
local function pad(win,key)
    if N.combat() or detached or section~=win or not win:IsShown() or not focus or inputBlocked() then return end
    if ask(BayzUI_GamePad and BayzUI_GamePad.GameHasFocus) then return end
    if key=="PAD2" or key=="PADBACK" or key=="PADSOCIAL" then win:Hide()
    elseif key=="PADDUP" or key=="PADDLEFT" then setFocus(win,focus-1)
    elseif key=="PADDDOWN" or key=="PADDRIGHT" then setFocus(win,focus+1)
    elseif key=="PAD1" and focus then win.actions[focus].run()
    elseif win==page and (key=="PADLSHOULDER" or key=="PADRSHOULDER") then
        page.move(key=="PADLSHOULDER" and -1 or 1)
    end
end
function N.padFocus(event,arg)
    if event=="GAME_PAD_ACTIVE_CHANGED" then
        if type(arg)=="boolean" then detached=not arg else detached=not N.num(ask(C_GamePad and C_GamePad.GetActiveDeviceID)) end
    end
    if event=="GAME_PAD_DISCONNECTED" then detached=true end
    if event=="GAME_PAD_CONNECTED" then detached=false end
    local win=section
    if not win then return end
    local active=win:IsShown() and not detached and not N.combat()
    if ask(C_CVar and C_CVar.GetCVarBool or GetCVarBool,"GamePadEnable")==false then active=false end
    if N.ask(BayzUI_GamePad and BayzUI_GamePad.GameHasFocus) then active=false end
    if inputBlocked() then active=false end
    if win.EnableGamePadButton then pcall(win.EnableGamePadButton,win,active) end
    if not active then
        focus=nil
        for _,b in ipairs(win.actions) do b.selected:Hide() end
    elseif not focus then setFocus(win,1) end
end
local function tint(parent,layer)
    return parent:CreateTexture(nil,layer or "BACKGROUND")
end
local media="Interface\\AddOns\\BayzUI-Tooltip\\Libs\\BayzUISkin\\Media\\"
local iconPath="Interface\\AddOns\\BayzUI-Tooltip\\Media\\Icon"
local accentColor={163/255,224/255,97/255}
local function anchor(t,parent,x,y,w,h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(math.max(w,1),math.max(h,1))
end
local function fill(t,parent,x,y,w,h,r,g,b,a)
    anchor(t,parent,x,y,w,h)
    t:SetColorTexture(r,g,b,a or 1)
end
local function art(parent,layer,file,repeatTile)
    local t=tint(parent,layer)
    if repeatTile then t:SetTexture(media..file,"REPEAT","REPEAT")
    else t:SetTexture(media..file) end
    return t
end

local function outline(font)
    local lib=rawget(_G,"BayzUILook")
    if type(lib)=="table" and type(lib.Font)=="function" and type(lib.Text)=="function"
        and pcall(lib.Text,font,"outline") then return end
    if font.GetFont and font.SetFont then
        local path,size,flags=font:GetFont()
        if path and size and not (flags or ""):find("OUTLINE") then
            font:SetFont(path,size,"OUTLINE")
        end
    end
end
local readerRefontBound,gameEntryHandle,pages
local function refontReader()
    if page then
        if page.header then outline(page.header) end
        if page.dismiss and page.dismiss.label then outline(page.dismiss.label) end
        for _,b in ipairs(page.actions or {}) do
            if b.label then outline(b.label) end
        end
        if page:IsShown() and page.data and pages then
            local w=page.innerWidth and (page.innerWidth+34) or math.min(476,UIParent:GetWidth()-24)
            local h=math.min(500,UIParent:GetHeight()-28)
            local idx=page.index or 1
            page.pages=pages(page,page.data,w-56,h-164)
            page.index=math.max(1,math.min(#page.pages,idx))
            page.move(0)
        end
    end
    if gameEntryHandle and gameEntryHandle.Refresh then gameEntryHandle.Refresh() end
end
local function bindReaderRefont()
    if readerRefontBound then return end
    local lib=rawget(_G,"BayzUILook")
    if type(lib)=="table" and type(lib.OnRefont)=="function" then
        readerRefontBound=true
        lib.OnRefont("BayzUI-Tooltip-Reader",refontReader)
    end
end

local function clipped(parent,layer)
    return {corner=art(parent,layer,"cut10-tl"),body=tint(parent,layer),foot=tint(parent,layer)}
end
local function panelFace(p,parent,x,y,w,h,r,g,b)
    p.corner:Hide()
    p.foot:Hide()
    fill(p.body,parent,x,y,w,h,r,g,b)
    p.body:Show()
end
local function card(parent)
    return {rim=clipped(parent,"BACKGROUND"),face=clipped(parent,"BORDER"),
        shine=art(parent,"ARTWORK","bevel"),stripes=art(parent,"ARTWORK","stripes",true)}
end

local function placeCard(c,parent,x,y,w,h,active)
    local rr,rg,rb=.204,.298,.357
    local fr,fg,fb=.114,.157,.192
    if active then
        rr,rg,rb=accentColor[1],accentColor[2],accentColor[3]
        fr,fg,fb=.10+rr*.15,.14+rg*.15,.18+rb*.15
    end
    panelFace(c.rim,parent,x,y,w,h,rr,rg,rb)
    panelFace(c.face,parent,x+1,y+1,w-2,h-2,fr,fg,fb)
    c.shine:Hide()
    c.stripes:Hide()
end
local function surface(parent)
    local b=CreateFrame("Button",nil,parent)
    b:EnableMouse(true)
    b.selected=tint(b,"ARTWORK")
    b.selected:SetAllPoints(b)
    b.selected:SetColorTexture(.72,.92,.38,.16)
    b.selected:Hide()
    b.label=N.label(b)
    b.label:SetJustifyH("CENTER")
    b.label:SetJustifyV("MIDDLE")
    b.label:SetAllPoints(b)
    return b
end

local btnTones={
    steel={.220,.318,.380,.125,.173,.212,.086,.125,.157},
    orange={.898,.690,.290,.212,.165,.094,.141,.110,.063},
    green={163/255,224/255,97/255,.114,.192,.122,.075,.133,.082},
    red={.878,.388,.361,.227,.110,.118,.157,.075,.078},
}
local function frameButton(b,w,h,tone)
    b:SetSize(w,h)
    b.label:SetTextColor(1,1,1)
    if not b.rim then
        b.rim,b.face,b.top,b.depth=tint(b),tint(b,"BORDER"),tint(b,"BORDER"),tint(b,"BORDER")
        b.gloss=art(b,"ARTWORK","bevel")
        b.selected:SetDrawLayer("ARTWORK",3)
        b.selected:SetColorTexture(1,.98,.8,.2)
        outline(b.label)
    end
    local c=btnTones[tone] or btnTones.steel
    fill(b.rim,b,0,0,w,h,c[1],c[2],c[3])
    fill(b.face,b,1,1,w-2,h-2,c[4],c[5],c[6])
    b.top:Hide()
    b.depth:Hide()
    b.gloss:Hide()
end
local function smallButton(parent,text,x,y,fn,tone)
    local b=surface(parent)
    frameButton(b,26,26,tone)
    b:SetPoint("RIGHT",parent,"RIGHT",x,y)
    b.label:SetText(text)
    local symbol=text=="X" and "close" or text=="+" and "add" or nil
    local look=rawget(_G,"BayzUILook") or N.BzLook
    if symbol and look and look.ControlIcon then look.ControlIcon(b,symbol,14,b.label,true) end
    b:SetScript("OnEnter",function() b.selected:Show() end)
    b:SetScript("OnLeave",function() b.selected:Hide() end)
    b:SetScript("OnClick",fn)
    return b
end

local launcher,launcherWait
local function saveLauncher(x,y)
    N.prefs.launcherX,N.prefs.launcherY=N.launcherPosition(x,y)
end
local function placeTooltipLauncher(btn,x,y)
    if not btn or btn.dragging then return end
    local gp=rawget(_G,"BayzUI_GamePad")
    btn:ClearAllPoints()
    local uiW=(UIParent and N.num(ask(UIParent.GetWidth,UIParent))) or 1920
    local uiH=(UIParent and N.num(ask(UIParent.GetHeight,UIParent))) or 1080
    if uiW<100 then uiW=1920 end
    if uiH<100 then uiH=1080 end
    if type(x)=="number" and type(y)=="number" then
        if gp and gp.MarkLauncherCustom then gp.MarkLauncherCustom(btn) end
        local cx=math.max(18,math.min(uiW-18,x))
        local cy=math.max(18,math.min(uiH-18,y))
        btn:SetPoint("CENTER",UIParent,"BOTTOMLEFT",cx,cy)
        return
    end
    if gp and gp.PlaceLauncherDefault then
        gp.PlaceLauncherDefault(btn)
        return
    end
    btn:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-220,-180)
end
function N.syncLauncher()
    local prefs=N.prefs
    if not prefs.showMinimapIcon and not launcher then return end
    if N.combat() then
        if not launcherWait then
            launcherWait=CreateFrame("Frame")
            launcherWait:SetScript("OnEvent",function(self,event)
                self:UnregisterEvent(event)
                N.syncLauncher()
            end)
        end
        launcherWait:RegisterEvent("PLAYER_REGEN_ENABLED")
        return
    end
    if not prefs.showMinimapIcon then
        if launcher then launcher:Hide() end
        return
    end
    if not launcher then
        launcher=CreateFrame("Button","BayzUIReadoutMinimap",UIParent)
        launcher:SetSize(36,36)
        launcher:SetFrameStrata("MEDIUM")
        launcher:SetFrameLevel(20)
        launcher:SetClampedToScreen(true)
        launcher:SetMovable(true)
        launcher:EnableMouse(true)
        launcher:RegisterForClicks("LeftButtonUp","RightButtonUp")
        launcher:RegisterForDrag("LeftButton")
        local ic=launcher:CreateTexture(nil,"ARTWORK")
        ic:SetTexture(iconPath)
        ic:SetAllPoints()
        launcher.icon=ic
        local hl=launcher:CreateTexture(nil,"HIGHLIGHT")
        hl:SetTexture(iconPath)
        hl:SetAllPoints()
        hl:SetBlendMode("ADD")
        hl:SetAlpha(0.35)
        launcher.hl=hl
        local gp=rawget(_G,"BayzUI_GamePad")
        if gp and gp.RegisterLauncher then
            gp.RegisterLauncher(launcher,7,{
                save=saveLauncher,
                reset=function() saveLauncher(nil,nil) end,
            })
        end
        launcher.PlaceLauncher=placeTooltipLauncher
        launcher:SetScript("OnDragStart",function(self)
            local g=rawget(_G,"BayzUI_GamePad")
            if g and g.BeginLauncherDrag then g.BeginLauncherDrag(self) end
        end)
        launcher:SetScript("OnDragStop",function(self)
            local g=rawget(_G,"BayzUI_GamePad")
            if g and g.EndLauncherDrag then g.EndLauncherDrag(self) end
        end)
        launcher:HookScript("OnHide",function(self)
            if self.dragging or self.moving then
                local g=rawget(_G,"BayzUI_GamePad")
                if g and g.EndLauncherDrag then g.EndLauncherDrag(self) end
            end
            if GameTooltip and ((GameTooltip.IsOwned and GameTooltip:IsOwned(self)) or (GameTooltip.GetOwner and GameTooltip:GetOwner()==self)) then GameTooltip:Hide() end
        end)
        launcher:SetScript("OnEnter",function(self)
            if self.dragging or not GameTooltip then return end
            local cx=self:GetCenter() or 0
            local sw=(UIParent and N.num(ask(UIParent.GetWidth,UIParent))) or 1920
            GameTooltip:SetOwner(self,cx<(sw*0.5) and "ANCHOR_RIGHT" or "ANCHOR_LEFT")
            GameTooltip:SetText("BayzUI - Tooltip",accentColor[1],accentColor[2],accentColor[3])
            GameTooltip:AddLine(T("좌클릭: 툴팁 설정 열기 (/bzt)","Left-Click: Open settings (/bzt)"),.93,.96,.98,true)
            GameTooltip:AddLine(T("우클릭: 아이콘 위치 초기화","Right-Click: Reset icon position"),.78,.82,.90,true)
            GameTooltip:AddLine(T("드래그: 위치 이동","Drag: Move icon"),.78,.82,.90,true)
            GameTooltip:Show()
        end)
        launcher:SetScript("OnLeave",function(self)
            if GameTooltip and ((GameTooltip.IsOwned and GameTooltip:IsOwned(self)) or (GameTooltip.GetOwner and GameTooltip:GetOwner()==self)) then GameTooltip:Hide() end
        end)
        launcher:SetScript("OnClick",function(self,key)
            if self.dragging then return end
            if GameTooltip and ((GameTooltip.IsOwned and GameTooltip:IsOwned(self)) or (GameTooltip.GetOwner and GameTooltip:GetOwner()==self)) then GameTooltip:Hide() end
            if key=="RightButton" then
                saveLauncher(nil,nil)
                self:PlaceLauncher(nil,nil)
            else N.api.Options() end
        end)
    end
    launcher:PlaceLauncher(prefs.launcherX,prefs.launcherY)
    launcher:Show()
end

function N.syncGameEntry()
    bindReaderRefont()
    if gameEntryHandle then
        if gameEntryHandle.Refresh then gameEntryHandle.Refresh() end
        return
    end
    local lib=rawget(_G,"BayzUISettings")
    if type(lib)=="table" and type(lib.RegisterCanvas)=="function" then
        gameEntryHandle=lib.RegisterCanvas({
            addon="BayzUI-Tooltip",
            name="BayzUI - Tooltip",
            frameName="BayzUITooltipOptionsPanel",
            icon=iconPath,
            accent=accentColor,
            command="/bzt",
            text=T,
            desc={"아이템·유닛·주문 툴팁에 보일 정보와 위치, 모양을 정합니다.",
                "Sets what item, unit and spell tooltips show, where they stand and how they look."},
            onOpen=function() N.api.Options() end,
            hint={"채팅창에 /bzt를 입력해도 열립니다.","Type /bzt in chat to open the settings."},
        })
        if gameEntryHandle then
            N.gameEntry=gameEntryHandle.Frame and gameEntryHandle.Frame() or nil
            N.gameCategory=gameEntryHandle.Category and gameEntryHandle.Category() or nil
        end
    end
end

local function dialog(name,header)
    bindReaderRefont()
    local win=N.window(name,true)
    local look=rawget(_G,"BayzUILook")
    if look and look.WindowRim then look.WindowRim(win,accentColor) end
    win:SetFrameStrata("HIGH")
    win:SetClampedToScreen(false)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    if look and look.ManageWindow then look.ManageWindow(win) end
    win:SetPoint("CENTER",UIParent,"CENTER",0,0)
    win:SetScript("OnDragStart",function(self) if not N.combat() then self:StartMoving() end end)
    win:SetScript("OnDragStop",win.StopMovingOrSizing)
    win.actions={}
    win.banner,win.bottomBand=60,60
    win.chip=art(win,"ARTWORK","fade")
    win.chip:Hide()
    win.brand=tint(win,"OVERLAY")
    win.brand:SetTexture(iconPath)
    win.brand:SetSize(36,36)
    win.brand:SetPoint("TOPLEFT",win,"TOPLEFT",17,-12)
    win.header=N.label(win,"GameFontNormalLarge")
    win.header:SetPoint("TOPLEFT",win,"TOPLEFT",65,-12)
    win.header:SetTextColor(.30+accentColor[1]*.70,.30+accentColor[2]*.70,.30+accentColor[3]*.70)
    outline(win.header)
    win.header:SetText(header)
    win.subtitle=N.label(win,"GameFontHighlightSmall")
    win.subtitle:SetTextColor(.78,.82,.9)
    win.dismiss=smallButton(win,"X",-17,0,function() win:Hide() end,"red")
    win.dismiss:ClearAllPoints()
    win.dismiss:SetPoint("TOPRIGHT",win,"TOPRIGHT",-17,-17)
    win:SetScript("OnShow",function(self)
        if settingsWin and settingsWin:IsOpen() then settingsWin:Close() end
        if section and section~=self then section:Hide() end
        section=self;focus=nil;N.padFocus()
    end)
    win:SetScript("OnHide",function(self)
        self.confirm,self.notice=nil,nil
        N.padFocus()
        if section==self then section=nil;focus=nil end
        if self==page then self.data=nil;self.pages=nil;self.text:SetText("") end
    end)
    pcall(win.SetScript,win,"OnGamePadButtonDown",pad)
    if type(UISpecialFrames)=="table" then UISpecialFrames[#UISpecialFrames+1]=name end
    return win
end
local function button(win,fn)
    local b=surface(win)
    b.run=fn
    b:SetScript("OnClick",function()
        if win.actions[b.index]==b then setFocus(win,b.index) end
        fn()
    end)
    b:SetScript("OnEnter",function() setFocus(win,b.index) end)
    b.index=#win.actions+1
    win.actions[b.index]=b
    return b
end
local function locate(b,x,y,w,label,h,tone)
    b:ClearAllPoints()
    frameButton(b,w,h or 30,tone)
    b:SetPoint("TOPLEFT",b:GetParent(),"TOPLEFT",x,-y)
    b.label:SetText(label)
end
local function reader()
    local p=dialog("BayzUIFullReadout",T("전체 정보","Full information"))
    p.paper=card(p)
    p.bar=tint(p,"ARTWORK")
    p.bar:SetPoint("BOTTOMLEFT",p,"BOTTOMLEFT",17,74)
    p.bar:SetHeight(2)
    p.bar:SetColorTexture(.973,.647,.11,1)
    p.text=N.label(p)
    p.text:SetWordWrap(true)
    if p.text.SetNonSpaceWrap then p.text:SetNonSpaceWrap(true) end
    p.move=function(delta)
        if not p.pages then return end
        p.index=math.max(1,math.min(#p.pages,p.index+delta))
        p.text:SetText(p.pages[p.index])
        for i=1,2 do
            local active=(i==1 and p.index>1) or (i==2 and p.index<#p.pages)
            local b=p.actions[i]
            if b.SetEnabled then b:SetEnabled(active) end
            b:SetAlpha(active and 1 or .45)
        end
        p.bar:SetWidth(math.max(1,p.innerWidth*p.index/#p.pages))
        p.header:SetText(T("툴팁 전체 정보","Full tooltip").."   "..p.index.." / "..#p.pages)
    end
    button(p,function() p.move(-1) end)
    button(p,function() p.move(1) end)
    button(p,function() p:Hide() end)
    p:EnableMouseWheel(true)
    p:SetScript("OnMouseWheel",function(_,step) p.move(-step) end)
    return p
end

pages=function(p,rows,w,h)
    local parts={}
    local block=""
    local function height(text)
        p.text:SetText(text)
        return p.text:GetStringHeight()
    end
    for _,line in ipairs(rows) do
        local joined=block=="" and line or block.."\n"..line
        if block~="" and height(joined)>h then
            parts[#parts+1]=block;block=""
        end
        while height(line)>h and #line>4 do
            local a,b=1,#line-1
            while a<b do
                local mid=math.ceil((a+b)/2)
                if height(line:sub(1,mid))>h then b=mid-1 else a=mid end
            end
            while a>1 and line:byte(a+1)>=128 and line:byte(a+1)<192 do a=a-1 end
            parts[#parts+1]=line:sub(1,a)
            line=line:sub(a+1)
        end
        block=block=="" and line or block.."\n"..line
    end
    parts[#parts+1]=block
    return parts
end
function N.openText(rows)
    if not rows or #rows==0 then return end
    page=page or reader()
    local w,h=math.min(476,UIParent:GetWidth()-24),math.min(500,UIParent:GetHeight()-28)
    N.shape(page,w,h,N.look.skin)
    N.placeText(page.subtitle,page,65,35,w-118,17,false)
    page.subtitle:SetText(T("휠 또는 패드 어깨 버튼으로 페이지 이동","Use the wheel or shoulder buttons to turn pages"))
    placeCard(page.paper,page,15,72,w-30,h-144)
    N.placeText(page.text,page,28,82,w-56,h-164,true)
    page.innerWidth=w-34
    page.data=rows
    page.pages=pages(page,rows,w-56,h-164)
    page.index=1
    page.move(0)
    local captions={T("이전","Previous"),T("다음","Next"),T("닫기","Close")}
    for i,b in ipairs(page.actions) do
        locate(b,15+(i-1)*(w-22)/3,h-46,(w-22)/3-8,captions[i],32,i==3 and "green" or "steel")
    end
    local look=rawget(_G,"BayzUILook") or N.BzLook
    if look and look.ControlIcon then
        for i,key in ipairs({"left","right","close"}) do
            local b=page.actions[i]
            look.ControlIcon(b,key,14,b.label)
        end
    end
    page:Show()
end
local function readerRows(s)
    local copy={body=s.body,data=s.data,external=s.external,providerRows=s.providerRows,
        owner=s.owner,tip=s.tip,opts=s.opts}
    for key,value in pairs(s) do
        local kind=type(value)
        if kind=="string" or kind=="number" or kind=="boolean" then copy[key]=value end
    end
    copy.detail=true
    N.summarize(copy)

    if s.kind=="unit" and not N.combat() and ask(UnitGUID,s.unit)==s.guid then
        local present={}
        for i=1,copy.used do present[copy.rows[i][1]]=true end
        for i=1,s.used do
            local row=s.rows[i]
            if not present[row[1]] then
                copy.used=copy.used+1
                copy.rows[copy.used]=row
            end
        end
    end
    if copy.place and not copy.special and not copy.journalMuted then
        copy.compareRows=N.inventory(copy)
    end
    return N.record(copy)
end
function N.api.OpenDetails()
    local s=N.active
    if not s or not s.body or not s.claimed or s.filtered or N.clearing or N.prefs.disabled then return false end
    local rows=ask(readerRows,s) or ask(N.record,s)
    if not rows or #rows==0 or N.active~=s or s.filtered or N.clearing then return false end
    N.openText(rows)
    return true
end

-- ============================================================================
-- Preference Metadata, Restoration, Rules & Profile Logic
-- ============================================================================

local unitToggleSpecs={
    {"hideGuild","길드와 계급","Guild and rank"},
    {"hideTalent","특성과 투자 포인트","Talents and points"},
    {"partyInspect","파티·공격대만 조회","Inspect group only"},
    {"hideHealth","생명력","Health"},
    {"hidePower","마나와 자원","Mana and power"},
    {"hideCast","시전 진행도","Cast progress"},
    {"hideStatus","상태와 징표","Status and marks"},
    {"hideBuffs","버프","Buffs"},
    {"hideDebuffs","디버프","Debuffs"},
    {"ownAuras","내가 건 효과만","My effects only"},
    {"hideTargetedBy","이 유닛을 선택한 파티원","Targeted by group"},
    {"showSpeed","첫 화면에 이동 속도","Speed on main card"},
}
local itemToggleSpecs={
    {"hideIcon","아이템·주문 아이콘","Item and spell icons"},
    {"hideItemLevel","아이템 레벨","Item level"},
    {"hideOwned","보유 수량","Owned quantity"},
    {"hideStack","겹침 한도","Stack limit"},
    {"hideSource","획득처","Sources"},
    {"hidePrices","가격과 시세","Prices"},
    {"hideCaster","효과 시전자","Aura caster"},
    {"showIDs","첫 화면에 ID","IDs on main card"},
}
local featureGroups={
    {
        {"revealKey","숨김 일시 해제","Show while held","choice"},
        {"airborneOnly","하늘비행은 비행 중에만","Only while airborne"},
    },
    {
        {"auraRows","효과 줄 수","Aura rows","choice"},
        {"auraSize","효과 아이콘 크기","Aura size","choice"},
        {"auraGap","아이콘 사이 간격","Aura gap","choice"},
        {"auraPriority","효과 우선순위","Aura priority","choice"},
        {"plainCaster","시전자 단색 표시","Plain caster name"},
        {"auraOffset","자원바와 간격 조정","Aura offset","choice"},
        {"gearScore","장비 점수 방식","Gear score","choice"},
        {"noGearColor","장비 점수 단색 표시","Plain gear values"},
        {"mountMissingOnly","미수집 탈것만 획득처","Missing mounts only"},
    },
    {
        {"iconMode","아이콘 조건","Show icon","choice"},
        {"iconSize","아이콘 크기","Icon size","choice"},
        {"iconSide","제목 옆 위치","Title side","choice"},
        {"iconGap","글자와 간격","Text gap","choice"},
        {"iconY","위아래 조정","Vertical trim","choice"},
        {"noIconBorder","테두리 제거","No border"},
        {"noIconCount","아이콘 숫자 제거","No stack count"},
        {"stockView","보유 수량 구분","Item counts","choice"},
        {"stockOnShift","Shift를 누를 때만 수량 표시","Count only with Shift"},
    },
}

local choices={
    scene={{"normal","평소","Normal"},{"combat","전투","Combat"},{"instance","인스턴스","Instance"},{"instanceCombat","인스턴스 전투","Instance fight"}},
    source={{"all","모든 출처","All"},{"worldUnit","필드 유닛","World units"},{"frameUnit","유닛 프레임","Unit frames"},{"bag","가방","Bags"},{"actionBar","행동 단축바","Action bar"},{"expBar","경험치바","XP bar"},{"worldTip","필드 기타","World extras"},{"frameTip","UI 기타","UI extras"},{"other","기타","Other"},{"chat","채팅 링크","Chat links"}},
    position={{"inherit","기본값 사용","Inherit"},{"cursor","마우스","Cursor"},{"fixed","고정","Fixed"},{"game","게임 위치","Game"},{"parent","부모 프레임","Parent frame"}},
    point={{"auto","자동","Auto"},{"TOPLEFT","왼쪽 위","Top left"},{"TOP","위","Top"},{"TOPRIGHT","오른쪽 위","Top right"},
        {"LEFT","왼쪽","Left"},{"CENTER","가운데","Centre"},{"RIGHT","오른쪽","Right"},
        {"BOTTOMLEFT","왼쪽 아래","Bottom left"},{"BOTTOM","아래","Bottom"},{"BOTTOMRIGHT","오른쪽 아래","Bottom right"}},
    revealKey={{"shift","Shift"},{"ctrl","Ctrl"},{"none","사용 안 함","Disabled"},{"PADLSHOULDER","패드 LB","Pad LB"},{"PADRSHOULDER","패드 RB","Pad RB"},{"PADLTRIGGER","패드 LT","Pad LT"},{"PADRTRIGGER","패드 RT","Pad RT"}},
    gearScore={{"off","표시 안 함","Disabled"},{"curve","곡선식","Curve"},{"segment","구간식","Steps"}},
    auraPriority={{"debuff","디버프","Debuffs"},{"own","내 효과","Mine"},{"buff","버프","Buffs"}},
    stockView={{"both","가방과 은행","Bags & bank"},{"bag","가방만","Bags only"},{"bank","은행만","Bank only"}},
    iconMode={{"always","항상","Always"},{"smart","중복 방지","Smart"},{"stack","여러 개일 때","Stacks only"}},
    iconSide={{"left","왼쪽","Left"},{"right","오른쪽","Right"}},
    hideKind={{"item","아이템","Items"},{"unit","모든 유닛","Units"},{"spell","주문","Spells"}},
}
for i=2,#choices.source do table.insert(choices.hideKind,choices.source[i]) end
table.insert(choices.hideKind,choices.source[1])
table.insert(choices.scene,{"challenge","도전 모드","Challenge"})
table.insert(choices.scene,{"challengeCombat","도전 중 전투","Challenge fight"})
table.insert(choices.scene,{"skyriding","활공 가능 상태","Gliding"})

local limits={auraOffset={0,12,0},auraRows={1,3,1},auraSize={12,28,17},auraGap={0,8,2},
    iconSize={12,30,15},iconGap={2,12,4},iconY={-3,3,0}}

local designs={}
local design
local function group(ko,en)
    design={ko=ko,en=en}
    designs[#designs+1]=design
end
local function option(key,ko,en,values)
    if values then
        if type(values)=="string" then choices[key]=choices[values]
        elseif type(values[1])=="number" then limits[key]=values
        else choices[key]=values end
    end
    design[#design+1]={key,ko,en,values and "choice" or nil}
end
local colorTones={{"auto","자동","Auto"},{"sky","하늘","Sky"},{"mint","민트","Mint"},{"sage","연두","Sage"},
    {"amber","호박","Amber"},{"rose","장미","Rose"},{"lilac","연보라","Lilac"},{"slate","청회색","Slate"},{"pearl","진주","Pearl"}}
local normalChoice={"auto","자동","Auto"}
local plainChoice={"plain","흰색","White"}
local byClass={"class","직업","Class"}
local byReact={"reaction","평판","Reaction"}
local goldChoice={"gold","금색","Gold"}
local visibility={normalChoice,{"show","표시","Show"},{"hide","숨김","Hide"}}

group("이름·길드","Identity")
option("nameType","이름 형식","Unit name",{{"native","기본","Original"},{"short","이름만","Short"},{"realm","서버 포함","Realm"},{"title","칭호 포함","Title"},{"rp","역할극 이름","Roleplay"}})
option("nameTint","이름 색상","Name colour",{normalChoice,plainChoice,byClass,byReact,goldChoice})
option("targetYouText","나를 대상 지정","Target is me",{{"both","나와 이름","Both"},{"you","나","Me"},{"name","이름","Name"}})
option("guildRankFormat","길드 계급","Guild rank",{{"plain","기본","Default"},{"bracket","괄호","Brackets"},{"hidden","숨김","Hidden"},{"both","이름·등급","Both"},{"level","등급","Level"}})
option("guildTint","길드 색상","Guild colour",{normalChoice,plainChoice,byReact,goldChoice})
option("sameGuildTint","우리 길드 색상","Our guild","guildTint")
option("keepClassText","직업 글자 표시","Show class text")
option("raceTint","종족 색상","Race colour",{normalChoice,plainChoice,byClass,goldChoice})
option("levelTint","레벨 색상","Level colour",{normalChoice,plainChoice,{"difficulty","난이도","Difficulty"},goldChoice})
option("factionText","진영 이름","Faction name",visibility)
option("factionTint","진영 색상","Faction colour",{normalChoice,plainChoice,{"faction","진영","Faction"},goldChoice})

group("유닛 아이콘","Unit icons")
option("headerIconSize","아이콘 크기","Icon size",{12,20,17})
option("headerIconMax","최대 아이콘 수","Max icons",{1,5,3})
option("headerIconSide","위치","Side",{{"right","오른쪽","Right"},{"left","왼쪽","Left"}})
option("headerIconX","가로 보정","Horizontal",{-4,4,0})
option("headerIconY","세로 보정","Vertical",{-3,3,0})
option("reverseHeaderIcons","역순으로 배치","Reverse order")
option("hideClassIcon","직업 아이콘","Class icon")
option("hideRaceIcon","종족 아이콘","Race icon")
option("hideFactionIcon","진영 아이콘","Faction icon")
option("hideRaidIcon","공격대 징표","Raid icon")
option("combatIcon","전투 아이콘","Combat icon")

group("반응·특성","Reaction")
option("reactionText","평판 문구","Reaction name",visibility)
option("reactionTint","평판 색상","Reaction colour","guildTint")
option("reactionIcon","평판 아이콘","Reaction icon")
option("rankFormat","몬스터 분류","Classification",{normalChoice,{"short","짧게","Short"},{"full","자세히","Full"},{"hidden","숨김","Hide"}})
option("talentFormat","특성 형식","Talent format",{{"both","이름·포인트","Both"},{"name","이름","Name"},{"points","포인트","Points"}})
option("talentClassColor","특성에 직업 색상","Class-colour spec")
option("hideDistantTalent","먼 대상 특성·장비 표시","Distant gear and talents")
option("borderMode","유닛 테두리","Unit outline",{normalChoice,byReact,byClass,{"plain","기본 스킨","Skin"}})
option("borderTone","테두리 지정색","Fixed outline",colorTones)

group("직업 색상","Classes")
for _,v in ipairs({{"DRUID","드루이드","Druid"},{"HUNTER","사냥꾼","Hunter"},{"MAGE","마법사","Mage"},
    {"PALADIN","성기사","Paladin"},{"PRIEST","사제","Priest"},{"ROGUE","도적","Rogue"},
    {"SHAMAN","주술사","Shaman"},{"WARLOCK","흑마법사","Warlock"},{"WARRIOR","전사","Warrior"}}) do
    option("class"..v[1],v[2],v[3],colorTones)
end

group("상태바","Bars")
option("barHeight","체력바 높이","Health height",{4,10,8})
option("barTexture","질감","Texture",{{"base","기본","Default"},{"flat","단색","Flat"},{"blizzard","블리자드","Blizzard"}})
option("barFont","숫자 글꼴","Bar font",{{"default","기본","Default"},{"normal","일반","Normal"},{"number","숫자","Number"}})
option("barOutline","글자 외곽선","Text outline",{{"outline","얇게","Thin"},{"none","없음","None"},{"thick","두껍게","Thick"}})
option("barFontSize","숫자 크기","Number size",{9,12,10})
option("flatHealthColor","공통 체력 색상","Uniform health")
option("health","체력","Health",colorTones)
option("lowHealthPct","위험 기준 (%)","Warning (%)",{0,100,30})
option("lowHealth","낮은 체력","Low health",colorTones)
option("mana","마나","Mana",colorTones)

group("시전바","Cast bar")
option("pinCastBar","시전바 자리 유지","Keep track")
option("castSpark","진행점 표시","Show spark")
option("spark","진행점","Spark",colorTones)
option("cast","시전","Casting",colorTones)
option("channel","정신 집중","Channelling",colorTones)
if type(GetUnitEmpowerStageDuration)=="function" then option("charging","충전","Charging",colorTones) end
option("success","시전 완료","Complete",colorTones)
option("failed","시전 실패","Failed",colorTones)

group("배경·글꼴","Panel")
option("panelFill","바탕","Background",{{"theme","스킨","Theme"},{"slate","청회색","Slate"},{"smoke","먹색","Smoke"},{"reaction","반응색","Reaction"},{"clear","투명","Clear"}})
option("edgeSize","테두리 굵기","Edge thickness",{0,4,0})
option("panelInset","안쪽 여백 조정","Inset",{-3,6,0})
option("pixelEdges","픽셀 단위 테두리","Pixel edges")
option("gradientTone","그라데이션 색상","Gradient",colorTones)
option("gradientHeight","그라데이션 높이","Gradient height",{0,120,0})
option("fontFace","글꼴","Font",{{"default","기본","Default"},{"normal","일반","Normal"},{"chat","채팅","Chat"},{"quest","퀘스트","Quest"}})
option("fontStyle","글자 외곽선","Font outline",{{"default","기본","Default"},{"none","없음","None"},{"outline","얇게","Thin"},{"thick","두껍게","Thick"}})
option("fontSize","본문 크기 보정","Font delta",{-2,4,0})
option("titleDelta","제목 크기 보정","Title delta",{-2,3,0})
option("smallDelta","작은 글씨 보정","Small delta",{-2,3,0})
option("panelArt","배경 질감","Panel texture",{{"none","단색","Solid"},{"fade","음영","Fade"},{"title","제목 질감","Title"},{"bevel","입체","Bevel"}})
option("tilePanel","질감 반복","Tile texture")

group("정보 색상","Item colours")
option("itemInfo","정보 글자","Detail text",colorTones)
for _,v in ipairs({{"item","아이템","Item"},{"spell","주문","Spell"},{"aura","효과","Aura"},
    {"quest","퀘스트","Quest"},{"currency","화폐","Currency"},{"achievement","업적","Achievement"},
    {"battlepet","애완동물","Pet"},{"flyout","펼침 메뉴","Flyout"},{"petaction","소환수 기술","Pet action"}}) do
    option("edge_"..v[1],v[2].." 테두리",v[3].." border",colorTones)
end

group("착용 비교","Comparison")
option("hideCompareIcon","비교 아이콘","Comparison icon")
option("hideJournalCompare","모험 안내서 착용 비교","Journal comparisons")
option("compareIconSize","비교 아이콘 크기","Icon size",{12,22,16})
option("compareIconX","가로 보정","Horizontal",{-4,4,0})
option("compareIconY","세로 보정","Vertical",{-3,3,0})
option("compareIconRight","아이콘 오른쪽 배치","Icon on right")
option("compareIconAlign","아이콘 세로 정렬","Icon align",{{"middle","가운데","Centre"},{"top","위","Top"},{"bottom","아래","Bottom"}})
option("iconAnchorY","제목 아이콘 세로 정렬","Title alignment","compareIconAlign")

group("기타 표시","More")
option("largePets","소환수 일반 크기","Full-size pets")
option("instantWorldExit","필드 힌트 즉시 닫기","Instant world exit")
option("restrictedIcon","제한 정보 표시 아이콘","Restricted icon")
option("factionPvpOnly","PvP 중에만 진영 아이콘","PvP faction icon")
option("hideGuildRealm","길드 서버","Guild realm")
option("hideGender","성별","Gender")
option("hideUnitTarget","현재 대상","Target")
option("hideTalentIcon","특성 아이콘","Talent icon")
option("hideMount","탈것 정보","Mount details")
option("hideMountIcon","탈것 아이콘","Mount icon")
option("hideMountName","탈것 이름","Mount name")
option("hideMountSpeed","탈것 이동 속도","Mount speed")
option("hideMountLore","탈것 설명","Mount lore")

group("표시 문구","Labels")
local labelsPageIndex=#designs
local editable={}
local labelSpecs={
    {"targetYouLabel","나를 가리킬 때","Target is me"},
    {"rankMinus","약체","Minor"},
    {"rankTrivial","하급","Trivial"},
    {"rankNormal","일반","Normal"},
    {"rankElite","정예","Elite"},
    {"rankWorldboss","우두머리","Boss"},
    {"rankRare","희귀","Rare"},
    {"rankRareelite","희귀 정예","Rare elite"},
}
for _,spec in ipairs(labelSpecs) do
    editable[spec[1]]=true
    design[#design+1]={spec[1],spec[2],spec[3],"custom"}
end

local inverted={}
local function visibleOption(key,ko,en)
    inverted[key]=true
    option(key,ko,en)
end
group("쐐기돌·기술","Dungeons")
design.optional=true
option("ratingMode","쐐기돌 평점","Dungeon score",{{"both","평점과 단수","Both"},{"score","평점","Rating"},{"best","최고 단수","Best run"},{"off","표시 안 함","Disabled"}})
option("hideForces","적 병력 기여도","Enemy forces")
option("hideKeyReward","완료·주간 보상 레벨","Reward levels")
option("hideKeyTime","쐐기돌 제한 시간","Time limit")
option("hideKeyAffix","상세 보기 속성 설명","Affix details")
option("rewriteKeystone","쐐기돌 설명 재구성","Reformat keystones")
visibleOption("noMawID","나락 능력 ID","Maw power ID")
visibleOption("noGlyphID","문양 ID","Glyph ID")
visibleOption("noPetAbilityID","애완동물 기술 ID","Pet ability ID")

group("형상·강화","Collections")
design.optional=true
visibleOption("noAppearanceBorder","형상 원본 품질 테두리","Appearance border")
visibleOption("noAppearanceID","형상 원본 아이템 ID","Source item ID")
visibleOption("noIllusionBorder","환영 색상 테두리","Illusion border")
visibleOption("noIllusionID","환영 ID","Illusion ID")
visibleOption("noWardrobeSetBorder","형상 세트 품질 테두리","Set border")
visibleOption("noWardrobeSetID","형상 세트 ID","Appearance set ID")
visibleOption("noConduitBorder","도관 품질 테두리","Conduit border")
option("hideConduitLevel","도관 아이템 레벨","Conduit level")
visibleOption("noConduitID","도관 ID","Conduit ID")
visibleOption("noEssenceBorder","정수 품질 테두리","Essence border")
visibleOption("noEssenceID","아제라이트 정수 ID","Essence ID")
visibleOption("noRuneforgeBorder","룬벼리기 테두리","Runeforge border")
visibleOption("noRuneforgeID","룬벼리기 능력 ID","Runeforge power ID")

local function displayLabel(text)
    if type(text)~="string" or #text>64 or text:find("[%z\1-\31\127|]") then return end
    text=text:match("^ *(.-) *$"):gsub(" +"," ")
    if #text:gsub("[\128-\191]","")<=16 then return text end
end
local function choose(key,value,step)
    local range=limits[key]
    if range then
        local n=math.floor(N.num(value) or range[3])
        n=math.min(range[2],math.max(range[1],n+(step or 0)))
        return n,tostring(n)
    end
    local list=choices[key]
    local idx=1
    for i,v in ipairs(list) do if v[1]==value then idx=i;break end end
    local v=list[(idx-1+(step or 0))%#list+1]
    return v[1],T(v[2],v[3] or v[2])
end
function N.restoreFeatures(dst,src)
    for _,specs in ipairs(featureGroups) do
        for _,spec in ipairs(specs) do
            local key=spec[1]
            if spec[4]=="choice" then dst[key]=choose(key,src[key])
            elseif not spec[4] then dst[key]=src[key]==true end
        end
    end
    for _,dpage in ipairs(designs) do
        for _,spec in ipairs(dpage) do
            local key=spec[1]
            if spec[4]=="choice" then dst[key]=choose(key,src[key])
            elseif spec[4]=="custom" then dst[key]=displayLabel(src[key]) or ""
            elseif not spec[4] then dst[key]=src[key]==true end
        end
    end
end

local function offset(n)
    return math.max(0,math.min(60,math.floor(N.num(n) or N.cursorGap)))
end
local function selectAnchor(mode,priority)
    N.prefs.position=mode
    N.prefs.forceCursor=mode=="cursor" and priority==true
    N.anchorRevision=N.anchorRevision+1
    local s=N.active
    if s and s.opts then
        s.commonMode=mode
        if not s.positionRule and not s.gameFallback then s.opts.position=mode end
        if s.width and N.card and not s.filtered then N.position(s,true) end
    end
end
local anchorWidget
local ANCHOR_W,ANCHOR_H=240,102
local function anchorCoords()
    local fx=N.num(N.prefs and N.prefs.x) or .7
    local fy=N.num(N.prefs and N.prefs.y) or .2
    return math.max(0,math.min(1,fx)),math.max(0,math.min(1,fy))
end
local function refreshAnchorWidget()
    if not anchorWidget then return end
    local fx,fy=anchorCoords()
    local uiW=N.num(ask(UIParent and UIParent.GetWidth,UIParent)) or 1920
    local uiH=N.num(ask(UIParent and UIParent.GetHeight,UIParent)) or 1080
    if uiW<100 then uiW=1920 end
    if uiH<100 then uiH=1080 end
    local px=math.max(4,math.min(uiW-ANCHOR_W-4,math.floor(fx*uiW+.5)))
    local py=math.max(4,math.min(uiH-ANCHOR_H-4,math.floor(fy*uiH+.5)))
    anchorWidget:ClearAllPoints()
    anchorWidget:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",px,py)
    N.shape(anchorWidget,ANCHOR_W,ANCHOR_H,N.look and N.look.skin or "base")
    anchorWidget.title:SetText(T("툴팁 기본 위치","Tooltip Position"))
    anchorWidget.hint:SetText(string.format(
        T("드래그하여 이동 · X/ESC 닫기\n현재 좌표: %d%%, %d%%","Drag to move · X/ESC to close\nPosition: %d%%, %d%%"),
        math.floor(fx*100+.5),math.floor(fy*100+.5)))
    anchorWidget.resetBtn.label:SetText(T("기본값","Default"))
    anchorWidget.doneBtn.label:SetText(T("완료","Done"))
end
local function ensureAnchorWidget()
    if anchorWidget then return anchorWidget end
    local w=N.window("BayzUITooltipAnchorWidget",true)
    w:SetFrameStrata("FULLSCREEN_DIALOG")
    w:SetFrameLevel(220)
    w:SetClampedToScreen(true)
    w:SetMovable(true)
    w:RegisterForDrag("LeftButton")
    w.banner,w.bottomBand=28,34
    w.accent=accentColor
    local look=rawget(_G,"BayzUILook")
    if look and look.WindowRim then look.WindowRim(w,accentColor) end
    w.title=N.label(w,"GameFontNormal")
    w.title:SetPoint("TOPLEFT",w,"TOPLEFT",10,-7)
    w.title:SetTextColor(accentColor[1],accentColor[2],accentColor[3])
    outline(w.title)
    w.closeBtn=smallButton(w,"X",-4,0,function() w:Hide() end,"red")
    frameButton(w.closeBtn,20,20,"red")
    w.closeBtn:ClearAllPoints()
    w.closeBtn:SetPoint("TOPRIGHT",w,"TOPRIGHT",-4,-4)
    w.hint=N.label(w,"GameFontHighlightSmall")
    w.hint:SetPoint("TOPLEFT",w,"TOPLEFT",10,-33)
    w.hint:SetPoint("TOPRIGHT",w,"TOPRIGHT",-10,-33)
    w.hint:SetJustifyH("CENTER")
    w.hint:SetWordWrap(true)
    w.hint:SetTextColor(.86,.90,.95)
    local function makeBtn(x,width,tone,onClick)
        local b=surface(w)
        frameButton(b,width,22,tone)
        b:SetPoint("BOTTOMLEFT",w,"BOTTOMLEFT",x,7)
        b:SetScript("OnEnter",function() b.selected:Show() end)
        b:SetScript("OnLeave",function() b.selected:Hide() end)
        b:SetScript("OnClick",onClick)
        return b
    end
    w.resetBtn=makeBtn(10,106,"steel",function()
        N.prefs.x,N.prefs.y=.7,.2
        selectAnchor("fixed")
        refreshAnchorWidget()
        if settingsWin then settingsWin:Refresh() end
        notice(T("툴팁 기본 위치를 초기 좌표(70%, 20%)로 되돌렸습니다.","Tooltip position reset to default (70%, 20%)."))
    end)
    w.doneBtn=makeBtn(124,106,"green",function() w:Hide() end)
    w:SetScript("OnDragStart",function(self)
        if not N.combat() then self:StartMoving() end
    end)
    w:SetScript("OnDragStop",function(self)
        self:StopMovingOrSizing()
        local uiW=N.num(ask(UIParent and UIParent.GetWidth,UIParent)) or 1920
        local uiH=N.num(ask(UIParent and UIParent.GetHeight,UIParent)) or 1080
        local left=N.num(ask(self.GetLeft,self))
        local bottom=N.num(ask(self.GetBottom,self))
        if left and bottom and uiW>0 and uiH>0 then
            N.prefs.x=math.max(0,math.min(1,left/uiW))
            N.prefs.y=math.max(0,math.min(1,bottom/uiH))
            selectAnchor("fixed")
            refreshAnchorWidget()
            if settingsWin then settingsWin:Refresh() end
        end
    end)
    if type(UISpecialFrames)=="table" then UISpecialFrames[#UISpecialFrames+1]="BayzUITooltipAnchorWidget" end
    anchorWidget=w
    return w
end
local function toggleAnchorWidget()
    if anchorWidget and anchorWidget:IsShown() then
        anchorWidget:Hide()
        return
    end
    if N.combat() then
        notice(T("전투 중에는 위치 위젯을 열 수 없습니다.","Cannot open position widget during combat."))
        return
    end
    local w=ensureAnchorWidget()
    if N.prefs.position~="fixed" then
        selectAnchor("fixed")
        if settingsWin then settingsWin:Refresh() end
    end
    refreshAnchorWidget()
    w:Show()
    notice(T("위젯을 드래그해 툴팁 기본 위치를 정하세요. (고정 모드 적용)","Drag the widget to place the default tooltip. (Fixed mode active)"))
end
N.toggleAnchorWidget=toggleAnchorWidget

local function updateOffsets(x,y)
    local p=N.prefs
    if x and y then
        p.offsetX,p.offsetY=offset(x),offset(y)
    end
    selectAnchor(p.position,p.forceCursor)
end

local function displayValues(src)
    local out={position="cursor",compare=src.compare~=false,chat=src.chat~=false,
        model=src.model~=false,offsetX=offset(src.offsetX),offsetY=offset(src.offsetY)}
    if src.position=="fixed" or src.position=="game" then out.position=src.position end
    out.forceCursor=out.position=="cursor" and src.forceCursor==true
    out.x,out.y=N.num(src.x),N.num(src.y)
    out.launcherX,out.launcherY=N.launcherPosition(src.launcherX,src.launcherY)
    for _,spec in ipairs(unitToggleSpecs) do out[spec[1]]=src[spec[1]]==true end
    for _,spec in ipairs(itemToggleSpecs) do out[spec[1]]=src[spec[1]]==true end
    out.showIDs=src.showIDs~=false
    N.restoreVisibility(out,src)
    N.restoreExtraFlags(out,src)
    N.restoreContext(out,src)
    N.restoreFeatures(out,src)
    return out
end
local function slotCount()
    local names=N.prefs.profileNames
    local n=3
    while n<24 and N.str(N.read(names,n+1)) do n=n+1 end
    return n
end
local function profileName(index)
    if index>3 then return (N.str(N.read(N.prefs.profileNames,index)) or tostring(index)):gsub("[%z\1-\31\127|]","") end
    if index==2 then return T("파티","Party") end
    if index==3 then return T("공격대","Raid") end
    return T("기본","General")
end
local function profileAt(p,index)
    local slots=p.displayProfilesV1
    if type(slots)=="table" and type(slots[index])=="table" then return slots[index] end
end

local state={
    slot=1,
    scene="normal",
    source="all",
    hideKind="item",
    designIndex=1,
    designCount=#designs,
    labelKey="targetYouLabel",
    confirm=nil,
    untilTime=0,
    lastExport=nil,
}
N.settingsState=state

local function notice(msg)
    if settingsWin and msg then settingsWin:Notice(msg) end
end

local function profileAction(key)
    local p=N.prefs
    local slot=state.slot
    local destination=key=="copy" and slot%slotCount()+1 or slot
    local stored=profileAt(p,slot)
    local repeated=state.confirm==key and GetTime()<=state.untilTime
    state.confirm=nil
    if key=="slot" then state.slot=slot%slotCount()+1;return end
    if (key=="load" or key=="copy") and not stored then
        notice(T("비어 있는 칸입니다. 먼저 설정을 저장하세요.","Empty slot. Save settings here first."))
        return
    end
    if not repeated and (key=="defaults" or ((key=="save" or key=="copy") and profileAt(p,destination))) then
        state.confirm,state.untilTime=key,GetTime()+6
        notice(key=="defaults" and T("6초 안에 다시 누르면 현재 설정만 초기화합니다.","Press again within 6 seconds to reset current settings.")
            or profileName(destination)..T(" 칸을 덮어쓰려면 6초 안에 다시 누르세요."," slot will be replaced. Press again within 6 seconds."))
        return
    end
    if key=="save" or key=="copy" then
        local values=displayValues(key=="save" and p or stored)
        if key=="save" then values.race=N.api.db.unit.player.showRaceName~=false
        else values.race=stored.race~=false end
        if type(p.displayProfilesV1)~="table" then p.displayProfilesV1={} end
        p.displayProfilesV1[destination]=values
        notice(profileName(destination)..T(" 칸에 저장했습니다."," profile saved."))
        return
    end
    local src=key=="load" and stored or {}
    local values=displayValues(src)
    for field,value in pairs(values) do p[field]=value end
    if not p.showIDs or p.noPetAbilityID then N.clearNativeExtraSource() end
    N.dirty=true

    saveLauncher(values.launcherX,values.launcherY)
    N.syncLauncher()
    p.x,p.y=values.x,values.y
    selectAnchor(p.position,p.forceCursor)
    N.api.db.item.showEquipCompare=p.compare
    N.api.db.unit.player.showRaceName=src.race~=false
    for _,k in ipairs({"player","npc"}) do
        local unit=N.api.db.unit[k]
        if type(unit)=="table" then unit.showModel=p.model end
    end
    notice(key=="load" and profileName(slot)..T(" 설정을 적용했습니다."," profile loaded.")
        or T("현재 설정을 초기화했습니다. 저장된 프로필은 유지됩니다.","Current settings reset. Saved profiles are unchanged."))
end

local function flatPreferences(values)
    local flat={}
    local function visit(t,prefix)
        for key,value in pairs(t) do
            if type(value)=="table" then visit(value,prefix..key..".")
            elseif not editable[key] then flat[prefix..key]=tostring(value) end
        end
    end
    visit(values,"")
    return flat
end
local function exportText()
    local values=displayValues(N.prefs)
    values.x,values.y=nil,nil
    values.launcherX,values.launcherY=nil,nil
    values.race=N.api.db.unit.player.showRaceName~=false
    local list={}
    for key,value in pairs(flatPreferences(values)) do list[#list+1]=key.."="..value end
    table.sort(list)
    return "BayzUI-Tooltip/1 "..table.concat(list," ")
end
N.exportPreferences=exportText

local profileLimit=32768
local function parseProfile(text)
    if type(text)~="string" or #text>profileLimit then return end
    local raw=text:match("^%s*BayzUI%-Tooltip/1%s+(.+)$")
    if not raw then return end
    local src={anchors={},hiddenTypes={}}
    local entered={}
    for token in raw:gmatch("%S+") do
        local key,val=token:match("^([%a][%w_%.]*)=([%w%.%-]+)$")
        if not key or entered[key] or editable[key] or key=="x" or key=="y"
            or key=="launcherX" or key=="launcherY" then return end
        if key=="revealKey" and val=="alt" then val="shift" end
        entered[key]=val
        local dest,k=src,key
        if key:find(".",1,true) then
            local scene,source,field=key:match("^anchors%.(%a+)%.(%a+)%.(%a+)$")
            if scene then
                local rules=src.anchors[scene] or {}
                src.anchors[scene]=rules
                rules[source]=rules[source] or {}
                dest,k=rules[source],field
            else
                scene,source=key:match("^hiddenTypes%.(%a+)%.(%a+)$")
                if not scene then return end
                src.hiddenTypes[scene]=src.hiddenTypes[scene] or {}
                dest,k=src.hiddenTypes[scene],source
            end
        elseif k=="anchors" or k=="hiddenTypes" then return end
        if val=="true" then dest[k]=true
        elseif val=="false" then dest[k]=false
        else dest[k]=tonumber(val) or val end
    end
    if not entered.position or not entered.compare then return end
    local clean=displayValues(src)
    clean.race=src.race~=false
    local checked=flatPreferences(clean)
    for key,value in pairs(entered) do if checked[key]~=value then return end end
    return clean
end
local function editProfile(key,text)
    local p,slot=N.prefs,state.slot
    if editable[key] then
        local value=displayLabel(text)
        if not value then return T("서식 기호 없이 16자 이내로 입력하세요.","Use up to 16 plain characters.") end
        p[key]=value
        N.dirty=true
        return value=="" and T("기본 문구를 복원했습니다.","Default label restored.") or T("표시 문구를 저장했습니다.","Label saved.")
    end
    local size=slotCount()
    local title=(type(text)=="string" and text or ""):match("^ *(.-) *$"):gsub(" +"," ")
    local data
    if key=="import" then
        data=parseProfile(text)
        if not data then return T("설정 문자열을 확인하세요. 저장된 내용은 바뀌지 않았습니다.","Invalid settings. Saved profiles are unchanged.") end
        title=T("가져온 설정 ","Imported ")..(size-2)
    end
    if key=="rename" and slot<=3 then return T("기본 세 칸의 이름은 유지됩니다.","The first three names are fixed.") end
    if key~="rename" and size>=24 then return T("저장할 수 있는 프로필은 24개입니다.","Up to 24 profiles are supported.") end
    if title=="" or #title>48 or title:find("[%z\1-\31\127|]") or #title:gsub("[\128-\191]","")>16 then
        return T("프로필 이름을 1~16자로 입력하세요.","Enter a name of 1–16 characters.")
    end
    for i=1,size do
        if profileName(i):lower()==title:lower() and not (i==slot and key=="rename") then
            return T("사용 중인 이름입니다.","That name is in use.")
        end
    end
    if type(p.profileNames)~="table" then p.profileNames={} end
    if key~="rename" then
        if type(p.displayProfilesV1)~="table" then p.displayProfilesV1={} end
        if not data then
            data=displayValues(p)
            data.race=N.api.db.unit.player.showRaceName~=false
        end
        slot=size+1
        p.displayProfilesV1[slot]=data
        state.slot=slot
    end
    p.profileNames[slot]=title
    if key=="import" then return T("새 칸에 저장했습니다. 선택한 설정 적용을 눌러 사용하세요.","Saved in a new slot. Choose Apply selected to use it.") end
    return title..T(" 프로필을 저장했습니다."," profile saved.")
end

local function guildNotes()
    return C_Club and C_Club.GetGuildClubId and C_Club.GetClubMembers and C_Club.GetMemberInfo and true or false
end
local function officerNotes()
    return guildNotes() and ask(C_GuildInfo and C_GuildInfo.CanViewOfficerNote)==true
end
local function itemInformation()
    return (_G.BayzUICatalogV1 and _G.BayzUICatalogV1.info) and true or false
end
local function hasMapAPI()
    return C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo and true or false
end
local function hasExpansionAPI()
    return itemInformation() and type(GetExpansionDisplayInfo)=="function"
end
local function hasEnchantAPI()
    return itemInformation() and Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemEnchantmentPermanent and true or false
end
local function hasBattlePetAPI()
    return Enum and Enum.TooltipDataType and Enum.TooltipDataType.BattlePet and C_PetJournal and C_PetJournal.GetPetInfoBySpeciesID and true or false
end
local function hasCurrencyHintAPI()
    return N.str(CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION)~=nil
end

local fontChangerRows={fontFace=true,fontSize=true}
local function heldByFontChanger(key)
    return fontChangerRows[key]==true and N.fontsOwned and N.fontsOwned()==true
end

local function stats()
    local m=N.api.metrics
    N.openText({T("툴팁 진단","Tooltip diagnostics"),
        N.timing(),
        T("표시 대상  ","Subjects  ")..m.opens,T("그리기  ","Draws  ")..m.paints,
        T("이전 응답 제외  ","Stale replies  ")..m.stale,T("기본 표시  ","Fallbacks  ")..m.fallback,
        T("오류  ","Errors  ")..m.errors,T("연동 오류  ","Provider errors  ")..(m.providerErrors or 0),
        N.lastBag and (T("가방 종료  ","Last bag  ")..N.lastBag) or "",N.lastError or "",N.marketStatus or ""})
end

local function openExportPopup()
    local encoded=exportText()
    state.lastExport=encoded
    local lib=rawget(_G,"BayzUISettings")
    if type(lib)=="table" and type(lib.OpenCopyPopup)=="function" then
        lib.OpenCopyPopup({
            url=encoded,
            icon=iconPath,
            accent=accentColor,
            title={"표시 설정 내보내기","Export display settings"},
            prompt={"Ctrl+C로 복사한 뒤 다른 캐릭터에서 붙여넣으세요. (이름·시세·메모 제외)",
                "Press Ctrl+C to copy. Names, prices, notes and history are excluded."},
            text=T,
        })
    end
    notice(T("설정 문자열을 생성했습니다. Ctrl+C로 복사하세요.","Export string ready. Press Ctrl+C to copy."))
end

-- ============================================================================
-- BayzUISettings.New (v12) Window Definition: BayzUIReadoutPreferences
-- ============================================================================

local filterOptions={
    {value=false,text={"없음","None"}},
    {value="unit",text={"유닛","Units"}},
    {value="item",text={"아이템","Items"}},
    {value="spell",text={"주문","Spells"}},
    {value="all",text={"모두","All"}},
    {value="worldUnit",text={"필드 유닛","World units"}},
    {value="frameUnit",text={"프레임 유닛","Unit frames"}},
    {value="actionBar",text={"행동 단축바","Action bar"}},
    {value="worldTip",text={"필드 기타","World extras"}},
    {value="frameTip",text={"UI 기타","UI extras"}},
    {value="expBar",text={"경험치바","XP bar"}},
}

local function choiceListFor(key)
    local out={}
    local list=choices[key] or {}
    for i=1,#list do
        local item=list[i]
        out[i]={value=item[1],text={item[2],item[3] or item[2]}}
    end
    return out
end

local function rangeOptionsFor(key)
    local r=limits[key]
    local out={}
    for n=r[1],r[2] do
        out[#out+1]={value=n,text=tostring(n)}
    end
    return out
end

local function toggleRow(key,ko,en,hideFn,afterFn)
    local isHide=key:sub(1,4)=="hide" or inverted[key]
    return {
        kind="toggle",
        key=key,
        text={ko,en},
        hidden=hideFn,
        get=function()
            local v=N.prefs[key]==true
            if isHide then return not v end
            return v
        end,
        set=function(on)
            if isHide then N.prefs[key]=not on
            else N.prefs[key]=on and true or false end
            if key=="showIDs" or key=="noPetAbilityID" then N.clearNativeExtraSource() end
            N.dirty=true
            if afterFn then afterFn(N.prefs[key]) end
        end,
    }
end

local function choiceRow(key,ko,en,opts)
    return {
        kind="choice",
        key=key,
        text={ko,en},
        list=false,
        options=opts or choiceListFor(key),
        get=function() return N.prefs[key] end,
        set=function(v)
            N.prefs[key]=v
            N.dirty=true
        end,
    }
end

local function numberRow(key,ko,en)
    local r=limits[key]
    return {
        kind="number",
        key=key,
        text={ko,en},
        min=r[1],
        max=r[2],
        step=1,
        bigStep=math.max(2,math.floor((r[2]-r[1])/5)),
        get=function() return math.floor(N.num(N.prefs[key]) or r[3]) end,
        set=function(v)
            N.prefs[key]=math.min(r[2],math.max(r[1],math.floor(v)))
            N.dirty=true
        end,
    }
end

local function currentRule(create)
    local p=N.prefs
    if type(p.anchors)~="table" then p.anchors={} end
    local rules=p.anchors[state.scene]
    if type(rules)~="table" then
        if not create then return nil,nil end
        rules={}
        p.anchors[state.scene]=rules
    end
    local rule=rules[state.source]
    if type(rule)~="table" and create then
        rule={position="cursor"}
        rules[state.source]=rule
    end
    return rule,rules
end

local function slotOptions()
    local out={}
    local n=slotCount()
    for i=1,n do
        local label=profileName(i)..(profileAt(N.prefs,i) and "" or T(" · 빈 칸"," · Empty"))
        out[i]={value=i,text=label}
    end
    return out
end

local function styleCategoryOptions()
    local out={}
    for idx,dpage in ipairs(designs) do
        out[idx]={value=idx,text=idx.."/"..#designs.." "..T(dpage.ko,dpage.en)}
    end
    return out
end

local function styleSlotSpec(slotIdx)
    if state.designIndex==labelsPageIndex then return nil end
    local dpage=designs[state.designIndex]
    return dpage and dpage[slotIdx] or nil
end

local boolChoiceOptions={{value=true,text={"켬","On"}},{value=false,text={"끔","Off"}}}
local fontChangerLockedOption={{value="__locked__",text={"글꼴 바꾸기에서 설정 중","Set in Font Changer"}}}

local function makeStyleSlotRow(slotIdx)
    return {
        kind="choice",
        key="style_"..slotIdx,
        list=false,
        hidden=function() return styleSlotSpec(slotIdx)==nil end,
        enabled=function()
            local spec=styleSlotSpec(slotIdx)
            return not (spec and heldByFontChanger(spec[1]))
        end,
        text=function()
            local spec=styleSlotSpec(slotIdx)
            return spec and T(spec[2],spec[3]) or ""
        end,
        options=function()
            local spec=styleSlotSpec(slotIdx)
            if not spec then return boolChoiceOptions end
            local key=spec[1]
            if heldByFontChanger(key) then return fontChangerLockedOption end
            if spec[4]=="choice" then
                if limits[key] then return rangeOptionsFor(key) end
                return choiceListFor(key)
            end
            return boolChoiceOptions
        end,
        get=function()
            local spec=styleSlotSpec(slotIdx)
            if not spec then return false end
            local key=spec[1]
            if heldByFontChanger(key) then return "__locked__" end
            if spec[4]=="choice" then
                if limits[key] then return math.floor(N.num(N.prefs[key]) or limits[key][3]) end
                return (choose(key,N.prefs[key]))
            end
            local isHide=key:sub(1,4)=="hide" or inverted[key]
            local v=N.prefs[key]==true
            if isHide then return not v end
            return v
        end,
        set=function(v)
            local spec=styleSlotSpec(slotIdx)
            if not spec then return end
            local key=spec[1]
            if heldByFontChanger(key) then
                notice(T("글꼴 바꾸기에서 설정 중입니다. 툴팁 글꼴과 크기는 그쪽 설정을 따릅니다.",
                    "Set in Font Changer: the tooltip font and size follow its settings."))
                return
            end
            if spec[4]=="choice" then
                N.prefs[key]=v
            else
                local isHide=key:sub(1,4)=="hide" or inverted[key]
                if isHide then N.prefs[key]=not v
                else N.prefs[key]=v and true or false end
            end
            if key=="showIDs" or key=="noPetAbilityID" then N.clearNativeExtraSource() end
            N.dirty=true
        end,
    }
end

local function rulesHelpText()
    local p=N.prefs
    local _,keyLabel=choose("revealKey",p.revealKey)
    local extra={}
    for _,entry in ipairs(choices.hideKind) do
        if N.read(p.hiddenTypes[state.scene],entry[1]) then extra[#extra+1]=T(entry[2],entry[3]) end
    end
    local missing=(state.scene=="skyriding" and not N.hasSkyriding())
        or ((state.scene=="challenge" or state.scene=="challengeCombat") and not N.hasChallenge())
    if p.forceCursor then
        return T("마우스 우선 사용 중 · 위치 규칙 복원/편집으로 해제","Cursor priority on · Restore or edit rule to resume")
    elseif missing then
        return T("상태 미지원 클라이언트 · 규칙만 저장","Unavailable on this client · Rule saved").." · "..T("해제: ","Reveal: ")..keyLabel
    end
    return T("추가 숨김: ","Extra filters: ")..(#extra>0 and table.concat(extra,", ") or T("없음","None"))
        .." · "..T("해제: ","Reveal: ")..keyLabel
end

local function displayHelpText()
    local p=N.prefs
    local _,keyLabel=choose("revealKey",p.revealKey)
    if p.forceCursor then
        return T("마우스 우선 사용 중 · 위치 규칙 복원/편집으로 해제","Cursor priority on · Restore or edit rule to resume")
    end
    return T("간격 0~60 · 휠/패드 변경 · 해제: ","Offsets 0–60 · Wheel/D-pad · Reveal: ")..keyLabel
end

local function styleHelpText()
    if state.designIndex==labelsPageIndex then
        return T("16자 이내 일반 문자 · 비우면 기본 복원 (내보내기 제외)","Up to 16 plain chars · Blank restores default (excluded from export)")
    end
    if designs[state.designIndex] and designs[state.designIndex].optional then
        local ids=N.prefs.showIDs and T("ID 켬","IDs on") or T("ID 끔","IDs off")
        return T("확인된 정보만 표시 · 아이템 탭 ","Confirmed data only · Items tab ")..ids
    end
    return T("편집 항목에서 휠/클릭으로 페이지 전환 · 자동/0은 스킨 기본값","Wheel/click Edit section to flip pages · Auto/0 follows skin")
end

local function generalStatusSummary()
    local m=N.market
    local count=m and m.countSavedPrices and m.countSavedPrices() or 0
    local fmtCount=m and m.formatCount and m.formatCount(count) or tostring(count)
    local age=m and m.formatAge and m.formatAge(N.account and N.account.auctionLastScan) or T("기록 없음","Never")
    local mkt=(N.account and N.account.auctionLastScanMarket) or (N.auctionScope and N.auctionScope()) or "-"
    local l1=string.format(T("시세 캐시: |cffffd83a%s|r개 · %s (%s)","Prices: |cffffd83a%s|r · %s (%s)"),
        fmtCount,age,tostring(mkt))

    local function pill(on,label)
        return (on and "|cff56c896" or "|cff7a8694")..label.."|r"
    end
    local l2=T("모듈: ","Modules: ")..table.concat({
        pill(not N.prefs.disabled,T("툴팁","Tip")),
        pill(N.prefs.compare==true,T("비교","Cmp")),
        pill(N.prefs.showIDs==true,"ID"),
        pill(N.prefs.showEnchantInfo==true,T("마부","Ench")),
        pill(not N.prefs.hidePrices,T("시세","AH")),
        pill(N.prefs.model~=false,T("모델","3D")),
    }," · ")

    local hasBags=type(rawget(_G,"BayzUI_Bags"))=="table"
    local hasBG=type(rawget(_G,"BayzUI_BestGear"))=="table"
    local hasData=type(rawget(_G,"BayzUICatalogV1"))=="table"
    local function dot(on,name)
        return (on and "|cff56c896[+] " or "|cff7a8694[-] ")..name.."|r"
    end
    local l3=T("연동: ","Links: ")..dot(hasBags,"Bags").." · "..dot(hasBG,"BestGear").." · "..dot(hasData,"Data")
    return l1.."\n"..l2.."\n"..l3
end

local function styleSummaryText()
    local active,customLabels,total=0,0,0
    local sample={}
    for idx,dpage in ipairs(designs) do
        if idx==labelsPageIndex then
            for _,spec in ipairs(labelSpecs) do
                if N.prefs[spec[1]] and N.prefs[spec[1]]~="" then customLabels=customLabels+1 end
            end
        elseif type(dpage)=="table" then
            for _,spec in ipairs(dpage) do
                if type(spec)=="table" and spec[1] then
                    local key,kind=spec[1],spec[4]
                    total=total+1
                    local isOn=false
                    if kind=="choice" then
                        local v=N.prefs[key]
                        if limits[key] then
                            isOn=(v~=nil and v~=limits[key][3])
                        else
                            isOn=(v~=nil and v~="auto" and v~="default" and v~="native" and v~="theme" and v~="none" and v~="base" and v~="both" and v~="plain")
                        end
                    else
                        local isHide=key:sub(1,4)=="hide" or inverted[key]
                        local raw=N.prefs[key]==true
                        isOn=isHide and (not raw) or raw
                    end
                    if isOn then
                        active=active+1
                        if #sample<4 then sample[#sample+1]=T(spec[2],spec[3]) end
                    end
                end
            end
        end
    end
    local l1=string.format(T("활성/변경 스타일: |cffffd83a%d|r/%d  ·  문구 변경: |cff8fd3ff%d|r",
        "Active/custom styles: |cffffd83a%d|r/%d  ·  Labels: |cff8fd3ff%d|r"),active,total,customLabels)
    local l2=#sample>0 and (T("주요: ","Key: ")..table.concat(sample," · ")..(active>#sample and " …" or ""))
        or T("주요: 기본 스킨 값 사용 중","Key: Using default skin values")
    return l1.."\n"..l2
end

local function buildTabs()
    local labelKeyOptions={}
    for i,spec in ipairs(labelSpecs) do
        labelKeyOptions[i]={value=spec[1],text={spec[2],spec[3]}}
    end

    local styleLeftRows={
        {
            kind="choice",
            key="category",
            text={"편집 항목","Edit section"},
            list=false,
            options=styleCategoryOptions,
            get=function() return state.designIndex end,
            set=function(v)
                state.designIndex=math.max(1,math.min(#designs,math.floor(N.num(v) or 1)))
            end,
        },
        {
            kind="choice",
            key="customLabelKey",
            text={"문구 항목","Label field"},
            list=false,
            hidden=function() return state.designIndex~=labelsPageIndex end,
            options=labelKeyOptions,
            get=function() return state.labelKey end,
            set=function(v) state.labelKey=v end,
        },
        {
            kind="edit",
            key="customLabelValue",
            text={"표시 문구","Custom text"},
            maxLetters=64,
            placeholder={"비우면 기본 문구","Blank for default"},
            hidden=function() return state.designIndex~=labelsPageIndex end,
            get=function() return N.prefs[state.labelKey] or "" end,
            set=function(val)
                notice(editProfile(state.labelKey,val))
            end,
        },
    }
    for i=1,6 do styleLeftRows[#styleLeftRows+1]=makeStyleSlotRow(i) end

    local styleRightRows={
        {
            kind="note",
            key="styleSummary",
            lines=2,
            text=styleSummaryText,
        },
        {
            kind="action",
            key="customLabelReset",
            text={"선택 문구 기본값 복원","Restore default label"},
            tone="steel",
            icon="reset",
            hidden=function() return state.designIndex~=labelsPageIndex end,
            run=function()
                notice(editProfile(state.labelKey,""))
            end,
        },
    }
    for i=7,13 do styleRightRows[#styleRightRows+1]=makeStyleSlotRow(i) end

    return {
        {
            key="general",
            text={"기본","General"},
            help={"마우스 오버 정보 · Shift 비교 · /bzt detail 상세 · LB/RB 탭 전환",
                "Hover info · Shift compare · /bzt detail full · LB/RB switch tabs"},
            sections={
                {
                    column=1,
                    text={"표시와 비교","Display and comparison"},
                    rows={
                        {
                            kind="toggle",
                            key="enabled",
                            text={"툴팁","Tooltips"},
                            get=function() return not N.prefs.disabled end,
                            set=function(on)
                                N.prefs.disabled=not on
                                N.abort()
                            end,
                        },
                        {
                            kind="choice",
                            key="skin",
                            text={"전체 스킨","Skin"},
                            list=false,
                            options={
                                {value="base",text={"기본","Base"}},
                                {value="compact",text={"간결","Compact"}},
                                {value="contrast",text={"고대비","Contrast"}},
                            },
                            get=function() return N.look.skin or "base" end,
                            set=function(v)
                                N.look.previous=N.look.skin
                                N.look.skin=v
                                N.look.generation=(N.num(N.look.generation) or 0)+1
                                if BayzUI_Skin then ask(BayzUI_Skin.Refresh) end
                                if type(BayzUI_OnDisplayChanged)=="function" then ask(BayzUI_OnDisplayChanged,N.look.skin,N.look.generation) end
                            end,
                        },
                        {
                            kind="choice",
                            key="anchor",
                            text={"위치","Anchor"},
                            list=false,
                            options=function()
                                local cursorLabel=N.prefs.forceCursor and {"마우스 우선","Cursor priority"} or {"마우스","Cursor"}
                                return {
                                    {value="cursor",text=cursorLabel},
                                    {value="game",text={"게임 위치","Game"}},
                                    {value="fixed",text={"고정","Fixed"}},
                                }
                            end,
                            get=function() return N.prefs.position or "cursor" end,
                            set=function(v) selectAnchor(v,true) end,
                        },
                        {
                            kind="action",
                            key="anchorWidget",
                            text={"기본 위치 위젯 조절","Position widget"},
                            tone="steel",
                            run=toggleAnchorWidget,
                        },
                        {
                            kind="toggle",
                            key="compare",
                            text={"항상 착용 비교","Always compare"},
                            get=function() return N.prefs.compare==true end,
                            set=function(on)
                                N.prefs.compare=on
                                N.api.db.item.showEquipCompare=on
                                N.dirty=true
                            end,
                        },
                        {
                            kind="toggle",
                            key="chat",
                            text={"채팅 링크","Chat links"},
                            get=function() return N.prefs.chat~=false end,
                            set=function(on) N.prefs.chat=on end,
                        },
                        {
                            kind="toggle",
                            key="model",
                            text={"유닛 3D 모델","3D unit model"},
                            get=function() return N.prefs.model~=false end,
                            set=function(on)
                                N.prefs.model=on
                                N.dirty=true
                                for _,key in ipairs({"player","npc"}) do
                                    local source=N.api.db.unit[key]
                                    if type(source)=="table" then source.showModel=on end
                                end
                            end,
                        },
                        {
                            kind="toggle",
                            key="raceIcon",
                            text={"플레이어 종족 아이콘","Race icon"},
                            get=function() return N.api.db.unit.player.showRaceName~=false end,
                            set=function(on)
                                N.api.db.unit.player.showRaceName=on
                                N.changed=true
                            end,
                        },
                    },
                },
                {
                    column=2,
                    text={"현재 상태","Live status"},
                    rows={
                        {
                            kind="note",
                            key="statusSummary",
                            lines=3,
                            text=generalStatusSummary,
                        },
                    },
                },
                {
                    column=2,
                    text={"도구와 지원","Tools and support"},
                    rows={
                        {
                            kind="toggle",
                            key="showMinimapIcon",
                            text={"설정 아이콘 표시","Show settings icon"},
                            get=function() return N.prefs.showMinimapIcon==true end,
                            set=function(on)
                                N.prefs.showMinimapIcon=on
                                N.syncLauncher()
                            end,
                        },
                        {
                            kind="action",
                            key="detailQuick",
                            text={"전체 정보 보기 (/bzt detail)","Full details (/bzt detail)"},
                            tone="green",
                            run=function()
                                if N.api and N.api.OpenDetails then N.api.OpenDetails() end
                            end,
                        },
                        {
                            kind="action",
                            key="scan",
                            text={"시세 갱신","Refresh prices"},
                            tone="steel",
                            icon="refresh",
                            run=function() N.api:BeginAuctionHousePriceScan(false) end,
                        },
                        {
                            kind="action",
                            key="stats",
                            text={"진단 정보","Diagnostics"},
                            tone="steel",
                            icon="search",
                            run=stats,
                        },
                        {
                            kind="action",
                            key="clearCache",
                            text=function()
                                return state.clearCacheConfirm
                                    and T("한 번 더 클릭: 시세 캐시 삭제","Click again to clear price cache")
                                    or T("시세 캐시 정리","Clear price cache")
                            end,
                            tone="red",
                            icon="delete",
                            run=function()
                                if not state.clearCacheConfirm then
                                    state.clearCacheConfirm=true
                                    notice(T("한 번 더 클릭하면 저장된 경매장 시세 캐시를 비웁니다.","Click again to clear cached auction prices."))
                                    return
                                end
                                state.clearCacheConfirm=nil
                                if N.market and N.market.clearCache then N.market.clearCache() end
                                notice(T("시세 캐시를 비웠습니다.","Price cache cleared."))
                            end,
                        },
                        {
                            kind="action",
                            key="resetPosition",
                            text={"위치 초기화","Reset position"},
                            tone="steel",
                            icon="reset",
                            run=function(handle)
                                N.prefs.x,N.prefs.y=nil,nil
                                updateOffsets(N.cursorGap,N.cursorGap)
                                if anchorWidget and anchorWidget:IsShown() then refreshAnchorWidget() end
                                saveLauncher(nil,nil)
                                N.syncLauncher()
                                N.prefs.optionsPlace=nil
                                if handle and handle.ResetPlace then handle:ResetPlace() end
                                notice(T("툴팁 기본 위치·간격과 창·아이콘 위치를 초기화했습니다.","Tooltip position, offsets, icon and window reset."))
                            end,
                        },
                        {
                            kind="donate",
                            key="donate",
                            text={"후원","Support"},
                        },
                    },
                },
            },
        },
        {
            key="units",
            text={"유닛","Units"},
            help={"유닛 정보·길드 메모 설정 (관리자 메모는 권한 필요)",
                "Unit details & guild notes (officer notes need permission)"},
            sections={
                {
                    column=1,
                    text={"캐릭터와 자원","Character and resources"},
                    rows={
                        toggleRow("hideGuild","길드와 계급","Guild and rank"),
                        toggleRow("hideTalent","특성과 투자 포인트","Talents and points"),
                        toggleRow("partyInspect","파티·공격대만 조회","Inspect group only"),
                        toggleRow("hideHealth","생명력","Health"),
                        toggleRow("hidePower","마나와 자원","Mana and power"),
                        toggleRow("hideCast","시전 진행도","Cast progress"),
                        toggleRow("compactVitals","생명력·자원 수치 축약","Short health and power values"),
                        toggleRow("hidePvpText","PvP 문구 표시","PvP text"),
                        toggleRow("hideFrameHint","유닛 프레임 우클릭 안내","Unit frame right-click hint"),
                    },
                },
                {
                    column=2,
                    text={"상태와 효과","Status and effects"},
                    rows={
                        toggleRow("hideStatus","상태와 징표","Status and marks"),
                        toggleRow("hideBuffs","버프","Buffs"),
                        toggleRow("hideDebuffs","디버프","Debuffs"),
                        toggleRow("ownAuras","내가 건 효과만","My effects only"),
                        toggleRow("hideTargetedBy","이 유닛을 선택한 파티원","Targeted by group"),
                        toggleRow("showSpeed","첫 화면에 이동 속도","Speed on main card"),
                        toggleRow("foreignMapOnly","파티원 위치는 다른 지도만","Group locations on other maps only",function() return not hasMapAPI() end),
                        toggleRow("showGuildMemberNote","길드원 공개 메모","Public guild notes",function() return not guildNotes() end),
                        toggleRow("showGuildOfficerNote","권한이 있는 길드 관리자 메모","Officer notes with permission",function() return not officerNotes() end),
                    },
                },
            },
        },
        {
            key="items",
            text={"아이템","Items"},
            help={"아이템·주문·화폐 확장 정보 설정",
                "Extra item, spell & currency details"},
            sections={
                {
                    column=1,
                    text={"아이템 정보","Item details"},
                    rows={
                        toggleRow("hideIcon","아이템·주문 아이콘","Item and spell icons"),
                        toggleRow("hideItemLevel","아이템 레벨","Item level"),
                        toggleRow("hideOwned","보유 수량","Owned quantity"),
                        toggleRow("hideStack","겹침 한도","Stack limit"),
                        toggleRow("hideSource","획득처","Sources"),
                        toggleRow("hidePrices","가격과 시세","Prices"),
                    },
                },
                {
                    column=2,
                    text={"출처와 부가 정보","Sources and extras"},
                    rows={
                        toggleRow("hideCaster","효과 시전자","Aura caster"),
                        toggleRow("showIDs","첫 화면에 ID","IDs on main card"),
                        toggleRow("showExpansionIcon","확장팩 아이콘","Expansion icon",function() return not hasExpansionAPI() end),
                        toggleRow("showEnchantInfo","마법부여 상세 정보","Enchantment details",function() return not hasEnchantAPI() end),
                        toggleRow("showBattlePetLevel","전투 애완동물 레벨","Battle pet level",function() return not hasBattlePetAPI() end),
                        toggleRow("hideCurrencyHint","화폐 설정 안내","Currency settings hint",function() return not hasCurrencyHintAPI() end),
                    },
                },
            },
        },
        {
            key="display",
            text={"위치·제한","Display"},
            help=displayHelpText,
            sections={
                {
                    column=1,
                    text={"마우스와 숨김 조건","Cursor and visibility"},
                    rows={
                        {
                            kind="number",
                            key="offsetX",
                            text={"마우스 가로 간격","Horizontal offset"},
                            min=0,max=60,step=1,bigStep=5,
                            get=function() return offset(N.prefs.offsetX) end,
                            set=function(v)
                                N.prefs.offsetX=offset(v)
                                updateOffsets()
                                N.dirty=true
                            end,
                        },
                        {
                            kind="number",
                            key="offsetY",
                            text={"마우스 세로 간격","Vertical offset"},
                            min=0,max=60,step=1,bigStep=5,
                            get=function() return offset(N.prefs.offsetY) end,
                            set=function(v)
                                N.prefs.offsetY=offset(v)
                                updateOffsets()
                                N.dirty=true
                            end,
                        },
                        choiceRow("hideInCombat","전투 중 숨김","Hide in combat",filterOptions),
                        choiceRow("hideInInstance","인스턴스에서 숨김","Hide in instances",filterOptions),
                        choiceRow("hideAlways","항상 숨김","Always hide",filterOptions),
                        choiceRow("hideInInstanceCombat","인스턴스 전투 중 숨김","Hide in instance combat",filterOptions),
                        {
                            kind="action",
                            key="cursor",
                            text=function()
                                return N.prefs.forceCursor and T("위치 규칙 복원","Restore rules") or T("마우스 따라가기","Follow cursor")
                            end,
                            tone="steel",
                            run=function()
                                selectAnchor("cursor",not N.prefs.forceCursor)
                                N.dirty=true
                            end,
                        },
                        {
                            kind="action",
                            key="displayAnchorWidget",
                            text={"기본 위치 위젯 조절","Position widget"},
                            tone="steel",
                            run=toggleAnchorWidget,
                        },
                        {
                            kind="action",
                            key="reset",
                            text={"간격 기본값 복원","Reset offsets"},
                            tone="steel",
                            icon="reset",
                            run=function()
                                updateOffsets(N.cursorGap,N.cursorGap)
                                N.dirty=true
                            end,
                        },
                        {
                            kind="action",
                            key="resetPos",
                            text={"창·아이콘 위치 초기화","Reset Window & Icon Position"},
                            tone="steel",
                            icon="reset",
                            run=function(w)
                                if N.prefs then
                                    N.prefs.optionsPlace=nil
                                    N.prefs.launcherX=nil
                                    N.prefs.launcherY=nil
                                    N.prefs.x=nil
                                    N.prefs.y=nil
                                end
                                if launcher and launcher.PlaceLauncher then launcher:PlaceLauncher(nil,nil) end
                                if anchorWidget and anchorWidget:IsShown() then refreshAnchorWidget() end
                                if w and w.ResetPlace then w:ResetPlace() end
                                N.anchorRevision=N.anchorRevision+1
                                N.dirty=true
                                notice(T("창·아이콘·툴팁 기본 위치를 초기화했습니다.","Window, icon and default tooltip positions reset."))
                            end,
                        },
                    },
                },
                {
                    column=2,
                    text={"설정 프로필","Profiles"},
                    rows={
                        {
                            kind="choice",
                            key="slot",
                            text={"프로필 선택","Profile slot"},
                            list=false,
                            options=slotOptions,
                            get=function() return state.slot end,
                            set=function(v)
                                state.confirm=nil
                                state.slot=math.max(1,math.min(slotCount(),math.floor(N.num(v) or 1)))
                            end,
                        },
                        {
                            kind="action",
                            key="save",
                            text={"현재 설정 저장","Save current settings"},
                            tone="steel",
                            icon="save",
                            run=function() profileAction("save") end,
                        },
                        {
                            kind="action",
                            key="load",
                            text={"선택한 프로필 적용","Load selected profile"},
                            tone="green",
                            run=function() profileAction("load") end,
                        },
                        {
                            kind="action",
                            key="copy",
                            text=function()
                                return T("저장한 설정 복사","Copy saved profile").." → "..profileName(state.slot%slotCount()+1)
                            end,
                            tone="steel",
                            icon="copy",
                            run=function() profileAction("copy") end,
                        },
                        {
                            kind="action",
                            key="defaults",
                            text={"현재 툴팁 설정 초기화","Reset current tooltip settings"},
                            tone="red",
                            icon="reset",
                            run=function() profileAction("defaults") end,
                        },
                        {
                            kind="note",
                            key="profileHint",
                            lines=2,
                            text={"프로필에는 툴팁 표시 설정만 저장됩니다.\n전체 스킨, 시세와 기록은 유지됩니다.",
                                "Profiles save tooltip display settings only.\nShared skins, prices and history stay unchanged."},
                        },
                    },
                },
            },
        },
        {
            key="rules",
            text={"상황별","Rules"},
            help=rulesHelpText,
            sections={
                {
                    column=1,
                    text={"상황별 위치","Placement rules"},
                    rows={
                        {
                            kind="choice",
                            key="scene",
                            text={"적용 상황","Situation"},
                            list=false,
                            options=function()
                                local out=choiceListFor("scene")
                                if N.prefs.airborneOnly then
                                    for i=1,#out do
                                        if out[i].value=="skyriding" then
                                            out[i]={value="skyriding",text={"하늘비행 중","In flight"}}
                                        end
                                    end
                                end
                                return out
                            end,
                            get=function() return state.scene end,
                            set=function(v) state.scene=v end,
                        },
                        {
                            kind="choice",
                            key="source",
                            text={"툴팁 출처","Source"},
                            list=false,
                            options=choiceListFor("source"),
                            get=function() return state.source end,
                            set=function(v) state.source=v end,
                        },
                        {
                            kind="toggle",
                            key="ruleEnabled",
                            text={"위치 규칙 사용","Use placement rule"},
                            get=function()
                                local rule=currentRule(false)
                                return rule~=nil and not rule.disabled
                            end,
                            set=function(on)
                                local rule=currentRule(true)
                                if on then rule.disabled=nil else rule.disabled=true end
                                N.prefs.forceCursor=false
                                N.anchorRevision=N.anchorRevision+1
                                if N.active and N.active.sceneDue then N.active.sceneDue=0 end
                                N.dirty=true
                            end,
                        },
                        {
                            kind="choice",
                            key="position",
                            text={"위치 방식","Placement"},
                            list=false,
                            options=choiceListFor("position"),
                            get=function()
                                local rule=currentRule(false)
                                return rule and rule.position or "inherit"
                            end,
                            set=function(v)
                                local rule,rules=currentRule(true)
                                N.anchorRevision=N.anchorRevision+1
                                N.prefs.forceCursor=false
                                if v=="inherit" then
                                    rules[state.source]=nil
                                else
                                    rule.position=v
                                end
                                if N.active and N.active.sceneDue then N.active.sceneDue=0 end
                                N.dirty=true
                            end,
                        },
                        {
                            kind="choice",
                            key="point",
                            text={"배치 기준점","Anchor point"},
                            list=false,
                            options=function()
                                local rule=currentRule(false)
                                if rule and rule.position=="game" then
                                    return {{value="game",text={"게임 지정","Game"}}}
                                end
                                return choiceListFor("point")
                            end,
                            get=function()
                                local rule=currentRule(false)
                                if rule and rule.position=="game" then return "game" end
                                return (rule and rule.point) or "auto"
                            end,
                            set=function(v)
                                local rule=currentRule(false)
                                if rule and rule.position=="game" then
                                    notice(T("게임 위치에서는 게임이 기준점과 간격을 정합니다.","The game chooses the anchor and offsets in Game mode."))
                                    return
                                end
                                rule=currentRule(true)
                                rule.point=(v~="auto" and v~="game") and v or nil
                                N.prefs.forceCursor=false
                                N.anchorRevision=N.anchorRevision+1
                                if N.active and N.active.sceneDue then N.active.sceneDue=0 end
                                N.dirty=true
                            end,
                        },
                        {
                            kind="number",
                            key="horizontal",
                            text={"가로 위치·간격","Horizontal"},
                            min=0,max=100,step=1,bigStep=5,
                            get=function()
                                local rule=currentRule(false)
                                if rule and rule.position=="fixed" then
                                    return math.floor((rule.x or .7)*100+.5)
                                end
                                return (rule and rule.offsetX) or N.prefs.offsetX or N.cursorGap
                            end,
                            set=function(v)
                                local rule=currentRule(false)
                                if rule and rule.position=="game" then
                                    notice(T("게임 위치에서는 게임이 기준점과 간격을 정합니다.","The game chooses the anchor and offsets in Game mode."))
                                    return
                                end
                                rule=currentRule(true)
                                if rule.position=="fixed" then
                                    rule.x=math.max(0,math.min(1,v/100))
                                else
                                    if rule.position~="parent" then rule.position="cursor" end
                                    rule.offsetX=math.max(0,math.min(60,math.floor(v)))
                                end
                                N.prefs.forceCursor=false
                                N.anchorRevision=N.anchorRevision+1
                                if N.active and N.active.sceneDue then N.active.sceneDue=0 end
                                N.dirty=true
                            end,
                            format=function(v)
                                local rule=currentRule(false)
                                if rule and rule.position=="game" then return T("게임 지정","Game") end
                                if rule and rule.position=="fixed" then return tostring(math.floor(v)).."%" end
                                return tostring(math.min(60,math.floor(v)))
                            end,
                        },
                        {
                            kind="number",
                            key="vertical",
                            text={"세로 위치·간격","Vertical"},
                            min=0,max=100,step=1,bigStep=5,
                            get=function()
                                local rule=currentRule(false)
                                if rule and rule.position=="fixed" then
                                    return math.floor((rule.y or .2)*100+.5)
                                end
                                return (rule and rule.offsetY) or N.prefs.offsetY or N.cursorGap
                            end,
                            set=function(v)
                                local rule=currentRule(false)
                                if rule and rule.position=="game" then
                                    notice(T("게임 위치에서는 게임이 기준점과 간격을 정합니다.","The game chooses the anchor and offsets in Game mode."))
                                    return
                                end
                                rule=currentRule(true)
                                if rule.position=="fixed" then
                                    rule.y=math.max(0,math.min(1,v/100))
                                else
                                    if rule.position~="parent" then rule.position="cursor" end
                                    rule.offsetY=math.max(0,math.min(60,math.floor(v)))
                                end
                                N.prefs.forceCursor=false
                                N.anchorRevision=N.anchorRevision+1
                                if N.active and N.active.sceneDue then N.active.sceneDue=0 end
                                N.dirty=true
                            end,
                            format=function(v)
                                local rule=currentRule(false)
                                if rule and rule.position=="game" then return T("게임 지정","Game") end
                                if rule and rule.position=="fixed" then return tostring(math.floor(v)).."%" end
                                return tostring(math.min(60,math.floor(v)))
                            end,
                        },
                        {
                            kind="action",
                            key="resetRule",
                            text={"이 위치 규칙 지우기","Clear placement"},
                            tone="steel",
                            icon="reset",
                            run=function()
                                local _,rules=currentRule(false)
                                if rules then rules[state.source]=nil end
                                N.prefs.forceCursor=false
                                N.anchorRevision=N.anchorRevision+1
                                if N.active and N.active.sceneDue then N.active.sceneDue=0 end
                                N.dirty=true
                            end,
                        },
                    },
                },
                {
                    column=2,
                    text={"규칙 관리와 숨김","Rules and visibility"},
                    rows={
                        {
                            kind="choice",
                            key="hideKind",
                            text={"숨길 유형 선택","Choose type"},
                            list=false,
                            options=choiceListFor("hideKind"),
                            get=function() return state.hideKind end,
                            set=function(v) state.hideKind=v end,
                        },
                        {
                            kind="toggle",
                            key="toggleKind",
                            text={"선택 유형 숨김","Hide this type"},
                            get=function()
                                local set=N.prefs.hiddenTypes and N.prefs.hiddenTypes[state.scene]
                                return set~=nil and set[state.hideKind]==true
                            end,
                            set=function(on)
                                local p=N.prefs
                                if type(p.hiddenTypes)~="table" then p.hiddenTypes={} end
                                local set=p.hiddenTypes[state.scene] or {}
                                set[state.hideKind]=on and true or nil
                                p.hiddenTypes[state.scene]=set
                                if N.active and N.active.sceneDue then N.active.sceneDue=0 end
                                N.dirty=true
                            end,
                        },
                        {
                            kind="action",
                            key="clearHidden",
                            text={"이 상황의 추가 숨김 해제","Clear extra filters"},
                            tone="steel",
                            icon="clear",
                            run=function()
                                if type(N.prefs.hiddenTypes)=="table" then
                                    N.prefs.hiddenTypes[state.scene]=nil
                                end
                                if N.active and N.active.sceneDue then N.active.sceneDue=0 end
                                N.dirty=true
                            end,
                        },
                        choiceRow("revealKey","숨김 일시 해제","Show while held"),
                        toggleRow("airborneOnly","하늘비행은 비행 중에만","Only while airborne"),
                    },
                },
            },
        },
        {
            key="auras",
            text={"효과·점수","Auras"},
            help={"버프·디버프 줄 수·우선순위 및 장비 점수 설정",
                "Aura rows, priority & gear score options"},
            sections={
                {
                    column=1,
                    text={"버프와 디버프","Auras"},
                    rows={
                        numberRow("auraRows","효과 줄 수","Aura rows"),
                        numberRow("auraSize","효과 아이콘 크기","Aura size"),
                        numberRow("auraGap","아이콘 사이 간격","Aura gap"),
                        choiceRow("auraPriority","효과 우선순위","Aura priority"),
                        toggleRow("plainCaster","시전자 단색 표시","Plain caster name"),
                        numberRow("auraOffset","자원바와 간격 조정","Aura offset"),
                    },
                },
                {
                    column=2,
                    text={"장비와 탈것","Gear and mounts"},
                    rows={
                        choiceRow("gearScore","장비 점수 방식","Gear score"),
                        toggleRow("noGearColor","장비 점수 단색 표시","Plain gear values"),
                        toggleRow("mountMissingOnly","미수집 탈것만 획득처","Missing mounts only"),
                    },
                },
            },
        },
        {
            key="icons",
            text={"아이콘","Icons"},
            help={"제목 아이콘·테두리·보유 수량 표시 설정",
                "Header icon, border & item count options"},
            sections={
                {
                    column=1,
                    text={"제목 아이콘","Header icon"},
                    rows={
                        choiceRow("iconMode","아이콘 조건","Show icon"),
                        numberRow("iconSize","아이콘 크기","Icon size"),
                        choiceRow("iconSide","제목 옆 위치","Title side"),
                        numberRow("iconGap","글자와 간격","Text gap"),
                        numberRow("iconY","위아래 조정","Vertical trim"),
                    },
                },
                {
                    column=2,
                    text={"테두리와 수량","Border and counts"},
                    rows={
                        toggleRow("noIconBorder","테두리 제거","No border"),
                        toggleRow("noIconCount","아이콘 숫자 제거","No stack count"),
                        choiceRow("stockView","보유 수량 구분","Item counts"),
                        toggleRow("stockOnShift","Shift를 누를 때만 수량 표시","Count only with Shift"),
                    },
                },
            },
        },
        {
            key="profiles",
            text={"프로필","Profiles"},
            help={"가져온 설정은 새 칸에 저장 (이름·시세·메모 제외)",
                "Imports save to a new slot (excludes names, prices & notes)"},
            sections={
                {
                    column=1,
                    text={"개인 프로필","Local profiles"},
                    rows={
                        {
                            kind="choice",
                            key="profileSlot",
                            text={"프로필 선택","Profile"},
                            list=false,
                            options=slotOptions,
                            get=function() return state.slot end,
                            set=function(v)
                                state.confirm=nil
                                state.slot=math.max(1,math.min(slotCount(),math.floor(N.num(v) or 1)))
                            end,
                        },
                        {
                            kind="edit",
                            key="create",
                            text={"새 이름으로 저장","Save as new"},
                            maxLetters=48,
                            placeholder={"이름 입력 후 Enter","Enter name + Enter"},
                            get=function() return "" end,
                            set=function(val)
                                if val~="" then notice(editProfile("create",val)) end
                            end,
                        },
                        {
                            kind="edit",
                            key="rename",
                            text={"사용자 프로필 이름 변경","Rename custom profile"},
                            maxLetters=48,
                            placeholder={"새 이름 입력","New name"},
                            enabled=function() return state.slot>3 end,
                            get=function() return state.slot>3 and profileName(state.slot) or "" end,
                            set=function(val)
                                notice(editProfile("rename",val))
                            end,
                        },
                        {
                            kind="action",
                            key="profileSave",
                            text={"현재 설정 저장","Save current"},
                            tone="steel",
                            icon="save",
                            run=function() profileAction("save") end,
                        },
                        {
                            kind="action",
                            key="profileLoad",
                            text={"선택한 설정 적용","Apply selected"},
                            tone="green",
                            run=function() profileAction("load") end,
                        },
                    },
                },
                {
                    column=2,
                    text={"복사와 공유","Copy and share"},
                    rows={
                        {
                            kind="action",
                            key="profileCopy",
                            text=function()
                                return T("다음 칸에 복사","Copy into next").." → "..profileName(state.slot%slotCount()+1)
                            end,
                            tone="steel",
                            icon="copy",
                            run=function() profileAction("copy") end,
                        },
                        {
                            kind="action",
                            key="export",
                            text={"현재 설정 내보내기","Export current"},
                            tone="steel",
                            icon="copy",
                            run=openExportPopup,
                        },
                        {
                            kind="edit",
                            key="import",
                            text={"문자열 가져오기","Import text"},
                            maxLetters=profileLimit+1,
                            placeholder={"BayzUI-Tooltip/1 ...","BayzUI-Tooltip/1 ..."},
                            get=function() return "" end,
                            set=function(val)
                                if val~="" then notice(editProfile("import",val)) end
                            end,
                        },
                        {
                            kind="action",
                            key="profileDefaults",
                            text={"현재 설정 초기화","Reset current"},
                            tone="red",
                            icon="reset",
                            run=function() profileAction("defaults") end,
                        },
                    },
                },
            },
        },
        {
            key="style",
            text={"꾸미기","Style"},
            help=styleHelpText,
            sections={
                {
                    column=1,
                    text={"꾸미기","Appearance"},
                    rows=styleLeftRows,
                },
                {
                    column=2,
                    text=function()
                        local dpage=designs[state.designIndex]
                        return dpage and T(dpage.ko,dpage.en) or T("세부 설정","Details")
                    end,
                    rows=styleRightRows,
                },
            },
        },
    }
end

local function ensureSettings()
    if settingsWin then return settingsWin end
    local lib=rawget(_G,"BayzUISettings")
    if type(lib)~="table" or type(lib.New)~="function" then return nil end
    settingsWin=lib.New({
        name="BayzUIReadoutPreferences",
        title={"BayzUI - 툴팁 설정","BayzUI - Tooltip Settings"},
        subtitle={"제목을 끌어 창 이동  ·  설정은 변경 즉시 적용","Drag the title to move this window. Changes apply immediately."},
        icon=iconPath,
        accent=accentColor,
        media=media,
        text=T,
        place=function() return N.prefs and N.prefs.optionsPlace end,
        onMove=function(p,rp,x,y)
            if N.prefs then N.prefs.optionsPlace={p,rp,x,y} end
        end,
        onShow=function()
            if page and page:IsShown() then page:Hide() end
        end,
        onHide=function()
            state.confirm=nil
            state.clearCacheConfirm=nil
        end,
        tabs=buildTabs(),
    })
    N.settingsWin=settingsWin
    return settingsWin
end

local function config()
    local win=ensureSettings()
    if not win then return end
    win:Toggle()
end

local function commands(input)
    local cmd=(input or ""):lower():match("^%s*(.-)%s*$")
    local dx,dy=cmd:match("^offset%s+([+-]?%d+)%s+([+-]?%d+)$")
    if cmd=="cursor" or cmd=="마우스" or dx then
        if dx then updateOffsets(tonumber(dx),tonumber(dy))
        else selectAnchor("cursor",true) end
        if settingsWin then settingsWin:Refresh() end
    elseif cmd=="detail" or cmd=="상세" then N.api.OpenDetails()
    elseif cmd=="check" then N.checkRuntime()
    elseif cmd=="stats" or cmd=="진단" then stats()
    elseif cmd=="scan" then N.api:BeginAuctionHousePriceScan(false)
    elseif cmd=="widget" or cmd=="anchor" or cmd=="move" or cmd=="위치" then
        toggleAnchorWidget()
    elseif cmd=="static" then
        local x,y=ask(GetCursorPosition)
        local scale=N.num(ask(UIParent.GetEffectiveScale,UIParent))
        local w,h=N.num(ask(UIParent.GetWidth,UIParent)),N.num(ask(UIParent.GetHeight,UIParent))
        if not N.num(x) or not N.num(y) or not scale or scale<=0 or not w or w<=0 or not h or h<=0 then return end
        N.prefs.x=math.max(0,math.min(1,x/scale/w))
        N.prefs.y=math.max(0,math.min(1,y/scale/h))
        selectAnchor("fixed")
        if settingsWin then settingsWin:Refresh() end
    elseif cmd=="ko" or cmd=="en" or cmd=="auto" then
        N.prefs.language=({ko="koKR",en="enUS"})[cmd] or "auto";N.load()
        if settingsWin then settingsWin:Refresh() end
        if gameEntryHandle and gameEntryHandle.Refresh then gameEntryHandle.Refresh() end
    elseif cmd=="donate" or cmd=="후원" then
        local lib=rawget(_G,"BayzUISettings")
        if type(lib)=="table" and type(lib.OpenDonate)=="function" then
            lib.OpenDonate({icon=iconPath,text=T})
        end
    else config() end
end
function N.installControls()
    SLASH_BAYZUIREADOUT1,SLASH_BAYZUIREADOUT2,SLASH_BAYZUIREADOUT3="/bzt","/bztip","/툴팁"
    SLASH_BAYZUIREADOUT4,SLASH_BAYZUIREADOUT5="/bztooltip","/bayzuitooltip"
    SlashCmdList.BAYZUIREADOUT=function(msg) N.safe(commands,msg) end
    BINDING_HEADER_BAYZUIREADER="BayzUI"
    BINDING_NAME_BAYZUIREADDETAIL=T("툴팁 전체 정보","Full tooltip")
    BINDING_NAME_BAYZUIREADOPTIONS=T("툴팁 설정","Tooltip settings")
    N.api.Options=config
end
