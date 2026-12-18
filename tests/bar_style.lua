local methods=getmetatable(t).__index
local textureWrites,fontWrites=0,0
function methods:SetStatusBarTexture(path)
    textureWrites=textureWrites+1
    self.texture=path
end
function methods:SetStatusBarColor(r,g,b) self.tint={r,g,b} end
function methods:SetVertexColor(r,g,b) self.tint={r,g,b} end
function methods:SetMinMaxValues(_,value) self.privateMax=rawequal(value,secret) end
function methods:SetValue(value) self.private=rawequal(value,secret) end
function methods:SetFormattedText(_,a,b,c)
    self.private=rawequal(a,secret) or rawequal(b,secret) or rawequal(c,secret)
end
function methods:GetFont() return self.font or "standard",self.fontSize or 10,self.flags or "" end
function methods:SetFont(path,size,flags)
    fontWrites=fontWrites+1
    self.font,self.fontSize,self.flags=path,size,flags
end
GameFontHighlightSmall={font="highlight",GetFont=methods.GetFont}
GameFontNormal={font="normal",GetFont=methods.GetFont}
NumberFontNormal={font="numbers",GetFont=methods.GetFont}
login()
local pref=N.prefs
guid="Pet-999"
UnitSelectionColor=function() return 0,0,1 end
local power=42
UnitPowerType=function()return 0,"MANA" end
UnitPower=function()return power end
UnitPowerMax=function() return 100 end
eq(pref.titleDelta,0)
pref.titleDelta=3
local original=unit()
eq(N.card.pool[1].left.fontSize,13,"title size")
eq(N.card.pool[1].right.fontSize,13,"right title size")
local s,b=N.active,N.card
local function stays()
    N.draw(s)
    eq(rect(),original,"changed outer card")
    expect(-b.live.cast.y+b.live.cast.height<=-b.meter.y,"cast over health")
    expect(-b.meter.y+b.meter.height<=-b.live.amount.y,"health over mana")
    expect(-b.live.track.y+b.live.track.height<=-b.live.effects.y,"mana over auras")
end
local function rgb(widget,r,g,blue)
    eq(widget.tint[1],r);eq(widget.tint[2],g);eq(widget.tint[3],blue)
end
eq(b.meter.height,8);eq(b.live.power.height,3)
expect(not b.live.castTrack.on and not b.live.spark.on)
rgb(b.meter,.34,.64,.83)
expect(s.ink[1]~=s.barInk[1],"pet title and bar should use independent colors")
pref.flatHealthColor=true;stays();rgb(b.meter,.34,.81,.4)
pref.flatHealthColor=false
pref.health,pref.lowHealth,pref.mana="mint","amber","lilac"
pref.barHeight,pref.barTexture,pref.pinCastBar,pref.castSpark=10,"blizzard",true,true
pref.barFont,pref.barFontSize,pref.barOutline="number",12,"thick"
stays()
eq(b.meter.height,10);eq(b.rail.height,10);eq(b.live.power.height,4)
eq(b.live.castTrack.height,3);expect(b.live.castTrack.on and not b.live.cast.on)
eq(b.healthValue.font,"numbers");eq(b.live.amount.fontSize,12);eq(b.healthValue.flags,"THICKOUTLINE")
eq(b.meter.texture,"Interface\\TargetingFrame\\UI-StatusBar")
rgb(b.meter,.40,.83,.71);rgb(b.live.power,.76,.66,.94)
pref.lowHealthPct=65
stays();rgb(b.meter,.98,.77,.42)
pref.lowHealthPct=0
stays();rgb(b.meter,.40,.83,.71)
pref.spark="pearl"
for _,kind in ipairs({"cast","channel","charging","success","failed"}) do
    pref[kind]="rose"
    s.castState=kind
    local done=kind=="success" or kind=="failed"
    s.castProgress=done and 1 or .42
    stays()
    rgb(b.live.cast,.98,.55,.54)
    eq(b.live.spark.on,not done)
    if not done then eq(b.live.spark.r,.90);eq(b.live.spark.g,.94);eq(b.live.spark.b,.97) end
end
s.castProgress=secret
stays();expect(not b.live.cast.on and not b.live.spark.on and b.live.castTrack.on)
pref.hideCast=true;stays();expect(not b.live.castTrack.on)
s.castProgress,s.castState=nil,nil
pref.hideCast=false
pref.lowHealthPct=100
hp=secret;power=secret
fire("UNIT_HEALTH","mouseover");step(1)
eq(s.vital,nil);eq(s.healthString,nil);eq(s.ratio,nil)
expect(b.healthBar.private and b.healthText.private and b.live.gauge.private)
expect(not b.meter.on and not b.healthValue.on and not b.live.amount.on)
rgb(b.healthBar,.40,.83,.71);rgb(b.live.gauge,.76,.66,.94)
eq(b.healthBar.height,10)
eq(b.healthText.font,"numbers");eq(b.live.passthrough.flags,"THICKOUTLINE")
local tw,fw=textureWrites,fontWrites
for i=1,100 do stays() end
eq(textureWrites,tw,"native texture reassignment");eq(fontWrites,fw,"redundant font change")
pref.barTexture,pref.barHeight,pref.barFont,pref.barOutline,pref.barFontSize="flat",4,"normal","none",9
pref.health=nil
stays()
rgb(b.healthBar,.34,.64,.83)
eq(b.healthBar.texture,"Interface\\Buttons\\WHITE8X8")
eq(b.healthBar.height,4);eq(b.healthText.flags,"");eq(b.healthText.font,"normal")
eq(b.live.passthrough.fontSize,9);eq(b.live.track.height,2)
hp=120;power=40
fire("UNIT_HEALTH","mouseover");step(1)
expect(not b.healthBar.on and not b.live.gauge.on and b.meter.on)
rgb(b.meter,.98,.77,.42)
pref.hideHealth=true;pref.hidePower=true
fire("UNIT_HEALTH","mouseover");step(1)
expect(not b.meter.on and not b.healthBar.on and not b.live.power.on and not b.live.gauge.on)
stop();surface();pref.fontSize=1;item(91)
eq(b.pool[2].left.fontSize,11,"title delta leaked into body")
expect(not b.live.castTrack.on and not b.live.spark.on)
stop()
eq(A.metrics.errors,0)
report="bar styles, public and native totals, muted pet color, cast markers, 100 stable updates OK"
