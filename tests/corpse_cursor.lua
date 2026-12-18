local zone,where,ox,oy,writes="none",nil,nil,nil,0
local name="썩은담즙 누더기골렘"
local rows={name,"레벨 60 (정예)","시체","전리품: 매운 부패"}
local id="Creature-0-12-4-22-1234-001"
WorldFrame=CreateFrame("Frame","WorldFrame",UIParent)
UnitName=function(u)if u=="mouseover" then return name end end
UnitIsDead=function()return true end
UnitGUID=function(u)if u=="mouseover" then return id end end
UnitExists=function(u)return u=="mouseover" end
UnitLevel=function()return 60 end
UnitClassification=function()return "elite" end
IsInInstance=function()return zone~="none",zone end
t.NineSlice=CreateFrame("Frame",nil,t)
t.GetAnchorType=function()return where end
t.SetAnchorType=function(_,k,x,y)where,ox,oy=k,x,y;writes=writes+1 end
t.RefreshData=function()end
login()

N.prefs.offsetX,N.prefs.offsetY=18,18
local count,errors=0,{}
local function test(getter,kind,mode)
    mx,my=641,383
    t:dispatch("OnTooltipCleared")
    t.owner=UIParent;t.token="mouseover"
    where,ox,oy="ANCHOR_CURSOR",0,0
    surface(getter or nil,getter=="GetUnit" and "mouseover" or nil)
    t.data=kind and {type=kind,guid=kind==2 and id or nil} or nil
    t.hasMoney=mode=="coin" or nil
    describe(rows)
    if mode=="private" then
        t.data.guid=secret
        GameTooltipTextLeft4.text=secret
    end
    if kind and mode~="no post" then post[kind](t,t.data) end
    t:Show();step(1)
    count=count+1
    if N.active then
        local b=live()
        has(name,visible());has("시체",visible());has(rows[4],visible())
        local x,y=b.x,b.y
        expect(x>=mx+17 or x+b.width<=mx-17,"pointer under centre of card")
        mx,my=mx+7,my+11;step(1);eq(b.x,x+7);eq(b.y,y+11)
    else
        eq(t:GetAlpha(),1);eq(t.NineSlice:GetAlpha(),0)
        if where~="ANCHOR_CURSOR_RIGHT" or ox~=18 or oy~=18 then
            errors[#errors+1]=zone.." "..tostring(fighting).." "..tostring(getter).." "..tostring(kind).." "..mode.." "..where
        end
        if mode~="private" then eq(GameTooltipTextLeft4.text,rows[4]) end
        local n=writes;step(20);eq(writes,n,"anchor churn")
        where="ANCHOR_CURSOR";callbacks.RefreshData(t);step(1)
        if where~="ANCHOR_CURSOR_RIGHT" then errors[#errors+1]="centred after refresh" end
        mx=1491;step(1)
        if where~="ANCHOR_CURSOR_LEFT" or ox~=-18 then errors[#errors+1]="did not flip at edge" end
    end
    stop();t.hasMoney=nil
end
for _,place in ipairs({"none","party","raid"}) do
    zone=place;fire("ZONE_CHANGED_NEW_AREA")
    for _,combat in ipairs({false,true}) do
        fighting=combat;fire(combat and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        for _,via in ipairs({"GetUnit","GetWorldCursor"}) do
            test(via,2,"public");test(via,2,"coin");test(via,2,"private")
        end
        test("GetWorldCursor",6,"public");test("GetWorldCursor",6,"coin")
        test("GetWorldCursor",6,"no post");test(nil,nil,"coin")
    end
end
eq(A.metrics.errors,0)
report=count.." elite corpse hovers, public and private rows, loot widgets, world object, missing getter and no post, "..#errors.." anchor failures"
expect(#errors==0,report.."\n"..table.concat(errors,"\n"))
