WorldFrame=CreateFrame("Frame","WorldFrame",UIParent)
local plate=CreateFrame("Frame","NamePlate8",WorldFrame)
plate.namePlateUnitToken="nameplate8"
local button=CreateFrame("Button",nil,plate);button.unit="nameplate8"
local blockedReads=0
local restricted=setmetatable({IsForbidden=function()return true end},{__index=function(_,key)
    blockedReads=blockedReads+1;error("forbidden owner access: "..key)
end})
local first="Creature-0-1-2-3-9021-0001"
local second="Creature-0-1-2-3-9022-0002"
local watched="Player-1-003"
local pet="Pet-0-1-2-3-9023-0004"
local names={[first]="대법관 그림스톤",[second]="파치마리",[watched]="누리",[pet]="살쾡이"}
local zone,current,focus,anchor,writes
local plateID,mouseID,missing
C_NamePlate={GetNamePlateForUnit=function(u)if u=="mouseover" or u=="nameplate8" then return plate end end}
GetMouseFoci=function()return {focus,WorldFrame} end
IsInInstance=function()return zone~="none",zone end
UnitGUID=function(u)
    if u=="nameplate8" and plateID then return plateID end
    if u=="mouseover" and mouseID then return mouseID end
    if u=="mouseover" or u=="nameplate8" then return current end
    if u=="pet" and current==pet then return pet end
    if u=="player" then return "Player-1-999" end
end
UnitExists=function(u)return u~=missing and not rawequal(UnitGUID(u),nil) end
UnitIsUnit=function(a,b)return UnitExists(a) and UnitGUID(a)==UnitGUID(b) end
UnitIsPlayer=function(u)return UnitGUID(u)==watched or u=="player" end
UnitIsBattlePetCompanion=function(u)return UnitGUID(u)==second end
UnitName=function(u)return names[UnitGUID(u)] end
UnitHealth=function(u)return UnitGUID(u)==first and 489 or 234 end
UnitHealthMax=function()return 600 end
Enum.TooltipDataType.CompanionPet=51
t.RefreshData=function()end
t.ProcessInfo=function()end
t.GetAnchorType=function()return anchor end
t.SetAnchorType=function(_,value)anchor=value;writes=writes+1 end
t.NineSlice=CreateFrame("Frame",nil,t)
login()
local function fill(getter,owner,id,private,code)
    t:dispatch("OnTooltipCleared")
    t.owner=owner;t.token=getter=="GetUnit" and "nameplate8" or "mouseover"
    surface(getter,getter=="GetUnit" and t.token or nil)
    t.data={type=code or 2,guid=private and secret or id}
    describe(private and {secret,secret} or {names[id],"공개 설명"})
    post[t.data.type](t,t.data);t:Show();step(2)
end
local function update(id,private,clear)
    if clear then t:dispatch("OnTooltipCleared") end
    current=id;t.data={type=2,guid=private and secret or id}
    describe(private and {secret,secret} or {names[id],"갱신된 설명"})
    callbacks.RefreshData(t);step(2)
end
local function custom(id)
    live();eq(N.active.kind,"unit");eq(N.active.guid,id)
    has(names[id],N.card.pool[1].left.text)
    local x,y=N.card.x,N.card.y
    mx,my=mx+6,my-4;step(1);eq(N.card.x,x+6);eq(N.card.y,y-4)
end
local function native()
    expect(t.on and t:GetAlpha()==1,"original must be visible")
    expect(not N.active and not (N.card and N.card.on),"stale card")
    eq(anchor,"ANCHOR_CURSOR_RIGHT","lost native cursor")
    eq(t.NineSlice:GetAlpha(),0,"lost native styling")
end
local issues={}
local attempts=0
local function probe(label,fn)
    attempts=attempts+1
    t:Hide();current=nil;step(2)
    current,focus,anchor,writes=first,button,"ANCHOR_NONE",0
    plateID,mouseID,missing=nil,nil,nil
    mx,my=550,425
    local ok,err=pcall(fn)
    if not ok then
        local rec=issues[label] or {n=0,first=zone.."/"..tostring(fighting).." "..err}
        rec.n=rec.n+1;issues[label]=rec
    end
    t:Hide();current=nil;fire("UPDATE_MOUSEOVER_UNIT");step(2)
    eq(blockedReads,0);eq(A.metrics.errors,0)
