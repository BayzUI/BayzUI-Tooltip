clock,frames,post,callbacks,owner=0,{},{},{},{}
gamepadEnabled=true
C_GamePad={IsEnabled=function() return gamepadEnabled end}
local focusedEdit
function GetCurrentKeyBoardFocus() return focusedEdit end
function EditBoxHasFocus() return focusedEdit~=nil end
function GetTime() return clock end
function GetServerTime() return 1797000000+math.floor(clock) end
function GetLocale() return "koKR" end
function IsShiftKeyDown() return shift or false end
function IsAltKeyDown() return alt or false end
function InCombatLockdown() return fighting or false end
function GetCursorPosition() return mx or 600,my or 450 end
function issecretvalue(x) return rawequal(x,secret) end
secret=setmetatable({},{__tostring=function() error("secret") end,__concat=function()error("secret")end})
SlashCmdList={}
local methods={}
local function nothing() end
for name in ("SetFrameStrata SetFrameLevel SetClampedToScreen SetMovable SetToplevel SetColorTexture SetTexture SetTexCoord SetAlphaGradient SetTextColor SetJustifyH SetJustifyV SetWordWrap SetNonSpaceWrap SetFontObject SetAllPoints SetNormalFontObject SetHighlightTexture SetVertexColor EnableMouseWheel RegisterForDrag StartMoving StopMovingOrSizing SetUserPlaced RegisterForClicks SetScriptFake SetUnit ClearModel SetPortraitZoom SetScaleFake SetDrawLayer SetHitRectInsets SetMotionScriptsWhileDisabled SetSpacing SetBlendMode SetShadowOffset SetShadowColor SetMaxLetters SetAutoFocus SetIgnoreParentScale SetIgnoreParentAlpha SetTextInsets SetHyperlinksEnabled CopyFontObject"):gmatch("%S+") do methods[name]=nothing end
function methods:SetScript(k,fn) self.script[k]=fn end
function methods:HasScript(k) return true end
function methods:HookScript(k,fn) self.script[k]=fn end
function methods:RegisterEvent(k) self.events[k]=true end
function methods:UnregisterEvent(k) self.events[k]=nil end
function methods:UnregisterAllEvents() self.events={} end
function methods:EnableMouse(b) self.mouse=b end
function methods:EnableGamePadButton(b) self.pad=b end
function methods:SetPropagateKeyboardInput(b) self.propagate=b end
function methods:Enable() self.disabled=false end
function methods:Disable() self.disabled=true end
function methods:SetEnabled(b) self.disabled=not b end
function methods:IsEnabled() return not self.disabled end
function methods:SetShown(b) if b then self:Show() else self:Hide() end end
function methods:Raise() self.raised=(self.raised or 0)+1 end
function methods:GetScale() return self.scale or 1 end
function methods:SetScale(s) self.scale=s end
function methods:SetFocus()
 local prev=focusedEdit
 if prev and prev~=self then focusedEdit=nil;prev:dispatch("OnEditFocusLost") end
 focusedEdit=self
 self:dispatch("OnEditFocusGained")
end
function methods:ClearFocus()
 if focusedEdit==self then focusedEdit=nil;self:dispatch("OnEditFocusLost") end
end
function methods:HasFocus() return focusedEdit==self end
function methods:HighlightText() self.selection=self:GetText() end
function methods:GetFont()
 local o=self.fontObj
 return self.fontPath or (o and (o.fontPath or o.font)) or "Fonts\\FRIZQT__.TTF",
  self.fontSize or (o and o.fontSize) or 12,
  self.fontFlags or (o and (o.fontFlags or o.flags)) or ""
