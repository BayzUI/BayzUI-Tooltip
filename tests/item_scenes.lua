local dungeon,over,bagID,quantity=false,false,12344,1
function IsInInstance() return dungeon,dungeon and "party" or "none" end
function UnitAffectingCombat(unit) return unit=="player" and fighting or false end
UIParent:SetSize(2200,1000)
local slot=CreateFrame("Button","BayzUIBagsSlot243",UIParent)
local bar=CreateFrame("Button","ActionButton8",UIParent)
local book=CreateFrame("Button","SpellBookSkill9",UIParent)
bar.protected=true
slot.IsMouseOver=function()return over end
slot.IsMouseMotionFocus=slot.IsMouseOver
slot.bzEntry={bag=0,slot=2,id=bagID}
local writes=0
local function forbiddenWrite() writes=writes+1 end
for _,button in ipairs({slot,bar,book}) do
    for _,key in ipairs({"UpdateTooltip","SetAttribute","SetPoint","SetAlpha","Hide","Show"}) do
        button[key]=forbiddenWrite
    end
end
t.SetBagItem=forbiddenWrite
local watchSource=false
for _,key in ipairs({"SetOwner","SetAlpha","SetPoint","ClearAllPoints","Show","Hide","SetHyperlink"}) do
    local original=t[key]
    t[key]=function(self,...)
        if watchSource then forbiddenWrite() end
        return original(self,...)
    end
end
C_Container={GetContainerItemInfo=function(b,i)
    if b==0 and i==2 then return {itemID=bagID,hyperlink="item:"..bagID,stackCount=quantity} end
end}
C_Item.GetItemInfoInstant=function(link)
    return tonumber(tostring(link):match("%d+")),"","",location or "",132000
end
GetInventoryItemLink=function(_,i)if i==11 or i==12 then return "item:"..(9000+i) end end
C_TooltipInfo.GetInventoryItem=function(_,i)
    return {lines={{leftText="장착 "..i},{leftText="정신력 +8"}}}
