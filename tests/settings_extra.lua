local methods=getmetatable(UIParent).__index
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
BayzUICatalogV1={info=unused}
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
local h=N.settingsWin
local st=N.settingsState
local function pad(key) win:dispatch("OnGamePadButtonDown",key) end
local function shownRow(key)
    local b=h:Row(key)
    if b and b.on then return b end
    return nil
end

h:SelectTab("units")
eq(shownRow("showGuildOfficerNote"),nil)
officer=true;h:Refresh()
expect(shownRow("showGuildOfficerNote"))

local unitFlags={"showGuildMemberNote","showGuildOfficerNote","foreignMapOnly","hidePvpText","hideFrameHint","compactVitals"}
local itemFlags={"showExpansionIcon","showEnchantInfo","showBattlePetLevel","hideCurrencyHint","hideDisenchant"}
local allFlags={"showGuildMemberNote","showGuildOfficerNote","foreignMapOnly","hidePvpText","hideFrameHint",
    "compactVitals","showExpansionIcon","showEnchantInfo","showBattlePetLevel","hideCurrencyHint","hideDisenchant","showMinimapIcon"}

for _,key in ipairs(unitFlags) do
    eq(p[key],false,key)
    local b=shownRow(key)
    expect(b,key.." visible")
    b.press()
    eq(p[key],true,key)
    eq(b.value.text,key:sub(1,4)=="hide" and "끔" or "켬")
end
h:SelectTab("items")
for _,key in ipairs(itemFlags) do
    eq(p[key],false,key)
    local b=shownRow(key)
    expect(b,key.." visible")
    b.press()
    eq(p[key],true,key)
    eq(b.value.text,key:sub(1,4)=="hide" and "끔" or "켬")
end
h:SelectTab("general")
local iconRow=shownRow("showMinimapIcon")
expect(iconRow,"showMinimapIcon visible")
iconRow.press()
eq(p.showMinimapIcon,true)
local launcher=BayzUIReadoutMinimap
expect(launcher and launcher.on)
launcher:dispatch("OnClick","LeftButton")
expect(not win.on)
launcher:dispatch("OnClick","LeftButton")
expect(win.on)
fighting=true
shownRow("showMinimapIcon").press()
expect(launcher.on,"defer minimap change while locked")
fighting=false;fire("PLAYER_REGEN_ENABLED")
expect(not launcher.on)
shownRow("showMinimapIcon").press()
eq(BayzUIReadoutMinimap,launcher)
expect(launcher.on)

local private="PRIVATE_1188"
N.account.auctionPrices={[588]=100989}
p.history={private};p.officerNote=private;p.mystery=private
p.friendName=private;p.onlyAccount={};p.onlyAccount.loop=p.onlyAccount
p.x,p.y=.123456,.654321
p.hideAlways="expBar"
h:SelectTab("profiles")
shownRow("export").press()
local text=st.lastExport
expect(text:find("BayzUI-Tooltip/1 ",1,true)==1)
expect(text:find("hideAlways=expBar",1,true))
expect(text:find("compactVitals=true",1,true))
for _,bad in ipairs({private,"100989","auctionPrices","friendName","0.123456","0.654321","displayProfilesV1","onlyAccount","history","skin="}) do
    expect(not text:find(bad,1,true),bad)
end
if BayzUISettingsDonateDialog then BayzUISettingsDonateDialog:Hide() end

h:SelectTab("display")
h:Row("save").press()
h:Row("copy").press()
h:Row("defaults").press();h:Row("defaults").press()
for _,key in ipairs(allFlags) do eq(p[key],false,key.." reset") end
expect(not launcher.on)
eq(p.hideAlways,false)
h:Row("slot").press();h:Row("load").press()
for _,key in ipairs(allFlags) do eq(p[key],true,key.." copy and load") end
eq(p.hideAlways,"expBar");expect(launcher.on)
cmd("en")
h:SelectTab("general")
eq(h:Row("showMinimapIcon").label.text,"Show settings icon")
h:SelectTab("profiles")
eq(h:Row("export").value.text,"Export current")
h:SelectTab("general")
UIParent:SetSize(740,446)
h:Refresh()
local stops=h:Stops()
for i,a in ipairs(stops) do
    expect(a.x>=0 and a.x+a.width<=win.width)
    for j=1,i-1 do
        local other=stops[j]
        expect(a.x+a.width<=other.x or other.x+other.width<=a.x or
            -a.y+a.height<=-other.y or -other.y+other.height<=-a.y,"controls overlap")
    end
