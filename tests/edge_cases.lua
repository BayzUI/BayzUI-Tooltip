login()
mx,my=480,420
local exists,other=true,secret
local original=UnitName
UnitName=function(u)
    if u=="mouseovertarget" then return other end
    return original(u)
end
UnitExists=function(u)
    if u=="mouseovertarget" then return exists end
    return true
end
guid="Creature-0-1-2-3-9936-001"
local position=unit("경비병")
lacks("대상 없음",visible());has("확인 불가",visible())
exists=false;other=nil;fire("UNIT_TARGET","mouseover");step(1)
has("대상 없음",visible());eq(rect(),position)
exists=true;other="달빛";fire("UNIT_TARGET","mouseover");step(1)
has("달빛",visible());eq(rect(),position)
stop()
local function object(name)
    surface("GetWorldCursor")
    offer(0,{name},6);step(1)
    has(name,visible())
    return live().width
end
local narrow=object("문")
local wide=object("오래된 마법사의 보관함")
expect(wide>narrow,"two unnamed world objects shared a layout")
stop()
location="INVTYPE_WRIST"
BayzUI_BestGear={PeekTooltipComparison=function()return {verified=true,review=true,score=52.1,delta=-3,spec="회복"} end}
surface("GetItemByID",195)
item(195,{"손목보호구","손목"});step(2)
has("손목보호구",visible())
eq(A.metrics.errors,0)
stop()
report="restricted target, changing target without resize, anonymous object identities and incomplete assessment"
