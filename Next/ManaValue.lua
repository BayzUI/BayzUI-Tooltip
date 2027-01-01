local _,N=...
local ask,num,str=N.ask,N.num,N.str

local WORDS={
    koKR={h="마나당 치유",d="마나당 피해",s="마나당 흡수",best="효율 최고 등급",top="최고 효율",cast="회당",outside="던전 밖 기준",toggle="주문 마나 효율"},
    enUS={h="Healing per mana",d="Damage per mana",s="Absorb per mana",best="Most efficient",top="best rank",cast="per cast",outside="measured outside",toggle="Spell mana efficiency"},
    deDE={h="Heilung pro Mana",d="Schaden pro Mana",s="Absorption pro Mana",best="Effizientester Rang",top="bester Rang",cast="pro Zauber",outside="außerhalb gemessen",toggle="Manaeffizienz von Zaubern"},
    frFR={h="Soins par mana",d="Dégâts par mana",s="Absorption par mana",best="Rang le plus efficace",top="meilleur rang",cast="par sort",outside="mesuré à l'extérieur",toggle="Efficacité en mana des sorts"},
    esES={h="Sanación por maná",d="Daño por maná",s="Absorción por maná",best="Rango más eficiente",top="mejor rango",cast="por uso",outside="medido fuera",toggle="Eficiencia de maná de hechizos"},
    ruRU={h="Исцеление за ману",d="Урон за ману",s="Поглощение за ману",best="Самый выгодный ранг",top="лучший ранг",cast="за каст",outside="замер вне подземелья",toggle="Эффективность маны заклинаний"},
    zhCN={h="每点法力治疗",d="每点法力伤害",s="每点法力吸收",best="最省法力等级",top="最佳等级",cast="每次",outside="副本外数值",toggle="法术法力效率"},
    zhTW={h="每點法力治療",d="每點法力傷害",s="每點法力吸收",best="最省法力等級",top="最佳等級",cast="每次",outside="副本外數值",toggle="法術法力效率"},
}
local function word(key)
    local lang=N.prefs and N.prefs.language
    if lang~="koKR" and lang~="enUS" then lang=ask(GetLocale) end
    if lang=="esMX" then lang="esES" end
    return (WORDS[lang] or WORDS.enUS)[key]
end
N.manaWord,N.manaWords=word,WORDS

