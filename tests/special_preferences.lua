local methods=getmetatable(UIParent).__index
function methods:SetAutoFocus(v) self.auto=v end
function methods:SetFocus() self.active=true end
function methods:ClearFocus() self.active=false end
function methods:HighlightText() self.selection=self:GetText() end
login()
local p=N.prefs
A.Options()
local win=BayzUIReadoutPreferences
local function control(key)
    for _,b in ipairs(win.actions) do if b.spec and b.spec[1]==key then return b end end
    error("missing control "..key)
end
local function change(key) control(key).run() end
local function tab(i) win.tabs[i].run() end
tab(5)
change("airborneOnly")
expect(p.airborneOnly)
for _,scene in ipairs({"combat","instance","instanceCombat","challenge","challengeCombat","skyriding"}) do
    change("scene");eq(win.scene,scene)
    if scene=="challenge" or scene=="challengeCombat" or scene=="skyriding" then
        change("ruleEnabled")
        local rule=p.anchors[scene].all
        eq(rule.position,"cursor")
        change("position");change("position");change("position")
        eq(rule.position,"parent")
        change("horizontal");change("vertical")
        eq(rule.position,"parent");eq(rule.offsetX,1);eq(rule.offsetY,1)
        for _,point in ipairs({"TOPLEFT","TOP","TOPRIGHT","LEFT","CENTER","RIGHT","BOTTOMLEFT","BOTTOM","BOTTOMRIGHT"}) do
            change("point")
            eq(rule.point,point)
        end
        change("point");eq(rule.point,nil)
        control("point").adjust(-1);eq(rule.point,"BOTTOMRIGHT")
        change("ruleEnabled");expect(rule.disabled)
        change("ruleEnabled");expect(not rule.disabled);eq(rule.point,"BOTTOMRIGHT")
        if scene=="challengeCombat" then change("ruleEnabled") end
    end
end
tab(9)
local keys={
    [325]="hideKeyReward",[326]="hideKeyTime",[327]="hideKeyAffix",[328]="rewriteKeystone",
    [333]="noMawID",[339]="noGlyphID",[351]="noPetAbilityID",[352]="noAppearanceBorder",
    [353]="noAppearanceID",[354]="noIllusionBorder",[355]="noIllusionID",
    [356]="noWardrobeSetBorder",[357]="noWardrobeSetID",[358]="noConduitBorder",
    [359]="hideConduitLevel",[360]="noConduitID",[361]="noEssenceBorder",[362]="noEssenceID",
    [363]="noRuneforgeBorder",[364]="noRuneforgeID",[232]="hideJournalCompare",[10]="hideForces"
}
local count,score=0,false
for page=1,win.designCount do
    for _,b in ipairs(win.actions) do
        local key=b.spec and b.spec[1]
        if key=="ratingMode" then
            eq(p.ratingMode,"both")
            for _,mode in ipairs({"score","best","off","both","score"}) do b.run();eq(p.ratingMode,mode) end
            score=true
        elseif key then
            for id,k in pairs(keys) do
                if key==k then
                    eq(p[key],false,key)
                    local positive=key=="rewriteKeystone"
                    eq(b.value:GetText(),positive and "끔" or "켬",key)
                    b.run()
                    eq(p[key],true,key)
                    eq(b.value:GetText(),positive and "켬" or "끔",key)
                    count=count+1
                end
            end
        end
    end
    change("category")
end
eq(count,22)
expect(score)
tab(8);change("export")
local code=win.exportData
for _,key in pairs(keys) do has(key.."=true",code) end
has("airborneOnly=true",code);has("ratingMode=score",code)
win.dismissExport()
change("defaults");change("defaults")
for _,key in pairs(keys) do eq(p[key],false,key) end
expect(not p.airborneOnly)
change("import");win.editor:SetText(code);win.editor:dispatch("OnEnterPressed");change("load")
for _,key in pairs(keys) do eq(p[key],true,key) end
expect(p.airborneOnly);eq(p.ratingMode,"score")
eq(p.anchors.challengeCombat.all.disabled,true)
eq(p.anchors.challengeCombat.all.point,"BOTTOMRIGHT")
eq(p.anchors.skyriding.all.position,"parent")
eq(p.anchors.challenge.all.offsetX,1)
report="22 separate switches + 4 rating modes, flight state, defaults and profile round trip"

local scenes={"normal","combat","instance","instanceCombat","challenge","challengeCombat","skyriding"}
for _,k in ipairs(scenes) do
    p.anchors[k]={}
    p.hiddenTypes[k]={unit=true,item=true,spell=true}
    for _,src in ipairs({"all","worldUnit","frameUnit","worldTip","frameTip","bag","actionBar","expBar","chat","other"}) do
        p.anchors[k][src]={position="parent",disabled=true,point="BOTTOMRIGHT",offsetX=25,offsetY=26,x=.65,y=.3}
        p.hiddenTypes[k][src]=true
    end
end
change("export");local long=win.exportData;win.dismissExport()
local previous=win.slot
change("import");win.editor:SetText(long);win.editor:dispatch("OnEnterPressed")
expect(win.slot~=previous,"profile length "..#long.." could not be imported")
change("defaults");change("defaults");change("load")
eq(p.anchors.skyriding.other.point,"BOTTOMRIGHT");expect(p.hiddenTypes.challengeCombat.chat)

for _,invalid in ipairs({long.." bad=1",long.." "..string.rep("a",33000),
    (long:gsub("point=BOTTOMRIGHT","point=NOTREAL",1)),(long:gsub("disabled=true","disabled=1",1))}) do
    local selected=win.slot
    change("import");win.editor:SetText(invalid);win.editor:dispatch("OnEnterPressed")
    eq(win.slot,selected)
    eq(p.anchors.skyriding.other.point,"BOTTOMRIGHT")
end
local function press(key)win:dispatch("OnGamePadButtonDown",key)end
tab(5)
expect(control("scene").selected.on)
eq(win.scene,"skyriding")
for _=1,2 do press("PADDDOWN") end
expect(control("ruleEnabled").selected.on)
local selectedRule=p.anchors.skyriding.all
press("PAD1");expect(not selectedRule.disabled)
press("PADDDOWN");press("PADDDOWN")
expect(control("point").selected.on)
press("PADDRIGHT");eq(selectedRule.point,nil)
press("PADDLEFT");eq(selectedRule.point,"BOTTOMRIGHT")
fire("GAME_PAD_DISCONNECTED");press("PADDRIGHT");eq(selectedRule.point,"BOTTOMRIGHT")
fire("GAME_PAD_CONNECTED")
tab(9)
press("PADDLEFT");eq(win.designIndex,win.designCount)
expect(control("category").selected.on)
press("PADDDOWN");expect(control("noAppearanceBorder").selected.on)
press("PAD1");eq(p.noAppearanceBorder,false)
press("PAD1");eq(p.noAppearanceBorder,true)
report=report..", D-pad and full profile "..#long.." bytes"
