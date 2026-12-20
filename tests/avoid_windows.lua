login()

N.prefs.offsetX,N.prefs.offsetY=18,18
local function clear()
    local card=live()
    local l,b,r,top=N.avoidRect()
    expect(l and (card.x+card.width<=l or card.x>=r or card.y+card.height<=b or card.y>=top),"dialog covers card")
    inside(card)
end
local function offMouse()
    local card=live()
    local x,y=mx/UIParent:GetEffectiveScale(),my/UIParent:GetEffectiveScale()
    expect(x<card.x or x>card.x+card.width or y<card.y or y>card.y+card.height,"cursor covered")
end
local function stationary(n)
    local points=N.card.points
    stable(rect(),n)
    eq(N.card.points,points,"stationary re-anchor")
end

UIParent:SetSize(2521,994)
mx,my=825,1025-738
eq(N.avoidRect(),nil)
unit()
local card=live()
expect(card.x>mx)
local sizes,shows=card.sizes,card.shows
A.Options()
local win=BayzUIReadoutPreferences
N.settingsWin:SelectTab("display")
win:SetSize(760,463)
win:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",881,265)
step(1)
local l,b,r,top=N.avoidRect()
eq(l,881);eq(b,265);eq(r,1641);eq(top,728)
clear();offMouse();expect(card.x+card.width<mx)
stationary(60)
local left=card.x
mx=mx-3;step(1);eq(card.x,left-3);clear()

win:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",35,265)
step(1);clear();offMouse();expect(card.x>mx)
stationary(15)
eq(card.sizes,sizes);eq(card.shows,shows)

expect(A.OpenDetails())
local page=BayzUIFullReadout
expect(page.on and not win.on)
page:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",881,265)
page.GetRect=function(self)return self.x,self.y,self.width,self.height end
step(1);clear();offMouse();stationary(15)
local s=N.active
local compare=N.positionCompare
local calls=0
N.positionCompare=function() calls=calls+1 end
s.compare={}
local points=card.points
page:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",1000,265)
for i=1,25 do N.position(s) end
eq(calls,1);eq(card.points,points)
page:Hide()
for i=1,25 do N.position(s) end
eq(calls,2);eq(card.points,points);eq(N.avoidRect(),nil)
s.compare=nil;N.positionCompare=compare
stop()

UIParent:SetSize(900,600);mx,my=450,270
A.Options()
win:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",0,200)
win:SetSize(900,400)
unit();clear();offMouse();expect(card.y+card.height<=200)
local oldSizes=card.sizes
win:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",0,0)
win:SetSize(900,600);step(1)
offMouse();inside(card);stationary(20);eq(card.sizes,oldSizes)
stop()

for _,mode in ipairs({"fixed","game"}) do
    win:Hide();N.prefs.position=mode
    unit()
    local x,y=card.x,card.y
    win:Show();N.position(N.active,true)
    eq(card.x,x);eq(card.y,y)
    stationary(5);stop()
end
eq(A.metrics.errors,0)
avoidReport="settings, readout, dragging, stationary cursor, comparison, tight viewport, fixed/game"

