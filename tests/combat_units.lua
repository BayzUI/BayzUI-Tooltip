Enum.TooltipDataType.CompanionPet=51
Enum.TooltipDataType.BattlePet=52
t.RefreshData=function()end
local anchor,changes,assignments="ANCHOR_NONE",0,0
t.GetAnchorType=function()return anchor end
t.SetAnchorType=function(self,v)
    expect(not self.protected and not self.blocked)
    anchor,changes=v,changes+1
end
t.SetOwner=function()assignments=assignments+1 end
t.NineSlice=CreateFrame("Frame",nil,t)
login()
fighting=true;fire("PLAYER_REGEN_DISABLED")
IsInInstance=function()return true,"party" end
local npc="Creature-0-1-2-3-9021-001"
local pet="Creature-0-1-2-3-9022-002"
local who=npc
local bossName,petName="대법관 그림스톤","파치마리"
local function name()return who==npc and bossName or petName end
UnitExists=function(u)return u=="mouseover" end
UnitGUID=function(u)if u=="mouseover" then return who end end
UnitName=function(u)if u=="mouseover" then return name() end end
UnitIsPlayer=function()return false end
UnitLevel=function()return who==npc and 52 or 1 end
UnitClassification=function()return who==npc and "elite" or "normal" end
UnitIsBattlePetCompanion=function(u)return u=="mouseover" and who==pet end
local illegal=0
local plate=setmetatable({IsForbidden=function()return true end},{__index=function(self,k)
    illegal=illegal+1;error("private nameplate accessed "..k)
end})
local function world(owner,body,id,code,showOnly)
    t:dispatch("OnTooltipCleared")
    surface("GetWorldCursor")
    t.owner=owner
    t.data={type=code or 2,guid=id}
    describe(body)
    if not showOnly then post[t.data.type](t,t.data) end
    t:Show();step(2)
end
local function follows()
    local r=rect()
    stable(r,20)
    local c=live()
    local x,y,w,h=c.x,c.y,c.width,c.height
    mx,my=mx+17,my+3;step(1)
    eq(c.x,x+17);eq(c.y,y+3);eq(c.width,w);eq(c.height,h)
    stable(rect(),10)
end
local function original()
    expect(t.on and t:GetAlpha()==1 and not N.active and not N.pump.on and not (N.card and N.card.on))
end
mx,my=544,421
for _,noPost in ipairs({false,true}) do
    world(plate,{bossName,"레벨 52 (정예)","인간형",secret},npc,2,noPost)
    live();eq(N.active.unit,"mouseover");eq(N.active.owner,UIParent)
    eq(N.active.guid,npc);eq(N.active.id,9021)
    has(bossName,visible());has("52",visible());follows();eq(illegal,0)
    stop()
end

who=pet;anchor="ANCHOR_BOTTOMRIGHT"
world(plate,{bossName,secret},npc)
original();eq(anchor,"ANCHOR_CURSOR_RIGHT");eq(illegal,0);stop()
for _,code in ipairs({2,51,52}) do
    world(UIParent,{petName,"아라미의 친구","1 레벨 동물 애완동물",secret},pet,code)
    live();expect(N.active.petLayout);eq(N.active.unit,"mouseover")
    has(petName,visible());has("아라미",visible());lacks(bossName,visible())
    follows();stop()
end

surface("GetCompanionPet",15)
offer(15,{"도감 애완동물","수집"},51);step(1)
live();eq(N.active.kind,"companionpet");expect(not N.active.unit);stop()

local reads=0
register("noUnitText",function()reads=reads+1 end,"unittext")
world(UIParent,{petName,"1 레벨 동물 애완동물"},secret)
live();eq(N.active.kind,"unittext");eq(N.active.unit,nil);eq(N.active.guid,nil)
expect(not N.card.meter.on and not N.card.bound);has(petName,visible());follows()
expect(not A.Publish(A.Current(),"extra","오래된 값","이전 대상",true));eq(reads,0)
stop()

for _,host in ipairs({UIParent,plate}) do
    anchor="ANCHOR_NONE"
    local before=changes
    world(host,{petName,secret},secret)
    original();eq(t.owner,host);eq(anchor,"ANCHOR_CURSOR_RIGHT");eq(changes,before+1)
    expect(rawequal(GameTooltipTextLeft2.text,secret))
    step(90);eq(changes,before+1)
    anchor="ANCHOR_NONE";callbacks.RefreshData(t);eq(anchor,"ANCHOR_CURSOR_RIGHT");eq(changes,before+2)
    callbacks.RefreshData(t);eq(changes,before+2)
    stop()
end

world(plate,{petName,"동물"},pet)
live();who=npc;anchor="ANCHOR_NONE";step(1)
original();eq(anchor,"ANCHOR_CURSOR_RIGHT");stop()
eq(illegal,0)
local function unchanged(start)
    local before=changes
    anchor=start
    world(UIParent,{secret,secret},secret)
    original();eq(changes,before);stop()
end
unchanged(secret);unchanged("ANCHOR_CURSOR_RIGHT")
N.prefs.position="fixed";unchanged("ANCHOR_NONE")
N.prefs.position="cursor";N.prefs.forceCursor=false
N.prefs.anchors={instanceCombat={worldUnit={position="game"}}};unchanged("ANCHOR_LEFT")
N.prefs.anchors={combat={worldUnit={position="fixed"}}};unchanged("ANCHOR_NONE")
N.prefs.anchors={}
t.protected=true;unchanged("ANCHOR_NONE");t.protected=false
t.blocked=true;unchanged("ANCHOR_NONE");t.blocked=false
local before=changes
surface("GetSpellByID",5);t.owner=UIParent;anchor="ANCHOR_NONE"
offer(5,{"스킬",secret},3);step(1);original();eq(changes,before+1);eq(anchor,"ANCHOR_CURSOR");stop()
anchor="ANCHOR_LEFT"
offer(5,{"지정 스킬",secret},3);step(1);original();eq(anchor,"ANCHOR_LEFT");stop()
eq(assignments,0);eq(illegal,0);eq(A.metrics.errors,0)
report="private nameplate, combat cursor, public-only anonymous rows, pet journal, refresh, settings and stale owner OK"
