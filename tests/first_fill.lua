local belt,id,link="시험 요대",271201,"item:271201"
local wornID,wornLink=990001,"item:990001"
local ready,wornReady=false,false
ITEM_QUALITY_COLORS={[3]={r=0,g=.44,b=.87}}
local final={belt,"획득 시 귀속","허리","방어도 104","힘 +3","체력 +7","최소 요구 레벨 15","판매 가격: 5은 5동"}
C_Item.GetItemInfo=function(key)
    if key==link and not ready then return end
    return key==link and belt or "장착 허리",key,3,40,15,"방어구","",1,"INVTYPE_WAIST",132000,505
end
C_Item.GetItemInfoInstant=function(key)
    return key==link and id or wornID,"","","INVTYPE_WAIST",132000
end
function GetInventoryItemLink(unit,slot) if slot==6 then return wornLink end end
function GetInventoryItemQuality(unit,slot) if slot==6 then return 3 end end
C_Item.GetItemQualityColor=function() return 0,.44,.87 end
function C_TooltipInfo.GetInventoryItem(_,slot)
    if slot~=6 then return end
    local lines={{leftText="장착 허리"},{leftText="방어도 102"},{leftText=wornReady and "시험 의복 (8/8)" or "시험 의복 (0/0)"}}
    if wornReady then for i=1,8 do lines[#lines+1]={leftText="부위 "..i} end end
    lines[#lines+1]={leftText="세트 효과: 시험"}
    return {id=wornID,hyperlink=wornLink,lines=lines}
end
function GameTooltipTextLeft1:GetTextColor()
    if ready then return 0,.44,.87,1 end
    return 1,0,0,1
end
function t:SetHyperlink(v)
    surface("GetHyperlink",v)
    offer(id,ready and final or {belt},1,v)
end
login()
local function enter() ChatFrame1:dispatch("OnHyperlinkEnter",link);step(2);live() end
local function leave() ChatFrame1:dispatch("OnHyperlinkLeave",link);stop() end
enter()
local s=N.active
eq(s.ink[1],1,"placeholder title");eq(#s.plan,1);eq(s.quality,nil)
has("(0/0)",full())
local first=rect()
ready,wornReady=true,true
describe(final)
post[1](t,t.data)
fire("GET_ITEM_INFO_RECEIVED",id,true)
fire("ITEM_DATA_LOAD_RESULT",id,true)
fire("ITEM_DATA_LOAD_RESULT",wornID,true)
step(150)
eq(N.active,s,"same hover");eq(s.quality,3);eq(#s.body,#final)

eq(s.ink[1],0,"title colour");eq(N.card.pool[1].left.bzRed,0);eq(N.card.accent[1],0,"border colour")
has("방어도 104",visible());lacks("원문",visible())
has("(8/8)",full());lacks("(0/0)",full())
local settled=rect()
expect(settled~=first,"rows settled")

local longer={}
for i,v in ipairs(final) do longer[i]=v end
longer[#longer+1]="추가 설명 한 줄"
describe(longer);post[1](t,t.data)
stable(settled,30)
leave();enter()
eq(N.active.ink[1],0);has("방어도 104",visible());has("(8/8)",full())
leave()

ready=true
enter()
local whole=rect()
describe(longer);post[1](t,t.data)
stable(whole,30)
leave()
-- A use effect that arrives after the first layout takes the slot of a one-line row
local effect="사용 효과: 복잡한 구조의 자물쇠가 달린 문을 폭파하여 엽니다. (1초 후 재사용 가능)"
local costs="제작 시 개당 26은 65동  ·  제작 순익 +20은 21동 (+76%) 그리고 더 긴 설명이 이어집니다"
local early={belt,"요구 사항: 기계공학 (200)","판매 가격: 9은",costs,"BayzUI - Professions"}
local late={belt,effect,"요구 사항: 기계공학 (200)","판매 가격: 9은",costs,"BayzUI - Professions"}
GameTooltipTextLeft1.GetTextColor=function() return 0,.44,.87,1 end
describe(early);final=early
enter();step(2)
local s=N.active
local firstPlan=s.plan
describe(late);post[1](t,t.data);step(3)
eq(N.active,s,"same hover");expect(s.plan~=firstPlan,"late effect must be laid out again")
local probe=N.card.probe
for i=2,#s.plan do
    probe:SetWidth(s.plan[i].textWidth);probe:SetText(s.body[i][1])
    expect(math.ceil(probe:GetStringHeight())<=s.plan[i].height,"row "..i.." is cut")
end
eq(#s.plan,#s.body,"no row dropped")
local kept=s.plan
step(60)
eq(s.plan,kept,"laid out once")
leave()
eq(A.metrics.errors,0)
report="placeholder first fill settles once: colour, rows and worn set OK"
