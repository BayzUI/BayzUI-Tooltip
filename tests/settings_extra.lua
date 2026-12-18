local methods=getmetatable(UIParent).__index
local focused
function methods:SetAutoFocus(enabled) self.autofocus=enabled end
function methods:SetFocus() focused=self end
function methods:ClearFocus() if focused==self then focused=nil end end
function methods:HighlightText() self.selection=self:GetText() end
function GetCurrentKeyBoardFocus() return focused end
local officer=false
Minimap=CreateFrame("Frame","Minimap",UIParent)
Minimap:SetSize(160,160)
local function unused() error("display options must not request private data") end
C_Club={GetGuildClubId=unused,GetClubMembers=unused,GetMemberInfo=unused}
C_Map={GetBestMapForUnit=unused,GetMapInfo=unused}
C_GuildInfo={CanViewOfficerNote=function() return officer end}
CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION="settings"
C_Item=C_Item or {}
C_Item.GetItemInfo=unused
GetExpansionDisplayInfo=unused
Enum.TooltipDataLineType={ItemEnchantmentPermanent=101}
Enum.TooltipDataType.BattlePet=102
C_PetJournal={GetPetInfoBySpeciesID=unused}
login()
local p=N.prefs
local cmd=SlashCmdList.BAYZUIREADOUT
eq(p.showMinimapIcon,false)
eq(BayzUIReadoutMinimap,nil)
cmd("")
local win=BayzUIReadoutPreferences
local function pad(key) win:dispatch("OnGamePadButtonDown",key) end
local function control(key)
    for _,b in ipairs(win.actions) do if b.spec and b.spec[1]==key then return b end end
end
local function open()
    win.tabs[1].run()
    win.actions[10]:dispatch("OnClick","LeftButton")
    expect(win.extra)
end
open()
eq(control("showGuildOfficerNote"),nil)
officer=true
open()
expect(control("showGuildOfficerNote"))
officer=false
control("showGuildOfficerNote").run()
eq(p.showGuildOfficerNote,false)
eq(control("showGuildOfficerNote"),nil)
officer=true
open()
local flags={"showGuildMemberNote","showGuildOfficerNote","foreignMapOnly","hidePvpText","hideFrameHint",
    "compactVitals","showExpansionIcon","showEnchantInfo","showBattlePetLevel","hideCurrencyHint","showMinimapIcon"}
for i,key in ipairs(flags) do
    eq(p[key],false,key)
    local b=control(key)
    expect(b and b.selected.on,key.." pad focus")
    pad("PAD1")
    eq(p[key],true,key)
    eq(b.value.text,key:sub(1,4)=="hide" and "끔" or "켬")
    pad("PADDDOWN")
end
local launcher=BayzUIReadoutMinimap
expect(launcher.on and launcher.parent==Minimap)
local x,y=launcher.x,launcher.y
launcher:dispatch("OnClick","RightButton")
expect(x~=launcher.x or y~=launcher.y)
x,y=launcher.x,launcher.y
N.load()
eq(launcher.x,x);eq(launcher.y,y)
launcher:dispatch("OnClick","LeftButton")
expect(not win.on)
launcher:dispatch("OnClick","LeftButton")
expect(win.on and win.extra)
fighting=true
control("showMinimapIcon").run()
expect(launcher.on,"defer minimap change while locked")
fighting=false;fire("PLAYER_REGEN_ENABLED")
expect(not launcher.on)
control("showMinimapIcon").run()
eq(BayzUIReadoutMinimap,launcher)
expect(launcher.on)
local private="PRIVATE_1188"
N.account.auctionPrices={[588]=100989}
p.history={private};p.officerNote=private;p.mystery=private
p.friendName=private;p.onlyAccount={};p.onlyAccount.loop=p.onlyAccount
p.x,p.y=.123456,.654321
p.hideAlways="expBar"
local b=control("export")
b:dispatch("OnClick","LeftButton")
local text=win.editor.selection
eq(focused,win.editor)
expect(text:find("BayzUI-Tooltip/1 ",1,true)==1)
expect(text:find("hideAlways=expBar",1,true))
expect(text:find("compactVitals=true",1,true))
for _,bad in ipairs({private,"100989","auctionPrices","friendName","0.123456","0.654321","displayProfilesV1","onlyAccount","history","skin="}) do
    expect(not text:find(bad,1,true),bad)
