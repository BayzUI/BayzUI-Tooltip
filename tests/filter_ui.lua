login()
local cmd=SlashCmdList.BAYZUIREADOUT
local controls={3,4,12,13}
local keys={"hideInCombat","hideInInstance","hideAlways","hideInInstanceCombat"}
local values={"unit","item","spell","all","worldUnit","frameUnit","actionBar","worldTip","frameTip","expBar",false}
local p=N.prefs
cmd("")
local win=BayzUIReadoutPreferences
win.tabs[4].run()
local rows=win.actions
local function focused(index)
    for i,b in ipairs(win.actions) do eq(b.selected.on,i==index,"selected control "..i) end
end
eq(#rows,14)
expect(win.profileHint.on)
focused(1)
for j,key in ipairs(keys) do
    local b=rows[controls[j]]
    eq(p[key],false)
    eq(b.value.text,"없음")
    for _,value in ipairs(values) do
        b:dispatch("OnClick","LeftButton")
        focused(controls[j])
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
    for i=1,6 do b.run() end
    eq(p[key],false)
end
local function pad(key) win:dispatch("OnGamePadButtonDown",key) end
pad("PADLSHOULDER");eq(win.tab,3);focused(1)
win.actions[4]:dispatch("OnClick","LeftButton");focused(4)
win.actions[4]:dispatch("OnClick","LeftButton");focused(4)
win.tabs[4]:dispatch("OnClick","LeftButton");focused(1)
rows[2].plus:dispatch("OnClick","LeftButton");focused(2)
rows[2].minus:dispatch("OnClick","LeftButton");focused(2)
pad("PADDUP");focused(1)
pad("PADDDOWN")
for j,index in ipairs(controls) do
    pad("PADDDOWN")
    expect(rows[index].selected.on,"pad focus follows display order")
    for step=1,j+3 do pad("PADDLEFT") end
    eq(p[keys[j]],values[8-j])
end
pad("PADDRIGHT");eq(p.hideInInstanceCombat,"worldUnit")
pad("PADDDOWN");expect(rows[5].selected.on)
pad("PADDUP");expect(rows[13].selected.on)
cmd("en")
rows[12]:dispatch("OnClick","RightButton")
for i=1,4 do pad("PADDRIGHT") end
eq(rows[12].value.text,"World extras")
pad("PADDRIGHT")
eq(rows[12].value.text,"UI extras")
pad("PADDRIGHT");eq(rows[12].value.text,"XP bar")
pad("PADDLEFT")
for i=1,4 do pad("PADDLEFT") end
eq(rows[12].label.text,"Always hide")
eq(rows[13].label.text,"Hide in instance combat")
eq(rows[3].value.text,"Action bar")
eq(rows[4].value.text,"Unit frames")
eq(rows[12].value.text,"World units")
eq(rows[13].value.text,"World units")
rows[8].run()
local saved=p.displayProfilesV1[1]
rows[10].run()
local copied=p.displayProfilesV1[2]
expect(saved~=copied)
rows[11].run()
eq(p.hideAlways,"worldUnit")
rows[11].run()
for _,key in ipairs(keys) do
    eq(p[key],false)
    eq(copied[key],saved[key])
end
rows[7].run();rows[9].run()
for _,key in ipairs(keys) do eq(p[key],saved[key]) end
copied.hideAlways=nil
copied.hideInInstanceCombat="invalid"
rows[9].run()
eq(p.hideAlways,false);eq(p.hideInInstanceCombat,false)
eq(p.hideInCombat,"actionBar");eq(p.hideInInstance,"frameUnit")
p.hideInCombat=true;p.hideInInstance={};p.hideAlways="wrong"
N.load()
for _,key in ipairs(keys) do eq(p[key],false) end
cmd("ko")
eq(rows[13].label.text,"인스턴스 전투 중 숨김")
for _,dim in ipairs({{1500,920},{740,446}}) do
    UIParent:SetSize(dim[1],dim[2])
    eq(#win.tabs,9)
    for tab=1,#win.tabs do
        win.tabs[tab].run()
        eq(win.profileHint.on,tab==4)
        for i,a in ipairs(win.actions) do
            expect(a.width>0 and a.height>=26 and a.height<=34)
            expect(a.x>=0 and a.x+a.width<=win.width)
            expect(-a.y>=144 and -a.y+a.height<=win.height)
            for j=1,i-1 do
                local b=win.actions[j]
                expect(a.x+a.width<=b.x or b.x+b.width<=a.x or
                    -a.y+a.height<=-b.y or -b.y+b.height<=-a.y,"overlapping controls")
            end
        end
    end
end
eq(A.metrics.errors,0)
report="filter settings OK ("..checkCount.." checks)"
