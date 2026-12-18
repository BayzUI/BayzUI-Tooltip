login()
local power,stacks,expires,icon=60,2,90,111
local methods=getmetatable(t).__index
function methods:SetCooldown(start,length) self.start,self.length=start,length end
function methods:SetStatusBarTexture() end
function methods:SetStatusBarColor() end
function methods:SetMinMaxValues() end
function methods:SetValue(value) self.forwarded=rawequal(value,secret) end
function methods:SetFormattedText() end
UnitPowerType=function() return 0,"MANA" end
UnitPower=function() return power end
UnitPowerMax=function() return 100 end
SetPortraitTexture=function(tex,unit) tex:SetTexture(unit) end
C_UnitAuras={GetAuraDataByIndex=function(_,i,filter)
    if i==1 and filter=="HELPFUL" and stacks then
        return {name="시험",applications=stacks,icon=icon,expirationTime=expires,duration=90}
    end
end}
local rectBefore=unit()
local b=N.card
b.model:dispatch("OnModelLoaded")
stable(rectBefore,2)
local function ordered()
    local live=b.live
    expect(-live.cast.y+live.cast.height<=-b.meter.y,"cast overlaps health")
    eq(b.rail.y,b.meter.y)
    expect(-b.meter.y+b.meter.height<=-live.amount.y,"health must precede mana")
    eq(live.track.y,live.power.y)
    expect(-live.track.y+live.track.height<=-live.effects.y,"mana must precede auras")
    expect(-live.effects.y+live.effects.height<=-b.hint.y,"auras overlap footer")
end
ordered()
local counts,total={},0
local function watch(widget)
    for name in ("Show Hide SetTexture SetText SetTextColor SetColorTexture SetVertexColor SetSize SetWidth SetHeight SetPoint ClearAllPoints SetCooldown SetUnit ClearModel SetJustifyH"):gmatch("%S+") do
        local original=widget[name]
        if original then
            widget[name]=function(self,...)
                total=total+1
                counts[name]=(counts[name] or 0)+1
                return original(self,...)
            end
        end
    end
end
for _,list in ipairs({b.pool,b.summary}) do
    for _,row in ipairs(list) do watch(row.left);watch(row.right) end
end
for _,widget in pairs(b.live) do watch(widget) end
local timer=b.timers[1]
for _,widget in ipairs({b,b.model,b.portrait,b.hint,b.icon,b.meter,b.rail,b.healthValue,
    timer.count,timer.texture,timer.sweep,timer.edge}) do watch(widget) end
local function sample(label)
    local keys={}
    for k in pairs(counts) do keys[#keys+1]=k end
    table.sort(keys)
    local stats={}
    for i,key in ipairs(keys) do stats[i]=key.."="..counts[key] end
    paintReport=(paintReport or "")..label.." "..total.." ["..table.concat(stats,", ").."]\n"
    local n=total
    counts,total={},0
    return n
end
local before=A.metrics.paints
local model,created=b.model,#frames
for i=1,100 do N.draw(N.active) end
eq(A.metrics.paints-before,100)
local same=sample("unit x100")
for i=1,20 do fire("UNIT_AURA","mouseover");stable(rectBefore,1) end
local auras=sample("same aura x20")
eq(#frames,created,"new widgets during repeated paints")
eq(model,b.model);eq(timer,b.timers[1])
local function refresh(event)
    fire(event,"mouseover")
    stable(rectBefore,1)
    eq(timer,b.timers[1]);eq(A.metrics.errors,0)
end
stacks=4;refresh("UNIT_AURA");eq(timer.count.text,"4")
local stackWrites=sample("changed stacks")
icon=222;refresh("UNIT_AURA");eq(timer.texture.texture,222)
expires=95;refresh("UNIT_AURA");eq(timer.sweep.start,5)
stacks=nil;refresh("UNIT_AURA");expect(not timer.sweep.on and not timer.texture.on)
stacks=1;refresh("UNIT_AURA");expect(timer.sweep.on and timer.texture.on and not timer.count.on)
hp=120;refresh("UNIT_HEALTH");eq(b.healthValue.text,"120 / 600")
power=31;refresh("UNIT_POWER_UPDATE");has("31 / 100",b.live.amount.text)
power=secret;refresh("UNIT_POWER_UPDATE");expect(b.live.gauge.forwarded and b.live.gauge.on)
power=47;refresh("UNIT_POWER_UPDATE");has("47 / 100",b.live.amount.text);expect(not b.live.gauge.on)
UnitCastingInfo=function()return "집중",nil,123,GetTime()*1000-500,GetTime()*1000+1500 end
refresh("UNIT_SPELLCAST_START");has("집중",visible());expect(b.live.cast.on)
UnitCastingInfo=function() end;refresh("UNIT_SPELLCAST_STOP");expect(not b.live.cast.on)
fighting=true;fire("PLAYER_REGEN_DISABLED");stable(rectBefore,1);expect(not b.model.on and b.portrait.on);ordered()
fighting=false;fire("PLAYER_REGEN_ENABLED");stable(rectBefore,1);expect(b.model.on)
b.model:dispatch("OnModelLoaded");expect(not b.portrait.on)
stop()
guid="Player-222";unit("두 번째 대상");eq(b.pool[1].left.text,"두 번째 대상");expect(b.model.on)
eq(model,b.model)
stop();surface();item(21,{"아이템"})
sample("all transitions")
for i=1,100 do N.draw(N.active) end
local itemWrites=sample("item x100")
N.active.icon=123456;N.draw(N.active);eq(b.icon.texture,123456)
stop()
eq(A.metrics.errors,0)
eq(same,0,paintReport)
eq(auras,0,paintReport)
eq(stackWrites,1,paintReport)
eq(itemWrites,0,paintReport)
