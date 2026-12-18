Enum.TooltipDataType.OtherPublic=919
local ref=CreateFrame("GameTooltip","ItemRefTooltip",UIParent)
ref.NineSlice=CreateFrame("Frame",nil,ref)
ref:Hide()
login()
local area=false
IsInInstance=function()return area end
local xp=CreateFrame("Frame","MockXP",UIParent)
xp:Show();xp.ExhaustionTick=CreateFrame("Frame",nil,xp);xp.ExhaustionTick:Show()
local function present(owner)
    t:SetOwner(owner);describe({"경험치", "휴식 상태"});t:Show();step(1)
end
local function shown(visibleNow,kind)
    eq(t:GetAlpha(),0)
    eq(N.active.kind,kind or "expBar")
    if visibleNow then live();has("경험치",visible());has("휴식 상태",visible())
    else expect(N.active.filtered and not (N.card and N.card.on)) end
end
local function done()
    t:Hide();step(1);eq(t:GetAlpha(),1);expect(not N.pump.on)
end
for k,key in ipairs({"hideAlways","hideInCombat","hideInInstance","hideInInstanceCombat"}) do
    N.prefs[key]="expBar"
    for _,fight in ipairs({false,true}) do
        for _,instance in ipairs({false,true}) do
            fighting,area=fight,instance
            local hidden=k==1 or k==2 and fight or k==3 and instance or k==4 and fight and instance
            present(xp.ExhaustionTick)
            shown(not hidden)
            change("shift",true);shown(true)
            change("shift",false);shown(not hidden)
            done()
        end
    end
    N.prefs[key]=false
end
N.prefs.hideInCombat="expBar"
fighting,area=false,false
present(xp);shown(true)
fighting=true;fire("PLAYER_REGEN_DISABLED");step(1);shown(false)
fighting=false;fire("PLAYER_REGEN_ENABLED");step(1);shown(true)
done()
N.prefs.hideAlways="expBar"
GetMouseFoci=function()return {xp}end
present(UIParent);shown(false);done()
GetMouseFoci=nil
local other=CreateFrame("Frame",nil,UIParent)
other:Show();present(other);shown(true,"text");done()
N.prefs.hideInCombat=false;N.prefs.hideAlways=false;present(xp);shown(true);done()

t.NineSlice=CreateFrame("Frame",nil,t)
t:SetOwner(other);describe({});t:Show();eq(t.NineSlice:GetAlpha(),0)
describe({"열기","세부 설명"});callbacks.Show(t);local r=rect()
has("세부 설명",visible());eq(t.NineSlice:GetAlpha(),1)
for i=1,30 do
    t:dispatch("OnTooltipCleared");describe({"열기","갱신 "..i});callbacks.Show(t);stable(r,1)
    has("갱신 "..i,visible())
end
stop()
offer(24,{"다른 유형","설명"},919);live();eq(N.active.kind,"text");eq(N.active.id,nil);stop()

guid="Creature-0-1-2-3-900-1"
t:SetOwner(UIParent);surface("GetWorldCursor")
t.data={type=2,guid=guid}
describe({"검은손부대 집행자","검은손 부대","레벨 42","인간형"});t:Show()
live();eq(N.active.unit,"mouseover");has("Lv.42",visible());has("검은손 부대",visible())
ref:Show();eq(ref.NineSlice:GetAlpha(),0);eq(ref:GetAlpha(),1);live()
ref:Hide();eq(ref.NineSlice:GetAlpha(),1);stop()

t.data={type=2,guid="Creature-0-1-2-3-999-2"}
describe({"다른 대상","인간형"});t:Show();live()
eq(N.active.kind,"unittext");expect(not N.card.meter.on);lacks("검은손",visible())
stop()

fighting=true
t.data={type=2,guid=secret}
describe({"공개 이름",secret});t:Show()
eq(t:GetAlpha(),1);eq(t.NineSlice:GetAlpha(),0);expect(not N.active and not N.card.on)
expect(rawequal(GameTooltipTextLeft2.text,secret));stop();eq(t.NineSlice:GetAlpha(),1)
t.data=nil;surface();t.hasMoney=1;offer(7,{"금액 표시"},3)
eq(t.NineSlice:GetAlpha(),0);eq(t.hasMoney,1);eq(t:GetAlpha(),1);stop()
t.hasMoney=nil
local frame=CreateFrame("Frame",nil,t)
t.ItemTooltip=frame;offer(8,{"보상"},5)
eq(t.NineSlice:GetAlpha(),0);eq(t:GetAlpha(),1);expect(frame.on);stop();frame:Hide()
fighting=false;eq(A.metrics.errors,0);eq(t.NineSlice:GetAlpha(),1)
report="XP x16, plain text x30, unknown type, world cursor, missing token, secret, money, embedded and ItemRef OK"
