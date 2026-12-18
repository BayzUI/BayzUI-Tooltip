local methods=getmetatable(UIParent).__index
function methods:SetAutoFocus(v) self.auto=v end
function methods:SetFocus() self.active=true end
function methods:ClearFocus() self.active=false end
function methods:HighlightText() self.selection=self:GetText() end
login()
local p=N.prefs
A.Options()
local win=BayzUIReadoutPreferences
local function tab(i) win.tabs[i].run() end
local function ctrl(key)
    for _,b in ipairs(win.actions) do if b.spec and b.spec[1]==key then return b end end
    error("missing control "..key)
end
local function go(key) ctrl(key).run() end
local function submit(key,text)
    go(key)
    eq(win.editing,key)
    win.editor:SetText(text)
    win.editor:dispatch("OnEnterPressed")
    eq(win.editing,nil)
    expect(not win.editor.on)
end
tab(5)
go("scene");go("source");go("source");go("source")
eq(win.scene,"combat");eq(win.source,"bag")
go("position");go("horizontal")
eq(p.anchors.combat.bag.offsetX,1)
go("position");go("vertical")
eq(p.anchors.combat.bag.position,"fixed")
eq(math.floor(p.anchors.combat.bag.y*100+.5),21)
go("toggleKind");go("hideKind");go("toggleKind")
expect(p.hiddenTypes.combat.item and p.hiddenTypes.combat.unit)
go("revealKey");eq(p.revealKey,"ctrl")
tab(6)
go("auraRows");go("auraSize");go("auraPriority");go("gearScore")
eq(p.auraRows,2);eq(p.auraSize,18);eq(p.auraPriority,"own");eq(p.gearScore,"curve")
tab(7)
go("stockView");eq(p.stockView,"bag")
go("stockOnShift");go("iconSide");go("iconSize");go("iconMode")
eq(p.iconMode,"smart");eq(p.iconSize,16);eq(p.iconSide,"right")
tab(8)
submit("create","레이드 A")
eq(win.slot,4);eq(p.profileNames[4],"레이드 A")
submit("rename","주말 공대");eq(p.profileNames[4],"주말 공대")
submit("create","주말 공대");eq(win.slot,4)
submit("create","|cffff0000");eq(win.slot,4)
go("export")
local code=win.exportData
has("anchors.combat.bag.position=fixed",code);has("hiddenTypes.combat.unit=true",code)
lacks("table:",code);lacks("주말",code)
win.editor:dispatch("OnEscapePressed")
go("defaults");go("defaults")
eq(p.iconSize,15);eq(p.auraRows,1);expect(not next(p.hiddenTypes))
submit("import",code.." extra=1");eq(win.slot,4)
submit("import",code.." anchors.combat.item=777");eq(win.slot,4)
submit("import",code.." auraRows=2");eq(win.slot,4)
submit("import",code);eq(win.slot,5)
eq(p.auraRows,1)
go("load");eq(p.auraRows,2)
eq(p.anchors.combat.bag.position,"fixed");expect(p.hiddenTypes.combat.item)
expect(p.anchors.combat~=p.displayProfilesV1[5].anchors.combat)
tab(5);go("clearHidden");go("resetRule")
expect(not p.hiddenTypes.combat and not p.anchors.combat.bag)
expect(p.displayProfilesV1[4].hiddenTypes.combat.item and p.displayProfilesV1[5].anchors.combat.bag)
tab(9)
local before=win.designIndex
expect(win.designCount>=11)
for page=1,win.designCount do
    eq(win.designIndex,page)
    local choice=ctrl("category")
    for i,b in ipairs(win.actions) do
        if i<#win.actions then
            expect(b.x>=0 and b.x+b.width<=win.width)
            for j=1,i-1 do
                local other=win.actions[j]
                expect(b.x+b.width<=other.x or other.x+other.width<=b.x or
                    -b.y+b.height<=-other.y or -other.y+other.height<=-b.y,"style overlap")
            end
        end
    end
    if page==11 then
        submit("rankRare","희귀한 적")
        eq(p.rankRare,"희귀한 적")
        submit("rankRare","|Tbad")
        eq(p.rankRare,"희귀한 적")
        submit("rankRare","");eq(p.rankRare,"")
        submit("targetYouLabel","본인")
        eq(p.targetYouLabel,"본인")
    end
    choice.run()
end
eq(win.designIndex,before)
local total=#frames
for i=1,2*win.designCount do go("category") end
eq(#frames,total,"reused design controls")
tab(8);go("export");lacks("본인",win.exportData);win.dismissExport()
win:Hide()
local amount=6
stock=3
C_Container={GetContainerItemInfo=function()return {stackCount=amount,itemID=4390} end}
surface("GetBagItem",0,3)
local r=item(4390,{"물품","효과","설명"})
lacks("가방 3")
expect(N.card.icon.on and N.card.icon.width==16 and N.card.icon.x>N.card.width/2)
eq(N.card.quantity.text,"6")
amount=1;fire("BAG_UPDATE_DELAYED");stable(r,2)
expect(not N.card.quantity.on)
change("shift",true);stable(r,2)
has("가방 3");lacks("은행")
stop()
p.stockOnShift=false;p.stockView="bank";p.iconMode="stack"
p.noIconBorder=true
item(4390);has("은행 5");lacks("가방 3")
expect(not N.card.icon.on and not N.card.socket.on)
amount=12;fire("BAG_UPDATE_DELAYED");step(1)
expect(N.card.icon.on and not N.card.socket.on);eq(N.card.quantity.text,"12")
stop()
guid="Pet-0-1234"
UnitSelectionColor=function() return 0,0,1 end
UnitIsPlayer=function() return false end
p.iconMode="always";p.gearScore="off"
p.gradientHeight=38;p.panelFill="reaction";p.pixelEdges=true
surface("GetUnit","mouseover")
local a=unit("|cff0000ff살쾡이|r")
stable(a,12)
local header=N.active.ink
expect(header[1]>.45 and header[2]>.75 and header[3]==1,"readable pet name")
expect(N.card.accent[1]>.25 and N.card.accent[2]>.55 and N.card.accent[3]<.85,"muted pet outline")
expect(N.active.barInk[1]>.25 and N.active.barInk[2]>.60 and N.active.barInk[3]<.90,"muted health")
expect(N.card.shade.on)
lacks("|cff0000ff",N.card.pool[1].left.text)
stop();eq(A.metrics.errors,0)
report="contexts, profiles, import validation, storage and icon updates OK"
