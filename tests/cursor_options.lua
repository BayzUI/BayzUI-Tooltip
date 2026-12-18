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
local function control(key)
    for _,b in ipairs(win.actions) do if b.spec and b.spec[1]==key then return b end end
    error("missing "..key)
end
win.selectTab(4)
local x,y=control("offsetX"),control("offsetY")
for _,button in ipairs({x,y}) do
    expect(button.on and button.plus.on and button.minus.on)
    eq(button.value:GetText(),"0");has("간격",button.label:GetText())
    button.minus:dispatch("OnClick","LeftButton");gap(0,0)
    button.plus:dispatch("OnClick","LeftButton");eq(button.value:GetText(),"1")
    button:dispatch("OnMouseWheel",-1);gap(0,0)
end
has("0~60",win.note:GetText())
cmd("en");has("0–60",win.note:GetText())
x:dispatch("OnEnter");win:dispatch("OnGamePadButtonDown","PADDRIGHT");gap(1,0)
win:dispatch("OnGamePadButtonDown","PADDLEFT");gap(0,0)
cmd("offset -7 108");gap(0,60)
control("reset").run();gap(0,0)
win.slot=1;control("load").run();gap(18,18);N.load();gap(18,18)
control("reset").run();gap(0,0)
win.selectTab(5)
win.scene="combat";win.source="bag"
p.anchors.combat={bag={position="game"}}
control("horizontal").run();control("vertical").run()
eq(p.anchors.combat.bag.position,"game")
p.anchors.combat.bag.position="cursor"
win.scene="normal";win.source="all"
control("position").run()
for _,field in ipairs({"horizontal","vertical"}) do
    control(field).adjust(-1);control(field).adjust(1);control(field).adjust(-1)
end
local rule=p.anchors.normal.all
eq(rule.offsetX,0);eq(rule.offsetY,0)
win.selectTab(8)
control("export").run()
local text=win.exportData
has(" offsetX=0",text);has(" offsetY=0",text)
has("anchors.normal.all.offsetX=0",text);has("anchors.normal.all.offsetY=0",text)
lacks("cursorGapV2",text);win.dismissExport()
cmd("offset 22 29");control("import").run()
win.editor:SetText(text);win.editor:dispatch("OnEnterPressed")
gap(22,29);eq(win.slot,4);control("load").run();gap(0,0)
eq(p.anchors.normal.all.offsetX,0);eq(p.anchors.normal.all.offsetY,0)
cmd("offset 5 20");control("defaults").run();gap(5,20)
control("defaults").run();gap(0,0)
eq(profile.offsetX,18);eq(profile.offsetY,18)
for _,height in ipairs({360,400,420,446,782}) do
    UIParent:SetSize(740,height)
    local same
    for i=1,#win.tabs do
        win.selectTab(i)
        same=same or win.height
        eq(win.height,same);expect(win.height<=height)
        for _,button in ipairs(win.actions) do
            expect(-button.y>=-win.tabs[i].y+win.tabs[i].height)
            expect(-button.y+button.height<=height)
        end
    end
    win.selectTab(4)
    eq(win.headings[1].text.on,height>=430)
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
