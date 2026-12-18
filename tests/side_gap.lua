t.owner=UIParent
t.NineSlice=CreateFrame("Frame",nil,t)
t.GetAnchorType=function(win) return win.anchor end
t.SetAnchorType=function(win,pos,x,y)
    win.anchor,win.dx,win.dy=pos,x,y
    win.writes=win.writes+1
end
t:SetSize(240,110)
local scene=false
IsInInstance=function()return scene,scene and "party" or "none" end
login()
N.prefs.position,N.prefs.forceCursor,N.prefs.anchors="cursor",false,{}

local function foreign(anchor,x,y)
    t.anchor,t.dx,t.dy=anchor,x,y
    if callbacks.SetOwner then callbacks.SetOwner(t,UIParent,anchor,x,y) end
end
local function newUnit(anchor,x,y,same)
    t.writes=0
    if not same then foreign(anchor,x,y) end
    surface("GetWorldCursor")
    t:dispatch("OnTooltipCleared");t.data={type=2,guid=secret}
    describe({secret,secret});post[2](t,t.data);t:Show();step(2)
    expect(t.on and not N.active);eq(t.NineSlice:GetAlpha(),0)
end
local rounds=0
for _,zone in ipairs({false,true}) do
    scene=zone;fire("ZONE_CHANGED_NEW_AREA")
    for _,lock in ipairs({false,true}) do
        fighting=lock;fire(lock and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        N.prefs.offsetX,N.prefs.offsetY=12,7
        mx=600
        newUnit("ANCHOR_NONE",0,0)
        eq(t.anchor,"ANCHOR_CURSOR_RIGHT");eq(t.dx,12);eq(t.dy,7);eq(t.writes,1)
        step(60);eq(t.writes,1)

        newUnit(nil,nil,nil,true);eq(t.writes,0);eq(t.dx,12);eq(t.dy,7)
        t:Hide();step(1)

        newUnit("ANCHOR_CURSOR_RIGHT",35,19)
        eq(t.dx,12,"foreign gap kept");eq(t.dy,7);eq(t.writes,1)
        step(60);eq(t.writes,1)
        mx=1490;step(2);eq(t.anchor,"ANCHOR_CURSOR_LEFT");eq(t.dx,-12);eq(t.dy,7);eq(t.writes,2)
        t:Hide();step(1)
        mx=600
        N.prefs.offsetX,N.prefs.offsetY=0,0
        newUnit("ANCHOR_CURSOR_RIGHT",35,19)
        eq(t.dx,0,"zero gap");eq(t.dy,0);eq(t.writes,1)

        N.prefs.offsetX,N.prefs.offsetY=9,4
        N.anchorRevision=N.anchorRevision+1
        step(3);eq(t.dx,9);eq(t.dy,4);eq(t.writes,2)
        step(30);eq(t.writes,2)
        t:Hide();step(1)
        rounds=rounds+1
    end
end
eq(A.metrics.errors,0)
report=rounds.." scenes: foreign side gap replaced once, own gap kept, edge flip and live change OK"
