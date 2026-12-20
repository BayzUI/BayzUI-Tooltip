login()
local cmd=SlashCmdList.BAYZUIREADOUT
local function gap(x,y)
    eq(N.prefs.offsetX,x,"horizontal gap");eq(N.prefs.offsetY,y,"vertical gap")
end
gap(0,0)
mx,my=400,380
surface("GetSpellByID",32)
offer(32,{"회복"},3);step(1)
local b=live()
eq(b.x,mx);eq(b.y,my)
local sizes,shows=b.sizes,b.shows
cmd("offset 0 14");gap(0,14);eq(b.x,mx);eq(b.y,my+14)
cmd("offset 10 0");gap(10,0);eq(b.x,mx+10);eq(b.y,my)
cmd("offset 0 0");gap(0,0);eq(b.x,mx);eq(b.y,my)
eq(b.sizes,sizes);eq(b.shows,shows);stop()
local account=BayzUI_TooltipDB
local function use(prefs)
    account.readerV1=prefs
    N.load();eq(N.prefs,prefs)
end
use({offsetX=10,offsetY=10});gap(10,10)
use({offsetX=18,offsetY=7});gap(18,7)
use({offsetX=-4,offsetY=67});gap(0,60)
local fixed={position="fixed",x=.23,y=.25,offsetX=18,offsetY=18}
use(fixed);gap(0,0);eq(fixed.position,"fixed");eq(fixed.x,.23);eq(fixed.y,.25)
cmd("offset 0 3");eq(fixed.position,"fixed");eq(fixed.x,.23);eq(fixed.y,.25)
local profile={position="cursor",offsetX=18,offsetY=18}
local p={position="cursor",offsetX=18,offsetY=18,displayProfilesV1={profile},
    anchors={combat={bag={position="cursor",offsetX=18,offsetY=18}}}}
use(p);gap(0,0)
eq(p.anchors.combat.bag.offsetX,18);eq(p.anchors.combat.bag.offsetY,18)
eq(profile.offsetX,18);eq(profile.offsetY,18)
cmd("offset 18 18");N.load();gap(18,18)
cmd("offset 0 0");N.load();gap(0,0)
account.general.SavedVariablesPerCharacter=true
BayzUI_TooltipPerCharDB={readerV1={offsetX=18,offsetY=18}}
N.load();gap(0,0)
cmd("offset 6 3");N.load();gap(6,3)
account.general.SavedVariablesPerCharacter=false
N.load();gap(0,0);eq(N.prefs,p)
cmd("")
local win=BayzUIReadoutPreferences
local h=N.settingsWin
local function control(key)
    local b=h:Row(key)
    assert(b,"missing "..key)
    return b
end
h:SelectTab("display")
local x,y=control("offsetX"),control("offsetY")
for _,button in ipairs({x,y}) do
    expect(button.on and button.plus.on and button.minus.on)
    eq(button.value:GetText(),"0");has("간격",button.label:GetText())
    button.minus:dispatch("OnClick","LeftButton");gap(0,0)
    button.plus:dispatch("OnClick","LeftButton");eq(button.value:GetText(),"1")
    button:dispatch("OnMouseWheel",-1);gap(0,0)
end
has("0~60",h:Part("help"):GetText())
cmd("en");has("0–60",h:Part("help"):GetText())
x:dispatch("OnEnter");win:dispatch("OnGamePadButtonDown","PADDRIGHT");gap(1,0)
win:dispatch("OnGamePadButtonDown","PADDLEFT");gap(0,0)
cmd("offset -7 108");gap(0,60)
control("reset").press();gap(0,0)
N.settingsState.slot=1;control("load").press();gap(18,18);N.load();gap(18,18)
control("reset").press();gap(0,0)
h:SelectTab("rules")
N.settingsState.scene="combat";N.settingsState.source="bag"
p.anchors.combat={bag={position="game"}}
control("horizontal").press();control("vertical").press()
eq(p.anchors.combat.bag.position,"game")
p.anchors.combat.bag.position="cursor"
N.settingsState.scene="normal";N.settingsState.source="all"
control("position").press()
for _,field in ipairs({"horizontal","vertical"}) do
    control(field).adjust(-1);control(field).adjust(1);control(field).adjust(-1)
end
local rule=p.anchors.normal.all
eq(rule.offsetX,0);eq(rule.offsetY,0)
h:SelectTab("profiles")
control("export").press()
local text=N.settingsState.lastExport
has(" offsetX=0",text);has(" offsetY=0",text)
has("anchors.normal.all.offsetX=0",text);has("anchors.normal.all.offsetY=0",text)
lacks("cursorGapV2",text)
if BayzUISettingsDonateDialog then BayzUISettingsDonateDialog:Hide() end
cmd("offset 22 29")
local imp=control("import")
imp.edit:SetText(text);imp.edit:dispatch("OnEnterPressed")
gap(22,29);eq(N.settingsState.slot,4);control("profileLoad").press();gap(0,0)
eq(p.anchors.normal.all.offsetX,0);eq(p.anchors.normal.all.offsetY,0)
cmd("offset 5 20");control("profileDefaults").press();gap(5,20)
control("profileDefaults").press();gap(0,0)
eq(profile.offsetX,18);eq(profile.offsetY,18)
local tabKeys={"general","units","items","display","rules","auras","icons","profiles","style"}
for _,height in ipairs({360,400,420,446,782}) do
    UIParent:SetSize(740,height)
    local same
    for _,tk in ipairs(tabKeys) do
        h:SelectTab(tk)
        same=same or win.height
        eq(win.height,same)
        expect(win.height*win:GetScale()<=height)
    end
    h:SelectTab("display")
    local xs,ys=control("offsetX"),control("offsetY")
    expect(xs.on and ys.on and xs.plus.on and ys.plus.on)
    expect(xs.y-ys.y>=xs.plus.height)
end
UIParent:SetSize(1500,920);win:Hide();eq(A.metrics.errors,0)

local writes,where,dx,dy=0,"ANCHOR_NONE"
function t:GetAnchorType()return where end
function t:SetAnchorType(anchor,x,y)
    where,dx,dy=anchor,x,y;writes=writes+1
end
t.on,t.owner=true,UIParent
local ctx={owner=UIParent,kind="unit"}
N.nativeCursor(t,ctx);eq(dx,0);eq(dy,0);eq(writes,1)
cmd("offset 12 7")
for i=1,30 do N.checkNativeAnchor(t,ctx) end
eq(dx,12);eq(dy,7);eq(writes,2)
cmd("offset 0 0")
for i=1,30 do N.checkNativeAnchor(t,ctx) end
eq(dx,0);eq(dy,0);eq(writes,3);t:Hide()
report="zero offsets, 0–60 controls, live cursor, per-character migration, rules, profile copies and reset"