end
win.editor:SetText(private)
win.editor:dispatch("OnTextChanged",true)
eq(win.editor:GetText(),text)
win.editor:dispatch("OnEscapePressed")
eq(focused,nil);eq(win.exportData,nil);eq(win.editor:GetText(),"")
expect(not win.editor.on and win.on)
pad("PAD1")
eq(text,win.exportData)
pad("PAD2")
eq(win.exportData,nil);expect(win.on)
win.tabs[4].run()
win.actions[8].run()
win.actions[10].run()
win.actions[11].run();win.actions[11].run()
for _,key in ipairs(flags) do eq(p[key],false,key.." reset") end
expect(not launcher.on)
eq(p.hideAlways,false)
win.actions[7].run();win.actions[9].run()
for _,key in ipairs(flags) do eq(p[key],true,key.." copy and load") end
eq(p.hideAlways,"expBar");expect(launcher.on)
cmd("en")
open()
eq(control("showMinimapIcon").label.text,"Minimap settings icon")
eq(control("export").label.text,"Export display settings")
UIParent:SetSize(740,446)
open()
for i,a in ipairs(win.actions) do
    expect(a.x>=0 and a.x+a.width<=win.width)
    expect(-a.y>=144 and -a.y+a.height<=win.height)
    for j=1,i-1 do
        local other=win.actions[j]
        expect(a.x+a.width<=other.x or other.x+other.width<=a.x or
            -a.y+a.height<=-other.y or -other.y+other.height<=-a.y,"extra controls overlap")
    end
