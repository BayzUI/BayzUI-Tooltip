local _,N=...
local ask,T=N.ask,N.text
local accent={163/255,224/255,97/255}
local media="Interface\\AddOns\\BayzUI-Tooltip\\Media\\"
local skinMedia="Interface\\AddOns\\BayzUI-Tooltip\\Libs\\BayzUISkin\\Media\\"

local outline={14/255,16/255,22/255}
local gold={248/255,165/255,28/255}
local themes={
    base={pad=10,line=15,edge=1,bg={23/255,27/255,38/255,.97}},
    compact={pad=7,line=14,edge=1,bg={38/255,43/255,61/255,.96}},
    contrast={pad=11,line=18,edge=2,bg={.012,.014,.019,1}},
}

local function lookFonts()
    local lib=rawget(_G,"BayzUILook")
    if type(lib)=="table" and type(lib.Font)=="function" then return lib end
    return nil
end
function N.fontsOwned()
    local api=rawget(_G,"BayzUI_FontChanger")
    if type(api)~="table" or type(api.OwnsTooltip)~="function" then return false end
    local ok,owns=pcall(api.OwnsTooltip)
    return ok and owns==true
end

function N.fontRev()
    local lib=lookFonts()
    return lib and tonumber(lib.fontRev) or 0
end

local function sized(text,base,kind,height,flags)
    local lib=lookFonts()
    local made=lib and lib.Font(base,kind,{height=height})
    if made then
        ask(text.SetFontObject,text,made)
        return
    end
    local path=ask(text.GetFont,text)
    if path then ask(text.SetFont,text,path,height,flags) end
end
function N.label(parent,style)
    local label=parent:CreateFontString(nil,"OVERLAY",style or "GameFontHighlight")
    label:SetJustifyH("LEFT")
    label:SetJustifyV("TOP")
    label:SetWordWrap(false)
    if label.SetNonSpaceWrap then label:SetNonSpaceWrap(true) end
    return label
end
local function rect(parent,layer)
    local t=parent:CreateTexture(nil,layer or "ARTWORK")
    t:Hide()
    return t
end

local function slab(texture,parent,x,y,w,h,r,g,b,alpha)
    texture:ClearAllPoints()
    texture:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    texture:SetSize(math.max(1,w),math.max(1,h))
    texture:SetColorTexture(r,g,b,alpha or 1)
    texture:Show()
end
local function art(box,name,layer,tile)
    local t=rect(box,layer)
    if tile then t:SetTexture(skinMedia..name,"REPEAT","REPEAT","TRILINEAR")
    else t:SetTexture(skinMedia..name) end
    return t
end
local function stamp(t,box,x,y,w,h,r,g,b,a)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",box,"TOPLEFT",x,-y)
    t:SetSize(math.max(1,w),math.max(1,h))
    t:SetVertexColor(r,g,b,a or 1)
    t:Show()
end

local function diagonal(box,asset,layer,br)
    local t=art(box,asset..(br and "-br" or "-tl"),layer)
    local a=br and 22/32 or 0
    t:SetTexCoord(a,a+10/32,a,a+10/32)
    return t
end
local function windowArt(box,parent)
    box.under=rect(parent,"BACKGROUND")
    box.tail=diagonal(parent,"cut10","BACKGROUND",true)
    box.background=rect(parent,"BACKGROUND")
    box.leftFill=rect(parent,"BACKGROUND")
    box.rightFill=rect(parent,"BACKGROUND")
    box.titlePanel=art(parent,"title","BORDER")
    box.stripes=art(parent,"stripes","BORDER",true)
    box.topLine=art(parent,"fade","ARTWORK")
    box.bottomWash=rect(parent,"BORDER")
    box.edges,box.outline,box.corners={},{},{}
    for i=1,4 do
        box.edges[i]=rect(parent,"ARTWORK")
        box.outline[i]=rect(parent,"ARTWORK")
    end
    for i=1,2 do
        box.corners[i]={
            fill=diagonal(parent,"cut10","BACKGROUND",i==2),
            inset=diagonal(parent,"edge10","BORDER",i==2),
            rim=diagonal(parent,"edge10","ARTWORK",i==2),
        }
    end
end
function N.window(name,interactive)
    local box=CreateFrame("Frame",name,UIParent)
    box:Hide()
    box:EnableMouse(interactive==true)
    box:SetFrameStrata("TOOLTIP")

    box:SetFrameLevel(interactive and 120 or 500)
    windowArt(box,box)
    return box
end
function N.shape(box,w,h,skin)
    local theme=themes[skin] or themes.base
    local compact,high=skin=="compact",skin=="contrast"
    local edge=compact and 2 or 3
    local thickness=theme.edge
    local bg=theme.bg
    local p=box==N.card and N.prefs
    if p then
        if p.edgeSize>0 then thickness=p.edgeSize end
        if p.pixelEdges then
            local scale=N.num(ask(box.GetEffectiveScale,box)) or 1
            if scale>0 then thickness=math.max(1,math.floor(thickness*scale+.5))/scale end
        end
        if p.panelFill=="slate" then bg={.208,.235,.322,.97}
        elseif p.panelFill=="smoke" then bg={.075,.077,.086,.97}
        elseif p.panelFill=="clear" then bg={0,0,0,0}
        elseif p.panelFill=="reaction" and box.reactionFill then bg=box.reactionFill end
    end
    local inset=edge+thickness
    local cut=math.min(compact and 10 or 14,math.floor(math.min(w,h)*.4))
    local r,g,b=unpack(box.accent or accent)
    local banner=box.banner or 38
    local start=math.max(cut,box.bandStart or 0)
    local bottom=box.bottomBand or 30
    local depth=compact and 3 or 6
    box.shadowDepth=depth
    local shadow=box==N.card and N.active and N.active.y and math.min(N.active.y,depth) or depth
    box.shadowVisible=shadow
    if not box.passive and (math.abs(box:GetWidth()-w)>.01 or math.abs(box:GetHeight()-h)>.01) then box:SetSize(w,h) end

    slab(box.under,box,0,h,w-cut,shadow,0,0,0,.45)
    stamp(box.tail,box,w-cut,h-cut+depth,cut,cut,0,0,0,.45)
    box.tail:ClearAllPoints()
    box.tail:SetPoint("BOTTOMLEFT",box.under,"BOTTOMRIGHT",0,0)
    slab(box.background,box,cut,0,w-2*cut,h,unpack(bg))
    slab(box.leftFill,box,0,cut,cut,h-cut,unpack(bg))
    slab(box.rightFill,box,w-cut,0,cut,h-cut,unpack(bg))
    if p and not box.noFooter and p.panelArt and p.panelArt~="none" and p.panelFill~="clear" then
        local overlay=box.panelOverlay
        if not overlay then overlay=rect(box,"BORDER");box.panelOverlay=overlay end
        local wrap=p.tilePanel and "REPEAT" or "CLAMP"
        overlay:SetTexture(skinMedia..p.panelArt,wrap,wrap,"TRILINEAR")
        local tw,th=w-inset*2,h-banner-cut
        overlay:SetTexCoord(0,p.tilePanel and tw/96 or 1,0,p.tilePanel and th/96 or 1)
        stamp(overlay,box,inset,banner,tw,math.max(1,th),.66,.79,.89,.07)
    elseif box.panelOverlay then box.panelOverlay:Hide() end
    if p and not box.noFooter and p.gradientHeight>0 then
        local fade=box.shade
        if not fade then fade=rect(box,"BORDER");box.shade=fade end
        local fr,fg,fb=N.palette("gradientTone",r,g,b)
        slab(fade,box,inset,banner,w-inset*2,math.max(1,math.min(p.gradientHeight,h-banner-cut)),fr,fg,fb,.1)
        if fade.SetGradient and CreateColor then
            fade:SetColorTexture(1,1,1)
            fade:SetGradient("VERTICAL",CreateColor(fr,fg,fb,0),CreateColor(fr,fg,fb,.18))
        elseif fade.SetGradientAlpha then
            fade:SetGradientAlpha("VERTICAL",1,1,1,0,1,1,1,1)
        end
    elseif box.shade then box.shade:Hide() end
    for i=1,2 do
        local part=box.corners[i]
        local x,y=i==1 and 0 or w-cut,i==1 and 0 or h-cut
        local shift=i==1 and thickness or -thickness
        stamp(part.fill,box,x,y,cut,cut,unpack(bg))
        stamp(part.inset,box,x+shift,y+shift,cut,cut,r,g,b,.95)
        stamp(part.rim,box,x,y,cut,cut,unpack(outline))
    end
    local frame=box.outline
    slab(frame[1],box,cut,0,w-cut,edge,unpack(outline))
    slab(frame[2],box,0,h-edge,w-cut,edge,unpack(outline))
    slab(frame[3],box,0,cut,edge,h-cut-edge,unpack(outline))
    slab(frame[4],box,w-edge,edge,edge,h-cut-edge,unpack(outline))
    slab(box.edges[1],box,cut,edge,w-cut-edge,thickness,r,g,b,.96)
    slab(box.edges[2],box,edge,h-inset,w-cut-edge,thickness,r,g,b,.92)
    slab(box.edges[3],box,edge,cut,thickness,h-cut-inset,r,g,b,.92)
    slab(box.edges[4],box,w-inset,inset,thickness,h-cut-inset,r,g,b,.92)
    if box.noFooter then
        box.titlePanel:Hide()
        box.stripes:Hide()
        box.topLine:Hide()
        box.bottomWash:Hide()
        return
    end
    local panelW,panelH=w-start-inset,banner-inset-2
    stamp(box.titlePanel,box,start,inset,panelW,panelH,14/255,16/255,22/255,.98)
    local sw=math.min(panelW*.36,math.max(56,panelH*3))
    box.stripes:SetTexCoord(0,sw/32,0,panelH/32)
    stamp(box.stripes,box,w-inset-sw,inset,sw,panelH,1,1,1,high and .035 or .075)
    local red,green,blue=unpack(box.accent or gold)
    stamp(box.topLine,box,box.bandStart or inset,banner-2,w-inset-(box.bandStart or inset),
        compact and 2 or 3,red,green,blue,1)
    if bottom>inset then slab(box.bottomWash,box,inset,h-bottom,w-cut-inset,bottom-inset,0,0,0,high and .68 or .12)
    else box.bottomWash:Hide() end
end

local surfaces=setmetatable({},{__mode="kv"})
local refontBound=false
local function onRefont()
    local b=N.card
    if b then
        if b.signature then sized(b.signature,"GameFontHighlightSmall","none",8,"") end
        if b.healthValue then
            b.healthValue.bzRev=nil
            sized(b.healthValue,"GameFontHighlightSmall","outline",10,"OUTLINE")
        end
        if b.healthText then b.healthText.bzRev=nil end
        if b.live then
            if b.live.amount then b.live.amount.bzRev=nil end
            if b.live.status then b.live.status.bzRev=nil end
            if b.live.passthrough then b.live.passthrough.bzRev=nil end
            if b.live.statusOver then b.live.statusOver.bzRev=nil end
        end
    end
    for _,box in pairs(surfaces) do
        if box and box.signature then sized(box.signature,"GameFontHighlightSmall","none",8,"") end
    end
    local s=N.active
    if s then
        s.plan=nil
        s.fontRev=nil
        N.dirty=true
    end
end
local function bindRefont()
    if refontBound then return end
    local lib=lookFonts()
    if lib and type(lib.OnRefont)=="function" then
        refontBound=true
        lib.OnRefont("BayzUI-Tooltip-Panel",onRefont)
    end
end
local function accessible(frame)
    frame=N.public(frame)
    return frame and (type(frame)=="table" or type(frame)=="userdata")
        and (not frame.IsForbidden or ask(frame.IsForbidden,frame)==false)
        and (not frame.IsProtected or ask(frame.IsProtected,frame)==false)
