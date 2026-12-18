login()
local tip=GameTooltip
local slice=CreateFrame("Frame",nil,tip)
tip.NineSlice=slice
tip.on=true;tip:SetSize(134,48);tip.x=300;tip.y=252
describe({secret,secret})
GameTooltipTextLeft1.y=281;GameTooltipTextLeft2.y=265;GameTooltipTextLeft2.height=12
local bar=CreateFrame("StatusBar",nil,tip)
GameTooltipStatusBar=bar

bar:SetSize(130,8);bar.x=302;bar.y=243
local function forbidden() error("native health bar was changed or read") end
for _,key in ipairs({"SetPoint","ClearAllPoints","SetAllPoints","SetStatusBarColor","SetStatusBarTexture","SetSize",
    "SetWidth","SetHeight","SetAlpha","Hide","Show","SetParent","GetValue","SetValue","SetMinMaxValues",
    "SetScript","HookScript","SetFrameLevel","SetFrameStrata"}) do
    bar[key]=forbidden
end
fighting=true
local side,lift=N.surfaceRoom(tip)
eq(side,4,"side room");eq(lift,27,"room below")
expect(N.skinSurface(tip,true))
local plate
for _,frame in ipairs(frames) do
    if frame.passive and frame.parent==tip then plate=frame end
end
expect(plate and plate.on);eq(slice.alpha,0)
local track,name=plate.meterTrack,plate.signature

eq(plate.background.height,75,"frame height");eq(plate.background.width+2*plate.background.x,142,"frame width")
expect(track.on,"no track under the bar")
eq(track.x,6,"track left");eq(track.y,-49,"track top");eq(track.width,130,"track width");eq(track.height,8,"track height")
expect(name.on and name.text=="BayzUI - Tooltip","no name strip")
expect(-name.y>=57 and -name.y+name.height<=75,"name strip outside the frame")
expect(plate.bottomWash.on,"no strip shade")

local paints=track.points
expect(not N.checkSurface(tip),"steady bar reported as moved")
for _=1,20 do expect(N.skinSurface(tip,true)) end
eq(track.points,paints,"steady bar repainted")

tip.x=412.37;bar.x=414.37004
expect(not N.checkSurface(tip),"rounding noise reported as a move")
tip.x=300;bar.x=302

bar.on=false
expect(N.checkSurface(tip),"hidden bar not noticed")
side,lift=N.surfaceRoom(tip);eq(side,0);eq(lift,0)
expect(N.skinSurface(tip,true))
eq(plate.background.height,48,"frame without a bar");expect(not track.on);expect(not name.on)
expect(not N.checkSurface(tip))
bar.on=true
expect(N.checkSurface(tip),"returned bar not noticed")
expect(N.skinSurface(tip,true));eq(plate.background.height,75);expect(track.on and name.on)

local function plain(why)
    side,lift=N.surfaceRoom(tip);eq(side,0,why);eq(lift,0,why)
    expect(N.skinSurface(tip,true),why);eq(plate.background.height,48,why);expect(not track.on,why);expect(not name.on,why)
end
bar.alpha=0;plain("transparent bar");bar.alpha=nil
bar.y=254;plain("bar inside the window");bar.y=243
bar.GetLeft=function() return secret end;plain("private bar place");bar.GetLeft=nil
bar.blocked=true;plain("forbidden bar");bar.blocked=nil
bar.parent=UIParent;plain("borrowed bar");bar.parent=tip
tip.GetTop=function() return secret end;plain("private window place");tip.GetTop=nil

expect(N.skinSurface(tip,true));eq(plate.background.height,75)
expect(N.skinSurface(tip));eq(plate.background.height,48,"plain window grew");expect(not track.on and not name.on)
tip:SetSize(96,48);bar.width=92
expect(N.skinSurface(tip,true));eq(plate.background.height,75);expect(track.on);expect(name.on and name.text=="BayzUI","short name")
tip:SetSize(50,48);bar.width=46
expect(N.skinSurface(tip,true));eq(plate.background.height,75);expect(track.on);expect(not name.on,"name in a very narrow frame")
tip:SetSize(134,48);bar.width=130
expect(N.skinSurface(tip,true));expect(name.on and name.text=="BayzUI - Tooltip","full name back")

local dead=false
local asked
UnitIsDeadOrGhost=function(unit) asked=unit;return dead end
expect(N.skinSurface(tip,true,"GetWorldCursor"));eq(asked,"mouseover");eq(plate.background.height,75)
dead=true
expect(N.checkSurface(tip),"death not noticed")
side,lift=N.surfaceRoom(tip,"GetWorldCursor");eq(side,0,"corpse side");eq(lift,0,"corpse lift")
expect(N.skinSurface(tip,true,"GetWorldCursor"));eq(plate.background.height,48,"corpse frame");expect(not track.on and not name.on)
expect(not N.checkSurface(tip))
dead=secret
expect(N.skinSurface(tip,true,"GetWorldCursor"));eq(plate.background.height,75,"unknown state")

UnitIsDeadOrGhost=function(unit) asked=unit;return unit=="target" end
expect(N.skinSurface(tip,true,"GetUnit","target"));eq(plate.background.height,48,"dead target")
expect(N.skinSurface(tip,true,"GetUnit","party1"));eq(asked,"party1");eq(plate.background.height,75,"live party member")
asked=nil
expect(N.skinSurface(tip,true,"GetUnit",secret));eq(asked,nil,"private token used");eq(plate.background.height,75)
expect(N.skinSurface(tip,true,"GetUnit","party1; x"));eq(asked,nil,"odd token used")
UnitIsDeadOrGhost=nil
expect(N.skinSurface(tip,true))

expect(N.unskinSurface(tip));eq(slice.alpha,1)
expect(not track.on);expect(not plate.on)
eq(tip:GetAlpha(),1);eq(tip:GetHeight(),48);eq(bar:GetHeight(),8);eq(bar.x,302);eq(bar.y,243)
eq(A.metrics.errors,0)
report="native unit health bar: frame around the bar's own place, untouched bar, bar comes and goes, hidden or moved bar, corpse, unit frame token, release"
