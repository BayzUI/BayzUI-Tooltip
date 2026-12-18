Enum.TooltipDataType.PetAction=11
local aux={}
for _,name in ipairs({"BuffFrameTooltip","PartyMemberBuffTooltip","GameSmallHeaderTooltip","ItemRefTooltip","ShoppingTooltip1"}) do
    local win=CreateFrame("GameTooltip",name,UIParent)
    win:Hide();win.owner=UIParent;win.anchor="ANCHOR_NONE"
    win.GetAnchorType=function(self)return self.anchor end
    win.SetAnchorType=function(self,key)self.anchor=key end
    aux[#aux+1]=win
end
login()
for i,win in ipairs(aux) do
    win:Show()
    eq(win.anchor,i<=3 and "ANCHOR_CURSOR" or "ANCHOR_NONE",win:GetName())
    win:Hide();win.anchor="ANCHOR_RIGHT";win:Show()
    eq(win.anchor,"ANCHOR_RIGHT");win:Hide()
end
local bar=CreateFrame("Button","ActionButton4",UIParent)
local book=CreateFrame("Button","SpellBookSkill3",UIParent)
bar:Show();book:Show()
bar.protected=true
local charges,remaining,canUse=2,0,true
local function skillId(id) expect(id==81 or id==82,"wrong skill") end
C_Spell.GetSpellInfo=function(id)skillId(id);return {name="회복",spellID=id,iconID=134400,maxRange=40}end
C_Spell.GetSpellCharges=function(id)skillId(id);return {currentCharges=charges,maxCharges=2}end
C_Spell.GetSpellCooldown=function(id)skillId(id);return {startTime=10,duration=remaining}end
C_Spell.IsSpellUsable=function(id)skillId(id);return canUse,not canUse end
clock=10
local function moved(dx,dy)
    local b=live()
    local x,y,w,h,sizes,hides=b.x,b.y,b.width,b.height,b.sizes,b.hides
    mx,my=mx+dx,my+dy
    step(1,.001)
    eq(b.x,x+dx,"skill x");eq(b.y,y+dy,"skill y")
    eq(b.width,w);eq(b.height,h);eq(b.sizes,sizes);eq(b.hides,hides)
    eq(t:GetAlpha(),0);eq(A.metrics.errors,0)
end
mx,my=370,320
N.prefs.anchors={normal={actionBar={position="game"},frameTip={position="fixed",x=.7,y=.2}},
    combat={actionBar={position="fixed",x=.2,y=.1}}}
SlashCmdList.BAYZUIREADOUT("cursor")
for _,sample in ipairs({{"GetAction",bar,4,81},{"GetSpellBookItem",book,3,82},{"GetSpellByID",book,81,81}}) do
    local getter,host,index,id=unpack(sample)
    t:SetOwner(host);surface(getter,index)
    charges,remaining,canUse=2,0,true
    offer(id,{"회복","기본 회복량 600"},3)
    eq(N.active.kind,"spell");eq(N.active.id,id);expect(live().icon.on)
    has("2 / 2",visible());has("가능",visible())
    moved(20,10)
    fighting=true;fire("PLAYER_REGEN_DISABLED")
    remaining,charges,canUse=8,0,false
    fire("SPELL_UPDATE_CHARGES",id);fire("SPELL_UPDATE_COOLDOWN",id)
    moved(15,-12);has("0 / 2",visible());has("재사용",visible());lacks("가능",visible())
    remaining,charges=0,1
    fire("SPELL_UPDATE_COOLDOWN",id);moved(10,8)
    has("1 / 2",visible());has("자원 부족",visible())
    canUse=true
    if getter=="GetAction" then fire("ACTIONBAR_UPDATE_USABLE") else fire("SPELL_UPDATE_USABLE") end
    moved(-15,6);has("가능",visible())
    if getter=="GetAction" then
        local before=A.metrics.paints
        for i=1,24 do fire("ACTIONBAR_UPDATE_USABLE");step(1,.001) end
        eq(A.metrics.paints,before,"unchanged action repainted")
    end
    fighting=false;fire("PLAYER_REGEN_ENABLED");moved(-30,-12)
    stop()
end
local getCursor=GetCursorPosition
N.prefs.forceCursor=false
for _,position in ipairs({"cursor","parent"}) do
    N.prefs.anchors={normal={actionBar={position=position,point="TOPRIGHT"}}}
    t:SetOwner(bar);surface("GetAction",4)
    offer(81,{"회복","기본 회복량 600"},3)
    moved(12,8)
    local x,y=N.card.x,N.card.y
    GetCursorPosition=function()return secret,73 end
    step(1,.001)
    eq(N.card.x,x,"private cursor reset x");eq(N.card.y,y,"partial coordinates jumped")
    GetCursorPosition=getCursor;moved(-12,-8);stop()
end
N.prefs.anchors={}
local petLeft,auto=0,false
C_Spell.GetSpellCharges=function(id)eq(id,456);return nil end
GetPetActionInfo=function()return "도발",132000,false,true,true,auto,456 end
GetPetActionCooldown=function()return 10,petLeft end
surface("GetPetAction",2);t:SetOwner(bar)
offer(2,{"도발","소환수 기술"},11)
eq(N.active.kind,"petaction");step(2,.001);has("끔",visible())
auto=true;fire("PET_BAR_UPDATE");moved(8,-6);has("켬",visible())
petLeft=9;fire("PET_BAR_UPDATE_COOLDOWN");moved(-8,6);has("재사용",visible())
petLeft=0;fire("SPELL_UPDATE_COOLDOWN",456);moved(7,-2);lacks("재사용",visible())
stop()

local remaining=2
C_Spell.GetSpellCharges=function(id)
    eq(id,456)
    return {currentCharges=remaining,maxCharges=2,cooldownStartTime=GetTime(),cooldownDuration=8}
end
offer(2,{"도발","소환수 기술"},11);step(2)
local box=rect()
eq(N.card.summary[1].right.text,"켬");has("2 / 2",visible())
remaining=1;fire("SPELL_UPDATE_CHARGES",990);stable(box,1);has("2 / 2",visible())
fire("SPELL_UPDATE_CHARGES",456);stable(box,1)
has("켬",visible());has("1 / 2",visible());has("다음 충전",visible())
remaining=0;fire("SPELL_UPDATE_CHARGES");stable(box,1)
has("켬",visible());has("0 / 2",visible());has("재사용",visible());lacks("다음 충전",visible())
auto=false;remaining=2;fire("PET_BAR_UPDATE");stable(box,1)
has("끔",visible());has("2 / 2",visible());lacks("재사용",visible());stop()
surface()
for _,name in ipairs({"BayzUIBuffDispelCellG1UnitButton3","BayzUICleanseSlotCellParty2"}) do
    local cell=CreateFrame("Button",name,UIParent)
    cell:Show();cell.protected=true;t:SetOwner(cell)
    describe({"대상","버프 상태","  • 가시 (빠짐)"});t:Show()
    eq(N.active.kind,"spellcell");moved(10,-3);has("가시 (빠짐)",visible())
    t:dispatch("OnTooltipCleared");describe({"대상","버프 상태","  • 가시 (유지)"})
    callbacks.Show(t);moved(-10,3);has("가시 (유지)",visible());lacks("빠짐",visible())
    stop()
end
report="action bar, spellbook, spell ID, pet action, buff & dispel grid; cursor, cooldown, charges and usability"