end
local function plainColor(read,object,border)
    local r,g,b,a=ask(read,object)
    if not N.num(r) or not N.num(g) or not N.num(b) or not N.num(a) or a<=0 then return false end
    if r==1 and g==1 and b==1 then return true end
    if not border and r==0 and g==0 and b==0 then return true end
    if border and r==g and g==b and (r==.5 or r==.6 or r==.8) then return true end
    local stock=TOOLTIP_DEFAULT_BACKGROUND_COLOR
    if border then stock=TOOLTIP_DEFAULT_BORDER_COLOR or TOOLTIP_DEFAULT_COLOR end
    if not stock then return false end
    local dr,dg,db=N.num(N.read(stock,"r")),N.num(N.read(stock,"g")),N.num(N.read(stock,"b"))
    return dr and dg and db and math.abs(r-dr)<.005 and math.abs(g-dg)<.005 and math.abs(b-db)<.005
end
local sliceParts={"Center","TopEdge","BottomEdge","LeftEdge","RightEdge","TopLeftCorner","TopRightCorner","BottomLeftCorner","BottomRightCorner"}
local function plainSlice(slice)
    for i,key in ipairs(sliceParts) do
        local region=slice[key]
        if issecretvalue and issecretvalue(region) then return false end
        if region and (not accessible(region) or
            (region.GetVertexColor and not plainColor(region.GetVertexColor,region,i~=1))) then return false end
    end
    return true