end
function methods:SetFont(p,sz,fl) self.fontPath,self.fontSize,self.fontFlags=p,sz,fl end
function methods:GetFontObject() return self.fontObj end
function methods:SetFontObject(o)
 self.fontObj=o
 if type(o)=="table" then
  if o.fontPath or o.font then self.fontPath,self.font=o.fontPath or o.font,o.fontPath or o.font end
  if o.fontSize then self.fontSize=o.fontSize end
  if o.fontFlags or o.flags then self.fontFlags,self.flags=o.fontFlags or o.flags,o.fontFlags or o.flags end
 end
end
function methods:SetColorTexture(r,g,b,a) self.r,self.g,self.b,self.opacity=r,g,b,a end
function methods:GetRect() return self:GetLeft(),self:GetBottom(),self:GetWidth(),self:GetHeight() end
function methods:GetPoint() return self.point or "CENTER",self.rel or UIParent,self.relPoint or "CENTER",self.x or 0,self.y or 0 end
function methods:GetCenter() return self:GetLeft()+self:GetWidth()*.5,self:GetBottom()+self:GetHeight()*.5 end
function methods:dispatch(k,...) if self.script[k] then self.script[k](self,...) end end
function methods:Hide() if self.on then self.on=false;self.hides=(self.hides or 0)+1;self:dispatch("OnHide") end end
function methods:Show() if not self.on then self.on=true;self.shows=(self.shows or 0)+1;self:dispatch("OnShow") end end
function methods:IsShown() return self.on end
function methods:IsVisible() return self.on end
function methods:IsProtected() return self.protected or false end
function methods:IsForbidden() return self.blocked or false end
function methods:GetAlpha() return self.alpha or 1 end
function methods:SetAlpha(a) assert(not self.protected); self.alpha=a end
function methods:GetOwner() return self.owner end
function methods:SetOwner(o) self.owner=o end
function methods:SetSize(a,b) self.width,self.height=a,b;self.sizes=(self.sizes or 0)+1 end
function methods:SetWidth(a) self.width=a end
function methods:SetHeight(h) self.height=h end
function methods:GetWidth() return self.width or 300 end
function methods:GetHeight() return self.height or 100 end
function methods:GetEffectiveScale() return 1 end
function methods:GetLeft() return self.x or 125 end
function methods:GetBottom() return self.y or 240 end
function methods:GetTop() return self:GetBottom()+self:GetHeight() end
function methods:GetRight() return self:GetLeft()+self:GetWidth() end
function methods:SetPoint(p,ref,q,x,y)
 if type(ref)=="number" then x,y,ref,q=ref,q,self.parent or UIParent,p end
 self.point,self.rel,self.relPoint,self.x,self.y=p,ref,q,x,y;self.points=(self.points or 0)+1
