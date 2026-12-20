login()
local cmd=SlashCmdList.BAYZUIREADOUT
local keys={"hideInCombat","hideInInstance","hideAlways","hideInInstanceCombat"}
local values={"unit","item","spell","all","worldUnit","frameUnit","actionBar","worldTip","frameTip","expBar",false}
local p=N.prefs
cmd("")
local win=BayzUIReadoutPreferences
local h=N.settingsWin
h:SelectTab("display")
local function row(key)
    local b=h:Row(key)
    assert(b,"missing "..key)
    return b
end
expect(row("profileHint").on)
for _,key in ipairs(keys) do
    local b=row(key)
    eq(p[key],false)
    eq(b.value.text,"없음")
    for _,value in ipairs(values) do
        b:dispatch("OnClick","LeftButton")
        eq(p[key],value,key)
        N.load()
        eq(N.prefs[key],value,key.." after reload")
    end
    b:dispatch("OnClick","RightButton")
    eq(b.value.text,"경험치바")
    b:dispatch("OnMouseWheel",-1)
    eq(b.value.text,"UI 기타")
    b:dispatch("OnMouseWheel",-1)
    eq(b.value.text,"필드 기타")
    b:dispatch("OnMouseWheel",-1)
    eq(b.value.text,"행동 단축바")
    b:dispatch("OnMouseWheel",-1)
    eq(b.value.text,"프레임 유닛")
    b:dispatch("OnMouseWheel",-1)
    eq(b.value.text,"필드 유닛")
    for _=1,6 do b.press() end
    eq(p[key],false)
end
local function pad(key) win:dispatch("OnGamePadButtonDown",key) end
pad("PADLSHOULDER");eq(h:Tab(),"items")
h:SelectTab("display")
row("offsetY").plus:dispatch("OnClick","LeftButton");eq(p.offsetY,1)
row("offsetY").minus:dispatch("OnClick","LeftButton");eq(p.offsetY,0)
row("offsetX"):dispatch("OnEnter")
pad("PADDDOWN")
for j,key in ipairs(keys) do
    pad("PADDDOWN")
    expect(row(key).selected.on,"pad focus follows display order")
    for _=1,j+3 do pad("PADDLEFT") end
    eq(p[key],values[8-j])
end
pad("PADDRIGHT");eq(p.hideInInstanceCombat,"worldUnit")
pad("PADDDOWN");expect(row("cursor").selected.on)
pad("PADDUP");expect(row("hideInInstanceCombat").selected.on)
cmd("en")
row("hideAlways"):dispatch("OnClick","RightButton")
row("hideAlways"):dispatch("OnEnter")
for _=1,4 do pad("PADDRIGHT") end
eq(row("hideAlways").value.text,"World extras")
pad("PADDRIGHT")
eq(row("hideAlways").value.text,"UI extras")
pad("PADDRIGHT");eq(row("hideAlways").value.text,"XP bar")
pad("PADDLEFT")
for _=1,4 do pad("PADDLEFT") end
eq(row("hideAlways").label.text,"Always hide")
eq(row("hideInInstanceCombat").label.text,"Hide in instance combat")
eq(row("hideInCombat").value.text,"Action bar")
eq(row("hideInInstance").value.text,"Unit frames")
eq(row("hideAlways").value.text,"World units")
eq(row("hideInInstanceCombat").value.text,"World units")
row("save").press()
local saved=p.displayProfilesV1[1]
row("copy").press()
local copied=p.displayProfilesV1[2]
expect(saved~=copied)
row("defaults").press()
eq(p.hideAlways,"worldUnit")
row("defaults").press()
for _,key in ipairs(keys) do
    eq(p[key],false)
    eq(copied[key],saved[key])
end
row("slot").press();row("load").press()
for _,key in ipairs(keys) do eq(p[key],saved[key]) end
copied.hideAlways=nil
copied.hideInInstanceCombat="invalid"
row("load").press()
eq(p.hideAlways,false);eq(p.hideInInstanceCombat,false)
eq(p.hideInCombat,"actionBar");eq(p.hideInInstance,"frameUnit")
p.hideInCombat=true;p.hideInInstance={};p.hideAlways="wrong"
N.load()
for _,key in ipairs(keys) do eq(p[key],false) end
cmd("ko")
eq(row("hideInInstanceCombat").label.text,"인스턴스 전투 중 숨김")
local allTabs={"general","units","items","display","rules","auras","icons","profiles","style"}
for _,dim in ipairs({{1500,920},{740,446}}) do
    UIParent:SetSize(dim[1],dim[2])
    for _,tk in ipairs(allTabs) do
        h:SelectTab(tk)
        local stops=h:Stops()
        for i,a in ipairs(stops) do
            expect(a.width>0 and a.height>=20 and a.height<=34)
            expect(a.x>=0 and a.x+a.width<=win.width)
            expect(-a.y>=100 and -a.y+a.height<=win.height)
            for j=1,i-1 do
                local b=stops[j]
                expect(a.x+a.width<=b.x or b.x+b.width<=a.x or
                    -a.y+a.height<=-b.y or -b.y+b.height<=-a.y,"overlapping controls")
            end
        end
    end
end
eq(A.metrics.errors,0)
report="filter settings OK ("..checkCount.." checks)"
