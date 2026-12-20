login()
local p=N.prefs
A.Options()
local win=BayzUIReadoutPreferences
local h=N.settingsWin
local st=N.settingsState
local function control(key)
    local b=h:Row(key)
    assert(b,"missing control "..key)
    return b
end
local function change(key) control(key).press() end
local function tab(k) h:SelectTab(k) end
tab("rules")
change("airborneOnly")
expect(p.airborneOnly)
for _,scene in ipairs({"combat","instance","instanceCombat","challenge","challengeCombat","skyriding"}) do
    change("scene");eq(st.scene,scene)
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
tab("style")
local keys={
    [325]="hideKeyReward",[326]="hideKeyTime",[327]="hideKeyAffix",[328]="rewriteKeystone",
    [333]="noMawID",[339]="noGlyphID",[351]="noPetAbilityID",[352]="noAppearanceBorder",
    [353]="noAppearanceID",[354]="noIllusionBorder",[355]="noIllusionID",
    [356]="noWardrobeSetBorder",[357]="noWardrobeSetID",[358]="noConduitBorder",
    [359]="hideConduitLevel",[360]="noConduitID",[361]="noEssenceBorder",[362]="noEssenceID",
    [363]="noRuneforgeBorder",[364]="noRuneforgeID",[232]="hideJournalCompare",[10]="hideForces"
}
local labelToKey={
    ["완료·주간 보상 레벨"]="hideKeyReward",["쐐기돌 제한 시간"]="hideKeyTime",["상세 보기 속성 설명"]="hideKeyAffix",
    ["쐐기돌 설명 재구성"]="rewriteKeystone",["나락 능력 ID"]="noMawID",["문양 ID"]="noGlyphID",
    ["애완동물 기술 ID"]="noPetAbilityID",["형상 원본 품질 테두리"]="noAppearanceBorder",
    ["형상 원본 아이템 ID"]="noAppearanceID",["환영 색상 테두리"]="noIllusionBorder",
    ["환영 ID"]="noIllusionID",["형상 세트 품질 테두리"]="noWardrobeSetBorder",
    ["형상 세트 ID"]="noWardrobeSetID",["도관 품질 테두리"]="noConduitBorder",
    ["도관 아이템 레벨"]="hideConduitLevel",["도관 ID"]="noConduitID",
    ["정수 품질 테두리"]="noEssenceBorder",["아제라이트 정수 ID"]="noEssenceID",
    ["룬벼리기 테두리"]="noRuneforgeBorder",["룬벼리기 능력 ID"]="noRuneforgeID",
    ["모험 안내서 착용 비교"]="hideJournalCompare",["적 병력 기여도"]="hideForces",
    ["쐐기돌 평점"]="ratingMode",
}
local count,score=0,false
for _=1,st.designCount do
    for slotIdx=1,13 do
        local b=h:Row("style_"..slotIdx)
        if b and b.on then
            local key=labelToKey[b.label:GetText() or ""]
            if key=="ratingMode" then
                eq(p.ratingMode,"both")
                for _,mode in ipairs({"score","best","off","both","score"}) do b.press();eq(p.ratingMode,mode) end
                score=true
            elseif key then
                eq(p[key],false,key)
                local positive=key=="rewriteKeystone"
                eq(b.value:GetText(),positive and "끔" or "켬",key)
                b.press()
                eq(p[key],true,key)
                eq(b.value:GetText(),positive and "켬" or "끔",key)
                count=count+1
            end
        end
    end
    change("category")
end
eq(count,22)
expect(score)
tab("profiles");change("export")
local code=st.lastExport
for _,key in pairs(keys) do has(key.."=true",code) end
has("airborneOnly=true",code);has("ratingMode=score",code)
if BayzUISettingsDonateDialog then BayzUISettingsDonateDialog:Hide() end
change("profileDefaults");change("profileDefaults")
for _,key in pairs(keys) do eq(p[key],false,key) end
expect(not p.airborneOnly)
local imp=control("import")
imp.edit:SetText(code);imp.edit:dispatch("OnEnterPressed");change("profileLoad")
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
change("export");local long=st.lastExport
if BayzUISettingsDonateDialog then BayzUISettingsDonateDialog:Hide() end
local previous=st.slot
imp.edit:SetText(long);imp.edit:dispatch("OnEnterPressed")
expect(st.slot~=previous,"profile length "..#long.." could not be imported")
change("profileDefaults");change("profileDefaults");change("profileLoad")
eq(p.anchors.skyriding.other.point,"BOTTOMRIGHT");expect(p.hiddenTypes.challengeCombat.chat)

for _,invalid in ipairs({long.." bad=1",long.." "..string.rep("a",33000),
    (long:gsub("point=BOTTOMRIGHT","point=NOTREAL",1)),(long:gsub("disabled=true","disabled=1",1))}) do
    local selected=st.slot
    imp.edit:SetText(invalid);imp.edit:dispatch("OnEnterPressed")
    eq(st.slot,selected)
    eq(p.anchors.skyriding.other.point,"BOTTOMRIGHT")
end
local function press(key) win:dispatch("OnGamePadButtonDown",key) end
tab("rules")
control("scene"):dispatch("OnEnter")
expect(control("scene").selected.on)
eq(st.scene,"skyriding")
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
tab("style")
control("category"):dispatch("OnEnter")
press("PADDLEFT");eq(st.designIndex,st.designCount)
expect(control("category").selected.on)
press("PADDDOWN");expect(control("style_1").selected.on)
press("PAD1");eq(p.noAppearanceBorder,false)
press("PAD1");eq(p.noAppearanceBorder,true)
report=report..", D-pad and full profile "..#long.." bytes"