end
function methods:ClearAllPoints() self.point,self.rel,self.relPoint,self.x,self.y=nil,nil,nil,nil,nil end
function methods:SetText(v) self.text=v end
function methods:GetText() return self.text end
function methods:GetStringWidth() return #(self.text or "")*6 end
function methods:GetStringHeight()
 local n=0
 for l in ((self.text or "").."\n"):gmatch("(.-)\n") do n=n+math.max(1,math.ceil(#l*6/math.max(1,self:GetWidth()))) end
 return 15*n
end
function methods:GetTextColor() return 1,1,1,1 end
function methods:GetParent() return self.parent end
function methods:GetName() return self.name end
function methods:GetItem() return self.title,self.link end
function methods:GetUnit() return self.title,self.token end
function methods:GetPrimaryTooltipData() return self.data end
function methods:NumLines() return self.lines or 0 end
function methods:CreateTexture() return CreateFrame("Texture") end
function methods:CreateFontString() return CreateFrame("FontString") end
function CreateFrame(kind,name,parent)
 local f=setmetatable({on=true,script={},events={},name=name,kind=kind,parent=parent},{__index=methods})
 if name then _G[name]=f end
 frames[#frames+1]=f;return f
end
function CreateFont(name)
 local f=setmetatable({name=name,fontPath="Fonts\\FRIZQT__.TTF",fontSize=12,fontFlags=""},{__index=methods})
 if name then _G[name]=f end
 return f
end
for _,fname in ipairs({"GameFontNormal","GameFontNormalLarge","GameFontNormalSmall","GameFontHighlight","GameFontHighlightSmall","GameFontDisableSmall","ChatFontNormal","NumberFontNormal","GameTooltipHeaderText","GameTooltipText","GameTooltipTextSmall"}) do
 CreateFont(fname)
end
function hooksecurefunc(obj,key,fn) if type(obj)=="table" then callbacks[key]=fn end end
function fire(event,...)
 if event=="GAME_PAD_ACTIVE_CHANGED" then
  local a=...
  if type(a)=="boolean" then gamepadEnabled=a end
 elseif event=="GAME_PAD_DISCONNECTED" then gamepadEnabled=false
 elseif event=="GAME_PAD_CONNECTED" then gamepadEnabled=true end
 for i=1,#frames do local f=frames[i];if f.events[event] then f:dispatch("OnEvent",event,...) end end
end
function step(n,dt)
 for j=1,n do
  clock=clock+(dt or 1/60)
  for i=1,#frames do local f=frames[i];if f.on then f:dispatch("OnUpdate",dt or 1/60) end end
 end
end
UIParent=CreateFrame("Frame","UIParent");UIParent:SetSize(1500,920)
GameTooltip=CreateFrame("GameTooltip","GameTooltip");GameTooltip:Hide()
GameTooltip.owner=owner
for i=1,90 do
 for _,side in ipairs({"Left","Right"}) do CreateFrame("FontString","GameTooltipText"..side..i) end
end
Enum={TooltipDataType={Item=1,Unit=2,Spell=3,UnitAura=4,Quest=5,Object=6}}
TooltipDataProcessor={AddTooltipPostCall=function(k,f) post[k]=f end}
function describe(lines)
 GameTooltip.lines=#lines
 for i,v in ipairs(lines) do
  local left=_G["GameTooltipTextLeft"..i];left.text=v;left:Show()
  _G["GameTooltipTextRight"..i]:Hide()
 end
end
function offer(id,body,kind,link)
 GameTooltip:dispatch("OnTooltipCleared")
 GameTooltip.title=body[1]
 GameTooltip.link=link or ("item:"..id)
 GameTooltip.data={id=id,hyperlink=GameTooltip.link, type=kind or 1}
 describe(body)
 post[kind or 1](GameTooltip,GameTooltip.data)
 GameTooltip:Show()
end
BayzUI_TooltipDB={general={scale=1.8,hoverDelay=1.2},item={showBagCount=true},auctionPrices={[271625]=180},auctionTimes={[271625]=1797000000}}
C_Item={GetItemCount=function(id,bank) return bank and 8 or (stock or 3) end,
 GetItemInfo=function(link) if cold then return end return "제목",link,3,50,40,"재료","",20,location or "",132000,16 end,
 GetItemInfoInstant=function(link) return 271625,"","",location or "",132000 end}
C_Spell={GetSpellInfo=function(id) return {name="회복",minRange=0,maxRange=40,iconID=134400} end,IsSpellUsable=function()return usable or false,true end,GetSpellCooldown=function()return {startTime=0,duration=0} end}
function UnitGUID(token) return guid or "Player-111" end
function UnitName(u) if u=="mouseover" then return "달빛","별" elseif u=="mouseovertarget" then return "파수꾼" end end
function UnitHealth(u) return hp or 390 end
function UnitHealthMax() return 600 end
function UnitLevel() return 42 end
function UnitCastingInfo() return cast end
function UnitExists(token) return true end
function GetInventoryItemLink(u,slot) if slot==9 then return "item:9000" end end
C_TooltipInfo={GetInventoryItem=function() return {lines={{leftText="착용한 손목"},{leftText="힘 5"}}} end}
if mode=="minimal" then C_Item=nil;C_Spell=nil;C_TooltipInfo=nil;issecretvalue=nil end
