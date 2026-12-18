local _,N=...
local T,ask=N.text,N.ask
local page,settings
local focus,section,detached

local displayOrder={1,2,3,4,12,13,5,6,7,8,9,10,11,14}
local function advance(win,delta)
    if win==settings and win.tab==4 then
        for i,id in ipairs(displayOrder) do
            if id==focus then return displayOrder[(i-1+delta)%#displayOrder+1] end
        end
    end
    return focus+delta
end
local function setFocus(win,i)
    if not win then return end
    local n=#win.actions
    focus=(i-1)%n+1
    for j,b in ipairs(win.actions) do
        if focus==j then
            if not b.selected:IsShown() then b.selected:Show() end
        elseif b.selected:IsShown() then b.selected:Hide() end
    end
end
local function inputBlocked(win)
    local editor=ask(GetCurrentKeyBoardFocus)
    if editor and editor==win.editor and (win.editing or win.exportData) then return false end
    return editor or ask(EditBoxHasFocus)
end
local function pad(win,key)
    if N.combat() or detached or section~=win or not win:IsShown() or not focus or inputBlocked(win) then return end
    if ask(BayzUI_GamePad and BayzUI_GamePad.GameHasFocus) then return end
    if win==settings then
        if win.exportData or win.editing then
            if key=="PAD2" or key=="PADBACK" or key=="PADSOCIAL" then win.dismissExport() end
            return
        end
        if key=="PADLSHOULDER" or key=="PADRSHOULDER" then
            win.selectTab(win.tab+(key=="PADLSHOULDER" and -1 or 1))
            return
        end
        local control=win.actions[focus]
        if control and control.adjust and (key=="PADDLEFT" or key=="PADDRIGHT") then
            control.adjust(key=="PADDLEFT" and -1 or 1)
            return
        end
    end
    if key=="PAD2" or key=="PADBACK" or key=="PADSOCIAL" then win:Hide()
    elseif key=="PADDUP" or key=="PADDLEFT" then setFocus(win,advance(win,-1))
    elseif key=="PADDDOWN" or key=="PADDRIGHT" then setFocus(win,advance(win,1))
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
    if inputBlocked(win) then active=false end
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

local function placeCard(c,parent,x,y,w,h,tab,active)
    local rr,rg,rb=.204,.298,.357
    local fr,fg,fb=.114,.157,.192
    if active then
        rr,rg,rb=163/255,224/255,97/255
        fr,fg,fb=.10+(163/255)*.15,.14+(224/255)*.15,.18+(97/255)*.15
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

local tones={
    steel={.220,.318,.380,.125,.173,.212,.086,.125,.157},
    orange={.898,.690,.290,.212,.165,.094,.141,.110,.063},
    green={163/255,224/255,97/255,.114,.192,.122,.075,.133,.082},
    red={.878,.388,.361,.227,.110,.118,.157,.075,.078},
}
local function frameButton(b,w,h,tone)
    b:SetSize(w,h)
    b.label:SetTextColor(1,1,1)
    if tone=="inset" then
        b.selected:SetDrawLayer("ARTWORK",3)
        return
    end
    if tone=="tab" or tone=="active" then
        b.plate=b.plate or card(b)
        placeCard(b.plate,b,0,0,w,h,true,tone=="active")
        b.selected:SetColorTexture(.973,.647,.11,tone=="active" and 0 or .14)
        if tone=="tab" then
            b.label:SetTextColor(.85,.89,.97)
            if b.underline then b.underline:Hide() end
        else
            b.label:SetTextColor(1,.92,.64)
            if not b.underline then
                b.underline=tint(b,"ARTWORK")
                b.underline:SetColorTexture(1,.79,.32,1)
                b.underline:SetPoint("BOTTOMLEFT",b,"BOTTOMLEFT",8,3)
                b.underline:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-8,3)
                b.underline:SetHeight(3)
            end
            b.underline:Show()
        end
        outline(b.label)
        return
    end
    if not b.rim then
        b.rim,b.face,b.top,b.depth=tint(b),tint(b,"BORDER"),tint(b,"BORDER"),tint(b,"BORDER")
        b.gloss=art(b,"ARTWORK","bevel")
        b.selected:SetDrawLayer("ARTWORK",3)
        b.selected:SetColorTexture(1,.98,.8,.2)
        outline(b.label)
    end
    local c=tones[tone] or tones.steel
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
    local symbol=text=="X" and "close" or text=="+" and "add" or text=="−" and "minus"
    local look=N.BzLook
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
    btn:SetScale(1)
    btn:ClearAllPoints()
    local uiW=(UIParent and UIParent:GetWidth()) or 1920
    local uiH=(UIParent and UIParent:GetHeight()) or 1080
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
        launcher:SetScale(1)
        launcher:SetFrameStrata("MEDIUM")
        launcher:SetFrameLevel(20)
        launcher:SetClampedToScreen(true)
        launcher:SetMovable(true)
        launcher:EnableMouse(true)
        launcher:RegisterForClicks("LeftButtonUp","RightButtonUp")
        launcher:RegisterForDrag("LeftButton")
        local ic=launcher:CreateTexture(nil,"ARTWORK")
        ic:SetTexture("Interface\\AddOns\\BayzUI-Tooltip\\Media\\Icon")
        ic:SetAllPoints()
        local hl=launcher:CreateTexture(nil,"HIGHLIGHT")
        hl:SetTexture("Interface\\AddOns\\BayzUI-Tooltip\\Media\\Icon")
        hl:SetAllPoints()
        hl:SetBlendMode("ADD")
        hl:SetAlpha(0.35)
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
        launcher:SetScript("OnHide",function(self)
            if not self.dragging then return end
            local g=rawget(_G,"BayzUI_GamePad")
            if g and g.EndLauncherDrag then g.EndLauncherDrag(self) end
        end)
        launcher:SetScript("OnEnter",function(self)
            if self.dragging or not GameTooltip then return end
            local cx=self:GetCenter() or 0
            local sw=(UIParent and UIParent:GetWidth()) or 1920
            GameTooltip:SetOwner(self,cx<(sw*0.5) and "ANCHOR_RIGHT" or "ANCHOR_LEFT")
            GameTooltip:SetText("BayzUI - Tooltip",163/255,224/255,97/255)
            GameTooltip:AddLine(T("좌클릭: 툴팁 설정 열기 (/bzt)","Left-Click: Open settings (/bzt)"),.93,.96,.98,true)
            GameTooltip:AddLine(T("우클릭: 아이콘 위치 초기화","Right-Click: Reset icon position"),.78,.82,.90,true)
            GameTooltip:AddLine(T("드래그: 위치 이동","Drag: Move icon"),.78,.82,.90,true)
            GameTooltip:Show()
        end)
        launcher:SetScript("OnLeave",function(self)
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
        launcher:SetScript("OnClick",function(self,key)
            if self.dragging then return end
            if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
            if key=="RightButton" then
                saveLauncher(nil,nil)
                self:PlaceLauncher(nil,nil)
            else N.api.Options() end
        end)
    end
    launcher:PlaceLauncher(prefs.launcherX,prefs.launcherY)
    launcher:Show()
end

local gameEntryHandle
function N.syncGameEntry()
    if gameEntryHandle then
        if gameEntryHandle.Refresh then gameEntryHandle.Refresh() end
        return
    end
    local lib=rawget(_G,"BayzUISettings")
    if type(lib)=="table" and type(lib.RegisterCanvas)=="function" then
        gameEntryHandle=lib.RegisterCanvas({
            name="BayzUI - Tooltip",
            frameName="BayzUITooltipOptionsPanel",
            icon="Interface\\AddOns\\BayzUI-Tooltip\\Media\\Icon",
            accent={163/255,224/255,97/255},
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
local function stopExport(win)
    if not win.exportData and not win.editing then return end
    win.exportData,win.editing=nil,nil
    ask(win.editor.ClearFocus,win.editor)
    win.editor:SetText("")
    win.editor:Hide()
end
local function dialog(name,header)
    local win=N.window(name,true)
    if BayzUILook and BayzUILook.WindowRim then BayzUILook.WindowRim(win,{163/255,224/255,97/255}) end
    win:SetClampedToScreen(true)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetPoint("CENTER",UIParent,"CENTER",0,0)
    win:SetScript("OnDragStart",function(self) if not N.combat() then self:StartMoving() end end)
    win:SetScript("OnDragStop",win.StopMovingOrSizing)
    win.actions={}
    win.banner,win.bottomBand=60,60
    win.chip=art(win,"ARTWORK","fade")
    win.chip:Hide()
    win.brand=tint(win,"OVERLAY")
    win.brand:SetTexture("Interface\\AddOns\\BayzUI-Tooltip\\Media\\Icon")
    win.brand:SetSize(36,36)
    win.brand:SetPoint("TOPLEFT",win,"TOPLEFT",17,-12)
    win.header=N.label(win,"GameFontNormalLarge")
    win.header:SetPoint("TOPLEFT",win,"TOPLEFT",65,-12)
    win.header:SetTextColor(.30+(163/255)*.70,.30+(224/255)*.70,.30+(97/255)*.70)
    outline(win.header)
    win.header:SetText(header)
    win.subtitle=N.label(win,"GameFontHighlightSmall")
    win.subtitle:SetTextColor(.78,.82,.9)
    win.dismiss=smallButton(win,"X",-17,0,function() win:Hide() end,"red")
    win.dismiss:ClearAllPoints()
    win.dismiss:SetPoint("TOPRIGHT",win,"TOPRIGHT",-17,-17)
    win:SetScript("OnShow",function(self)
        if section and section~=self then section:Hide() end
        section=self;focus=nil;N.padFocus()
    end)
    win:SetScript("OnHide",function(self)
        stopExport(self)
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
            local active = (i==1 and p.index>1) or (i==2 and p.index<#p.pages)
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

local function pages(p,rows,w,h)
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
    local look=N.BzLook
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

local groups={
    {ko="기본",en="General"},
    {ko="유닛",en="Units",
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
        {"showSpeed","첫 화면에 이동 속도","Speed on main card"}},
    {ko="아이템",en="Items",
        {"hideIcon","아이템·주문 아이콘","Item and spell icons"},
        {"hideItemLevel","아이템 레벨","Item level"},
        {"hideOwned","보유 수량","Owned quantity"},
        {"hideStack","겹침 한도","Stack limit"},
        {"hideSource","획득처","Sources"},
        {"hidePrices","가격과 시세","Prices"},
        {"hideCaster","효과 시전자","Aura caster"},
        {"showIDs","첫 화면에 ID","IDs on main card"}},
    {ko="위치·제한",en="Display",
        {"offsetX","마우스 가로 간격","Horizontal offset","step"},
        {"offsetY","마우스 세로 간격","Vertical offset","step"},
        {"hideInCombat","전투 중 숨김","Hide in combat","filter"},
        {"hideInInstance","인스턴스에서 숨김","Hide in instances","filter"},
        {"cursor","마우스 따라가기","Follow cursor","cursor"},
        {"reset","간격 기본값 복원","Reset offsets","reset"},
        {"slot","프로필 선택","Profile slot","profile"},
        {"save","현재 설정 저장","Save current settings","profile"},
        {"load","선택한 프로필 적용","Load selected profile","profile"},
        {"copy","저장한 설정 복사","Copy saved profile","profile"},
        {"defaults","현재 툴팁 설정 초기화","Reset current tooltip settings","profile"},
        {"hideAlways","항상 숨김","Always hide","filter"},
        {"hideInInstanceCombat","인스턴스 전투 중 숨김","Hide in instance combat","filter"}},
    {ko="상황별",en="Rules",
        {"scene","적용 상황","Situation","rule"},
        {"source","툴팁 출처","Source","rule"},
        {"ruleEnabled","위치 규칙 사용","Use placement rule","rule"},
        {"position","위치 방식","Placement","rule"},
        {"point","배치 기준점","Anchor point","rule"},
        {"horizontal","가로 위치·간격","Horizontal","rule"},
        {"vertical","세로 위치·간격","Vertical","rule"},
        {"resetRule","이 위치 규칙 지우기","Clear placement","rule"},
        {"hideKind","숨길 유형 선택","Choose type","rule"},
        {"toggleKind","선택 유형 숨김","Hide this type","rule"},
        {"clearHidden","이 상황의 추가 숨김 해제","Clear extra filters","rule"},
        {"revealKey","숨김 일시 해제","Show while held","choice"},
        {"airborneOnly","하늘비행은 비행 중에만","Only while airborne"}},
    {ko="효과·점수",en="Auras",
        {"auraRows","효과 줄 수","Aura rows","choice"},
        {"auraSize","효과 아이콘 크기","Aura size","choice"},
        {"auraGap","아이콘 사이 간격","Aura gap","choice"},
        {"auraPriority","효과 우선순위","Aura priority","choice"},
        {"plainCaster","시전자 단색 표시","Plain caster name"},
        {"auraOffset","자원바와 간격 조정","Aura offset","choice"},
        {"gearScore","장비 점수 방식","Gear score","choice"},
        {"noGearColor","장비 점수 단색 표시","Plain gear values"},
        {"mountMissingOnly","미수집 탈것만 획득처","Missing mounts only"}},
    {ko="아이콘",en="Icons",
        {"iconMode","아이콘 조건","Show icon","choice"},
        {"iconSize","아이콘 크기","Icon size","choice"},
        {"iconSide","제목 옆 위치","Title side","choice"},
        {"iconGap","글자와 간격","Text gap","choice"},
        {"iconY","위아래 조정","Vertical trim","choice"},
        {"noIconBorder","테두리 제거","No border"},
        {"noIconCount","아이콘 숫자 제거","No stack count"},
        {"stockView","보유 수량 구분","Item counts","choice"},
        {"stockOnShift","Shift를 누를 때만 수량 표시","Count only with Shift"}},
    {ko="프로필",en="Profiles",
        {"slot","프로필 선택","Profile","profile"},
        {"create","새 이름으로 저장","Save as new","edit"},
        {"rename","사용자 프로필 이름 변경","Rename custom profile","edit"},
        {"save","현재 설정 저장","Save current","profile"},
        {"load","선택한 설정 적용","Apply selected","profile"},
        {"copy","다음 칸에 복사","Copy into next","profile"},
        {"export","현재 설정 내보내기","Export current","export"},
        {"import","문자열 가져오기","Import text","edit"},
        {"defaults","현재 설정 초기화","Reset current","profile"}},
    {ko="꾸미기",en="Style"},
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
    hideKind={{"item","아이템","Items"},{"unit","모든 유닛","Units"},{"spell","주문","Spells"}}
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
    design={ko=ko,en=en,{"category","편집 항목","Edit section","category"}}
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
local tones={{"auto","자동","Auto"},{"sky","하늘","Sky"},{"mint","민트","Mint"},{"sage","연두","Sage"},
    {"amber","호박","Amber"},{"rose","장미","Rose"},{"lilac","연보라","Lilac"},{"slate","청회색","Slate"},{"pearl","진주","Pearl"}}
local normal={"auto","자동","Auto"}
local plain={"plain","흰색","White"}
local byClass={"class","직업","Class"}
local byReact={"reaction","평판","Reaction"}
local gold={"gold","금색","Gold"}
local visibility={normal,{"show","표시","Show"},{"hide","숨김","Hide"}}
group("이름·길드","Identity")
option("nameType","이름 형식","Unit name",{{"native","기본","Original"},{"short","이름만","Short"},{"realm","서버 포함","Realm"},{"title","칭호 포함","Title"},{"rp","역할극 이름","Roleplay"}})
option("nameTint","이름 색상","Name colour",{normal,plain,byClass,byReact,gold})
option("targetYouText","나를 대상 지정","Target is me",{{"both","나와 이름","Both"},{"you","나","Me"},{"name","이름","Name"}})
option("guildRankFormat","길드 계급","Guild rank",{{"plain","기본","Default"},{"bracket","괄호","Brackets"},{"hidden","숨김","Hidden"},{"both","이름·등급","Both"},{"level","등급","Level"}})
option("guildTint","길드 색상","Guild colour",{normal,plain,byReact,gold})
option("sameGuildTint","우리 길드 색상","Our guild","guildTint")
option("keepClassText","직업 글자 표시","Show class text")
option("raceTint","종족 색상","Race colour",{normal,plain,byClass,gold})
option("levelTint","레벨 색상","Level colour",{normal,plain,{"difficulty","난이도","Difficulty"},gold})
option("factionText","진영 이름","Faction name",visibility)
option("factionTint","진영 색상","Faction colour",{normal,plain,{"faction","진영","Faction"},gold})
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
option("rankFormat","몬스터 분류","Classification", {normal,{"short","짧게","Short"},{"full","자세히","Full"},{"hidden","숨김","Hide"}})
option("talentFormat","특성 형식","Talent format",{{"both","이름·포인트","Both"},{"name","이름","Name"},{"points","포인트","Points"}})
option("talentClassColor","특성에 직업 색상","Class-colour spec")
option("hideDistantTalent","먼 대상 특성·장비 표시","Distant gear and talents")
option("borderMode","유닛 테두리","Unit outline",{normal,byReact,byClass,{"plain","기본 스킨","Skin"}})
option("borderTone","테두리 지정색","Fixed outline",tones)
group("직업 색상","Classes")
for _,v in ipairs({{"DRUID","드루이드","Druid"},{"HUNTER","사냥꾼","Hunter"},{"MAGE","마법사","Mage"},
    {"PALADIN","성기사","Paladin"},{"PRIEST","사제","Priest"},{"ROGUE","도적","Rogue"},
    {"SHAMAN","주술사","Shaman"},{"WARLOCK","흑마법사","Warlock"},{"WARRIOR","전사","Warrior"}}) do
    option("class"..v[1],v[2],v[3],tones)
end
group("상태바","Bars")
option("barHeight","체력바 높이","Health height",{4,10,8})
option("barTexture","질감","Texture",{{"base","기본","Default"},{"flat","단색","Flat"},{"blizzard","블리자드","Blizzard"}})
option("barFont","숫자 글꼴","Bar font",{{"default","기본","Default"},{"normal","일반","Normal"},{"number","숫자","Number"}})
option("barOutline","글자 외곽선","Text outline",{{"outline","얇게","Thin"},{"none","없음","None"},{"thick","두껍게","Thick"}})
option("barFontSize","숫자 크기","Number size",{9,12,10})
option("flatHealthColor","공통 체력 색상","Uniform health")
option("health","체력","Health",tones)
option("lowHealthPct","위험 기준 (%)","Warning (%)",{0,100,30})
option("lowHealth","낮은 체력","Low health",tones)
option("mana","마나","Mana",tones)
group("시전바","Cast bar")
option("pinCastBar","시전바 자리 유지","Keep track")
option("castSpark","진행점 표시","Show spark")
option("spark","진행점","Spark",tones)
option("cast","시전","Casting",tones)
option("channel","정신 집중","Channelling",tones)
if type(GetUnitEmpowerStageDuration)=="function" then option("charging","충전","Charging",tones) end
option("success","시전 완료","Complete",tones)
option("failed","시전 실패","Failed",tones)
group("배경·글꼴","Panel")
option("panelFill","바탕","Background",{{"theme","스킨","Theme"},{"slate","청회색","Slate"},{"smoke","먹색","Smoke"},{"reaction","반응색","Reaction"},{"clear","투명","Clear"}})
option("edgeSize","테두리 굵기","Edge thickness",{0,4,0})
option("panelInset","안쪽 여백 조정","Inset",{-3,6,0})
option("pixelEdges","픽셀 단위 테두리","Pixel edges")
option("gradientTone","그라데이션 색상","Gradient",tones)
option("gradientHeight","그라데이션 높이","Gradient height",{0,120,0})
option("fontFace","글꼴","Font",{{"default","기본","Default"},{"normal","일반","Normal"},{"chat","채팅","Chat"},{"quest","퀘스트","Quest"}})
option("fontStyle","글자 외곽선","Font outline",{{"default","기본","Default"},{"none","없음","None"},{"outline","얇게","Thin"},{"thick","두껍게","Thick"}})
option("fontSize","본문 크기 보정","Font delta",{-2,4,0})
option("titleDelta","제목 크기 보정","Title delta",{-2,3,0})
option("smallDelta","작은 글씨 보정","Small delta",{-2,3,0})
option("panelArt","배경 질감","Panel texture",{{"none","단색","Solid"},{"fade","음영","Fade"},{"title","제목 질감","Title"},{"bevel","입체","Bevel"}})
option("tilePanel","질감 반복","Tile texture")
group("정보 색상","Item colours")
option("itemInfo","정보 글자","Detail text",tones)
for _,v in ipairs({{"item","아이템","Item"},{"spell","주문","Spell"},{"aura","효과","Aura"},
    {"quest","퀘스트","Quest"},{"currency","화폐","Currency"},{"achievement","업적","Achievement"},
    {"battlepet","애완동물","Pet"},{"flyout","펼침 메뉴","Flyout"},{"petaction","소환수 기술","Pet action"}}) do
    option("edge_"..v[1],v[2].." 테두리",v[3].." border",tones)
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
local editable={}
for _,label in ipairs({{"targetYouLabel","나를 가리킬 때","Target is me"},
    {"rankMinus","약체","Minor"},{"rankTrivial","하급","Trivial"},{"rankNormal","일반","Normal"},
    {"rankElite","정예","Elite"},{"rankWorldboss","우두머리","Boss"},{"rankRare","희귀","Rare"},
    {"rankRareelite","희귀 정예","Rare elite"}}) do
    editable[label[1]]=true
    label[4]="custom"
    design[#design+1]=label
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
for idx,page in ipairs(designs) do page[1][5]=idx end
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
    for i=5,7+#designs do
        for _,spec in ipairs(i<=7 and groups[i] or designs[i-7]) do
            local key=spec[1]
            if spec[4]=="choice" then dst[key]=choose(key,src[key])
            elseif spec[4]=="custom" then dst[key]=displayLabel(src[key]) or ""
            elseif not spec[4] then dst[key]=src[key]==true end
        end
    end
end
local function ruleCaption(win,p,key,label)
    local scene,source=win.scene,win.source
    local rules=p.anchors[scene]
    local rule=rules and rules[source]
    if key=="scene" or key=="source" or key=="hideKind" then
        local _,title=choose(key,win[key])
        if key=="scene" and scene=="skyriding" and p.airborneOnly then title=T("하늘비행 중","In flight") end
        return label.."  "..title
    elseif key=="toggleKind" then
        local set=p.hiddenTypes[scene]
        return label.."  "..(set and set[win.hideKind] and T("켬","On") or T("끔","Off"))
    elseif key=="ruleEnabled" then
        return label.."  "..(rule and not rule.disabled and T("켬","On") or T("끔","Off"))
    elseif key=="position" or key=="point" then
        local _,title=choose(key,rule and rule[key])
        if key=="point" and rule and rule.position=="game" then title=T("게임 지정","Game") end
        return label.."  "..title
    elseif key=="horizontal" or key=="vertical" then
        local x=key=="horizontal"
        if rule and rule.position=="game" then return label.."  "..T("게임 지정","Game") end
        if rule and rule.position=="fixed" then
            local coord=rule[x and "x" or "y"] or (x and .7 or .2)
            return label.."  "..math.floor(coord*100+.5).."%"
        end
        local k=x and "offsetX" or "offsetY"
        return label.."  "..((rule and rule[k]) or p[k] or N.cursorGap)
    end
    return label
end
local function adjustRule(win,p,key,delta)
    local scene,source=win.scene,win.source
    if key=="scene" or key=="source" or key=="hideKind" then
        win[key]=choose(key,win[key],delta)
        return
    elseif key=="clearHidden" then
        p.hiddenTypes[scene]=nil
    elseif key=="toggleKind" then
        local set=p.hiddenTypes[scene] or {}
        set[win.hideKind]=not set[win.hideKind] or nil
        p.hiddenTypes[scene]=set
    else
        local rules=p.anchors[scene] or {}
        p.anchors[scene]=rules
        local rule=rules[source] or {position="inherit"}
        if rule.position=="game" and (key=="point" or key=="horizontal" or key=="vertical") then
            win.notice=T("게임 위치에서는 게임이 기준점과 간격을 정합니다.","The game chooses the anchor and offsets in Game mode.")
            return
        end
        N.anchorRevision=N.anchorRevision+1
        if key=="ruleEnabled" then
            if rule.position=="inherit" then rule.position="cursor"
            elseif rule.disabled then rule.disabled=nil
            else rule.disabled=true end
        elseif key=="point" then
            if rule.position=="inherit" then rule.position="cursor" end
            local point=choose("point",rule.point,delta)
            rule.point=point~="auto" and point or nil
        elseif key=="position" or key=="resetRule" then
            rule.position=key=="resetRule" and "inherit" or choose("position",rule.position,delta)
            if rule.position=="inherit" then rules[source]=nil;p.forceCursor=false;return end
        else
            local horizontal=key=="horizontal"
            if rule.position=="fixed" then
                local k=horizontal and "x" or "y"
                rule[k]=math.max(0,math.min(1,(rule[k] or (horizontal and .7 or .2))+delta*.01))
            else
                if rule.position~="parent" then rule.position="cursor" end
                local k=horizontal and "offsetX" or "offsetY"
                rule[k]=math.max(0,math.min(60,(rule[k] or p[k] or N.cursorGap)+delta))
            end
        end
        rules[source]=rule
        p.forceCursor=false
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
    for i=2,3 do
        for _,spec in ipairs(groups[i]) do out[spec[1]]=src[spec[1]]==true end
    end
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
local function profileAction(win,key)
    local p=N.prefs
    local slot=win.slot
    local destination=key=="copy" and slot%slotCount()+1 or slot
    local stored=profileAt(p,slot)
    local repeated=win.confirm==key and GetTime()<=win.untilTime
    win.confirm,win.notice=nil,nil
    if key=="slot" then win.slot=slot%slotCount()+1;return end
    if (key=="load" or key=="copy") and not stored then
        win.notice=T("비어 있는 칸입니다. 먼저 설정을 저장하세요.","Empty slot. Save settings here first.")
        return
    end
    if not repeated and (key=="defaults" or ((key=="save" or key=="copy") and profileAt(p,destination))) then
        win.confirm,win.untilTime=key,GetTime()+6
        win.notice=key=="defaults" and T("6초 안에 다시 누르면 현재 설정만 초기화합니다.","Press again within 6 seconds to reset current settings.")
            or profileName(destination)..T(" 칸을 덮어쓰려면 6초 안에 다시 누르세요."," slot will be replaced. Press again within 6 seconds.")
        return
    end
    if key=="save" or key=="copy" then
        local values=displayValues(key=="save" and p or stored)
        if key=="save" then values.race=N.api.db.unit.player.showRaceName~=false
        else values.race=stored.race~=false end
        if type(p.displayProfilesV1)~="table" then p.displayProfilesV1={} end
        p.displayProfilesV1[destination]=values
        win.notice=profileName(destination)..T(" 칸에 저장했습니다."," profile saved.")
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
    win.notice=key=="load" and profileName(slot)..T(" 설정을 적용했습니다."," profile loaded.")
        or T("현재 설정을 초기화했습니다. 저장된 프로필은 유지됩니다.","Current settings reset. Saved profiles are unchanged.")
end
local filterLabels={
    unit={"유닛","Units"},item={"아이템","Items"},spell={"주문","Spells"},all={"모두","All"},
    worldUnit={"필드 유닛","World units"},frameUnit={"프레임 유닛","Unit frames"},
    actionBar={"행동 단축바","Action bar"},worldTip={"필드 기타","World extras"},
    frameTip={"UI 기타","UI extras"},expBar={"경험치바","XP bar"},
}

local fontChangerRows={fontFace=true,fontSize=true}
local function heldByFontChanger(key)
    return fontChangerRows[key]==true and N.fontsOwned and N.fontsOwned()==true
end
local function caption(spec,p)
    local key,kind=spec[1],spec[4]
    local label=T(spec[2],spec[3])
    local value=p[key]
    if kind=="category" then
        local section=designs[spec[5]]
        return label.."  "..spec[5].."/"..#designs.." "..T(section.ko,section.en)
    elseif kind=="custom" then
        return label.."  "..(N.str(value) or T("기본값","Default"))
    elseif kind=="rule" then return ruleCaption(settings,p,key,label)
    elseif kind=="choice" then
        if heldByFontChanger(key) then return label.."  "..T("글꼴 바꾸기에서 설정 중","Set in Font Changer") end
        local _,title=choose(key,value)
        return label.."  "..title
    elseif kind=="profile" then
        local slot=settings.slot
        if key=="slot" then
            return label.."  "..profileName(slot)..(profileAt(p,slot) and "" or T(" · 빈 칸"," · Empty"))
        elseif key=="copy" then return label.."  → "..profileName(slot%slotCount()+1) end
        return label
    elseif kind=="cursor" and p.forceCursor then
        return T("위치 규칙 복원","Restore rules")
    elseif kind=="step" then
        return label.."  "..offset(value)
    elseif kind=="filter" then
        local text=filterLabels[value]
        return label.."  "..(text and T(text[1],text[2]) or T("없음","None"))
    elseif kind then return label end
    if key:sub(1,4)=="hide" or inverted[key] then value=not value end
    return label.."  "..(value and T("켬","On") or T("끔","Off"))
end
local sections={
    {5,"표시와 비교","Display and comparison","유닛과 도구","Units and tools"},
    {6,"캐릭터와 자원","Character and resources","상태와 효과","Status and effects"},
    {4,"아이템 정보","Item details","출처와 부가 정보","Sources and extras"},
    {8,"마우스와 숨김 조건","Cursor and visibility","설정 프로필","Profiles"},
    {7,"상황별 위치","Placement rules","규칙 관리와 숨김","Rules and visibility"},
    {6,"버프와 디버프","Auras","장비와 탈것","Gear and mounts"},
    {5,"제목 아이콘","Header icon","테두리와 수량","Border and counts"},
    {5,"개인 프로필","Local profiles","복사와 공유","Copy and share"},
}
local function guildNotes()
    return C_Club and C_Club.GetGuildClubId and C_Club.GetClubMembers and C_Club.GetMemberInfo
end
local function officerNotes()
    return guildNotes() and ask(C_GuildInfo and C_GuildInfo.CanViewOfficerNote)==true
end
local function itemInformation()
    return (_G.BayzUICatalogV1 and _G.BayzUICatalogV1.info)
end
local extras={
    {"showGuildMemberNote","길드원 공개 메모","Public guild notes",nil,guildNotes},
    {"showGuildOfficerNote","권한이 있는 길드 관리자 메모","Officer notes with permission",nil,officerNotes},
    {"foreignMapOnly","파티원 위치는 다른 지도만","Group locations on other maps only",nil,
        function() return C_Map and C_Map.GetBestMapForUnit and C_Map.GetMapInfo end},
    {"hidePvpText","PvP 문구 표시","PvP text"},
    {"hideFrameHint","유닛 프레임 우클릭 안내","Unit frame right-click hint"},
    {"compactVitals","생명력·자원 수치 축약","Short health and power values"},
    {"showExpansionIcon","확장팩 아이콘","Expansion icon",nil,
        function() return itemInformation() and type(GetExpansionDisplayInfo)=="function" end},
    {"showEnchantInfo","마법부여 상세 정보","Enchantment details",nil,
        function() return itemInformation() and Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemEnchantmentPermanent end},
    {"showBattlePetLevel","전투 애완동물 레벨","Battle pet level",nil,
        function() return Enum and Enum.TooltipDataType and Enum.TooltipDataType.BattlePet and C_PetJournal and C_PetJournal.GetPetInfoBySpeciesID end},
    {"hideCurrencyHint","화폐 설정 안내","Currency settings hint",nil,
        function() return N.str(CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION) end},
    {"showMinimapIcon","설정 아이콘 표시","Show settings icon"},
    {"export","표시 설정 내보내기","Export display settings","export",
        function() return settings.editor.HighlightText and settings.editor.SetFocus and settings.editor.ClearFocus end},
}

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
local function editProfile(win,key,text)
    local p,slot=N.prefs,win.slot
    if editable[key] then
        local value=displayLabel(text)
        if not value then return T("서식 기호 없이 16자 이내로 입력하세요.","Use up to 16 plain characters.") end
        p[key]=value
        N.dirty=true
        return value=="" and T("기본 문구를 복원했습니다.","Default label restored.") or T("표시 문구를 저장했습니다.","Label saved.")
    end
    local size=slotCount()
    local title=text:match("^ *(.-) *$"):gsub(" +"," ")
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
        win.slot=slot
    end
    p.profileNames[slot]=title
    if key=="import" then return T("새 칸에 저장했습니다. 선택한 설정 적용을 눌러 사용하세요.","Saved in a new slot. Choose Apply selected to use it.") end
    return title..T(" 프로필을 저장했습니다."," profile saved.")
end
local function heading(box,index,x,w,y,caption)
    local row=box.headings[index]
    if not row then

        row={bg=tint(box,"ARTWORK"),line=tint(box,"ARTWORK"),mark=tint(box,"ARTWORK"),
            text=N.label(box,"GameFontNormal")}
        row.line:SetDrawLayer("ARTWORK",1)
        row.mark:SetDrawLayer("ARTWORK",2)
        row.text:SetTextColor(1,1,1)
        row.text:SetJustifyV("MIDDLE")
        outline(row.text)
        box.headings[index]=row
    end
    fill(row.bg,box,x,y,w,28,.141,.196,.239)
    fill(row.line,box,x,y+27,w,1,.204,.298,.357)
    fill(row.mark,box,x,y,3,27,.639,.878,.38)
    N.placeText(row.text,box,x+12,y,w-22,27,false)
    row.text:SetText(caption)
end

local function checkbox(b,y,on)
    if not b.tick then

        b.track,b.trackFace=tint(b,"BORDER"),tint(b,"BORDER")
        b.trackFace:SetDrawLayer("BORDER",1)
        b.checkFace,b.checkTop=tint(b,"ARTWORK"),tint(b,"ARTWORK")
        b.checkTop:SetDrawLayer("ARTWORK",1)
        b.tick=tint(b,"OVERLAY")
        b.tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        b.tick:SetVertexColor(.055,.063,.086)
    end
    fill(b.track,b,8,y,21,21,.055,.063,.086)
    fill(b.trackFace,b,10,y+2,17,17,.067,.078,.114)
    if on then
        fill(b.checkFace,b,10,y+2,17,17,.282,.839,.435)
        fill(b.checkTop,b,10,y+2,17,7,.525,.937,.631)
        anchor(b.tick,b,6,y-2,25,25)
        b.checkFace:Show();b.checkTop:Show();b.tick:Show()
    else
        b.checkFace:Hide();b.checkTop:Hide();b.tick:Hide()
    end
end
local function renderValue(b,value,w,h)
    local on=value==T("켬","On")
    local switch=(on or value==T("끔","Off")) and not (b.spec and (b.spec[4]=="profile" or b.spec[4]=="custom"))
    if not b.value then
        b.value=N.label(b)
        b.value:SetJustifyH("CENTER")
        b.value:SetJustifyV("MIDDLE")
        b.label:SetJustifyH("LEFT")
    end
    if switch then
        checkbox(b,math.floor((h-21)/2),on)
        N.placeText(b.label,b,37,0,w-82,h,false)
        N.placeText(b.value,b,w-43,0,36,h,false)
    else
        if not b.track then b.track,b.trim,b.input=tint(b),tint(b,"BORDER"),tint(b,"ARTWORK") end
        local width=b.minus and 50 or 124
        local left=w-width-(b.minus and 38 or 8)
        local height=math.min(h,27)
        local y=math.floor((h-height)/2)
        N.placeText(b.label,b,11,0,left-(b.minus and 48 or 16),h,false)
        fill(b.track,b,left,y,width,height,.055,.063,.086)
        fill(b.trim,b,left+2,y+2,width-4,height-4,.29,.325,.439)
        fill(b.input,b,left+3,y+3,width-6,height-6,.067,.078,.114)
        N.placeText(b.value,b,left+4,0,width-8,h,false)
    end
    b.value:SetText(value)

    if on then b.value:SetTextColor(.282,.839,.435)
    elseif switch then b.value:SetTextColor(.78,.82,.9)
    else b.value:SetTextColor(1,.847,.227) end
end
local function refresh()
    local p=N.prefs
    local box=settings
    local st={base=T("기본","Base"),compact=T("간결","Compact"),contrast=T("고대비","Contrast")}
    local pos={cursor=T("마우스","Cursor"),fixed=T("고정","Fixed"),game=T("게임 위치","Game")}
    if p.forceCursor then pos.cursor=T("마우스 우선","Cursor priority") end
    local function on(v) return v and T("켬","On") or T("끔","Off") end
    local names={
        T("툴팁  ","Tooltips  ")..on(not p.disabled),
        T("전체 스킨  ","Skin  ")..st[N.look.skin],
        T("위치  ","Anchor  ")..(pos[p.position] or pos.cursor),
        T("항상 착용 비교  ","Always compare  ")..on(p.compare),
        T("채팅 링크  ","Chat links  ")..on(p.chat),
        T("유닛 3D 모델  ","3D unit model  ")..on(p.model~=false),
        T("플레이어 종족 아이콘  ","Race icon  ")..on(N.api.db.unit.player.showRaceName~=false),
        T("시세 갱신","Refresh prices"),
        T("표시 상태","Diagnostics"),
        T("닫기","Close")
    }
    if box.extra then
        names={}
        for i,b in ipairs(box.actions) do
            names[i]=b.spec and caption(b.spec,p) or T("기본으로","Back")
        end
    elseif box.tab~=1 then
        names={}
        for i,spec in ipairs(box.tab==9 and designs[box.designIndex] or groups[box.tab]) do names[i]=caption(spec,p) end
        names[#names+1]=T("닫기","Close")
    else
        table.insert(names,#names,T("추가 설정·내보내기","More settings and export"))
        table.insert(names,#names,T("후원","Support"))
    end
    local w=math.min(760,UIParent:GetWidth()-20)

    local short=UIParent:GetHeight()<430
    local firstRow=short and 92 or 150
    local gap=math.min(40,math.max(short and 31 or 33,math.floor((UIParent:GetHeight()-firstRow-94)/6)))
    local h=firstRow+74+6*gap
    box.header:SetText(box.extra and T("BayzUI 툴팁 추가 설정","BayzUI Tooltip Extras") or T("BayzUI 툴팁 설정","BayzUI Tooltip Settings"))
    N.placeText(box.subtitle,box,65,35,w-124,17,false)
    box.subtitle:SetText(T("제목을 끌어 창 이동  ·  설정은 변경 즉시 적용","Drag the title to move this window. Changes apply immediately."))
    N.shape(box,w,h,N.look.skin)
    local span=(w-28)/#groups
    for i,b in ipairs(box.tabs) do
        local group=groups[i]
        locate(b,18+(i-1)*span,short and 61 or 72,span-8,T(group.ko,group.en),short and 26 or 32,i==box.tab and "active" or "tab")
        if i==box.tab then b.selected:Show() else b.selected:Hide() end
    end
    local group=box.extra and {box.unitCount,"유닛 표시","Unit details","아이템과 도구","Items and tools"} or sections[box.tab]
    if box.tab==9 then
        local current=designs[box.designIndex]
        group={math.ceil(#current/2),"꾸미기","Appearance",current.ko,current.en}
    end
    local column=(w-60)/2
    local rows=group[1]
    local a,b=T(group[2],group[3]),T(group[4],group[5])
    if short then box.subtitle:SetText(a.."    ·    "..b) end
    heading(box,1,18,column,116,a)
    heading(box,2,w/2+12,column,116,b)
    for _,row in ipairs(box.headings) do
        if short then row.text:Hide();row.bg:Hide()
        else row.text:Show();row.bg:Show() end
    end
    local dividerY=short and firstRow or 116
    fill(box.divider,box,w/2,dividerY,1,h-dividerY-74,.29,.325,.439,.6)
    local display=box.tab==4
    for order=1,#box.actions do
        local i=display and displayOrder[order] or order
        local b=box.actions[i]
        local key,value=names[i]:match("^(.-)  (.+)$")
        if i==#box.actions then
            locate(b,w-140,h-68,122,names[i],30,"green")
        else
            local right=order>rows
            local count=display and 7 or right and #box.actions-rows-1 or rows
            local pitch=6*gap/count
            local row=right and order-rows-1 or order-1
            local x,width=right and w/2+12 or 18,column
            if display and (i==5 or i==6) then
                row=6
                width=(column-8)/2
                if i==6 then x=x+width+8 end
            end
            local height=math.min(34,math.floor(pitch)-2)
            local y=firstRow+math.floor((row+.5)*pitch-height/2)
            local isDonate=not box.extra and box.tab==1 and i==11
            local tone=value and "inset" or isDonate and "orange" or box.tab==4 and i==11 and "red" or "steel"
            locate(b,x,y,width,key or names[i],height,tone)
            if isDonate then b.label:SetTextColor(.98,.88,.62) end
            if value then renderValue(b,value,width,height) end
        end
    end
    if display then
        local y=firstRow+4+math.floor(30*gap/7)
        N.placeText(box.profileHint,box,w/2+22,y,column-20,h-78-y,true)
        box.profileHint:SetText(T("프로필에는 툴팁 표시 설정만 저장됩니다.\n전체 스킨, 시세와 기록은 유지됩니다.",
            "Profiles save tooltip display settings only.\nShared skins, prices and history stay unchanged."))
        box.profileHint:Show()
    else box.profileHint:Hide() end
    placeCard(box.help,box,18,h-68,w-175,54)
    N.placeText(box.note,box,32,h-62,w-205,42,true)
    box.note:SetJustifyV("MIDDLE")
    box.note:SetTextColor(.78,.82,.9)
    if box.editing then
        N.placeText(box.note,box,32,h-65,w-205,20,false)
        box.note:SetText(editable[box.editing] and T("16자 이내  ·  비우면 기본 문구  ·  Enter 저장  ·  Esc 취소","Up to 16 characters. Clear for default. Enter saves, Esc cancels.")
            or box.editing=="import" and T("붙여넣은 뒤 Enter로 새 칸에 저장  ·  Esc 취소","Paste and press Enter for a new slot. Esc cancels.")
            or T("이름 1~16자 입력  ·  Enter 저장  ·  Esc 취소","Enter a name, up to 16 characters. Enter saves, Esc cancels."))
        anchor(box.editor,box,32,h-44,w-205,24)
    elseif box.exportData then
        N.placeText(box.note,box,32,h-65,w-205,20,false)
        box.note:SetText(T("Ctrl+C로 복사  ·  Esc로 닫기","Copy with Ctrl+C  ·  Esc to close"))
        anchor(box.editor,box,32,h-44,w-205,24)
    elseif box.notice then box.note:SetText(box.notice)
    elseif box.extra then
        box.note:SetText(T("메모는 권한이 있는 경우에만 표시됩니다.\n내보내기에는 메모, 이름, 기록, 시세가 포함되지 않습니다.",
            "Notes require permission.\nNames, notes, history and prices are excluded from exports."))
    elseif box.tab==4 or box.tab==5 then
        local _,key=choose("revealKey",p.revealKey)
        local extra={}
        for _,entry in ipairs(choices.hideKind) do
            if N.read(p.hiddenTypes[box.scene],entry[1]) then extra[#extra+1]=T(entry[2],entry[3]) end
        end
        local line=box.tab==5 and T("이 상황의 추가 숨김  ","Extra filters  ")..(#extra>0 and table.concat(extra,", ") or T("없음","None"))
            or T("상황별 탭에서 유형별 위치와 여러 숨김 조건을 함께 지정합니다.","Use Rules for individual placements and multiple filters.")
        local missing=box.tab==5 and ((box.scene=="skyriding" and not N.hasSkyriding())
            or ((box.scene=="challenge" or box.scene=="challengeCombat") and not N.hasChallenge()))
        if p.forceCursor then
            line=T("마우스 우선 사용 중  ·  위치 규칙 복원 또는 위치 편집으로 해제","Cursor takes priority. Restore rules or edit placement to resume them.")
        elseif missing then line=T("이 클라이언트에서는 상태를 확인할 수 없어 규칙만 저장합니다.","State unavailable on this client. Rule saved for later use.") end
        local controls=box.tab==4 and T("가로·세로 간격 0~60  ·  휠 또는 패드 좌우  ·  숨김 해제  ","Offsets 0–60  ·  Wheel or D-pad  ·  Reveal  ")
            or T("휠·패드 좌우로 변경  ·  숨김 해제 키  ","Wheel or D-pad to change. Reveal key  ")
        box.note:SetText(line.."\n"..controls..key)
    elseif box.tab==6 then
        box.note:SetText(T("효과는 설정한 줄 수와 우선순위에 따라 표시됩니다.\n장비 점수와 특성별 교체 평가는 별도로 계산합니다.","Auras follow your row limit and priority.\nGearScore is independent from upgrade advice."))
    elseif box.tab==7 then
        box.note:SetText(T("아이템 탭에서 아이콘과 보유 수량을 먼저 켜세요.\n변경한 크기와 간격은 다음 툴팁부터 적용됩니다.","Enable icons and counts in Items first.\nSize and spacing apply to the next tooltip."))
    elseif box.tab==9 and designs[box.designIndex].optional then
        local ids=p.showIDs and T("ID 표시 켜짐","IDs on") or T("ID 표시 꺼짐","IDs off")
        box.note:SetText(T("게임에서 확인된 정보만 표시합니다. 적 병력은 던전 진행 정보를 사용합니다.","Only confirmed data is shown. Enemy forces use dungeon progress.")
            .."\n"..T("아이템 탭  ·  ","Items tab  ·  ")..ids)
    elseif box.tab==9 then
        box.note:SetText(T("편집 항목에서 좌우 클릭·휠·패드 좌우로 페이지를 넘기세요.\n자동 색상과 0 굵기는 스킨의 기본값입니다.","Use the wheel, left/right click or D-pad on Edit section to turn the page.\nAuto colours and zero thickness follow the skin."))
    elseif box.tab==8 then
        box.note:SetText(T("가져온 설정은 새 칸에 저장됩니다. 적용 전까지 현재 설정이 유지됩니다.\n이름과 시세, 메모, 거래 기록은 내보내지 않습니다.","Imports are saved in a new slot until applied.\nNames, prices, notes and history are excluded."))
    else
        box.note:SetText(T("마우스를 올리면 정보 표시  ·  Shift 비교  ·  /bzt detail 전체 보기\n패드 어깨 버튼으로 탭 전환",
            "Hover for information  ·  Shift to compare  ·  /bzt detail for full text\nUse the shoulder buttons to switch tabs"))
    end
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
local function addPreference(win,spec)
    local key,kind=spec[1],spec[4]
    local function change(delta)
        local p=N.prefs
        stopExport(win)
        if kind=="category" then win.changeDesign(delta);return end
        if kind=="export" or kind=="edit" or kind=="custom" then
            win.confirm,win.notice=nil,nil
            if kind=="edit" or kind=="custom" then
                if key=="rename" and win.slot<=3 then
                    win.notice=T("기본 세 칸의 이름은 유지됩니다.","The first three names are fixed.")
                    refresh();return
                end
                win.editing=key
            else win.exportData=exportText() end
            refresh()
            win.editor:Show()
            win.editor:SetText(win.exportData or (editable[key] and p[key]) or (key=="rename" and profileName(win.slot) or ""))
            ask(win.editor.SetFocus,win.editor)
            ask(win.editor.HighlightText,win.editor)
            return
        end
        if kind=="profile" then
            profileAction(win,key)
            refresh()
            return
        end
        win.confirm,win.notice=nil,nil
        if kind=="choice" and heldByFontChanger(key) then
            win.notice=T("글꼴 바꾸기에서 설정 중입니다. 툴팁 글꼴과 크기는 그쪽 설정을 따릅니다.",
                "Set in Font Changer: the tooltip font and size follow its settings.")
            refresh()
            return
        end
        if kind=="choice" then p[key]=choose(key,p[key],delta)
        elseif kind=="rule" then
            adjustRule(win,p,key,delta)
            if N.active and N.active.sceneDue then N.active.sceneDue=0 end
        elseif kind=="step" then
            p[key]=offset(offset(p[key])+delta)
            updateOffsets()
        elseif kind=="cursor" then selectAnchor("cursor",not p.forceCursor)
        elseif kind=="reset" then updateOffsets(N.cursorGap,N.cursorGap)
        elseif kind=="filter" then p[key]=N.visibilityChoice(p[key],delta)
        elseif key=="showGuildOfficerNote" and not officerNotes() then
            win.selectTab(1,true)
            return
        else p[key]=not p[key] end
        if key=="showMinimapIcon" then N.syncLauncher() end
        if key=="showIDs" or key=="noPetAbilityID" then N.clearNativeExtraSource() end
        N.dirty=true
        refresh()
    end
    local b=button(win,function() change(1) end)
    b.spec=spec
    if kind=="step" or kind=="filter" or kind=="choice" or kind=="rule" or kind=="category" then
        b.adjust=change
        local function input(delta)
            setFocus(win,b.index)
            change(delta)
        end
        if kind=="step" then
            b.minus=smallButton(b,"−",-92,0,function() input(-1) end)
            b.plus=smallButton(b,"+",-8,0,function() input(1) end,"steel")
        end
        b:RegisterForClicks("LeftButtonUp","RightButtonUp")
        b:SetScript("OnClick",function(_,keyName) input(keyName=="RightButton" and -1 or 1) end)
        b:EnableMouseWheel(true)
        b:SetScript("OnMouseWheel",function(_,delta) input(delta>0 and 1 or -1) end)
    end
end
local function installExtras(win)
    local edit=CreateFrame("EditBox",nil,win)
    win.editor=edit
    edit:Hide()
    if edit.SetMaxLetters then edit:SetMaxLetters(profileLimit+1) end
    if edit.SetAutoFocus then edit:SetAutoFocus(false) end
    edit:SetFontObject("GameFontHighlightSmall")
    edit:SetScript("OnTextChanged",function(self,user)
        if user and win.exportData then
            self:SetText(win.exportData)
            self:HighlightText()
        end
    end)
    local function dismiss()
        stopExport(win)
        refresh()
        N.padFocus()
    end
    edit:SetScript("OnEscapePressed",dismiss)
    edit:SetScript("OnEnterPressed",function(self)
        if win.editing then win.notice=editProfile(win,win.editing,self:GetText() or "") end
        dismiss()
    end)
    win.dismissExport=dismiss
    edit:SetScript("OnMouseUp",function(self) if win.exportData then self:HighlightText() end end)
    win.actions={}
    for _,spec in ipairs(extras) do addPreference(win,spec) end
    button(win,function() win.selectTab(1) end)
    win.extraPool=win.actions
    for _,b in ipairs(win.extraPool) do b:Hide() end
end
local function visibleExtras(win)
    local actions={}
    win.unitCount=0
    for i,b in ipairs(win.extraPool) do
        local supported=b.spec and b.spec[5]
        if not supported or supported() then
            b.index=#actions+1
            actions[b.index]=b
            if i<=6 then win.unitCount=win.unitCount+1 end
        end
    end
    return actions
end
local function installTabs(win)
    win.tab,win.slot=1,1
    win.scene,win.source,win.hideKind="normal","all","item"
    win.sections={win.actions}
    installExtras(win)
    win.designIndex,win.designCount,win.designs=1,#designs,{}
    local function designPage(index)
        if win.designs[index] then return win.designs[index] end
        local old=win.actions
        win.actions={}
        for _,spec in ipairs(designs[index]) do addPreference(win,spec) end
        button(win,function() win:Hide() end)
        win.designs[index]=win.actions
        win.actions=old
        return win.designs[index]
    end
    win.changeDesign=function(delta)
        for _,b in ipairs(win.actions) do b:Hide();b.selected:Hide() end
        win.designIndex=(win.designIndex-1+delta)%#designs+1
        win.actions=designPage(win.designIndex)
        for _,b in ipairs(win.actions) do b:Show() end
        setFocus(win,1)
        refresh()
    end
    for i=2,8 do
        win.actions={}
        win.sections[i]=win.actions
        for _,spec in ipairs(groups[i]) do addPreference(win,spec) end
        button(win,function() win:Hide() end)
        for _,b in ipairs(win.actions) do b:Hide() end
    end
    win.actions={}
    win.tabs=win.actions
    for i=1,#groups do
        local index=i
        local tab=button(win,function() win.selectTab(index) end)
        tab:SetScript("OnEnter",function(self) self.selected:Show() end)
        tab:SetScript("OnLeave",function(self) if win.tab~=index then self.selected:Hide() end end)
    end
    win.actions=win.sections[1]
    win.selectTab=function(index,extra)
        index=(index-1)%#groups+1
        if index==win.tab and not extra and not win.extra then return end
        stopExport(win)
        for _,b in ipairs(win.actions) do b:Hide();b.selected:Hide() end
        win.tab,win.extra=index,extra
        win.actions=extra and visibleExtras(win) or index==9 and designPage(win.designIndex) or win.sections[index]
        win.confirm,win.notice=nil,nil
        focus=nil
        refresh()
        for _,b in ipairs(win.actions) do b:Show() end
        N.padFocus()
    end
end
local function config()
    if settings and settings:IsShown() then settings:Hide();return end
    if not settings then
        settings=dialog("BayzUIReadoutPreferences","BayzUI")
        settings.bottomBand=74
        settings.headings={}
        settings.help=card(settings)
        settings.divider=tint(settings,"ARTWORK")
        settings.note=N.label(settings,"GameFontNormalSmall")
        settings.profileHint=N.label(settings,"GameFontHighlightSmall")
        settings.profileHint:SetTextColor(.78,.82,.9)
        settings.profileHint:SetJustifyV("MIDDLE")
        local function change(fn) button(settings,function() fn(N.prefs); refresh() end) end
        change(function(p) p.disabled=not p.disabled;N.abort() end)
        change(function()
            N.look.previous=N.look.skin
            N.look.skin=({base="compact",compact="contrast",contrast="base"})[N.look.skin]
            N.look.generation=(N.num(N.look.generation) or 0)+1
            if BayzUI_Skin then ask(BayzUI_Skin.Refresh) end
            if type(BayzUI_OnDisplayChanged)=="function" then ask(BayzUI_OnDisplayChanged,N.look.skin,N.look.generation) end
        end)
        change(function(p) selectAnchor(({cursor="game",game="fixed",fixed="cursor"})[p.position] or "cursor",true) end)
        change(function(p) p.compare=not p.compare;N.api.db.item.showEquipCompare=p.compare;N.dirty=true end)
        change(function(p) p.chat=not p.chat end)
        change(function(p)
            p.model=p.model==false
            N.dirty=true
            for _,key in ipairs({"player","npc"}) do
                local source=N.api.db.unit[key]
                if type(source)=="table" then source.showModel=p.model end
            end
        end)
        change(function()
            N.api.db.unit.player.showRaceName=N.api.db.unit.player.showRaceName==false
            N.changed=true
        end)
        button(settings,function() N.api:BeginAuctionHousePriceScan(false) end)
        button(settings,stats)
        button(settings,function() settings.selectTab(1,true) end)
        button(settings,function()
            local lib=rawget(_G,"BayzUISettings")
            if type(lib)=="table" and type(lib.OpenDonate)=="function" then
                lib.OpenDonate({icon="Interface\\AddOns\\BayzUI-Tooltip\\Media\\Icon",text=T})
            end
        end)
        button(settings,function() settings:Hide() end)
        installTabs(settings)
    end
    if settings.extra then settings.selectTab(1,true) else refresh() end
    settings:Show()
end
local function commands(input)
    local cmd=(input or ""):lower():match("^%s*(.-)%s*$")
    local dx,dy=cmd:match("^offset%s+([+-]?%d+)%s+([+-]?%d+)$")
    if cmd=="cursor" or cmd=="마우스" or dx then
        if dx then updateOffsets(tonumber(dx),tonumber(dy))
        else selectAnchor("cursor",true) end
        if settings then refresh() end
    elseif cmd=="detail" or cmd=="상세" then N.api.OpenDetails()
    elseif cmd=="check" then N.checkRuntime()
    elseif cmd=="stats" or cmd=="진단" then stats()
    elseif cmd=="scan" then N.api:BeginAuctionHousePriceScan(false)
    elseif cmd=="static" then
        local x,y=ask(GetCursorPosition)
        local scale=N.num(ask(UIParent.GetEffectiveScale,UIParent))
        local w,h=N.num(ask(UIParent.GetWidth,UIParent)),N.num(ask(UIParent.GetHeight,UIParent))
        if not N.num(x) or not N.num(y) or not scale or scale<=0 or not w or w<=0 or not h or h<=0 then return end
        N.prefs.x=math.max(0,math.min(1,x/scale/w))
        N.prefs.y=math.max(0,math.min(1,y/scale/h))
        selectAnchor("fixed")
        if settings then refresh() end
    elseif cmd=="ko" or cmd=="en" or cmd=="auto" then
        N.prefs.language=({ko="koKR",en="enUS"})[cmd] or "auto";N.load()
        if settings then refresh() end
    elseif cmd=="donate" or cmd=="후원" then
        local lib=rawget(_G,"BayzUISettings")
        if type(lib)=="table" and type(lib.OpenDonate)=="function" then
            lib.OpenDonate({icon="Interface\\AddOns\\BayzUI-Tooltip\\Media\\Icon",text=T})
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
