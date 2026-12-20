login()
local p=N.prefs
A.Options()
local win=BayzUIReadoutPreferences
local h=N.settingsWin
local st=N.settingsState
local function tab(k) h:SelectTab(k) end
local function ctrl(key)
    local b=h:Row(key)
    assert(b,"missing control "..key)
    return b
end
local function go(key) ctrl(key).press() end
local function submit(key,text)
    local b=ctrl(key)
    b.edit:SetText(text)
    b.edit:dispatch("OnEnterPressed")
end
tab("rules")
go("scene");go("source");go("source");go("source")
eq(st.scene,"combat");eq(st.source,"bag")
go("position");go("horizontal")
eq(p.anchors.combat.bag.offsetX,1)
go("position");go("vertical")
eq(p.anchors.combat.bag.position,"fixed")
eq(math.floor(p.anchors.combat.bag.y*100+.5),21)
go("toggleKind");go("hideKind");go("toggleKind")
expect(p.hiddenTypes.combat.item and p.hiddenTypes.combat.unit)
go("revealKey");eq(p.revealKey,"ctrl")
tab("auras")
go("auraRows");go("auraSize");go("auraPriority");go("gearScore")
eq(p.auraRows,2);eq(p.auraSize,18);eq(p.auraPriority,"own");eq(p.gearScore,"curve")
tab("icons")
go("stockView");eq(p.stockView,"bag")
go("stockOnShift");go("iconSide");go("iconSize");go("iconMode")
eq(p.iconMode,"smart");eq(p.iconSize,16);eq(p.iconSide,"right")
tab("profiles")
submit("create","레이드 A")
eq(st.slot,4);eq(p.profileNames[4],"레이드 A")
submit("rename","주말 공대");eq(p.profileNames[4],"주말 공대")
submit("create","주말 공대");eq(st.slot,4)
submit("create","|cffff0000");eq(st.slot,4)
go("export")
local code=st.lastExport
has("anchors.combat.bag.position=fixed",code);has("hiddenTypes.combat.unit=true",code)
lacks("table:",code);lacks("주말",code)
if BayzUISettingsDonateDialog then BayzUISettingsDonateDialog:Hide() end
go("profileDefaults");go("profileDefaults")
eq(p.iconSize,15);eq(p.auraRows,1);expect(not next(p.hiddenTypes))
submit("import",code.." extra=1");eq(st.slot,4)
submit("import",code.." anchors.combat.item=777");eq(st.slot,4)
submit("import",code.." auraRows=2");eq(st.slot,4)
submit("import",code);eq(st.slot,5)
eq(p.auraRows,1)
go("profileLoad");eq(p.auraRows,2)
eq(p.anchors.combat.bag.position,"fixed");expect(p.hiddenTypes.combat.item)
expect(p.anchors.combat~=p.displayProfilesV1[5].anchors.combat)
tab("rules");go("clearHidden");go("resetRule")
expect(not p.hiddenTypes.combat and not p.anchors.combat.bag)
expect(p.displayProfilesV1[4].hiddenTypes.combat.item and p.displayProfilesV1[5].anchors.combat.bag)
tab("style")
local before=st.designIndex
expect(st.designCount>=11)
for page=1,st.designCount do
    eq(st.designIndex,page)
    local stops=h:Stops()
    for i,b in ipairs(stops) do
        expect(b.x>=0 and b.x+b.width<=win.width)
        for j=1,i-1 do
            local other=stops[j]
            expect(b.x+b.width<=other.x or other.x+other.width<=b.x or
                -b.y+b.height<=-other.y or -other.y+other.height<=-b.y,"style overlap")
        end
    end
    if page==11 then
        st.labelKey="rankRare";h:Refresh()
        submit("customLabelValue","희귀한 적")
        eq(p.rankRare,"희귀한 적")
        submit("customLabelValue","|Tbad")
        eq(p.rankRare,"희귀한 적")
        submit("customLabelValue","");eq(p.rankRare,"")
        st.labelKey="targetYouLabel";h:Refresh()
        submit("customLabelValue","본인")
        eq(p.targetYouLabel,"본인")
    end
    go("category")
end
eq(st.designIndex,before)
local total=#frames
for _=1,2*st.designCount do go("category") end
eq(#frames,total,"reused design controls")
tab("profiles");go("export");lacks("본인",st.lastExport)
if BayzUISettingsDonateDialog then BayzUISettingsDonateDialog:Hide() end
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