end
for _,area in ipairs({"none","party","raid"}) do
    zone=area;fire("ZONE_CHANGED_NEW_AREA")
    for _,combat in ipairs({false,true}) do
        fighting=combat;fire(combat and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        for _,route in ipairs({"GetUnit","GetWorldCursor"}) do
            local host=route=="GetUnit" and button or UIParent
            for _,id in ipairs({first,second,pet,watched}) do
                probe(route..": public initial",function()
                    current=id;fill(route,host,id,false,id==second and 51 or 2)
                    custom(id);eq(N.active.petLayout==true,id==pet or id==second)
                end)
            end
            probe(route..": restricted refresh after clear",function()
                fill(route,host,first,true);native()
                anchor="ANCHOR_BOTTOMRIGHT";update(first,true,true);native()
            end)
            probe(route..": private to public RefreshData",function()
                fill(route,host,first,true);native()
                update(first,false,false);custom(first);has("갱신된 설명")
            end)
            probe(route..": public to private RefreshData",function()
                fill(route,host,first);custom(first)
                step(80);update(first,true,false);native()
            end)
            probe(route..": public RefreshData same line count",function()
                fill(route,host,first);custom(first)
                step(80);update(first,false,false);custom(first);has("갱신된 설명")
            end)
            probe(route..": public RefreshData replacement",function()
                fill(route,host,first);custom(first);step(80)
                update(second,false,false);custom(second);lacks(names[first],visible())
            end)
            probe(route..": public subject replacement at zone event",function()
                fill(route,host,first);custom(first);step(80)
                current=second;t.data={type=2,guid=second}
                describe({names[second],"새 대상"});fire("ZONE_CHANGED_NEW_AREA");step(2)
                custom(second);lacks(names[first],visible())
            end)
            probe(route..": public packet with forbidden owner",function()
                fill(route,restricted,first);custom(first)
            end)
        end
        probe("plate focus lost but same mouseover",function()
            fire("UPDATE_MOUSEOVER_UNIT");step(2)
            expect(N.active and N.active.dungeonHover and N.card.on,"no initial plate")
            focus=WorldFrame;step(2,.06)
            eq(N.active~=nil,zone~="none","unverified field focus")
        end)
        probe("old non-unit source hides on following frame",function()
            t.owner=UIParent;surface("GetSpellByID",5)
            offer(5,{"스킬","설명"},3);step(2);live()
            fire("UPDATE_MOUSEOVER_UNIT");step(1)
            eq(N.active.kind,"spell");t:Hide();step(2)
            expect(N.active and N.active.dungeonHover and N.active.guid==first and N.card.on,"plate hover lost")
        end)

        local function reject(label,token,guid,plateGuid,mouseGuid,absent)
            probe("reject private owner: "..label,function()
                plateID,mouseID,missing=plateGuid,mouseGuid,absent
                t:dispatch("OnTooltipCleared");t.owner=restricted;t.token="mouseover"
                surface("GetUnit",token)
                t.data={type=2,guid=guid,unitToken="nameplate8"}
                describe({names[first],"공개 설명"})
                eq(N.subject(t,"unit",t.data),nil,"accepted "..label)
                post[2](t,t.data);t:Show();step(2);native()
                eq(t:GetOwner(),restricted)
            end)
        end
        reject("plate recycled","nameplate8",first,second)
        reject("pointer changed","nameplate8",first,nil,second)
        reject("different packet","nameplate8",second)
        reject("private packet","nameplate8",secret)
        reject("missing packet GUID","nameplate8",nil)
        reject("private nameplate GUID","nameplate8",first,secret)
        reject("private mouseover GUID","nameplate8",first,nil,secret)
        reject("missing plate","nameplate8",first,nil,nil,"nameplate8")
        reject("missing mouseover","nameplate8",first,nil,nil,"mouseover")
        reject("private token",secret,first)
        reject("absent token",nil,first)
        reject("not a plate","mouseover",first)
        reject("derived token","nameplate8target",first)
    end
end
local out={}
for key,entry in pairs(issues) do out[#out+1]=key.." x"..entry.n.." "..entry.first end
table.sort(out)
report="unit_probe "..attempts.." cases, "..#out.." issue groups\n"..table.concat(out,"\n")
assert(#out==0,report)