end
GetExpansionDisplayInfo=nil
Enum.TooltipDataLineType.ItemEnchantmentPermanent=nil
Enum.TooltipDataType.BattlePet=nil
h:SelectTab("items")
eq(shownRow("showExpansionIcon"),nil)
eq(shownRow("showEnchantInfo"),nil)
eq(shownRow("showBattlePetLevel"),nil)
C_Club,C_Map,C_Item,GetItemInfo,CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION=nil,nil,nil,nil,nil
h:SelectTab("units")
eq(shownRow("showGuildMemberNote"),nil)
eq(shownRow("showGuildOfficerNote"),nil)
eq(shownRow("foreignMapOnly"),nil)
h:SelectTab("items")
eq(shownRow("hideCurrencyHint"),nil)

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
    A.Options();h:SelectTab("display");st.slot=3
    p.position="fixed";p.x=.15;p.y=.16
    h:Row("save").press()
    cmd("cursor");spellCard();live()
    local sizes=N.card.sizes
    h:Row("load").press();step(1)
    eq(N.active.opts.position,"fixed");eq(N.card.x,225)
    h:SelectTab("items");expect(N.card.icon.on)
    h:Row("hideIcon").press();step(1)
    expect(not N.card.icon.on and not N.card.socket.on)
    h:Row("hideIcon").press();step(1)
    expect(N.card.icon.on);eq(N.card.sizes,sizes);stop()
    h:SelectTab("general")
    guid="Creature-0-1-2-3-45-000"
    UnitIsPlayer=function()return false end
    local red=1
    UnitSelectionColor=function()return red,1-red,.08 end
    surface("GetUnit","mouseover");unit("Watchman")
    sizes=N.card.sizes
    eq(N.card.accent[1],1);expect(N.card.model.on)
    h:Row("model").press();step(1);expect(not N.card.model.on and not N.card.stage.on)
    h:Row("model").press();step(1);expect(N.card.model.on and N.card.stage.on)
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
    A.Options();h:SelectTab("profiles")
    p.position="fixed";p.forceCursor=false
    p.anchors={normal={all={position="fixed",x=.1,y=.1}}}
    cmd("cursor");expect(p.forceCursor)
    h:Row("export").press();local encoded=st.lastExport
    has("forceCursor=true",encoded);has("anchors.normal.all.position=fixed",encoded)
    if BayzUISettingsDonateDialog then BayzUISettingsDonateDialog:Hide() end
    local function import(value)
        local imp=h:Row("import")
        imp.edit:SetText(value);imp.edit:dispatch("OnEnterPressed")
        h:Row("profileLoad").press()
    end
    import(encoded:gsub(" forceCursor=true",""));eq(p.forceCursor,false)
    import(encoded);expect(p.forceCursor)
    h:SelectTab("display");h:Row("cursor").press();expect(not p.forceCursor and p.anchors.normal.all.position=="fixed")
    h:Row("cursor").press();expect(p.forceCursor)
    h:SelectTab("rules");st.scene="normal";st.source="all";h:Row("horizontal").press();expect(not p.forceCursor)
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
    local host=CreateFrame("GameTooltip",nil,UIParent)
    host.NineSlice=secret;host.Bg=CreateFrame("Texture",nil,host)
    function host.Bg:GetVertexColor()return 0,0,0,1 end
    expect(not N.skinSurface(host));eq(host.Bg:GetAlpha(),1)
end
eq(A.metrics.errors,0)
report="settings extras OK ("..checkCount.." checks)"