win:Hide()
UIParent:SetSize(2400,960)
mx,my=1150,460
N.prefs.position="cursor"
win:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",1180,270)
win:SetSize(680,400);win:Show()
local bag=CreateFrame("Frame","BayzUIBagsWindow",UIParent)
bag.GetEffectiveScale=function()return 1.5 end
bag:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",366,160)
bag:SetSize(360,270)
unit()
eq(#N.active.blocks,8)
eq(N.active.blocks[5],549)
clear();offMouse()
eq(N.windowCost(N.active,card.x,card.y,card.width,card.height,0),0)
stationary(80)
N.prefs.allowOverlap=true
step(1);eq(#N.active.blocks,4)
clear();offMouse()
N.prefs.allowOverlap=false
step(1);eq(#N.active.blocks,8)
eq(N.windowCost(N.active,card.x,card.y,card.width,card.height,0),0)
bag.blocked=true;step(1);eq(#N.active.blocks,4)
bag.blocked=false;bag.protected=true;step(1);eq(#N.active.blocks,4)
bag.protected=false;bag.GetRect=function()return secret,secret,secret,secret end
step(1);eq(#N.active.blocks,4)
bag.GetRect=nil;bag:Hide();win:Hide();stop()

bag:Show()
mx,my=960,465
surface("GetBagItem",0,1);item(314);step(2)
eq(card.x,mx+18);eq(card.y,my+18)
expect(not N.active.blocks or #N.active.blocks==0)
stationary(20)
win:Show();step(1)
eq(#N.active.blocks,4);eq(N.active.blocks[1],1180)
clear();offMouse()
mx=1100;step(1);eq(#N.active.blocks,8)
eq(N.active.blocks[5],549)
mx=960;step(1);eq(#N.active.blocks,4)
clear();offMouse();stationary(10)
win:Hide();bag:Hide();stop()

mx,my=850,350
location="INVTYPE_WRIST";N.prefs.compare=true
item(222);step(2)
local session=N.active
local worn=session.compare
expect(worn and worn.on)
local before=card.points
bag.GetEffectiveScale=nil
bag:SetSize(worn.width,worn.height)
bag:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",worn.x,worn.y)
bag:Show();step(1)
expect(worn.on);inside(worn)
eq(card.points,before)
eq(N.windowCost(session,worn.x,worn.y,worn.width,worn.height,0),0)
local anchors=worn.points
stationary(30);eq(worn.points,anchors)
bag:Hide();stop()

local instance=false
IsInInstance=function() return instance end
local prefs=N.prefs
prefs.anchors={
    normal={all={position="fixed",x=.1,y=.2},frameUnit={position="fixed",x=.2,y=.3},
        worldUnit={position="fixed",x=.35,y=.4},bag={position="fixed",x=.45,y=.5}},
    combat={frameUnit={position="cursor",offsetX=32,offsetY=23}},
    instance={all={position="fixed",x=.4,y=.5}},
    instanceCombat={frameUnit={position="fixed",x=.6,y=.25}},
}
unit()
eq(card.x,480);eq(card.y,288)
local sizeCount=card.sizes
mx,my=760,400;stationary(6)
fighting=true;fire("PLAYER_REGEN_DISABLED");step(2)
eq(card.x,792);eq(card.y,423)
mx=800;step(1);eq(card.x,832)
instance=true;fire("ZONE_CHANGED_NEW_AREA");step(1)
eq(card.x,1440);eq(card.y,240);stationary(5)
fighting=false;fire("PLAYER_REGEN_ENABLED");step(1)
eq(card.x,960);eq(card.y,480)
instance=false;fire("PLAYER_ENTERING_WORLD");step(1)
eq(card.x,480);eq(card.y,288);eq(card.sizes,sizeCount)
prefs.anchors.normal.frameUnit.x=.5;step(1);eq(card.x,1200)
prefs.anchors.normal.frameUnit=nil;step(1);eq(card.x,240)
stop()
t:SetOwner(UIParent);unit();eq(card.x,840);eq(card.y,384);stop()
t:SetOwner(owner);surface("GetBagItem",0,1);item(314)
eq(card.x,1080);eq(card.y,480);stop()
prefs.anchors={};surface("GetItemByID",314);item(314)
eq(card.x,mx+18);eq(card.y,my+18)
prefs.position="game";mx=mx+32;step(1)
eq(N.active.opts.position,"cursor");eq(card.x,mx+18)
prefs.anchors.combat={all={position="fixed",x=.25,y=.25}}
fighting=true;fire("PLAYER_REGEN_DISABLED");step(1);eq(card.x,600)
fighting=false;fire("PLAYER_REGEN_ENABLED");step(1)
eq(N.active.opts.position,"cursor");eq(card.x,mx+18);stop()
eq(A.metrics.errors,0)
avoidReport=avoidReport.." / scaled multi-window, worn panel, contextual anchors OK"