end
local count=#frames
for i=1,20 do open();control("export").run();win.editor:dispatch("OnEscapePressed") end
eq(#frames,count,"reuse controls")
GetExpansionDisplayInfo=nil
Enum.TooltipDataLineType.ItemEnchantmentPermanent=nil
Enum.TooltipDataType.BattlePet=nil
open()
eq(control("showExpansionIcon"),nil)
eq(control("showEnchantInfo"),nil)
eq(control("showBattlePetLevel"),nil)
C_Club,C_Map,C_Item,GetItemInfo,CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION=nil,nil,nil,nil,nil
open()
for _,key in ipairs({"showGuildMemberNote","showGuildOfficerNote","foreignMapOnly","showExpansionIcon","showEnchantInfo","hideCurrencyHint"}) do
    eq(control(key),nil,key.." missing API")
end

win:Hide()
UIParent:SetSize(1500,920)
N.restoreContext(p,{})
p.hideAlways=false
local function spellCard()
    surface("GetSpellByID",32)
    offer(32,{"One long spell name"},3)
    step(1)
end
do
    local old=methods.IsTruncated
    methods.IsTruncated=function() return true end
    spellCard();live();eq(A.metrics.errors,0)
    methods.IsTruncated=old
    stop()
    p.hideAlways="spell"
    spellCard();expect(N.active.filtered)
    expect(not A.OpenDetails());expect(not BayzUIFullReadout or not BayzUIFullReadout.on)
    stop();p.hideAlways=false
end
do
    local cursor=GetCursorPosition
    GetCursorPosition=function() return secret,secret end
    cmd("static");eq(A.metrics.errors,0);eq(p.position,"cursor")
    GetCursorPosition=cursor
    p.position="fixed";p.forceCursor=false;p.anchors={combat={all={position="fixed",x=.3,y=.4}}}
    fighting=true;spellCard();live()
    cmd("offset 18 18");eq(N.card.x,450)
    cmd("cursor");eq(N.card.x,618)
    expect(p.forceCursor and p.anchors.combat.all.position=="fixed")
    mx=657;step(1);eq(N.card.x,675)
    GetCursorPosition=function()return secret,secret end
    step(1);eq(N.card.x,675)
    GetCursorPosition=cursor;mx=600
    fighting=false;fire("PLAYER_REGEN_ENABLED");step(1)
    eq(N.active.opts.position,"cursor");eq(N.card.x,618)
    stop()
    N.restoreContext(p,{})
    local x,y,scale=t.x,t.y,t.GetEffectiveScale
    p.position="game";p.forceCursor=false;t.x,t.y=400,350;t.GetEffectiveScale=function()return .75 end
    spellCard();live();eq(N.card.x,300)
    eq(N.card.y,math.floor(t:GetTop()*.75-N.card.height))
    function t:GetAnchorType()return "ANCHOR_CURSOR" end
    t.x=500;step(1);eq(N.card.x,375)
    t.x=secret;step(1);eq(N.card.x,375)
    t.x=400;step(1);t.GetAnchorType=nil
    local s=N.active
    local sizes=N.card.sizes
    s.dungeonHover=true;N.position(s,true);N.position(s)
    eq(s.opts.position,"cursor")
    s.dungeonHover=nil;N.position(s)
    eq(s.opts.position,"game");eq(N.card.x,300);eq(N.card.sizes,sizes)
    stop()
    t.x,t.y,t.GetEffectiveScale=x,y,scale
    cmd("cursor")
end

do
    A.Options();win.selectTab(4);win.slot=3
    p.position="fixed";p.x=.15;p.y=.16
    control("save").run()
    cmd("cursor");spellCard();live()
    local sizes=N.card.sizes
    control("load").run();step(1)
    eq(N.active.opts.position,"fixed");eq(N.card.x,225)
    win.selectTab(3);expect(N.card.icon.on)
    control("hideIcon").run();step(1)
    expect(not N.card.icon.on and not N.card.socket.on)
    control("hideIcon").run();step(1)
    expect(N.card.icon.on);eq(N.card.sizes,sizes);stop()
    win.selectTab(1)
    guid="Creature-0-1-2-3-45-000"
    UnitIsPlayer=function()return false end
    local red=1
    UnitSelectionColor=function()return red,1-red,.08 end
    surface("GetUnit","mouseover");unit("Watchman")
    sizes=N.card.sizes
    eq(N.card.accent[1],1);expect(N.card.model.on)
    win.actions[6].run();step(1);expect(not N.card.model.on and not N.card.stage.on)
    win.actions[6].run();step(1);expect(N.card.model.on and N.card.stage.on)
    red=0;fire("UNIT_FACTION","mouseover");step(1)
    eq(N.card.accent[1],0);eq(N.active.barInk[2],1)
    local row=(N.active.faceBody or N.active.body)[1]
    row[1]="|cffffff00Before|r";N.draw(N.active)
    row[1],row[2]="|cffffff00After|r","Updated";N.draw(N.active)
    eq(N.card.pool[1].left.text,"After")
    eq(N.card.pool[1].right.text,"Updated")
    eq(N.card.sizes,sizes)
    stop();win:Hide()
end
do
    A.Options();win.selectTab(8)
    control("create"):dispatch("OnClick","LeftButton")
    win.editor:SetText("미완성")
    fire("GAME_PAD_CONNECTED")
    pad("PAD1");pad("PADRSHOULDER")
    eq(win.editor:GetText(),"미완성");eq(win.tab,8)
    pad("PADBACK");expect(not win.editor.on)
    win.selectTab(1);focused={}
    pad("PAD1");expect(not p.disabled)
    focused=nil
    local other=BayzUI_GamePad
    BayzUI_GamePad={GameHasFocus=function()return true end}
    pad("PAD1");expect(not p.disabled)
    BayzUI_GamePad=other;win:Hide()
    p.position="game";t.x,t.y=1150,780
    spellCard();live()
    UIParent:SetSize(740,446);step(1)
    expect(N.card.x+N.card.width<=736 and N.card.y+N.card.height<=442)
    stop();UIParent:SetSize(1500,920)
    p.position="fixed";p.y=0
    local model=N.card.model
    function model:SetUnit()
        self:dispatch("OnModelLoaded")
        return false
    end
    SetPortraitTexture=function(widget,token) widget:SetTexture(token) end
    surface("GetUnit","mouseover");unit("Watchman")
    eq(N.card.model,model);expect(not model.on and N.card.portrait.on)
    UnitSelectionColor=function()return 1,0,0 end
    fire("UNIT_FACTION","mouseover");step(1)
    eq(N.card.y,4);eq(N.card.under.height,4)
    stop()
end
do
    A.Options();win.selectTab(8)
    p.position="fixed";p.forceCursor=false
    p.anchors={normal={all={position="fixed",x=.1,y=.1}}}
    cmd("cursor");expect(p.forceCursor)
    control("export").run();local encoded=win.exportData
    has("forceCursor=true",encoded);has("anchors.normal.all.position=fixed",encoded);win.dismissExport()
    local function import(value)
        control("import").run();win.editor:SetText(value)
        win.editor:dispatch("OnEnterPressed");control("load").run()
    end
    import(encoded:gsub(" forceCursor=true",""));eq(p.forceCursor,false)
    import(encoded);expect(p.forceCursor)
    win.selectTab(4);win.actions[5].run();expect(not p.forceCursor and p.anchors.normal.all.position=="fixed")
    win.actions[5].run();expect(p.forceCursor)
    win.selectTab(5);win.scene="normal";win.source="all";control("horizontal").run();expect(not p.forceCursor)
    win:Hide()
    p.noIconBorder=true;p.iconSide="right";p.iconSize=24;p.hideIcon=false
    spellCard();live()
    local b=N.card
    local sizes=b.sizes
    expect(b.icon.on and not b.socket.on)
    p.noIconBorder=false;N.dirty=true;step(1)
    expect(b.socket.on);eq(b.socket.width,26);eq(b.socket.x,b.icon.x-1)
    fire("GAME_PAD_ACTIVE_CHANGED",true);mx=657;step(1)
    eq(b.x,165)
    cmd("cursor");step(1);eq(b.x,675);eq(b.sizes,sizes);mx=600;stop()
    p.showMinimapIcon=true;Minimap.width=secret;N.syncLauncher();expect(not BayzUIReadoutMinimap.on)
    Minimap.width=160;N.syncLauncher();expect(BayzUIReadoutMinimap.on)
    local host=CreateFrame("GameTooltip",nil,UIParent)
    host.NineSlice=secret;host.Bg=CreateFrame("Texture",nil,host)
    function host.Bg:GetVertexColor()return 0,0,0,1 end
    expect(not N.skinSurface(host));eq(host.Bg:GetAlpha(),1)
end
eq(A.metrics.errors,0)
report="settings extras OK ("..checkCount.." checks)"
