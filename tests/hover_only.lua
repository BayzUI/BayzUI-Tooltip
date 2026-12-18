local polls=0
function IsAltKeyDown() polls=polls+1;return alt end
local function show()
    t:Show()
    if callbacks.Show then callbacks.Show(t) end
end
function t:AddLine(text)
    self.lines=self.lines+1
    local line=_G["GameTooltipTextLeft"..self.lines]
    line:SetText(text);line:Show()
    _G["GameTooltipTextRight"..self.lines]:Hide()
    if callbacks.AddLine then callbacks.AddLine(self,text) end
end
local function plain(title,body)
    t:dispatch("OnTooltipCleared")
    t.data,t.info,t.link=nil,nil,nil
    describe({title});show()
    if callbacks.SetText then callbacks.SetText(t,title) end
    for _,line in ipairs(body) do t:AddLine(line) end
    if #body>0 then show() else step(1) end
end
login()
local function checkHover()
    local s=N.active
    local box,old,gear,other=rect(),visible(),s.compare,s.other
    lacks("Alt",old);lacks("원문 더 보기",old);lacks("/bzt detail",old)
    expect(not s.detail)
    for _,key in ipairs({"LALT","RALT"}) do
        for _,held in ipairs({true,false}) do
            alt=held
            local dirty,providers,paint=N.dirty,N.providers,A.metrics.paints
            fire("MODIFIER_STATE_CHANGED",key,held and 1 or 0)
            eq(N.dirty,dirty);eq(N.providers,providers);eq(A.metrics.paints,paint)
            stable(box,1)
            eq(visible(),old);eq(N.active,s);eq(s.compare,gear);eq(s.other,other)
            expect(not s.detail and not (BayzUIFullReadout and BayzUIFullReadout.on))
            if gear then expect(gear.on) end
        end
    end
end
for _,inCombat in ipairs({false,true}) do
    fighting=inCombat
    fire(inCombat and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    alt=true
    plain("조건",{"임무 설명","보상 내역","완료 위치"})
    has("임무 설명",visible());has("완료 위치",visible());eq(#N.active.plan,4)
    checkHover();stop()
    plain("한 줄",{});has("한 줄",visible());lacks("완료 위치",visible());checkHover();stop()
    alt=true
    C_QuestLog={
        GetQuestObjectives=function()return {{text="열쇠 1/2",finished=false},{text="완료된 목표",finished=true}} end,
        GetNextWaypointText=function()return "북쪽 문" end,
        GetTimeAllowed=function()return 200,45 end,
        GetSuggestedGroupSize=function()return 5 end,
        GetQuestDifficultyLevel=function()return 62 end}
    C_QuestLine={GetQuestLineInfo=function()return {questLineID=401,questLineName="어두운 탑"} end}
    offer(89,{"숲의 소식"},5,"quest:89")
    local text=visible()
    for _,expected in ipairs({"열쇠 1/2","북쪽 문","2:35","권장 인원","퀘스트 레벨","어두운 탑"}) do has(expected,text) end
    lacks("완료된 목표",text);lacks("연계 ID",text);lacks("아이콘 ID",text)
    checkHover();stop()
    alt=true
    offer(90,{"회복"},3,"spell:90")
    lacks("어두운 탑",visible());lacks("권장 인원",visible());checkHover();stop()
    alt=true
    unit();checkHover();stop()
    location="INVTYPE_WRIST";alt=true;N.prefs.compare=true
    surface("GetItemByID",271625)
    item(271625,{"손목띠","방어도 20"});step(2)
    expect(N.active.compare and N.active.compare.on)
    lacks("권장 인원",visible());lacks("북쪽 문",visible())
    checkHover();stop();location=nil;surface()
end
eq(polls,0,"Alt was queried")
report="keyboard-independent hover, grouped facts, warm frame reuse, plain fills and equipped comparison in/out of combat"
