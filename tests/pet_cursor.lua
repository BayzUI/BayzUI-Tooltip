local zone,ratio="none",1
IsInInstance=function()return zone~="none",zone end
WorldFrame=CreateFrame("Frame","WorldFrame",UIParent)
local current
local pet="Pet-0-1-2-3-9023-004"
local npc="Creature-0-1-2-3-9021-001"
UnitGUID=function(u)if u=="mouseover" then return current elseif u=="pet" then return pet end end
UnitIsUnit=function(a,b)return UnitGUID(a)~=nil and UnitGUID(a)==UnitGUID(b) end
UnitExists=function(u)return UnitGUID(u)~=nil end
UnitName=function(u)return UnitGUID(u)==pet and "살쾡이" or "대법관 그림스톤" end
UnitIsPlayer=function()return false end
UnitPlayerControlled=function()return false end
UIParent.GetEffectiveScale=function()return ratio end
UIParent:SetSize(1508,782)
local where,dx,dy,writes
t.GetAnchorType=function()return where end
t.SetAnchorType=function(_,k,x,y)where,dx,dy,writes=k,x,y,writes+1 end
t.NineSlice=CreateFrame("Frame",nil,t)
login()
local p=N.prefs
p.position,p.forceCursor,p.anchors="cursor",false,{}
p.offsetX,p.offsetY=18,18
local function fill(isPrivate)
    t:dispatch("OnTooltipCleared")
    t.owner=UIParent
    surface("GetWorldCursor")
    t.data={type=2,guid=isPrivate and secret or current}
    describe(isPrivate and {secret,secret} or {UnitName("mouseover"),"레벨 52"})
    post[2](t,t.data);t:Show();step(1)
end
local points={{753,391},{775,390},{100,40},{2,780},{1504,779},{1506,3},{1420,392},{754,390}}
local count=0
local function away()
    local b=live()
    inside(b)
    local x,y=mx/ratio,my/ratio
    expect(b.x-x>=12 or x-b.x-b.width>=12 or b.y-y>=12 or y-b.y-b.height>=12,"pointer covered by card")
    count=count+1
end
local function run()
    writes=0;where="ANCHOR_CURSOR"
    mx,my=753*ratio,391*ratio
    fill(false)
    local width,height=N.card.width,N.card.height
    for _,xy in ipairs(points) do
        mx,my=xy[1]*ratio,xy[2]*ratio
        step(1);away()
        eq(N.card.width,width);eq(N.card.height,height)
    end
    local box=rect();mx=secret;stable(box,1);stop()

    mx,my=530*ratio,325*ratio
    where="ANCHOR_CURSOR";writes=0;fill(true)
    eq(where,"ANCHOR_CURSOR_RIGHT","centred native tooltip")
    eq(dx,18);eq(dy,18);eq(writes,1)
    expect(not N.active and not N.card.on);eq(t.NineSlice:GetAlpha(),0)
    for i=1,15 do mx=mx+ratio;step(1) end
    eq(writes,1)
    mx=1490*ratio;step(1)
    eq(where,"ANCHOR_CURSOR_LEFT");eq(dx,-18);eq(dy,18);eq(writes,2)
    mx=10*ratio;step(1);eq(where,"ANCHOR_CURSOR_RIGHT");eq(writes,3)

    fill(true);eq(writes,3)
    mx=1490*ratio;step(1)
    eq(where,"ANCHOR_CURSOR_LEFT","stale side after refill");eq(dx,-18);eq(writes,4)
    fill(true);eq(writes,4)
    mx=10*ratio;fill(true)
    eq(where,"ANCHOR_CURSOR_RIGHT","stale side on opposite edge");eq(dx,18);eq(writes,5)
    step(10);eq(writes,5)
    stop()

    where="ANCHOR_NONE";mx,my=secret,242*ratio
    fill(false)
    expect(not N.card.on,"guessed screen centre");eq(t:GetAlpha(),1)
    eq(t.NineSlice:GetAlpha(),0);eq(where,"ANCHOR_CURSOR_RIGHT")
    mx=129*ratio;step(1);away()
    eq(N.card.x,147);eq(N.card.y,260)
    stop()
end
for _,area in ipairs({"none","party","raid"}) do
    zone=area;fire("ZONE_CHANGED_NEW_AREA")
    for _,on in ipairs({false,true}) do
        fighting=on;fire(on and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        for _,scale in ipairs({1,.75,1.25}) do
            ratio=scale
            for _,id in ipairs({pet,npc}) do current=id;run() end
        end
    end
end
eq(A.metrics.errors,0)
report=count.." cursor clearance checks, pet/NPC, 3 scales, 6 scenes, private rows and unavailable initial pointer"
