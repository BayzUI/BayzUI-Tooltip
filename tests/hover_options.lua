local saved={revealKey="alt",hideInCombat="spell",hiddenTypes={instance={bag=true}},
    displayProfilesV1={
        {revealKey="alt",hideInInstance="item"},
        {revealKey="ctrl",hideAlways="unit"},
        {revealKey="PADRTRIGGER",hideInCombat="spell"},
    }}
BayzUI_TooltipDB.readerV1=saved
login()
local p=N.prefs
eq(p.revealKey,"shift");eq(p.hideInCombat,"spell");expect(p.hiddenTypes.instance.bag)
local profiles=p.displayProfilesV1
eq(profiles[1].revealKey,"shift");eq(profiles[1].hideInInstance,"item")
eq(profiles[2].revealKey,"ctrl");eq(profiles[2].hideAlways,"unit")
eq(profiles[3].revealKey,"PADRTRIGGER");eq(profiles[3].hideInCombat,"spell")
local cmd=SlashCmdList.BAYZUIREADOUT
cmd("")
local win=BayzUIReadoutPreferences
local h=N.settingsWin
local function control(key)
    local b=h:Row(key)
    assert(b,"missing control "..key)
    return b
end
local function noAlt()
    lacks("Alt",h:Part("help"):GetText())
    for _,button in ipairs(h:Stops()) do
        if button.label then lacks("Alt",button.label:GetText() or "") end
    end
end
local allTabs={"general","units","items","display","rules","auras","icons","profiles","style"}
for _,locale in ipairs({"en","ko"}) do
    cmd(locale)
    for _,tk in ipairs(allTabs) do h:SelectTab(tk);noAlt() end
    h:SelectTab("style")
    local first=N.settingsState.designIndex
    repeat control("category").press();noAlt() until N.settingsState.designIndex==first
    h:SelectTab("rules")
    local reveal=control("revealKey")
    reveal:dispatch("OnEnter")
    for _,key in ipairs({"ctrl","none","PADLSHOULDER","PADRSHOULDER","PADLTRIGGER","PADRTRIGGER","shift"}) do
        win:dispatch("OnGamePadButtonDown","PADDRIGHT")
        eq(p.revealKey,key);noAlt()
    end
end

h:SelectTab("profiles")
local function import(key)
    local imp=control("import")
    imp.edit:SetText("BayzUI-Tooltip/1 position=cursor compare=true hideAlways=spell revealKey="..key)
    imp.edit:dispatch("OnEnterPressed")
end
import("alt");eq(N.settingsState.slot,4);eq(profiles[4].revealKey,"shift")
eq(profiles[4].hideAlways,"spell");eq(p.hideAlways,false)
import("invalid");eq(profiles[5],nil)
control("profileLoad").press()
eq(p.hideAlways,"spell");eq(p.revealKey,"shift")
control("export").press()
has("revealKey=shift",N.settingsState.lastExport);lacks("revealKey=alt",N.settingsState.lastExport)
if BayzUISettingsDonateDialog then BayzUISettingsDonateDialog:Hide() end
win:Hide()
surface("GetSpellByID",32);offer(32,{"회복"},3);step(1)
expect(N.active.filtered);expect(not A.OpenDetails())
change("alt",true);expect(N.active.filtered)
change("alt",false);expect(N.active.filtered)
change("shift",true);live();change("shift",false);expect(N.active.filtered)
stop()

p.hideAlways=false;location="INVTYPE_WRIST"
surface("GetItemByID",271625)
for _,compare in ipairs({false,true}) do
    p.compare=compare
    local body={"바람의 손목띠"}
    for j=2,45 do body[j]="기록 "..j end
    item(271625,body);step(2)
    local s=N.active
    local side,rows,detail,top=s.compare,s.compareRows,s.detail,s.top
    local text=full()
    local function original()
        eq(N.active,s);eq(s.detail,detail);eq(s.compare,side)
        eq(s.compareRows,rows);eq(s.top,top);eq(full(),text)
        if compare then expect(side and side.on) else expect(not side or not side.on) end
    end
    cmd("detail")
    local page=BayzUIFullReadout
    expect(page.on and #page.pages>1)
    local content=table.concat(page.pages,"\n")
    has("기록 45",content);has("271625",content);has("착용한 손목",content)
    original()
    page:dispatch("OnGamePadButtonDown","PADRSHOULDER");eq(page.index,2)
    page:dispatch("OnGamePadButtonDown","PADBACK");expect(not page.on)
    original()
    local summarize=N.summarize
    N.summarize=function() error("optional detail temporarily unavailable") end
    expect(A.OpenDetails());N.summarize=summarize
    has("기록 45",table.concat(page.pages,"\n"));original()
    stop();expect(page.on);has("기록 45",table.concat(page.pages,"\n"))
    page:Hide()
end

inspectSetup()
surface("GetUnit","mouseover")
local r=unit();stable(r,20);eq(requests,1)
fire("INSPECT_READY",UnitGUID("mouseover"));step(1)
local originalText=full()
has("14 / 37",originalText);has("71.0",originalText)
expect(A.OpenDetails())
local transcript=table.concat(BayzUIFullReadout.pages,"\n")
has("14 / 37",transcript);has("71.0",transcript)
eq(requests,1);eq(full(),originalText)
BayzUIFullReadout:Hide();stop()
eq(A.metrics.errors,0)
report="modifier migration, profiles, keyboard and pad reveal, hover isolation, comparison and full-text snapshots"
