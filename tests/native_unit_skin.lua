login()
local tip=GameTooltip
local slice=CreateFrame("Frame",nil,tip)
tip.NineSlice=slice
tip.on=true;tip:SetSize(134,48);tip.y=252
describe({secret,secret})
local first,second=GameTooltipTextLeft1,GameTooltipTextLeft2
local function forbidden() error("native text or health was accessed") end
first.GetText,second.GetText=forbidden,forbidden
GameTooltipStatusBar=CreateFrame("StatusBar",nil,tip)
for _,key in ipairs({"SetPoint","ClearAllPoints","SetStatusBarColor","SetSize","SetAlpha","Hide","GetValue"}) do
    GameTooltipStatusBar[key]=forbidden
end
first.y=281;second.y=265;second.height=12
fighting=true
expect(N.skinSurface(tip,true))
local plate
for _,frame in ipairs(frames) do
    if frame.passive and frame.parent==tip then plate=frame end
end
expect(plate and plate.on);eq(slice.alpha,0)
local line=plate.topLine
local function gap(a,b)
    expect(line.on)
    expect(-line.y>=a and -line.y+line.height<=b,"separator touches native text")
end
gap(19,23)
local points=line.points
for _=1,20 do expect(N.skinSurface(tip,true)) end
eq(line.points,points)

first.y=279;expect(N.skinSurface(tip,true));gap(21,23)
first.y=277;expect(N.skinSurface(tip,true));expect(not line.on)
first.y=secret;expect(N.skinSurface(tip,true));expect(not line.on)
first.y=281;first.GetBottom=false;expect(N.skinSurface(tip,true));expect(not line.on)
first.GetBottom=nil
first.GetEffectiveScale=function()return 2 end
first.y=140.5;expect(N.skinSurface(tip,true));gap(19,23)
first.GetEffectiveScale=nil;first.y=281
second.blocked=true;expect(N.skinSurface(tip,true));expect(not line.on)
second.blocked=nil;tip:SetHeight(52);plate:dispatch("OnSizeChanged");gap(23,27)

GameTooltipTextRight1.y=277;GameTooltipTextRight1:Show()
expect(N.skinSurface(tip,true));expect(not line.on)
GameTooltipTextRight1:Hide()
tip.lines=1;expect(N.skinSurface(tip,true));expect(not line.on)
expect(N.skinSurface(tip));expect(line.on);eq(line.y,-26)
tip.lines=2;expect(N.skinSurface(tip,true));gap(23,27)
expect(N.unskinSurface(tip));eq(slice.alpha,1)
expect(not line.on);eq(tip:GetAlpha(),1);eq(tip:GetHeight(),52)
eq(A.metrics.errors,0)
report="native unit separator, private rows, combat, resize, frame reuse and unchanged health bar"