end
local function addRegion(list,tip,object,slice)
    if object==tip or not accessible(object) or not object.SetAlpha then return false end
    if object.GetParent and ask(object.GetParent,object)~=tip then return false end
    if object.IsShown and ask(object.IsShown,object)~=true then return false end
    if ask(object.GetAlpha,object)~=1 then return false end
    if slice then
        if not plainSlice(object) then return false end
    elseif not plainColor(object.GetVertexColor,object,false) then return false end
    list[#list+1]={target=object,slice=slice}
    return true
end
local function addColor(list,tip,get,set,border)
    if not get or not set or not plainColor(get,tip,border) then return false end
    local r,g,b,a=ask(get,tip)
    if not N.num(r) or not N.num(g) or not N.num(b) or not N.num(a) then return false end
    list[#list+1]={target=tip,get=get,set=set,r=r,g=g,b=b,a=a}
    return true
end
local function stockParts(tip)
    if issecretvalue and (issecretvalue(tip.NineSlice) or issecretvalue(tip.Bg) or issecretvalue(tip.Background)) then return end
    local slice,bg=N.public(tip.NineSlice),N.public(tip.Bg) or N.public(tip.Background)
    local list={}
    if slice then
        if not addRegion(list,tip,slice,true) then return end
        if bg and bg~=slice and bg~=N.public(slice.Center) and not addRegion(list,tip,bg,false) then return end
    elseif tip.GetBackdropColor and tip.GetBackdropBorderColor then
        if not addColor(list,tip,tip.GetBackdropColor,tip.SetBackdropColor,false)
            or not addColor(list,tip,tip.GetBackdropBorderColor,tip.SetBackdropBorderColor,true) then return end
    elseif not bg or not addRegion(list,tip,bg,false) then return end
    return list
end
local function stillOurs(part)
    local target=part.target
    if not accessible(target) then return false end
    if not part.get then return ask(target.GetAlpha,target)==0 end
    local r,g,b,a=ask(part.get,target)
    return a==0 and r==part.r and g==part.g and b==part.b
end
local function releaseSurface(box)
    local parts=box.parts
    if not parts then return false end

    local canRestore=accessible(box:GetParent())
    for _,part in ipairs(parts) do
        if not accessible(part.target) then canRestore=false;break end
    end
    if not canRestore then
        box.pending=true
        if N.combat() then box:RegisterEvent("PLAYER_REGEN_ENABLED") end
        return false
    end
    if box.pending then box:UnregisterEvent("PLAYER_REGEN_ENABLED") end
    box.parts,box.painting,box.pending=nil,nil,nil
    for _,piece in ipairs(box.pieces) do piece:Hide() end
    box:Hide()
    for _,part in ipairs(parts) do
        if part.applied and stillOurs(part) then
            if part.get then pcall(part.set,part.target,part.r,part.g,part.b,part.a)
            else pcall(part.target.SetAlpha,part.target,1) end
        end
    end
    return true
end
function N.unskinSurface(tip)
    local box=surfaces[N.public(tip)]
    if not box or not box.parts then return false end
    local ok,changed=pcall(releaseSurface,box)
    return ok and changed
end
local function newSurface(tip)
    bindRefont()
    local box=CreateFrame("Frame",nil,tip)
    box:Hide()
    box:EnableMouse(false)
    box:SetAllPoints(tip)
    box.passive=true
    box.bottomBand=0
    windowArt(box,tip)
    box.pieces={}
    local function layer(piece,z)
        piece:SetDrawLayer("BACKGROUND",z)
        box.pieces[#box.pieces+1]=piece
    end
    layer(box.under,-8);layer(box.tail,-8)
    layer(box.background,-7);layer(box.leftFill,-7);layer(box.rightFill,-7)
    layer(box.titlePanel,-6);layer(box.stripes,-5);layer(box.topLine,-4);layer(box.bottomWash,-6)
    for i=1,4 do layer(box.edges[i],-3);layer(box.outline[i],-2) end
    for _,parts in ipairs(box.corners) do layer(parts.fill,-7);layer(parts.inset,-3);layer(parts.rim,-2) end
    box.meterTrack=rect(tip,"BACKGROUND")
    layer(box.meterTrack,-1)
    box.signature=N.label(box,"GameFontHighlightSmall")
    box.signature:SetJustifyH("RIGHT")
    sized(box.signature,"GameFontHighlightSmall","none",8,"")
    box.signature:SetTextColor(.65,.69,.72)
    box.signature:SetText("BayzUI - Tooltip")
    box.signatureText="BayzUI - Tooltip"
    box.signature:Hide()
    box:SetScript("OnHide",function(self)
        if self.parts then N.unskinSurface(self:GetParent()) end
    end)
    box:SetScript("OnEvent",function(self,event)
        self:UnregisterEvent(event)
        if self.pending then N.unskinSurface(self:GetParent()) end
    end)
    box:SetScript("OnSizeChanged",function(self)
        if self.parts and not self.painting then N.skinSurface(self:GetParent(),self.unitSurface,self.unitGetter,self.unitArg) end
    end)
    surfaces[tip]=box
    return box
end

local function unitDivider(tip,h)
    local name=N.str(ask(tip.GetName,tip))
    local top=N.num(ask(tip.GetTop,tip))
    local scale=N.num(ask(tip.GetEffectiveScale,tip))
    if not top or not name or not scale or scale<=0 or (N.num(ask(tip.NumLines,tip)) or 0)<2 then return end
    local lower,upper
    for side=1,2 do
        local prefix=name..(side==1 and "TextLeft" or "TextRight")
        for row=1,2 do
            local label=_G[prefix..row]
            if issecretvalue and issecretvalue(label) then return end
            if label then
                if not accessible(label) then return end
                local shown=ask(label.IsShown,label)
                if shown==nil then return end
                if shown then
                    local edge=N.num(ask(label[row==1 and "GetBottom" or "GetTop"],label))
                    local unit=N.num(ask(label.GetEffectiveScale,label))
                    if not edge or not unit or unit<=0 then return end
                    edge=edge*(unit/scale)
                    if row==1 then lower=math.min(lower or edge,edge)
                    else upper=math.max(upper or edge,edge) end
                end
            end
        end
    end
    if not lower or not upper then return end
    local start,finish=math.ceil(top-lower),math.floor(top-upper)
    if start>=9 and finish<=h-4 and finish>start then return math.floor((start+finish-1)*.5) end
end

local function checkSlice(tip,box)
    local first=box.parts[1]
    if not first or not first.slice or not first.applied then return end
    local target=first.target
    if not accessible(tip) or not accessible(target) or ask(target.GetAlpha,target)~=1
        or N.public(tip.NineSlice)~=target or ask(tip.GetAlpha,tip)~=1 then return end
    if not plainSlice(target) or ask(target.IsShown,target)~=true then
        N.unskinSurface(tip)
        return
    end
    if not pcall(target.SetAlpha,target,0) or not stillOurs(first) then N.unskinSurface(tip) end
end

local meterSide,meterStrip=4,18

local function surfaceUnit(getter,token)
    if getter=="GetWorldCursor" then return "mouseover" end
    token=getter=="GetUnit" and N.str(token) or nil
    if token and #token<=32 and token:match("^%a[%a%d]*$") then return token end
end
local function meterRoom(tip,w,h,unit)

    if unit and ask(UnitIsDeadOrGhost,unit)==true then return end
    local name=N.str(ask(tip.GetName,tip))
    local bar=name and _G[name.."StatusBar"]
    if not bar or (issecretvalue and issecretvalue(bar)) or not accessible(bar)
        or ask(bar.GetParent,bar)~=tip or ask(bar.IsShown,bar)~=true or ask(bar.GetAlpha,bar)~=1 then return end
    local ts,bs=N.num(ask(tip.GetEffectiveScale,tip)),N.num(ask(bar.GetEffectiveScale,bar))
    local tl,tt=N.num(ask(tip.GetLeft,tip)),N.num(ask(tip.GetTop,tip))
    local bl,br=N.num(ask(bar.GetLeft,bar)),N.num(ask(bar.GetRight,bar))
    local bt,bb=N.num(ask(bar.GetTop,bar)),N.num(ask(bar.GetBottom,bar))
    if not ts or not bs or ts<=0 or bs<=0 or not tl or not tt or not bl or not br or not bt or not bb then return end
    local k=bs/ts
    local x,y,bw,bh=bl*k-tl,tt-bt*k,(br-bl)*k,(bt-bb)*k
    if bh<2 or bh>20 or bw<24 or y<h-1 or y>h+8 or x<-.5 or x+bw>w+.5 then return end
    return x,y,bw,bh
end

local function meterMoved(box,x,y,bw,bh)
    local ox=box.meterX
    if not x or not ox then return x~=ox end
    return math.abs(x-ox)>.2 or math.abs(y-box.meterY)>.2 or math.abs(bw-box.meterW)>.2 or math.abs(bh-box.meterH)>.2
end

function N.surfaceRoom(tip,getter,token)
    if not N.public(tip) then return 0,0 end
    local w,h=N.num(ask(tip.GetWidth,tip)),N.num(ask(tip.GetHeight,tip))
    if not w or not h then return 0,0 end
    local x,y,_,bh=meterRoom(tip,w,h,surfaceUnit(N.str(getter),token))
    if not x then return 0,0 end
    return meterSide,math.ceil(y-h+bh)+meterStrip
end

function N.checkSurface(tip)
    local box=surfaces[tip]
    if not box or not box.parts or box.painting or box.pending then return end
    checkSlice(tip,box)
    if not box.parts or not box.unitSurface or ask(tip.GetAlpha,tip)~=1 then return end
    local w,h=N.num(ask(tip.GetWidth,tip)),N.num(ask(tip.GetHeight,tip))
    if not w or not h then return end
    return meterMoved(box,meterRoom(tip,w,h,box.unitToken))
end

local function unitTone(unit)
    local pref=N.prefs
    if not unit or not pref or pref.borderMode=="plain" or not UnitSelectionColor
        or ask(UnitExists,unit)~=true then return end
    local r,g,b=ask(UnitSelectionColor,unit)
    r,g,b=N.num(r),N.num(g),N.num(b)
    if not r or not g or not b then return end
    local mode=pref.borderMode
    if mode~="reaction" and (mode=="class" or ask(UnitIsPlayer,unit)==true) then
        local _,token=ask(UnitClass,unit)
        local c=N.unitClassColor(token)
        if c and N.num(c.r) and N.num(c.g) and N.num(c.b) then r,g,b=c.r,c.g,c.b end
    end
    if mode~="reaction" and mode~="class" and b>r+.35 and b>g+.32 and g<.48 then r,g,b=.35,.61,.78
    else r,g,b=N.readableColor(r,g,b) end
    return N.palette("borderTone",r,g,b)
end
local function unitBand(tip,h)
    local name=N.str(ask(tip.GetName,tip))
    local label=name and _G[name.."TextLeft1"]
    if not label or (issecretvalue and issecretvalue(label)) or not accessible(label)
        or (N.num(ask(tip.NumLines,tip)) or 0)<2 then return end
    local _,size=ask(label.GetFont,label)
    size=N.num(size)
    if not size or size<8 or size>32 then return end
    local band=math.floor(10+size+.5)
    if band<=h-12 then return band end
end
local function applySurface(tip,isUnit,getter,token)
    if not accessible(tip) or not tip.CreateTexture or ask(tip.IsShown,tip)~=true then return false end
    local w,h=N.num(ask(tip.GetWidth,tip)),N.num(ask(tip.GetHeight,tip))
    if not w or not h or w<36 or h<20 then return false end
    local skin=N.look and N.look.skin or "base"

    local divider=unitDivider(tip,h) or (isUnit and unitBand(tip,h)) or nil
    local lines=N.num(ask(tip.NumLines,tip)) or 0
    local tr,tg,tb
    local mx,my,mw,mh
    local unit=isUnit and surfaceUnit(getter,token) or nil
    if isUnit then
        tr,tg,tb=unitTone(unit)
        mx,my,mw,mh=meterRoom(tip,w,h,unit)
    end
    local side=mx and meterSide or 0
    local extra=mx and math.ceil(my-h+mh)+meterStrip or 0
    local box=surfaces[tip]
    if box and box.pending and not releaseSurface(box) then return false end
    if box and box.parts then checkSlice(tip,box) end
    if box and box.parts then
        for _,part in ipairs(box.parts) do
            if not stillOurs(part) then return false end
            if part.slice and (N.public(tip.NineSlice)~=part.target or not plainSlice(part.target)) then return false end
            if not part.slice and not part.get and
                ((N.public(tip.Bg) or N.public(tip.Background))~=part.target or
                not plainColor(part.target.GetVertexColor,part.target,false)) then return false end
        end
        local edge=box.accent
        if box.plateW==w and box.plateH==h and box.plateSkin==skin
            and not meterMoved(box,mx,my,mw,mh)
            and box.unitSurface==isUnit and box.divider==divider
            and (edge and edge[1] or nil)==tr and (edge and edge[2] or nil)==tg
            and (edge and edge[3] or nil)==tb then
            box.unitGetter,box.unitArg,box.unitToken=getter,token,unit
            return true
        end
    else
        local parts=stockParts(tip)
        if not parts then return false end
        box=box or newSurface(tip)
        box.parts=parts
    end
    box.painting=true
    box.unitSurface,box.divider,box.unitGetter,box.unitArg,box.unitToken=isUnit,divider,getter,token,unit
    box.accent=tr and {tr,tg,tb} or nil
    box.banner=divider and divider+2 or math.min(28,h-4)
    box.bottomBand=mx and meterStrip or 0
    if box.meterSide~=side or box.meterExtra~=extra then
        box.meterSide,box.meterExtra=side,extra
        box:ClearAllPoints()
        if mx then
            box:SetPoint("TOPLEFT",tip,"TOPLEFT",-side,0)
            box:SetPoint("BOTTOMRIGHT",tip,"BOTTOMRIGHT",side,-extra)
        else box:SetAllPoints(tip) end
    end
    local fullW,fullH=w+side*2,h+extra
    N.shape(box,fullW,fullH,skin)
    if divider then box.topLine:SetHeight(1)
    elseif isUnit or lines>=2 then box.topLine:Hide();box.titlePanel:Hide();box.stripes:Hide() end
    box.under:Hide();box.tail:Hide()
    if mx then
        slab(box.meterTrack,box,mx+side,my,mw,mh,0,0,0,.5)

        local tag=fullW>=112 and "BayzUI - Tooltip" or fullW>=62 and "BayzUI" or nil
        if tag then
            if box.signatureText~=tag then box.signature:SetText(tag);box.signatureText=tag end
            if fullW>=112 then N.placeText(box.signature,box,fullW-95,fullH-meterStrip+1,79,14)
            else N.placeText(box.signature,box,fullW-56,fullH-meterStrip+1,40,14) end
            box.signature:Show()
        else box.signature:Hide() end
    else
        box.meterTrack:Hide()
        box.signature:Hide()
    end
    box.meterX,box.meterY,box.meterW,box.meterH=mx,my,mw,mh
    box.plateW,box.plateH,box.plateSkin=w,h,skin
    box:Show()
    for _,part in ipairs(box.parts) do
        if not part.applied then
            part.applied=true
            if part.get then part.set(part.target,part.r,part.g,part.b,0)
            else part.target:SetAlpha(0) end
            if not stillOurs(part) then return false end
        end
    end
    box.painting=nil
    return true
end
function N.skinSurface(tip,isUnit,getter,token)
    if not N.public(tip) then return false end
    local ok,shown=pcall(applySurface,tip,isUnit==true,isUnit==true and N.str(getter) or nil,isUnit==true and N.str(token) or nil)
    if not ok or not shown then N.unskinSurface(tip);return false end
    return true
end
local function makeRow(box)
    local a,b=N.label(box),N.label(box)
    b:SetJustifyH("RIGHT")
    return {left=a,right=b}
end
function N.placeText(font,box,x,y,width,h,wrap)
    font:ClearAllPoints()
    font:SetPoint("TOPLEFT",box,"TOPLEFT",x,-y)
    font:SetWidth(math.max(1,width))
    font:SetHeight(h)
    font:SetWordWrap(wrap==true)
end
local function layout(row,box,x,y,w,h,right,wrap)
    N.placeText(row.left,box,x,y,w-right-(right>0 and 6 or 0),h,wrap)
    N.placeText(row.right,box,x+w-right,y,right,h,false)
end

local function visible(widget,on)
    if on then
        if not widget:IsShown() then widget:Show() end
    elseif widget:IsShown() then widget:Hide() end
end
local function ink(font,value,r,g,b)

    value=N.public(value) or ""
    if font.bzText~=value then font:SetText(value);font.bzText=value end
    r,g,b=r or .92,g or .94,b or .97
    if font.bzRed~=r or font.bzGreen~=g or font.bzBlue~=b then
        font:SetTextColor(r,g,b,1)
        font.bzRed,font.bzGreen,font.bzBlue=r,g,b
    end
    visible(font,value~="")
end
N.paintLabel=ink
local function paint(row,record,titleColor)
    if not record then visible(row.left,false);visible(row.right,false);return end
    if titleColor then ink(row.left,record[1],unpack(titleColor))
    else ink(row.left,record[1],record[3],record[4],record[5]) end
    ink(row.right,record[2],record[6],record[7],record[8])
end
local function makeCard()
    bindRefont()
    local box=N.window("BayzUIReadout")
    box.pool={}
    box.summary={makeRow(box),makeRow(box)}
    box.rule=rect(box)
    box.rule:SetColorTexture(.39,.46,.55,.69)
    box.meter=rect(box)
    box.meter:SetTexture(media.."StatusBar")
    box.socket=rect(box,"BORDER")
    box.stage=rect(box)
    box.rim=rect(box)
    box.underlight=rect(box)
    box.portrait=rect(box)
    box.rail=rect(box,"BORDER")
    box.icon=rect(box,"OVERLAY")
    box.quantity=N.label(box,"GameFontHighlightSmall")
    box.quantity:SetDrawLayer("OVERLAY",6)
    box.quantity:SetJustifyH("RIGHT")
    box.quantity:SetJustifyV("BOTTOM")
    box.quantity:Hide()
    box.hint=N.label(box,"GameFontNormalSmall")
    box.signature=N.label(box,"GameFontHighlightSmall")
    box.signature:SetJustifyH("RIGHT")
    box.otherName=N.label(box,"GameFontHighlightSmall")
    box.watermark=rect(box,"BORDER")
    box.watermark:SetAlpha(.12)
    box.healthValue=N.label(box,"GameFontHighlightSmall")
    box.healthValue:SetJustifyH("CENTER")
    sized(box.signature,"GameFontHighlightSmall","none",8,"")
    sized(box.healthValue,"GameFontHighlightSmall","outline",10,"OUTLINE")
    box.probe=N.label(box)
    box.probe:Hide()
    box.probe:SetWordWrap(true)
    return box
end
local function actionLine(text)
    return text:find("사용 효과",1,true) or text:find("착용 효과",1,true)
        or text:find("Use:",1,true) or text:find("Equip:",1,true)
end

local palette={
    sky={.49,.77,.96},mint={.40,.83,.71},sage={.64,.82,.49},amber={.98,.77,.42},
    rose={.98,.55,.54},lilac={.76,.66,.94},slate={.59,.70,.78},pearl={.90,.94,.97},
}
function N.palette(key,r,g,b)
    local c=key and N.prefs and palette[N.prefs[key]]
    if c then return c[1],c[2],c[3] end
    return r,g,b
end

local classTone={SHAMAN={r=.20,g=.52,b=1}}
function N.unitClassColor(token)
    if not N.str(token) then return end
    local c=N.prefs and palette[N.prefs["class"..token]]
    if c then return {r=c[1],g=c[2],b=c[3]} end
    local game=N.read(RAID_CLASS_COLORS,token) or ask(C_ClassColor and C_ClassColor.GetClassColor,token)
    local tone=classTone[token]
    if tone and type(game)=="table" and N.num(game.r) and N.num(game.g) and N.num(game.b)
        and game.b>game.r+.35 and game.b>game.g+.32 then return tone end
    return game
end
function N.readableColor(r,g,b)
    if not (N.num(r) and N.num(g) and N.num(b)) then return .90,.94,.97 end
    if b>r+.35 and b>g+.32 and g<.48 then return .54,.81,1 end
    if r*.30+g*.59+b*.11<.43 then
        return .52+.48*r,.52+.48*g,.52+.48*b
    end
    return r,g,b
end
local function toneUnit(s,box,r,g,b,rr,rg,rb,class)
    local pref=N.prefs
    if not (N.num(rr) and N.num(rg) and N.num(rb)) then rr,rg,rb=r,g,b end
    local blue=b>r+.35 and b>g+.32 and g<.48
    local br,bg,bb=N.readableColor(r,g,b)
    if blue then br,bg,bb=.35,.61,.78 end
    local bar=s.barInk or {}
    if blue then bar[1],bar[2],bar[3]=.34,.64,.83
    else bar[1],bar[2],bar[3]=br,bg,bb end
    s.barInk=bar
    if pref.borderMode=="reaction" then br,bg,bb=N.readableColor(rr,rg,rb)
    elseif pref.borderMode=="plain" then br,bg,bb=unpack(accent)
    elseif pref.borderMode=="class" and class then br,bg,bb=N.readableColor(class.r,class.g,class.b) end
    br,bg,bb=N.palette("borderTone",br,bg,bb)
    local edge=box.accent
    local changed=not edge or edge[1]~=br or edge[2]~=bg or edge[3]~=bb
    if changed then box.accent={br,bg,bb} end
    local fill=box.reactionFill
    if pref.panelFill=="reaction" then
        local fr,fg,fb=.06+rr*.09,.08+rg*.09,.1+rb*.09
        if not fill or fill[1]~=fr or fill[2]~=fg or fill[3]~=fb then
            box.reactionFill={fr,fg,fb,.97}
            changed=true
        end
    elseif fill then box.reactionFill=nil;changed=true end
    if pref.nameTint=="class" and class then r,g,b=class.r,class.g,class.b
    elseif pref.nameTint=="reaction" then r,g,b=rr,rg,rb
    elseif pref.nameTint=="gold" then r,g,b=.99,.81,.46
    elseif pref.nameTint=="plain" then r,g,b=.93,.96,.98 end
    local text=s.ink or {}
    text[1],text[2],text[3]=N.readableColor(r,g,b)
    s.ink=text
    return changed
end
local function tint(s)
    local class
    if s.kind=="unit" then
        local _,token=ask(UnitClass,s.unit)
        local v=N.unitClassColor(token)
        if v and N.num(v.r) and N.num(v.g) and N.num(v.b) then class=v end
        local r,g,b=ask(UnitSelectionColor,s.unit)
        if class and (s.guid:match("^Player") or ask(UnitIsPlayer,s.unit)) then
            return class.r,class.g,class.b,r,g,b,class
        end
        if N.num(r) and N.num(g) and N.num(b) then return r,g,b,r,g,b,class end
    end
    local title=s.body[1]
    if title and title[3] and title[4] and title[5] and title[3]+title[4]+title[5]<2.94 then
        return title[3],title[4],title[5],nil,nil,nil,class
    end
    if s.kind=="item" then
        local q=s.quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[s.quality]
        if q and N.num(q.r) and N.num(q.g) and N.num(q.b) then return q.r,q.g,q.b end
        return unpack(accent)
    end
    return .91,.97,.87,nil,nil,nil,class
end
function N.releaseFigure()
    local b=N.card
    if not b then return end
    if b.model and b.bound then
        b.model:Hide()
        ask(b.model.ClearModel,b.model)
    end
    b.bound=nil
    b.attempt=nil
    if b.hasPortrait then
        visible(b.portrait,false)
        b.portrait:SetTexture(nil)
        b.hasPortrait=nil
    end
end
local function portrait(b,unit)
    if b.hasPortrait or not SetPortraitTexture then return end
    if pcall(SetPortraitTexture,b.portrait,unit) then
        b.hasPortrait=true
        visible(b.portrait,true)
    end
end
local function displayFigure(b,s)
    if not s.figure then return end
    local enabled=N.prefs.model~=false
    visible(b.stage,enabled);visible(b.rim,enabled)
    if not enabled then
        if b.bound or b.attempt or b.hasPortrait then N.releaseFigure() end
        return
    end
    local key=s.serial
    if not s.unit or ask(UnitGUID,s.unit)~=s.guid then N.releaseFigure();return end
    if N.combat() then
        if b.bound or b.attempt then N.releaseFigure() end
        portrait(b,s.unit)
        return
    end
    if b.attempt==key then return end
    N.releaseFigure()
    b.attempt=key
    if not b.model then
        local m=ask(CreateFrame,"PlayerModel",nil,b)
        if m then
            m:Hide()
            m:EnableMouse(false)
            ask(m.EnableMouseWheel,m,false)
            ask(m.SetKeepModelOnHide,m,false)

            b.modelNotice=pcall(m.SetScript,m,"OnModelLoaded",function(model)
                local current=N.active
                if not current or b.attempt~=current.serial or not model:IsShown()
                    or N.combat() or ask(UnitGUID,current.unit)~=current.guid then return end
                visible(b.portrait,false)
            end)
            b.model=m
        end
    end
    local m=b.model
    if m and m.SetUnit then
        if b.modelNotice then portrait(b,s.unit) end
        m:ClearAllPoints()
        m:SetPoint("TOPLEFT",b,"TOPLEFT",s.figureX+1,-4)
        m:SetSize(s.figure-10,s.figureH-2)
        m:Show()
        local ok,result=pcall(m.SetUnit,m,s.unit)
        if ok and N.public(result)~=false then
            ask(m.SetPortraitZoom,m,0)
            ask(m.SetCamDistanceScale,m,1.05)
            ask(m.SetFacing,m,-.35)
            b.bound=key
            return
        end
        m:Hide()
        ask(m.ClearModel,m)
    end

    if b.hasPortrait then visible(b.portrait,true);return end
    portrait(b,s.unit)
end

local function timerSlot(b,n)
    if b.noTimers then return end
    b.timers=b.timers or {}
    if b.timers[n] then return b.timers[n] end
    local bar=ask(CreateFrame,"Cooldown",nil,b,"CooldownFrameTemplate")
    if not bar or not bar.SetCooldown then b.noTimers=true;return end
    bar:Hide()
    bar:EnableMouse(false)
    ask(bar.SetDrawEdge,bar,false)
    ask(bar.SetHideCountdownNumbers,bar,true)
    ask(bar.SetDrawBling,bar,false)
    local entry={sweep=bar,texture=rect(b),count=N.label(b,"GameFontHighlightSmall"),edge=rect(b,"BORDER")}
    bar:ClearAllPoints()
    bar:SetPoint("TOPLEFT",entry.texture,"TOPLEFT",0,0)
    b.timers[n]=entry
    return entry
end
local function clocks(b,s,n)
    local list=s.effects
    if not list or not b.timers then return end
    for i=1,n do
        local row=list[i]
        local a=b.timers[i]
        if not a then return end
        local icon,bar=a.texture,a.sweep
        local size=s.auraSize
        local x=(i-1)%s.auraCols*s.auraStep
        local y=math.floor((i-1)/s.auraCols)*(size+s.auraGap+2)
        if a.size~=size or a.x~=x or a.y~=y then
            a.size,a.x,a.y=size,x,y
            icon:ClearAllPoints()
            icon:SetPoint("TOPLEFT",b.live.effects,"TOPLEFT",x,-y-1)
            icon:SetSize(size,size)
            bar:SetSize(size,size)
            a.edge:ClearAllPoints()
            a.edge:SetPoint("TOPLEFT",b.live.effects,"TOPLEFT",x-1,-y)
            a.edge:SetSize(size+2,size+2)
            N.placeText(a.count,b.live.effects,x+size-8,y+size-9,18,13,false)
            a.count:SetJustifyH("RIGHT")
        end
        if a.icon~=row.icon then
            icon:SetTexture(row.icon)
            a.icon=row.icon
        end
        if a.buff~=row.buff then
            a.edge:SetColorTexture(row.buff and .3 or 1,row.buff and .67 or .25,.22,.96)
            a.buff=row.buff
        end
        visible(icon,true)
        visible(a.edge,true)
        local count=row.count and row.count>1 and (row.count>99 and "+" or tostring(row.count)) or ""
        ink(a.count,count)
        if row.finish and row.duration and row.duration>0 and row.finish>GetTime() then
            if a.finish~=row.finish or a.duration~=row.duration then
                if pcall(bar.SetCooldown,bar,row.finish-row.duration,row.duration) then
                    a.finish,a.duration=row.finish,row.duration
                else a.finish,a.duration=nil,nil end
            end
        else a.finish,a.duration=nil,nil end
        visible(bar,a.finish~=nil)
    end
end
local function clearTimers(b,n)
    if not b.timers then return end
    for i=n+1,#b.timers do
        local a=b.timers[i]
        a.finish,a.duration=nil,nil
        visible(a.texture,false);visible(a.edge,false)
        visible(a.count,false);visible(a.sweep,false)
    end
end

local function thickness()
    local hp=math.max(4,math.min(10,math.floor(N.num(N.prefs.barHeight) or 8)))
    return hp,hp,math.ceil(hp/4)
end
local function barTexture(health)
    local texture=N.prefs.barTexture
    if texture=="blizzard" then return "Interface\\TargetingFrame\\UI-StatusBar" end
    if texture=="flat" then return "Interface\\Buttons\\WHITE8X8" end
    if health then return media.."StatusBar" end
end
local function barFont(label,health)
    local pref=N.prefs
    local face=pref.barFont or "default"
    local size=math.max(9,math.min(12,math.floor(N.num(pref.barFontSize) or 10)))
    local flags=pref.barOutline=="none" and "" or pref.barOutline=="thick" and "THICKOUTLINE" or "OUTLINE"
    local rev=N.fontRev()
    if label.bzFace==face and label.bzSize==size and label.bzFlags==flags and label.bzRev==rev then return end
    local base=face=="number" and "NumberFontNormal" or face=="normal" and "GameFontNormal" or "GameFontHighlightSmall"
    local template=rawget(_G,base)
    local lib=lookFonts()
    local made=lib and template and lib.Font(base,flags=="" and "none" or flags=="THICKOUTLINE" and "heavy" or "outline",
        {height=size})
    if not health and face=="default" and size==10 and flags=="OUTLINE" then
        if (label.bzFace or label.bzRev~=rev) and template then label:SetFontObject(template) end
    elseif made then
        ask(label.SetFontObject,label,made)
    elseif label.SetFont then
        local source=template or label
        local path=N.str(ask(source.GetFont,source))
        if path then ask(label.SetFont,label,path,size,flags) end
    end
    label.bzFace,label.bzSize,label.bzFlags,label.bzRev=face,size,flags,rev
end
local function barColor(widget,path,native,r,g,b)
    local changed=widget.bzBarPath~=path
    if not changed and widget.bzBarR==r and widget.bzBarG==g and widget.bzBarB==b then return false end
    if native then
        if changed then widget:SetStatusBarTexture(path) end
        widget:SetStatusBarColor(r,g,b,1)
    elseif path then
        if changed then widget:SetTexture(path) end
        widget:SetVertexColor(r,g,b,1)
    else
        if changed then widget:SetVertexColor(1,1,1,1) end
        widget:SetColorTexture(r,g,b,1)
    end
    widget.bzBarPath,widget.bzBarR,widget.bzBarG,widget.bzBarB=path,r,g,b
    return true
end
local function healthColor(s,warning)
    if warning then return N.palette("lowHealth",1,.28,.21) end
    if s.barInk and not N.prefs.flatHealthColor then return N.palette("health",unpack(s.barInk)) end
    return N.palette("health",.34,.81,.4)
end
local function castColor(state)
    if state=="channel" then return N.palette("channel",.22,.8,1) end
    if state=="charging" then return N.palette("charging",.83,.54,.97) end
    if state=="success" then return N.palette("success",.31,.94,.43) end
    if state=="failed" then return N.palette("failed",1,.24,.24) end
    return N.palette("cast",1,.73,.27)
end
local function liveLayout(b,s,pad,y,room,on)
    clearTimers(b,0)
    if not on then
        if b.live then
            for _,widget in pairs(b.live) do visible(widget,false) end
        end
        return
    end
    local a=b.live
    if not a then
        a={amount=N.label(b,"GameFontHighlightSmall"),status=N.label(b,"GameFontHighlightSmall"),
            effects=N.label(b),power=rect(b),track=rect(b,"BORDER"),cast=rect(b),
            castTrack=rect(b,"BORDER"),spark=rect(b,"OVERLAY")}
        a.status:SetJustifyH("RIGHT")
        a.amount:SetJustifyH("CENTER")
        b.live=a
    end

    local top=y+math.floor(((s.auraOffset or 25)+9)/2)-9
    N.placeText(a.amount,b,pad,top-2,room,14,false)
    a.amount.fitWidth=room
    N.placeText(a.status,b,pad+room*.61,top-2,room*.39,14,false)
    N.placeText(a.effects,b,pad,y+(s.auraOffset or 25),room,s.auraHeight,false)
    local _,power,cast=thickness()
    slab(a.track,b,pad,top,room,power,.21,.29,.36,1)
    slab(a.castTrack,b,pad,s.healthY-3,room,cast,.21,.29,.36,1)
    a.power:ClearAllPoints()
    a.power:SetPoint("TOPLEFT",b,"TOPLEFT",pad,-top)
    a.power:SetSize(1,power)
    a.cast:ClearAllPoints()
    a.cast:SetPoint("TOPLEFT",b,"TOPLEFT",pad,3-s.healthY)
    a.cast:SetSize(1,cast)
    a.spark:ClearAllPoints()
    a.spark:SetPoint("RIGHT",a.cast,"RIGHT",0,0)
    a.spark:SetSize(2,cast)
    s.powerHeight,s.castHeight=power,cast
    s.live=true
end

local function nativePower(b,s,a,r,g,v)
    if s.noPowerPool or not UnitPower or not UnitPowerMax or b.noPowerBar then return end
    if b.powerBlocked then
        if N.combat() then return end
        b.powerBlocked=nil
    end
    local ok,amount=pcall(UnitPower,s.unit)
    local maxOK,cap=pcall(UnitPowerMax,s.unit)
    if not ok or not maxOK or not issecretvalue then return end
    if not issecretvalue(cap) then
        if not N.num(cap) or cap<=0 or not issecretvalue(amount) then return end
    elseif s.guid:match("^Creature%-") and not s.unit:match("^boss%d+$")
        and not ask(UnitCanAttack,"player",s.unit) and not ask(UnitAffectingCombat,s.unit)
        and not ask(UnitPlayerControlled,s.unit) and not ask(UnitIsPlayer,s.unit)
        and ask(UnitClassification,s.unit)~="worldboss" and not ask(UnitIsBossMob,s.unit)
        and not ask(UnitIsUnit,s.unit,"pet") then

        return
    end
    if not a.gauge then
        local meter=ask(CreateFrame,"StatusBar",nil,b)
        if not meter and N.combat() then b.powerBlocked=true;return end
        if not meter or not meter.SetStatusBarTexture then b.noPowerBar=true;return end
        meter:Hide()
        meter:EnableMouse(false)
        a.gauge=meter

        a.passthrough=N.label(meter,"GameFontHighlightSmall")
        a.passthrough:SetJustifyH("CENTER")
        a.passthrough:Hide()
        a.statusOver=N.label(meter,"GameFontHighlightSmall")
        a.statusOver:SetJustifyH("RIGHT")
        a.statusOver:Hide()
    end
    if b.powerKey~=s.serial then
        b.powerKey=s.serial
        a.passthrough:ClearAllPoints()
        a.passthrough:SetAllPoints(a.amount)
        a.statusOver:ClearAllPoints()
        a.statusOver:SetAllPoints(a.status)
        a.gauge:ClearAllPoints()
        a.gauge:SetAllPoints(a.track)
    end
    barFont(a.passthrough,true)
    barColor(a.gauge,barTexture(true) or "Interface\\Buttons\\WHITE8X8",true,r,g,v)
    if not pcall(a.gauge.SetMinMaxValues,a.gauge,0,cap) or not pcall(a.gauge.SetValue,a.gauge,amount) then return end
    if not pcall(a.passthrough.SetFormattedText,a.passthrough,"%d / %d",amount,cap) then return end
    visible(a.track,true);visible(a.gauge,true);visible(a.passthrough,true)
    return true
end

local function fitAmount(b,a,native)
    local room=b.meterWidth
    local held=0
    local status=native and a.statusOver or a.status
    if status:IsShown() then
        held=math.min(math.ceil(room*.39),math.ceil(N.num(ask(status.GetStringWidth,status)) or 0))
    end
    local width=room
    if held>0 then
        local need=native and 88 or math.ceil(N.num(ask(a.amount.GetStringWidth,a.amount)) or 0)
        if need/2+held+6>room/2 then width=math.max(1,room-held-6) end
    end
    if a.amount.fitWidth~=width then
        a.amount.fitWidth=width
        a.amount:SetWidth(width)
    end
end
local function liveValues(b,s)
    if not s.live then return end
    local a=b.live
    local _,power,cast=thickness()
    if power~=s.powerHeight then
        a.track:SetHeight(power)
        s.powerHeight,s.powerWidth=power,nil
    end
    if cast~=s.castHeight then
        a.castTrack:SetHeight(cast)
        a.spark:SetHeight(cast)
        s.castHeight,s.castWidth=cast,nil
    end
    barFont(a.amount,true);barFont(a.status,true)
    local r,g,v=.35,.69,1
    local native=false
    if s.powerType==1 then r,g,v=1,.34,.27
    elseif s.powerType==3 then r,g,v=1,.89,.33
    elseif s.powerType==2 then r,g,v=1,.55,.29
    elseif not s.powerType or s.powerType==0 then r,g,v=N.palette("mana",r,g,v) end
    if s.ratio then
        if a.gauge then visible(a.gauge,false);visible(a.passthrough,false) end

        ink(a.amount,s.resource)
        visible(a.track,true)
        if s.ratio>0 then
            barColor(a.power,barTexture(true),false,r,g,v)
            local w=math.max(1,b.meterWidth*s.ratio)
            if w~=s.powerWidth then a.power:SetSize(w,power);s.powerWidth=w end
        end
        visible(a.power,s.ratio>0)
    elseif not N.prefs.hidePower and nativePower(b,s,a,r,g,v) then
        native=true
        visible(a.power,false);visible(a.amount,false)
    else
        if a.gauge then visible(a.gauge,false);visible(a.passthrough,false) end
        visible(a.power,false);visible(a.track,false)
        ink(a.amount,"")
    end
    local progress=not N.prefs.hideCast and N.num(s.castProgress)
    visible(a.castTrack,not N.prefs.hideCast and N.prefs.pinCastBar==true)
    local spark=progress and N.prefs.castSpark and progress>0 and progress<1
    if progress then
        local w=math.max(1,b.meterWidth*math.min(1,progress))
        if w~=s.castWidth then a.cast:SetSize(w,cast);s.castWidth=w end
        barColor(a.cast,barTexture(false),false,castColor(s.castState))
        if spark then barColor(a.spark,nil,false,N.palette("spark",1,.97,.82)) end
        visible(a.cast,true)
    else visible(a.cast,false) end
    visible(a.spark,spark)

    ink(a.status,native and "" or s.status or "",.98,.80,.46)
    if a.statusOver then
        barFont(a.statusOver,true)
        ink(a.statusOver,native and s.status or "",.98,.80,.46)
    end
    fitAmount(b,a,native)
    if s.effectList~=s.effects then
        s.effectList=s.effects
        local list=s.effects or {}
        local timed=#list>0 and timerSlot(b,1)
        local cols=s.auraCols
        local n=math.min(#list,cols*s.auraRows)
        if n<#list then
            n=n-cols+math.max(0,math.floor((b.meterWidth-44)/s.auraStep))
        end
        local extra=n<#list and ("+"..(#list-n)..(s.effectsClipped and "…" or "")) or ""
        if timed then for i=2,n do if not timerSlot(b,i) then break end end end
        if timed and not b.noTimers then
            clocks(b,s,n)
            clearTimers(b,n)
            s.effectText=extra
            if not b.effectRight then
                a.effects:SetJustifyH("RIGHT");a.effects:SetJustifyV("BOTTOM");b.effectRight=true
            end
        else
            clearTimers(b,0)
            if b.effectRight~=false then
                a.effects:SetJustifyH("LEFT");a.effects:SetJustifyV("TOP");b.effectRight=false
            end
            local parts={}
            for i=1,n do
                local entry=list[i]
                local count=entry.count and entry.count>1 and tostring(entry.count) or ""
                local marker=not entry.buff and "|cffff6f68!|r" or ""
                local gap=i==1 and "" or ((i-1)%cols==0 and "\n" or " ")
                parts[i]=gap..marker.."|T"..entry.icon..":"..s.auraSize..":"..s.auraSize.."|t"..count
            end
            s.effectText=table.concat(parts)..(extra~="" and (" "..extra) or "")
        end
    end
    ink(a.effects,s.effectText or "")
end

local footprints,nextFootprint={},0
local function bagFootprint(s,width,limit,screen)
    if not s.bagView or not s.place or not s.id or s.loading or not s.body or #s.body<3 then return end
    local style=s.opts.skin
    local scale=N.num(ask(UIParent.GetEffectiveScale,UIParent)) or 1
    local prefs=N.prefs
    local flags=(N.prefs.hideIcon and 1 or 0)+(N.prefs.hideOwned and 2 or 0)+(N.prefs.hidePrices and 4 or 0)
        +(N.prefs.hideItemLevel and 8 or 0)+(N.prefs.hideSource and 16 or 0)
    flags=flags+(N.prefs.iconSize or 15)*32+(N.prefs.iconSide=="right" and 2048 or 0)
        +(N.prefs.iconMode=="stack" and 4096 or N.prefs.iconMode=="smart" and 8192 or 0)
        +(N.prefs.iconGap or 4)*16384
    local shift=ask(IsShiftKeyDown)==true
    local rev,owned=N.fontRev(),N.fontsOwned()
    for i=1,#footprints do
        local f=footprints[i]
        if f.id==s.id and f.shift==shift and f.screen==screen and f.limit==limit and f.scale==scale
            and f.style==style and f.flags==flags and f.variant==s.variant and f.rev==rev and f.owned==owned
            and f.face==prefs.fontFace and f.outline==prefs.fontStyle and f.size==prefs.fontSize
            and f.padding==prefs.panelInset and f.titleDelta==prefs.titleDelta and f.smallDelta==prefs.smallDelta then
            return f
        end
    end
    if s.variant and #s.variant>512 then return end
    nextFootprint=nextFootprint%48+1
    local f=footprints[nextFootprint] or {}
    f.id,f.width,f.limit,f.scale,f.screen,f.shift=s.id,width,limit,scale,screen,shift
    f.style,f.flags,f.variant,f.height,f.rev,f.owned=style,flags,s.variant,nil,rev,owned
    f.face,f.outline,f.size,f.padding=prefs.fontFace,prefs.fontStyle,prefs.fontSize,prefs.panelInset
    f.titleDelta,f.smallDelta=prefs.titleDelta,prefs.smallDelta
    footprints[nextFootprint]=f
    return f
end
function N.forgetFootprint(s)
    if not s.bagView then return end
    for i=1,#footprints do
        if footprints[i].id==s.id then footprints[i].height=nil end
    end
end
local function providerAllowance(body,line,s)
    local extra,bag,gear=false,false,false
    for i=2,#body do
        local l,r=body[i][1],body[i][2]
        if l:find("BayzUI - ",1,true) or r:find("BayzUI - ",1,true) then extra=true end
        if l:find("BayzUI - Bags",1,true) or r:find("BayzUI - Bags",1,true) then bag=true end
        if l:find("BayzUI - Best Gear",1,true) or r:find("BayzUI - Best Gear",1,true) then gear=true end
    end
    if s.bagView and s.place and (s.dropLine or s.bagSection or _G.BayzUI_Bags) then

        return (not s.dropLine and extra and not (s.selectedFamilies and s.selectedFamilies[2])) and 30 or 0
    end
    if not extra then return 0 end
    return (bag and 0 or line)+(gear and 0 or line*2)
end
local faces={normal="GameFontNormal",chat="ChatFontNormal",quest="QuestFont"}
local fontFlags={none="",outline="OUTLINE",thick="THICKOUTLINE"}
local fontKinds={none="none",outline="outline",thick="heavy"}

local tipFonts={title="GameTooltipHeaderText",body="GameTooltipText",small="GameTooltipTextSmall"}
local function typeface(font,base,small,title)
    local p=N.prefs
    local key,adjust
    if N.fontsOwned() then
        key=small and tipFonts.small or title and tipFonts.title or tipFonts.body
        if not _G[key] then key=base end
        adjust=small and p.smallDelta or (title and p.titleDelta or 0)
    else
        key=faces[p.fontFace] or base
        adjust=small and p.smallDelta or p.fontSize+(title and p.titleDelta or 0)
    end
    local flags=fontFlags[p.fontStyle]
    local lib=(adjust~=0 or flags) and lookFonts()
    local made=lib and lib.Font(_G[key] and key or base,fontKinds[p.fontStyle] or "base",adjust)
    if made then
        font:SetFontObject(made)
        font.bzRed=nil
        return
    end
    font:SetFontObject(_G[key] or _G[base] or base)
    if adjust~=0 or flags then
        local file,height,old=ask(font.GetFont,font)
        if N.str(file) and N.num(height) then
            ask(font.SetFont,font,file,math.max(8,math.min(20,height+adjust)),flags or old or "")
        end
    end
    font.bzRed=nil
end
local function subjectTone(s,b,r,g,blue)
    local prefs=N.prefs
    s.ink={r,g,blue}
    local kindKey="edge_"..s.kind
    local q=s.quality and N.read(ITEM_QUALITY_COLORS,s.quality)
    if s.kind=="quest" and N.num(s.questLevel) then q=ask(GetQuestDifficultyColor,s.questLevel) end
    if palette[prefs[kindKey]] then b.accent={N.palette(kindKey,r,g,blue)}
    elseif s.linkTint then b.accent=s.linkTint
    elseif q and N.num(q.r) and N.num(q.g) and N.num(q.b) then b.accent={q.r,q.g,q.b}
    elseif s.special then b.accent=nil
    elseif s.kind=="item" then b.accent=s.ink
    elseif prefs[kindKey] and r+g+blue<2.90 then b.accent={N.readableColor(r,g,blue)}
    else b.accent=nil end
    s.tintedLink=s.special or (s.linkTint and true) or nil
end

local function selectHoverRows(s)
    local rows=s.hoverRows or {}
    s.hoverRows=rows
    if s.companionOnly then
        local owner=s.petOwnerText
        if owner then
            s.ownerRow=s.ownerRow or {T("주인","Owner"),"",rank=100}
            s.ownerRow[2]=owner
            rows[1]=s.ownerRow
        end
        for i=owner and 2 or 1,#rows do rows[i]=nil end
        return
    end
    local count=0
    if s.top then count=1;rows[1]=s.top end
    if s.next then count=2;rows[2]=s.next end
    if count==2 and (s.kind~="item" or s.special) then
        local limit=s.kind=="quest" and 6 or s.kind=="unit" and 5 or 4
        for i=1,s.used do
            local row=s.rows[i]
            if row.rank>0 and row~=s.top and row~=s.next then
                local j=count+1
                while j>3 and rows[j-1].rank<row.rank do
                    if j<=limit then rows[j]=rows[j-1] end
                    j=j-1
                end
                if j<=limit then rows[j]=row;count=math.min(limit,count+1) end
            end
        end
    end
    for i=count+1,#rows do rows[i]=nil end
end

local function span(font,text)
    if not text or text=="" then return 0 end
    font:SetText(text)
    return math.ceil(N.num(ask(font.GetUnboundedStringWidth or font.GetStringWidth,font)) or 0)
end
function N.textSpan(text)
    local probe=N.card.probe
    probe:SetWidth(0);probe:SetWordWrap(false)
    typeface(probe,"GameFontHighlight")
    local wide=span(probe,text)
    probe:SetWordWrap(true)
    return wide
end
local function fitWidth(s,b,body,compact,pet,figure,pad,icon,titleShift)
    local plain=s.kind=="text" or s.kind=="object" or s.kind=="minimap" or s.unitText
    local cap=compact and 304 or 327
    local low,high=220,cap
    if s.companionOnly then low,high=138,230
    elseif pet then low,high=230,compact and 254 or 270
    elseif s.kind=="unit" then
        if s.guid:match("^Player") then low,high=340,compact and 348 or 376
        else low,high=260,compact and 300 or 320 end
    elseif s.labelOnly then low=80
    elseif plain and not s.top then low=118
    elseif s.kind=="item" and (s.place or s.loading) then

        low=math.min(cap,286)
    end
    local probe=b.probe
    probe:SetWidth(0)
    probe:SetWordWrap(false)
    typeface(probe,"GameFontNormal",false,true)
    local side=(figure>0 and figure+2 or pad)+pad
    local title=body[1]
    local right=span(probe,title[2])
    if right>0 and s.faceBody then right=math.max(right,s.headerRightSpace or 0) end
    local need=span(probe,title[1])+(titleShift or 0)+icon+7+(right>0 and right+6 or 0)
    if s.otherName and s.otherName~=title[1] then need=need+span(probe,s.otherName)+17 end

    local top=high
    if title.broken and need+side>high then top=math.min(high+36,need+side) end
    if s.companionOnly then
        need=math.max(need,span(probe,s.petOwnerText)+span(probe,T("주인","Owner"))+18)
    elseif not s.labelOnly and need+side<high then
        typeface(probe,"GameFontHighlight")
        for i=2,math.min(28,#body) do
            local row=body[i]
            local left,right=span(probe,row[1]),span(probe,row[2])
            need=math.max(need,left+right+(right>0 and 13 or 7))
            if need+side>=high then break end
        end
        if need+side<high then
            for i=1,#s.hoverRows do
                local row=s.hoverRows[i]
                local left,right=span(probe,row[1]),span(probe,row[2])
                need=math.max(need,left+right+14,s.kind=="item" and 100+right or 0)
                if need+side>=high then break end
            end
        end
    end
    probe:SetWordWrap(true)
    return math.max(math.min(high,math.max(low,need+side)),top>high and top or 0)
end

local function keepTail(probe,text,width)
    local head,tail=text:match("^(.-)(%s%([^()|]*%))$")
    if not head then return end
    local lead=head:match("^|T[^|]*|t%s?") or ""
    local name=head:sub(#lead+1)
    if name:find("|",1,true) then return end
    tail="…"..tail
    local last=#name
    while last>0 do
        last=last-1
        while last>0 and name:byte(last+1)>=128 and name:byte(last+1)<192 do last=last-1 end
        local kept=name:sub(1,last):gsub("%s+$","")
        local try=lead..kept..tail
        if span(probe,try)<=width then return try end
    end
end

-- 정보 칸의 값이 한 줄에 다 들어가지 않으면 두 줄 자리를 준다
local function summaryTall(s,b,entry)
    if not entry or s.kind=="unit" or s.companionOnly or s.sectionsY then return false end
    local seen=s.tallText
    if not seen then seen={};s.tallText=seen end
    local key=entry[1].."\031"..entry[2]
    if seen[key]==nil then
        local probe=b.probe
        probe:SetWidth(0);probe:SetWordWrap(false)
        typeface(probe,"GameFontHighlight")
        seen[key]=span(probe,entry[2])+3>math.max(math.floor(s.room*.62),s.room-span(probe,entry[1])-10)
        probe:SetWordWrap(true)
    end
    return seen[key]
end
local function fitSummary(s,b,i,entry,x,y,h)
    local row=b.summary[i]
    local room=s.room
    x,y,h=x or row.fitX,y or row.fitY,h or row.fitH
    local right=s.companionOnly and math.max(1,room-(N.ko and 42 or 52)) or math.floor(room*.62)
    local shown
    if entry and not s.companionOnly then
        local probe=b.probe
        probe:SetWidth(0);probe:SetWordWrap(false)
        typeface(probe,"GameFontHighlight")
        local held=span(probe,entry[2])+3
        if held>right then
            local most=math.max(right,room-span(probe,entry[1])-10)
            if held>most and not (s.tallRows and s.tallRows[i]) then shown=keepTail(probe,entry[2],most-3) end
            right=math.min(held,most)
        end
        probe:SetWordWrap(true)
    end
    row.fitLabel,row.fitValue,row.shown=entry and entry[1] or nil,entry and entry[2] or nil,shown
    local tall=s.tallRows and s.tallRows[i] or false
    if row.fitRight~=right or row.fitX~=x or row.fitY~=y or row.fitH~=h or row.fitRoom~=room or row.fitTall~=tall then
        row.fitRight,row.fitX,row.fitY,row.fitH,row.fitRoom,row.fitTall=right,x,y,h,room,tall
        layout(row,b,x,y,room,h,right,false)
        if tall then row.right:SetWordWrap(true) end
    end
end

local function bodyGrowth()
    if N.fontsOwned() then
        local font=rawget(_G,tipFonts.body)
        local _,height=ask(font and font.GetFont,font)
        height=N.num(height)
        if height then return math.max(0,math.floor(height+.5)-12) end
    end
    return math.max(0,N.prefs.fontSize)
end
local function newLayout(s,b)
    local body=s.faceBody or s.body
    local theme=themes[s.opts.skin] or themes.base
    local compact=s.opts.skin=="compact"
    local pad,line=theme.pad+N.prefs.panelInset,theme.line+bodyGrowth()
    local isUnit=s.kind=="unit" and not s.companionOnly
    local pet=isUnit and not N.prefs.largePets and (s.petUnit or N.isPetUnit(s))
    s.petLayout=s.companionOnly or pet
    local flags=isUnit and N.api.db.unit[s.guid:match("^Player") and "player" or "npc"]
    local allowed=isUnit and N.prefs.model~=false and (not flags or flags.showModel~=false)
    local prefs=N.prefs
    local dim=prefs.iconSize or 15
    local onRight=prefs.iconSide=="right"
    local eligible=s.icon~=nil or s.kind=="item" or s.kind=="spell" or s.kind=="aura"
    s.hasIcon=not s.companionOnly and not prefs.hideIcon and eligible
    s.labelOnly=(s.kind=="object" or s.kind=="text" or s.kind=="minimap")
        and not s.mapPin and not s.special and not s.hasIcon and not s.otherName
        and #body==1 and body[1][2]=="" and (not s.top or s.top==s.idSummary) and not s.next
    s.noFooter=s.labelOnly or s.companionOnly
    b.noFooter=s.noFooter
    if pet then pad=math.max(6,pad-2) end
    if s.noFooter then
        pad=math.max(12,pad)
        N.releaseFigure()
    end
    local screen=UIParent:GetWidth()-18
    local figure=allowed and screen>=(pet and 230 or 260) and (pet and 64 or 92) or 0
    local borderEdge=compact and 2 or 3
    local borderThick=(prefs.edgeSize and prefs.edgeSize>0) and prefs.edgeSize or theme.edge
    local borderInset=borderEdge+borderThick
    local chamferCut=compact and 10 or 14
    local titleMinLeft=chamferCut+borderThick+2
    local baseLeft=figure>0 and figure+2 or pad
    local titleLeft=figure>0 and baseLeft or math.max(baseLeft,titleMinLeft)
    local titleShift=titleLeft-baseLeft
    local icon=s.hasIcon and dim+(prefs.iconGap or 4) or 0
    local width=math.min(fitWidth(s,b,body,compact,pet,figure,pad,icon,titleShift),screen)
    local maxHeight=UIParent:GetHeight()*.76
    local remembered=bagFootprint(s,width,maxHeight,screen)
    if remembered then width=remembered.width end
    local left=baseLeft
    local room=width-pad-left
    local titleRoom=math.max(1,width-pad-titleLeft)
    local titleTopMin=borderInset+3
    local banner=(compact or pet) and 23 or 25
    local y=pad
    s.figure,s.live=nil,nil
    s.plan={}
    if s.hasIcon then banner=math.max(banner,dim+titleTopMin+5) end
    local reserved=2
    if s.kind~="item" and s.kind~="unit" and s.kind~="quest" and s.kind~="spell" and s.kind~="aura" then reserved=s.next and 2 or s.top and 1 or 0 end
    reserved=math.max(reserved,#s.hoverRows)

    if s.kind=="petaction" then
        reserved=math.max(reserved,(s.petCharges and s.petAuto) and 3 or 2)
    end
    if s.kind=="spellcell" then reserved=0 end
    if s.kind=="object" or s.kind=="minimap" then reserved=s.top and 1 or 0 end
    if pet then reserved=(s.next and s.next.rank>=50) and 2 or 1 end
    if s.labelOnly then reserved=0 elseif s.companionOnly then reserved=1 end
    if not N.linesEnabled() then reserved=0 end
    local blocks=0
    s.sectionsY,s.tallText,s.tallRows=nil,nil,nil
    s.room=room
    if s.kind=="item" and not s.special and #body>1 and N.prepareItemRows and N.linesEnabled() then
        blocks=N.prepareItemRows(s,math.min(178,maxHeight*.33)) or 0
        if blocks>0 then reserved=0 end
    end
    local locked=remembered and remembered.height
    if locked then
        maxHeight=locked+1

        if blocks>60 then blocks=60 end
    end
    s.left,s.room=left,room
    s.reserved=reserved
    local extra,taller=0,0
    if reserved>0 and not locked then
        s.tallRows={}
        for i=1,reserved do
            if summaryTall(s,b,s.hoverRows[i]) then s.tallRows[i]=true;taller=taller+line-1 end
        end
    end
    if isUnit and (UnitPower or UnitCastingInfo or (C_UnitAuras and C_UnitAuras.GetAuraDataByIndex)) then
        local size=math.max(12,math.min(28,math.floor(N.num(prefs.auraSize) or 17)))
        local gap=math.max(0,math.min(8,math.floor(N.num(prefs.auraGap) or 2)))
        local rows=math.max(1,math.min(3,math.floor(N.num(prefs.auraRows) or 1)))
        local step=size+gap+10
        local space=maxHeight-banner-64-reserved*(line+1)
        while rows>1 and size+4+(rows-1)*(size+gap+2)>space do rows=rows-1 end
        s.auraRows,s.auraSize,s.auraGap=rows,size,gap
        s.auraStep,s.auraCols=step,math.max(1,math.floor(room/step))
        s.auraHeight=size+4+(rows-1)*(size+gap+2)
        s.auraOffset=(pet and 23 or 25)+(prefs.auraOffset or 0)
        extra=s.auraOffset+s.auraHeight
    end
    local footer=extra+blocks+taller+21+reserved*(line+1)+(reserved>0 and 7 or 0)+(isUnit and 12 or 0)
    local r,g,blue,rr,rg,rb,class=tint(s)
    b.reactionFill=nil
    if s.kind=="unit" then toneUnit(s,b,r,g,blue,rr,rg,rb,class)
    else
        subjectTone(s,b,r,g,blue)
    end
    typeface(b.hint,"GameFontNormalSmall",true)
    typeface(b.otherName,"GameFontHighlightSmall",true)
    b.otherName:Hide()
    for i=1,math.min(28,#body) do
        local src=body[i]
        local title=i==1
        local rowLeft=title and titleLeft or left
        local rowRoom=title and titleRoom or room
        local icon=(title and s.hasIcon) and dim+(prefs.iconGap or 4) or 0
        local start=onRight and 0 or icon
        local onlyRight=src[1]=="" and src[2]~=""
        local right=onlyRight and (rowRoom-icon) or (src[2]~="" and math.floor(rowRoom*.40) or 0)
        if title and s.faceBody and right>0 then
            right=s.headerRightSpace and math.min(s.headerRightSpace,rowRoom*.58) or math.min(pet and 80 or 114,rowRoom*.48)
        end
        if src.gear then right=math.min(116,rowRoom*.44) end
        local probe=b.probe
        local style=title and "GameFontNormal" or "GameFontHighlight"
        local broken
        if title and src.broken and right>0 then

            probe:SetWidth(0);probe:SetWordWrap(false)
            typeface(probe,"GameFontHighlight",false,true)
            local held=span(probe,src[2])+4
            typeface(probe,style,false,true)
            local need,free=span(probe,src[1]),rowRoom-icon-7
            if need>free-right then right=math.max(math.min(right,held),math.min(right,free-need)) end
            if need>free-right then broken=src.broken end
            probe:SetWordWrap(true)
        end
        typeface(probe,style,false,title)
        probe:SetWidth(onlyRight and right or math.max(1,rowRoom-icon-right-7))
        probe:SetText(onlyRight and src[2] or broken or src[1])
        local minLine=actionLine(src[1]) and math.max(34,line*2) or line
        local h=math.max(minLine,math.min(s.labelOnly and maxHeight-16 or 4*line,math.ceil(N.num(ask(probe.GetStringHeight,probe)) or 0)+1),title and 17 or 0)
        if src.fixed then h=math.max(19,line+3) end
        if i>1 and y+h+footer>maxHeight then break end
        local row=b.pool[i]
        if not row then row=makeRow(b);b.pool[i]=row end
        typeface(row.left,style,false,title)
        typeface(row.right,"GameFontHighlight",false,title)
        if title then
            banner=math.max(banner,h+titleTopMin+(pet and 3 or 4))
            local usableTop=borderInset+2
            local usableH=math.max(h,banner-usableTop-3)
            y=math.max(usableTop,usableTop+math.floor((usableH-h)/2))
            if s.noFooter then y=math.max(titleTopMin,pad-4);banner=y+h end
            if s.otherName and s.otherName~="" and right==0 and s.otherName~=src[1] then
                local used=math.ceil(N.num(ask(probe.GetStringWidth,probe)) or rowRoom)+5
                local available=rowRoom-icon-used
                b.otherName:SetText("("..s.otherName..")")
                b.otherName:SetWidth(0)
                if (N.num(ask(b.otherName.GetStringWidth,b.otherName)) or rowRoom)<=available then
                    N.placeText(b.otherName,b,rowLeft+start+used,y+1,available,h,false)
                    b.otherName:SetTextColor(.74,.81,.86)
                    b.otherName:Show()
                end
            end
        end

        local middle=isUnit and (title or src.fixed) and "MIDDLE" or "TOP"
        if row.middle~=middle then
            row.left:SetJustifyV(middle);row.right:SetJustifyV(middle);row.middle=middle
        end
        layout(row,b,rowLeft+start,y,rowRoom-icon,h,right,true)
        s.plan[i]={height=h,right=right,onlyRight=onlyRight,y=y,broken=broken,line=line,
            measured=onlyRight and src[2] or src[1],textWidth=onlyRight and right or math.max(1,rowRoom-icon-right-7)}
        y=title and (banner+2) or y+h
    end
    for i=#s.plan+1,#b.pool do paint(b.pool[i]) end
    b.icon:ClearAllPoints()
    local iconMinY=borderInset+2
    local iconMaxY=math.max(iconMinY,banner-dim-3)
    local startY=prefs.iconAnchorY=="top" and iconMinY or prefs.iconAnchorY=="bottom" and iconMaxY or iconMinY+math.floor((math.max(dim,banner-iconMinY-3)-dim)/2)
    local offset=math.max(iconMinY,math.min(iconMaxY,startY+(prefs.iconY or 0)))
    local iconX=onRight and (titleLeft+titleRoom-dim) or titleLeft
    b.icon:SetPoint("TOPLEFT",b,"TOPLEFT",iconX,-offset)
    b.icon:SetSize(dim,dim)
    N.placeText(b.quantity,b,math.max(1,iconX+dim-32),offset+dim-11,32,13,false)

    if s.hasIcon then
        slab(b.socket,b,iconX-1,offset-1,dim+2,dim+2,r,g,blue,.7)
    else b.socket:Hide() end
    b.rule:Hide()
    if remembered and not locked then
        local allowance=providerAllowance(body,line,s)
        locked=math.min(math.floor(maxHeight),y+20+reserved*(line+1)+(reserved>0 and 6 or 0)+blocks+taller+allowance)
        locked=math.max(locked,y+20+blocks)
        remembered.height=locked
    end
    if blocks>0 then
        if locked then
            blocks=math.min(178,math.max(0,locked-y-20))
            s.sectionHeight=blocks
        end
        s.sectionsY=y;y=y+blocks
    end
    if reserved>0 then
        if not s.noFooter then
            y=y+2
            slab(b.rule,b,left,y,room,1,.62,.72,.77,.48)
            y=y+4
        end
        for i=1,reserved do
            b.summary[i]=b.summary[i] or makeRow(b)

            b.summary[i].left.bzRed,b.summary[i].right.bzRed=nil,nil
            b.summary[i].left.bzText,b.summary[i].right.bzText=nil,nil
            b.summary[i].fitRight=nil
            local h=s.tallRows and s.tallRows[i] and line*2 or line+1
            fitSummary(s,b,i,s.hoverRows[i],left,y,h)
            y=y+h
        end
    end
    y=y+extra
    local strip=s.noFooter and 0 or pet and 16 or 18
    if isUnit then y=math.max(y+12,pet and 82 or compact and 96 or 110) end
    s.width,s.height=width,locked or y+strip+(s.noFooter and math.max(6,pad-5) or 2)
    b.banner,b.bottomBand=banner,strip
    b.bandStart=figure>0 and figure-6 or nil
    N.shape(b,width,s.height,s.opts.skin)
    N.placeText(b.hint,b,left,s.height-strip,room-85,15)
    N.placeText(b.signature,b,left+room-85,s.height-strip+1,79,14)
    ink(b.signature,s.noFooter and "" or "BayzUI - Tooltip",.65,.69,.72)
    visible(b.hint,not s.noFooter)
    b.hint:SetTextColor(.76,.82,.84)
    b.rail:Hide()
    b.watermark:Hide()
    if isUnit then
        local faction=ask(UnitFactionGroup,s.unit)
        if faction=="Alliance" or faction=="Horde" then
            local size=math.min(88,room*.46,s.height-banner-strip)
            b.watermark:ClearAllPoints()
            b.watermark:SetPoint("TOPRIGHT",b,"TOPRIGHT",-pad,-banner-2)
            b.watermark:SetSize(size,size)
            b.watermark:SetTexture(media.."Watermark"..faction)
            b.watermark:Show()
        end
    end
    b.meter:ClearAllPoints()

    s.healthY=s.height-strip-extra-11
    liveLayout(b,s,left,s.healthY+9,room,extra>0)
    b.meter:SetPoint("TOPLEFT",b,"TOPLEFT",left,-s.healthY)
    N.placeText(b.healthValue,b,left,s.healthY-2,room,14)
    b.meterWidth=room
    if figure>0 then
        s.figure=figure
        s.figureX=2
        s.figureH=s.height-5
        local x=s.figureX
        slab(b.stage,b,x+3,17,figure-11,s.figureH-17,.03,.05,.07,.45)
        slab(b.rim,b,x+figure-9,5,1,s.figureH-5,.32,.45,.52,.6)
        b.underlight:Hide()
        local d=math.min(figure-14,s.figureH-14)
        b.portrait:ClearAllPoints()
        b.portrait:SetSize(d,d)
        b.portrait:SetPoint("TOPLEFT",b,"TOPLEFT",x+(figure-8-d)*.5,-3-(s.figureH-d)*.5)
    else
        b.stage:Hide();b.rim:Hide();b.underlight:Hide()
    end
end
local function clamp(x,m) return math.max(4,math.min(x,m-4)) end
function N.position(s,force)
    local x,y
    if not s.width then return end

    if not s.positionRule and not s.gameFallback then s.commonMode=s.opts.position end
    local rule=N.anchorRule(s)
    local mode=rule and rule.position or s.commonMode

    s.gameFallback=mode=="game" and (s.dungeonHover or not s.tip) or nil
    if s.gameFallback then mode="cursor" end
    local point=rule and rule.point
    if mode~=s.opts.position or s.positionRule~=rule or s.positionPoint~=point then
        s.opts.position,s.positionRule,s.positionPoint=mode,rule,point
        s.side,s.above,s.mx,s.my=nil,nil,nil,nil
        s.fx,s.fy,s.anchorX,s.anchorY=nil,nil,nil,nil
        force=true
    end
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local px,py
    if mode=="parent" or (point and mode~="game") then
        x,y,px,py=N.explicitAnchor(s,rule,w,h)
    end
    if x and y then
        if px and s.dx==0 and x>=px then x=math.ceil(x) end
        if py and s.dy==0 and y>=py then y=math.ceil(y) end
        if not force and s.anchorX==x and s.anchorY==y and s.vw==w and s.vh==h then return end
        s.anchorX,s.anchorY,s.vw,s.vh=x,y,w,h
    elseif s.opts.position=="fixed" then
        local fx=rule and (rule.x or .7) or N.prefs.x or .7
        local fy=rule and (rule.y or .2) or N.prefs.y or .2
        if not force and s.fx==fx and s.fy==fy and s.vw==w and s.vh==h then return end
        s.fx,s.fy,s.vw,s.vh=fx,fy,w,h
        x,y=fx*w,fy*h
    elseif s.opts.position=="game" then
        if not force and s.vw==w and s.vh==h then
            local kind=not s.parked and N.str(ask(s.tip.GetAnchorType,s.tip))
            if kind~="ANCHOR_CURSOR" and kind~="ANCHOR_CURSOR_RIGHT" and kind~="ANCHOR_CURSOR_LEFT" then return end
        end
        s.vw,s.vh=w,h
        local scale=N.num(ask(UIParent.GetEffectiveScale,UIParent))
        local unit=N.num(ask(s.tip.GetEffectiveScale,s.tip))
        local ratio=scale and scale>0 and unit and unit>0 and unit/scale or 1
        x,y=N.num(ask(s.tip.GetLeft,s.tip)),N.num(ask(s.tip.GetTop,s.tip))
        if x and y then x,y=x*ratio,y*ratio-s.height
        else x,y=s.x or 30,s.y or h-10-s.height end
    else
        local a,b=ask(GetCursorPosition)
        local scale=N.num(UIParent:GetEffectiveScale()) or 1
        if scale<=0 then return end
        local dx,dy=rule and rule.offsetX or N.prefs.offsetX,rule and rule.offsetY or N.prefs.offsetY
        local px,py=s.mx or w*.5,s.my or h*.5
        if N.num(a) and N.num(b) then px,py=a/scale,b/scale end
        if not force and s.mx==px and s.my==py and s.dx==dx and s.dy==dy and s.vw==w and s.vh==h then return end
        s.mx,s.my,s.dx,s.dy,s.vw,s.vh=px,py,dx,dy,w,h
        if not s.side then
            local reserve=s.place and (N.prefs.compare or ask(IsShiftKeyDown)) and 366 or 0
            s.side=(px+s.width+dx+4+reserve<w or px<s.width+dx+4+reserve and px<w*.5) and 1 or -1
            s.above=(py+s.height+dy+4<h)
        end
        x=s.side==1 and px+dx or px-s.width-dx
        y=s.above and py+dy or py-s.height-dy

        if x<4 and px+s.width+dx+4<w then s.side=1;x=px+dx
        elseif x+s.width>w-4 and px>s.width+dx+4 then s.side=-1;x=px-s.width-dx end
        if y<4 and py+s.height+dy+4<h then s.above=true;y=py+dy
        elseif y+s.height>h-4 and py>s.height+dy+4 then s.above=false;y=py-s.height-dy end

        if dx==0 and x>=px then x=math.ceil(x) end
        if dy==0 and y>=py then y=math.ceil(y) end
    end
    x,y=math.floor(clamp(x,w-s.width)),math.floor(clamp(y,h-s.height))
    local shadow=math.min(y,N.card.shadowDepth)
    if N.card.shadowVisible~=shadow then
        N.card.shadowVisible=shadow
        N.card.under:SetHeight(shadow)
    end
    if s.x~=x or s.y~=y then
        N.card:ClearAllPoints()
        N.card:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x,y)
        s.x,s.y=x,y
    end
    if s.compare then N.positionCompare(s) end
end
local function urgent(l)
    return actionLine(l) or l:find("필요",1,true) or l:find("Requires",1,true)
end

local function displayHealth(b,s)
    if s.kind~="unit" or s.companionOnly or N.prefs.hideHealth or N.num(s.vital) or not UnitHealthMax or not UnitHealth then
        if b.healthBar then visible(b.healthBar,false);visible(b.healthText,false) end
        return
    end
    if b.noBar then return end
    if b.healthBlocked then
        if N.combat() then return end
        b.healthBlocked=nil
    end
    local gotHP,value=pcall(UnitHealth,s.unit)
    local gotMax,limit=pcall(UnitHealthMax,s.unit)
    if not gotHP or not gotMax or (not (issecretvalue and issecretvalue(value)) and not N.num(value))
        or (not (issecretvalue and issecretvalue(limit)) and (not N.num(limit) or limit<=0)) then
        if b.healthBar then visible(b.healthBar,false);visible(b.healthText,false) end
        return
    end
    if not b.healthBar then
        local bar=ask(CreateFrame,"StatusBar",nil,b)
        if not bar and N.combat() then b.healthBlocked=true;return end
        if not bar or not bar.SetStatusBarTexture then b.noBar=true;return end
        bar:Hide()
        bar:EnableMouse(false)
        b.healthBar=bar
        b.healthText=N.label(bar,"GameFontHighlightSmall")
        b.healthText:SetJustifyH("CENTER")
    end
    local bar=b.healthBar
    local pad=s.left
    local height=thickness()
    if b.hpKey~=s.serial or b.hpHeight~=height then
        b.hpKey,b.hpHeight=s.serial,height
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT",b,"TOPLEFT",pad,-s.healthY)
        bar:SetSize(b.meterWidth,height)
        N.placeText(b.healthText,b,pad,s.healthY-2,b.meterWidth,14,false)
    end
    barFont(b.healthText,true)
    barColor(bar,barTexture(true),true,healthColor(s,false))
    if not pcall(bar.SetMinMaxValues,bar,0,limit) or not pcall(bar.SetValue,bar,value) then
        visible(bar,false);visible(b.healthText,false);return
    end
    visible(bar,true)
    visible(b.healthText,pcall(b.healthText.SetFormattedText,b.healthText,"%d / %d",value,limit))
end
function N.syncHint(s)
    if s~=N.active or not N.card or not s.standardHint then return end
    local note=s.noSpace and T("상세 비교   /bzt detail","Detailed comparison   /bzt detail") or s.standardHint
    local hint=N.card.hint
    if N.public(hint:GetText())~=note then hint:SetText(note) end
end
-- A use effect or price line can arrive after the card was laid out and land in a one-line slot.
-- Returns true when a changed row no longer fits the height it was given.
local function outgrown(s,b,body)
    if s.kind=="unit" or s.companionOnly then return false end
    if s.kind~="item" and #body>s.planned then return true end
    if s.kind=="item" and s.plan then
        -- A line an addon added after the card was laid out: it must not land in the slot of the right-hand signature
        -- (shown at the wrong side, or dropped with the lines after it).
        for i=2,math.min(#s.plan,#body) do
            if s.plan[i].onlyRight and body[i][1]~="" then return true end
        end
    end
    if s.sectionsY then
        if N.factsGrew(s) then return true end
    elseif s.tallRows and s.kind~="item" then
        for i=1,s.reserved do
            if not s.tallRows[i] and summaryTall(s,b,s.hoverRows[i]) then return true end
        end
    end
    local probe=b.probe
    for i=2,math.min(#s.plan,#body) do
        local fmt,row=s.plan[i],body[i]
        local text=fmt.onlyRight and row[1]=="" and row[2] or row[1]
        if text~="" and fmt.measured~=text then
            fmt.measured=text
            typeface(probe,"GameFontHighlight",false,false)
            probe:SetWidth(fmt.textWidth)
            probe:SetText(text)
            local need=math.min(4*fmt.line,math.ceil(N.num(ask(probe.GetStringHeight,probe)) or 0))
            if need>fmt.height then return true end
        end
    end
    return false
end
function N.draw(s)
    bindRefont()
    local body=s.faceBody or s.body
    local b=N.card
    if not b then b=makeCard(); N.card=b end
    selectHoverRows(s)

    local fRev=N.fontRev()
    if s.plan and s.fontRev~=fRev then s.plan=nil end
    if s.plan and s.draft and #body>1 and not s.loading and not s.borrowedTitle then
        s.plan,s.draft=nil,false
    end
    if s.plan and outgrown(s,b,body) then
        s.plan=nil
        N.forgetFootprint(s)
    end
    if not s.plan then
        local draft=s.draft==nil and s.kind=="item" and not s.special and #body<=1
            and (s.loading==true or s.borrowedTitle==true or s.quality==nil)
        newLayout(s,b);s.planned=#body;N.position(s,true)
        s.draft=draft
        s.fontRev=fRev
    elseif s.kind=="unit" then

        if toneUnit(s,b,tint(s)) then N.shape(b,s.width,s.height,s.opts.skin) end
    elseif s.special or s.linkTint or s.tintedLink or s.kind=="item" then

        local old=b.accent or accent
        subjectTone(s,b,tint(s))
        local now=b.accent or accent
        if old[1]~=now[1] or old[2]~=now[2] or old[3]~=now[3] then
            N.shape(b,s.width,s.height,s.opts.skin)
        end
    end
    local n=#s.plan
    if s.bagView then s.dropY,s.stockY=nil,nil end
    local overflow=#body>n or s.moreBagLines
    local important
    if overflow then
        for i=n+1,#body do if urgent(body[i][1]) then important=body[i];break end end
    end
    for i=1,n do
        local r=body[i]
        if i==n and n>1 and important and (not r or not urgent(r[1])) then r=important end
        if r then
            local fmt=s.plan[i]
            if s.bagView then
                if r[1]:find("드롭:",1,true) or r[1]:find("Drop:",1,true) then s.dropY=fmt.y end
            end
            if fmt.onlyRight and r[1]~="" then
                r={"",r[1]..(r[2]~="" and "   "..r[2] or ""),nil,nil,nil,r[3],r[4],r[5]}
            elseif r[2]~="" and fmt.right==0 then
                r={r[1].."   "..r[2],"",r[3],r[4],r[5]}
            end
            if i==1 and fmt.broken then
                s.splitTitle=s.splitTitle or {}
                s.splitTitle[1]=fmt.broken
                for k=2,8 do s.splitTitle[k]=r[k] end
                r=s.splitTitle
            end
            if i==1 and s.kind=="unit" and r[1]:find("|c",1,true) then
                if s.tintedTitle~=r[1] then
                    s.tintedTitle=r[1]
                    s.unitTitle=s.unitTitle or {}
                    s.unitTitle[1]=r[1]:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
                end
                for k=2,8 do s.unitTitle[k]=r[k] end
                r=s.unitTitle
            end
            paint(b.pool[i],r,i==1 and s.ink)
            local painted=b.pool[i]
            if ask(painted.left.IsTruncated,painted.left) or ask(painted.right.IsTruncated,painted.right) then overflow=true end
        else paint(b.pool[i]) end
    end
    local iconMode=N.prefs.iconMode
    local showIcon=s.hasIcon and not N.prefs.hideIcon and (iconMode=="stack" and s.iconCount~=nil or iconMode=="smart" and
        (s.iconCount~=nil or (s.icon~=nil and not (s.body[1] and s.body[1][1]:find("|T",1,true))))
        or (iconMode~="stack" and iconMode~="smart"))
    if showIcon then
        local icon=N.public(s.icon) or 134400
        if b.iconID~=icon then b.icon:SetTexture(icon);b.iconID=icon end
    end
    visible(b.icon,showIcon)
    visible(b.socket,showIcon and not N.prefs.noIconBorder)
    local count=showIcon and not N.prefs.noIconCount and s.iconCount
    ink(b.quantity,count and tostring(count) or "",1,1,1)
    local speedShown=false
    for i=s.sectionsY and 3 or 1,#b.summary do
        local row=b.summary[i]
        local entry=s.hoverRows[i]
        if important and n==1 and i==1 and s.reserved>0 then
            ink(row.left,T("효과","Effect"),.69,.78,.84)
            ink(row.right,important[1])
        elseif important and n==1 and i==2 and s.top and s.reserved>=2 then
            ink(row.left,s.top[1],.69,.78,.84)
            ink(row.right,s.top[2],unpack(accent))
        elseif overflow and n==1 and body[2] and not important and i==2 and s.reserved>=2 and not (entry and entry.rank>=70) then
            local extra=body[2]
            local text=extra[1]..(extra[2]~="" and "  "..extra[2] or "")
            ink(row.left,T("원문","Info"),.69,.78,.84)
            ink(row.right,text)
        elseif entry and i<=s.reserved then
            if s.speedText and entry[1]==T("이동 속도","Speed") then speedShown=true end
            if row.fitValue~=entry[2] or row.fitLabel~=entry[1] then fitSummary(s,b,i,entry) end
            ink(row.left,entry[1],.69,.78,.84)
            ink(row.right,row.shown or entry[2],unpack(accent))
        else paint(row) end
    end
    if N.paintItemRows and (s.sectionsY or b.sectionSerial) then
        N.paintItemRows(b,s,s.left,s.sectionsY,s.room)
    end
    local vital=not s.companionOnly and not N.prefs.hideHealth and N.num(s.vital)
    if vital then
        local height=thickness()
        if not b.rail:IsShown() or s.healthHeight~=height then
            slab(b.rail,b,s.left,s.healthY,b.meterWidth,height,.2,.29,.29,.85)
            s.healthHeight,s.healthWidth=height,nil
        end
        local threshold=math.min(100,N.num(N.prefs.lowHealthPct) or 30)
        local warning=threshold>0 and vital<=threshold/100
        barColor(b.meter,barTexture(true),false,healthColor(s,warning))
        if vital>0 then
            local w=b.meterWidth*vital
            if w~=s.healthWidth then b.meter:SetSize(w,height);s.healthWidth=w end
        end
        visible(b.meter,vital>0)
        barFont(b.healthValue,true)
        ink(b.healthValue,s.healthString or "")
    else visible(b.meter,false);visible(b.rail,false);visible(b.healthValue,false) end
    local note=""
    if s.speedText and not speedShown then
        note=T("이동 ","Speed ")..s.speedText
    elseif not s.noFooter and not s.special and N.prefs.showIDs~=false and N.num(s.id) and s.id>0
        and (s.sectionsY or (s.kind~="unit" and s.top and s.top~=s.idSummary and s.next and s.next~=s.idSummary)) then
        note="ID: "..s.id
    end
    if s.place and not N.prefs.compare and not s.special then
        note=note..(note~="" and "   " or "")..T("Shift  착용 비교","Shift  Compare")
    end
    s.standardHint=note
    N.syncHint(s)
    if not b:IsShown() then b:Show() end
    liveValues(b,s)
    displayHealth(b,s)
    displayFigure(b,s)
    N.api.metrics.paints=N.api.metrics.paints+1
end