end
local charges,remaining=2,0
C_Spell.GetSpellInfo=function(id)return {name="회복",spellID=id,iconID=134400}end
C_Spell.GetSpellCharges=function()return {currentCharges=charges,maxCharges=2}end
C_Spell.GetSpellCooldown=function()return {startTime=clock-.1,duration=remaining}end
C_Spell.IsSpellUsable=function()return charges>0,false end
clock=15
login()
N.prefs.forceCursor=true
local function combat(value)
    fighting=value
    fire(value and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
    step(1,.001)
end
local function track(s,dx,dy)
    local b=live()
    local x,y,w,h,shows,hides,sizes=b.x,b.y,b.width,b.height,b.shows,b.hides,b.sizes
    mx,my=mx+dx,my+dy
    step(1,.001)
    eq(N.active,s,"hover restarted");eq(live(),b)
    eq(b.x,x+dx,"cursor x");eq(b.y,y+dy,"cursor y")
    eq(b.width,w);eq(b.height,h);eq(b.sizes,sizes);eq(b.shows,shows);eq(b.hides,hides)
end
local function worn(s)
    eq(N.active,s);eq(s.owner,slot);eq(s.id,12344)
    has("승천의 인장",visible())
    expect(s.compare and s.compare.on and s.other and s.other.on,"worn pair")
    has("장착 11",s.compare.rows[1].text);has("장착 12",s.other.rows[1].text)
    inside(s.compare);inside(s.other)
end
local function bagItem(ring)
    mx,my,over=1600,640,true
    location=ring and "INVTYPE_FINGER" or ""
    bagID,quantity=ring and 12344 or 2589,ring and 1 or 4
    slot.bzEntry.id=bagID
    t:SetOwner(slot);surface("GetBagItem",0,2)
    offer(bagID,ring and {"승천의 인장","귀속 아이템","손가락","정신력 +7"} or
        {"리넨 옷감","재료","사용 효과"},1)
    callbacks.SetBagItem(t,0,2)
    step(2)
    local s=N.active
    live()
    if ring then worn(s) else eq(N.card.quantity.text,"4") end
    return s
end
local function leave()
    over=false;stop()
    eq(writes,0,"touched owner or re-entered native bag getter")
    eq(A.metrics.errors,0)
end
local function skill(host,getter,index,id)
    mx,my=400,370
    charges,remaining=2,0
    t:SetOwner(host);surface(getter,index)
    offer(id,{"회복","기본 회복량 600"},3,"spell:"..id)
    local s=N.active
    eq(s.id,id);eq(s.kind,"spell");eq(s.owner,host)
    has("2 / 2",visible());track(s,12,-8)
    charges,remaining=0,8
    fire("SPELL_UPDATE_CHARGES",id);fire("SPELL_UPDATE_COOLDOWN",id)
    track(s,0,0);has("0 / 2",visible());has("재사용",visible())
    charges,remaining=1,0
    fire("SPELL_UPDATE_CHARGES",id);fire("SPELL_UPDATE_COOLDOWN",id)
    track(s,-13,6);has("1 / 2",visible());lacks("재사용",visible())
    leave()
end
for _,instance in ipairs({false,true}) do
    dungeon=instance
    for _,locked in ipairs({false,true}) do
        combat(locked)
        local s=bagItem(true)
        track(s,9,-5);worn(s);stable(rect(),3)
        leave()
        skill(book,"GetSpellBookItem",9,82)
        skill(bar,"GetAction",8,81)
    end
    combat(false)
    local stack=bagItem(false)
    local before=rect()
    combat(true)
    eq(rect(),before,"stack disappeared on combat entry")
    quantity=7;fire("BAG_UPDATE_DELAYED");track(stack,12,8)
    expect(N.card.quantity.on);eq(N.card.quantity.text,"7")
    quantity=1;fire("BAG_UPDATE_DELAYED");track(stack,0,0)
    expect(not N.card.quantity.on,"stale stack count")
    combat(false);track(stack,-12,-8);leave()

    for _,flag in ipairs({"protected","blocked"}) do
        local secure=bagItem(true)
        expect(secure.parked)
        local first,second=secure.compare,secure.other
        slot[flag]=true
        watchSource=true
        combat(true)
        expect(not N.active and not N.card.on and not N.pump.on,"unsafe parked owner "..flag)
        expect(not first.on and not second.on,"protected comparison leaked")
        expect(not t:IsShown());eq(t:GetAlpha(),1)
        watchSource=false
        slot[flag]=false
        combat(false);leave()
    end
end
for _,instance in ipairs({false,true}) do
    dungeon=instance
    combat(false)
    stock=3
    local s=bagItem(true)
    expect(s.parked,"expected released source")
    has("가방 3",visible())
    watchSource=true
    local before=rect()
    local a,b=s.compare,s.other
    local ax,bx,ah,bh=a.x,b.x,a.hides,b.hides
    combat(true)
    expect(N.active==s and s.parked,(instance and "instance" or "world").." parked loss "..tostring(N.lastBag))
    eq(rect(),before,"combat entry reflow");stable(before,3)
    track(s,10,-6);worn(s)
    eq(a.x,ax+10);eq(b.x,bx+10)
    stock=6
    fire("BAG_UPDATE_DELAYED");track(s,0,0);worn(s)
    has("가방 6",visible());lacks("가방 3",visible())
    combat(false);track(s,-10,6);worn(s)
    eq(rect(),before,"combat exit reflow");eq(a.hides,ah);eq(b.hides,bh)
    combat(true)
    bagID=12345;fire("BAG_UPDATE_DELAYED");step(1)
    expect(not N.active and not N.card.on and not a.on and not b.on,"changed bag slot retained")
    watchSource=false
    combat(false);leave()
end
report="world/party x combat/rest, both rings, parked hover and safety exit, stack badge, action and spellbook"
