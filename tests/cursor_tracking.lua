local engine,anchors,owners="ANCHOR_NONE",0,0
local reported
GameTooltip_SetDefaultAnchor=function()end
local hook=hooksecurefunc
hooksecurefunc=function(obj,k,f)
    if obj=="GameTooltip_SetDefaultAnchor" then reported=k else return hook(obj,k,f) end
end
login()
expect(reported,"missing default anchor hook")
t.owner=UIParent
t.GetAnchorType=function()return engine end
t.SetAnchorType=function(_,to)engine=to;anchors=anchors+1 end
local set=t.SetOwner
t.SetOwner=function(self,who,to)owners=owners+1;engine=to;set(self,who)end
expect(A.FollowCursor(t,UIParent))
eq(engine,"ANCHOR_CURSOR","same owner remained on stock anchor")
eq(owners,0);eq(anchors,1)
expect(A.FollowCursor(t,UIParent));eq(anchors,1)
engine="ANCHOR_NONE";reported(t)
eq(engine,"ANCHOR_CURSOR","default anchor without parent")
eq(owners,0);eq(anchors,2)
for _,anchor in ipairs({"ANCHOR_LEFT","ANCHOR_RIGHT","ANCHOR_CURSOR_RIGHT",secret}) do
    engine=anchor;reported(t,UIParent);eq(anchors,2,"non-default anchor changed")
end
engine="ANCHOR_NONE"
t.protected=true;reported(t,UIParent);expect(not A.FollowCursor(t,UIParent))
t.protected=nil
reported(t,secret);reported(t,CreateFrame("Button"));eq(anchors,2)

t.hasMoney=true
surface("GetItemByID",23)
offer(23,{"원본 화폐","가격"},1)
step(2)
expect(t:IsShown() and t:GetAlpha()==1 and not N.active)
eq(engine,"ANCHOR_CURSOR","native-only fallback stayed in default corner")
local before=anchors
step(50);eq(anchors,before);eq(owners,0)
t:Hide();t.hasMoney=nil;step(1)
N.prefs.anchors={normal={worldUnit={position="game"}},combat={all={position="fixed",x=.8,y=.25}}}
N.prefs.forceCursor=nil
N.prefs.position="cursor"
N.load()
expect(N.prefs.forceCursor and N.prefs.anchors.normal.worldUnit.position=="game")
N.prefs.forceCursor=false;N.load()
expect(not N.prefs.forceCursor,"restored rules reset on reload")
N.prefs.forceCursor=true;N.load()
engine="ANCHOR_NONE";reported(t,UIParent);eq(engine,"ANCHOR_CURSOR")
mx,my=380,340;unit()
local width,height=N.card.width,N.card.height
local function follow(dx,dy)
    local x,y=N.card.x,N.card.y
    mx,my=mx+dx,my+dy;step(1)
    eq(N.card.x,x+dx,"x stopped following");eq(N.card.y,y+dy,"y stopped following")
    eq(N.card.width,width);eq(N.card.height,height);eq(t:GetAlpha(),0)
end
follow(29,-4)
fighting=true;fire("PLAYER_REGEN_DISABLED");follow(21,10)
fighting=false;fire("PLAYER_REGEN_ENABLED");follow(-35,-8)
N.prefs.hideAlways="unit";fire("UNIT_HEALTH","mouseover");step(1)
expect(N.active.filtered and not N.card.on)
mx,my=410,390;change("shift",true);live();follow(18,4)
change("shift",false);stop()
eq(owners,0)
report="same owner, missing parent, native fallback, protected anchors and live cursor after combat and reveal"