local LANGS={koKR=1,enUS=2,enGB=2,deDE=3,frFR=4,esES=5,esMX=6,ruRU=7,zhCN=8,zhTW=9}
local families,home
-- families: {kind, period, spell IDs from the lowest rank up}; home[id] = its family
local function load()
    if families then return end
    families,home={},{}
    local lang=LANGS[ask(GetLocale) or ""]
    if not lang then N.manaSpells,N.manaShapes=nil,nil;return end
    local shapes={}
    for i,line in ipairs(N.manaShapes) do
        local n=0
        for text in line:gmatch("[^,]+") do
            n=n+1
            if n==lang and text~="-" then shapes[i]=text end
        end
    end
    for _,line in ipairs(N.manaSpells) do
        local f={ids={},shape={},rank={}}
        for id,rank,shape,kind,period in line:gmatch("(%d+):(%d+):(%d+):(%a):(%d+)") do
            id=tonumber(id)
            if shapes[tonumber(shape)] then
                f.kind,f.period=kind,tonumber(period)
                f.ids[#f.ids+1]=id
                f.shape[id],f.rank[id]=shapes[tonumber(shape)],tonumber(rank)
                home[id]=f
            end
        end
        if #f.ids>0 then families[#families+1]=f end
    end
    N.manaSpells,N.manaShapes=nil,nil
end

-- The numbers printed in a description, in order.
local GROUP={[","]=1,["."]=1,["\194\160"]=2,["\226\128\175"]=3}
local function numbers(text)
    text=text:gsub("\r","")
    local stop=text:find("\n%s*\n")
    if stop then text=text:sub(1,stop-1) end
    text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("|4[^;]*;",""):gsub("|%d[^;|]*;[^;|]*;","")
    local out,at={},1
    while true do
        local first,last=text:find("%d+",at)
        if not first then return out end
        local digits=text:sub(first,last)
        at=last+1
        while true do
            local wide=GROUP[text:sub(at,at)] or GROUP[text:sub(at,at+1)] or GROUP[text:sub(at,at+2)]
            local part=wide and text:match("^%d+",at+wide)
            if not part then break end
            if #part==3 then digits=digits..part
            elseif wide==1 and #part<3 then digits=digits.."."..part
            else break end
            at=at+wide+#part
            if #part<3 then break end
        end
        out[#out+1]=tonumber(digits)
    end
end
N.manaNumbers=numbers

local function amount(shapes,list,period)
    for shape in shapes:gmatch("[^|]+") do
        local pair=shape:find("A",1,true)
        local spread=pair and #list==#shape+1
        if #list==#shape or spread then
            local hit,total,tick,span,i=0,0,nil,nil,0
            for k=1,#shape do
                local letter=shape:sub(k,k)
                i=i+1
                local v=list[i]
                if letter=="A" and spread then
                    i=i+1
                    if list[i]<v then return end
                    hit=hit+(v+list[i])/2
                elseif letter=="a" or letter=="A" then hit=hit+v
                elseif letter=="l" or letter=="u" then hit=hit+v/2
                elseif letter=="o" then total=v
                elseif letter=="t" then tick=v
                elseif letter=="d" then span=v end
            end
            if tick then
                if not span or period<=0 then return end
                total=tick*math.floor(span*1000/period+.01)
            end
            if hit+total>0 then return hit+total end
            return
        end
    end
end
N.manaAmount=amount

local function known(id)
    local book=C_SpellBook
    return ask(book and book.IsSpellKnown,id)==true or ask(IsSpellKnown,id)==true or ask(IsPlayerSpell,id)==true
end
local function manaCost(id)
    local list=ask(C_Spell and C_Spell.GetSpellPowerCost or GetSpellPowerCost,id)
    if type(list)~="table" then return end
    for i=1,#list do
        local row=N.public(list[i])
        if num(N.read(row,"type"))==0 then
            local cost=num(N.read(row,"cost"))
            if cost and cost>0 then return cost end
        end
    end
end

-- Measured outside instances only: inside, the game's texts leave out what low ranks lose.
local function open()
    return not N.combat() and ask(IsInInstance)==false
end
local function store()
    local char=_G.BayzUI_TooltipPerCharDB
    if type(char)~="table" then return end
    local lang=ask(GetLocale)
    local saved=char.manaValues
    if type(saved)~="table" or saved.lang~=lang or type(saved.spells)~="table" then
        saved={lang=lang,spells={}}
        char.manaValues=saved
    end
    return saved.spells
end

-- true when every known rank could be read
local function measure(f,saved)
    local complete=true
    for _,id in ipairs(f.ids) do
        if not known(id) then saved[id]=nil
        else
            local text=str(ask(C_Spell and C_Spell.GetSpellDescription or GetSpellDescription,id))
            if not text then
                complete=false
                ask(C_Spell and C_Spell.RequestLoadSpellData,id)
            else
                local value,cost=amount(f.shape[id],numbers(text),f.period),manaCost(id)
                -- no cost right now (a free cast is waiting): the last values stay
                if value and cost then saved[id]={value,cost}
                elseif not value then saved[id]=nil end
            end
        end
    end
    return complete
end

local function ratio(row)
    local value,cost=num(N.read(row,1)),num(N.read(row,2))
    if value and cost and value>0 and cost>0 then return value/cost,value end
end
local function short(v) return string.format(v>=100 and "%.0f" or v>=10 and "%.1f" or "%.2f",v) end

function N.manaFacts(id,add)
    if N.prefs.hideManaValue then return end
    load()
    local f=home[id]
    local saved=f and store()
    if not saved then return end
    local fresh=open()
    local now=GetTime()
    if fresh and (not f.at or now-f.at>=1 or now<f.at) then
        f.at=now
        measure(f,saved)
    end
    local mine=ratio(saved[id])
    if not mine then return end
    local best,bestRate,bestValue,ranks=nil,0,0,0
    for _,other in ipairs(f.ids) do
        local rate,value=ratio(saved[other])
        if rate then
            ranks=ranks+1
            if rate>=bestRate then best,bestRate,bestValue=other,rate,value end
        end
    end
    local text=short(mine)
    if ranks>1 and best==id then text=text.." ("..word("top")..")" end
    if ask(IsInInstance)==true then text=text.." ("..word("outside")..")" end
    add(word(f.kind),text,64)
    if ranks>1 and best~=id then
        local rank=str(ask(C_Spell and C_Spell.GetSpellSubtext or GetSpellSubtext,best)) or tostring(f.rank[best])
        add(word("best"),rank.." ("..short(bestRate)..", "..word("cast").." "..math.floor(bestValue+.5)..")",63)
    end
end

-- Keeps the values of every known spell ready for fights and dungeons: one spell per frame after a change.
local worker=CreateFrame("Frame")
worker:Hide()
local wait,at,missing,tries,pending=0,1,false,0,false
local function plan(delay,again)
    wait,at,missing,pending=delay,1,false,true
    if not again then tries=0 end
    worker:Show()
end
worker:SetScript("OnUpdate",function(self,elapsed)
    wait=wait-(num(elapsed) or 0)
    if wait>0 then return end
    N.safe(function()
        if not N.prefs then self:Hide();return end
        -- leaving the fight or the instance starts it again
        if N.prefs.hideManaValue or not open() then self:Hide();return end
        load()
        local saved,f=store(),families[at]
        if saved and f then
            at=at+1
            if not measure(f,saved) then missing=true end
            return
        end
        self:Hide()
        pending=false
        if saved and missing and tries<3 then tries=tries+1;plan(5,true) end
    end)
end)
worker:SetScript("OnEvent",function(_,event)
    if event=="PLAYER_REGEN_ENABLED" and not pending then return end
    plan(event=="PLAYER_ENTERING_WORLD" and 6 or 2)
end)
for _,event in ipairs({"PLAYER_ENTERING_WORLD","PLAYER_EQUIPMENT_CHANGED","SPELLS_CHANGED","PLAYER_REGEN_ENABLED"}) do
    pcall(worker.RegisterEvent,worker,event)
end
N.manaWorker=worker
