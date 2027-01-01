-- Mana efficiency lines of spell tooltips: number reading, rank comparison, fights, instances, the option.
local n=N.manaNumbers
local function list(text,...)
    local got,want=n(text),{...}
    eq(#got,#want,text)
    for i=1,#want do eq(got[i],want[i],text) end
end
list("15초에 걸쳐 888의 생명력을 회복시킵니다.",15,888)
list("대상의 생명력을 1,061~1,187만큼 회복시키고 21초에 걸쳐 총 1,064의 생명력을 회복시킵니다.",1061,1187,21,1064)
list("Heals for 1.234 over 1,5 sec, 12.",1234,1.5,12)
list("1\194\160234 and 2\226\128\175345",1234,2345)
list("|cff00ff0099|r points\r\n\r\nEach 5% chance",99)
list("5|1이;가; 지나면",5)
eq(N.manaAmount("do",{15,888},0),888)
eq(N.manaAmount("Ado",{1061,1187,21,1064},0),1124+1064,"pair")
eq(N.manaAmount("Ado",{1100,21,1064},0),2164,"single")
eq(N.manaAmount("Ado",{1,2},0),nil,"too few numbers")
eq(N.manaAmount("Ado",{9,2,3,4},0),nil,"not a pair")
eq(N.manaAmount("dt",{5,40},1000),200,"ticks")
eq(N.manaAmount("a.d|ad",{165,30},0),165);eq(N.manaAmount("a.d|ad",{165,20,30},0),165)

local away,learned,bad=false,{[5185]=true,[5186]=true,[5187]=true},nil
local texts={[5185]="대상의 생명력을 40~60만큼 회복시킵니다.",[5186]="대상의 생명력을 100~140만큼 회복시킵니다.",
    [5187]="대상의 생명력을 200~280만큼 회복시킵니다.",[5188]="대상의 생명력을 900~1,100만큼 회복시킵니다."}
local costs={[5185]=25,[5186]=40,[5187]=110,[5188]=185}
IsInInstance=function() return away,away and "party" or "none" end
C_SpellBook={IsSpellKnown=function(id) return learned[id]==true end}
C_Spell.GetSpellInfo=function(id) return {name="치유의 손길",spellID=id,iconID=134400} end
C_Spell.GetSpellCharges=function() return nil end
C_Spell.GetSpellCooldown=function() return {startTime=0,duration=0} end
C_Spell.GetSpellSubtext=function(id) return (id-5184).." 레벨" end
C_Spell.GetSpellDescription=function(id) if fighting or away then bad=true end;return texts[id] end
C_Spell.GetSpellPowerCost=function(id) return {{type=0,cost=costs[id]}} end
login()
local function hover(id)
    surface("GetSpellByID",id);offer(id,{"치유의 손길","설명"},3)
end
hover(5187)
has("마나당 치유");has("2.18");has("효율 최고 등급");has("2 레벨 (3.00, 회당 120)")
stop();hover(5186)
has("3.00 (최고 효율)");lacks("효율 최고 등급");stop()
hover(5188);lacks("마나당 치유");stop()

-- a free cast is waiting: the last values stay
step(70);costs[5187]=0;hover(5187);has("2.18");costs[5187]=110;stop()
-- better gear counts at the next look
texts[5187]="대상의 생명력을 400~480만큼 회복시킵니다.";step(70);hover(5187);has("4.00 (최고 효율)");stop()

fighting=true;bad=nil;texts[5187]="대상의 생명력을 1~3만큼 회복시킵니다.";step(70)
hover(5187);has("4.00");eq(bad,nil,"read in a fight");stop();fighting=false
away=true;hover(5187);has("4.00 (최고 효율) (던전 밖 기준)");eq(bad,nil,"read in an instance");stop()
fire("PLAYER_EQUIPMENT_CHANGED");step(300);eq(bad,nil,"worker read in an instance")
away=false
-- hidden values never break the card
C_Spell.GetSpellDescription=function() return secret end;step(70);hover(5187);has("4.00");stop()
C_Spell.GetSpellDescription=function(id) return texts[id] end

-- the worker alone fills the values
BayzUI_TooltipPerCharDB.manaValues=nil
fire("PLAYER_ENTERING_WORLD");step(600)
local saved=BayzUI_TooltipPerCharDB.manaValues.spells
eq(saved[5185][1],50);eq(saved[5186][2],40);eq(saved[5188],nil)
expect(not N.manaWorker.on,"worker keeps running")

N.prefs.hideManaValue=true;hover(5187);lacks("마나당");stop();N.prefs.hideManaValue=false
for lang,words in pairs(N.manaWords) do
    for key in pairs(N.manaWords.enUS) do expect(type(words[key])=="string" and words[key]~="",lang.." "..key) end
end
