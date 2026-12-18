local zone,identity,name=false
IsInInstance=function()return zone,zone and "party" or "none" end
UnitGUID=function(unit)
    if unit=="mouseover" then return identity end
    if unit=="player" then return "Player-1-912" end
end
UnitExists=function(unit)return UnitGUID(unit)~=nil end
UnitIsUnit=function(a,b)return a==b end
UnitIsPlayer=function(unit)return (UnitGUID(unit) or ""):find("^Player")~=nil end
UnitName=function(unit)
    if unit=="mouseover" then return name end
    if unit=="player" then return "검사자" end
end
UnitFactionGroup=function(unit)if UnitIsPlayer(unit) then return "Alliance" end end
t.AddLine=function(self,text)
    self.lines=self.lines+1
    local line=_G["GameTooltipTextLeft"..self.lines]
    line:SetText(text);line:Show()
end
UIParent:SetSize(1950,1060)
mx,my=640,375
login()
local errors,sizes={},{}
local function requireShape(ok,description)
    if ok then expect(ok);return end
    if not errors[description] then errors[description]=true;errors[#errors+1]=description end
end
requireShape(N.prefs.offsetX==0 and N.prefs.offsetY==0,"cursor defaults "..N.prefs.offsetX..","..N.prefs.offsetY)
local function plain(text,more)
    t:dispatch("OnTooltipCleared")
    t.data,t.link=nil,nil
    surface()
    describe({text});t:Show();callbacks.Show(t)
    if more then
        t:AddLine(more);callbacks.AddLine(t,more);callbacks.Show(t)
    end
end
local function object(text,id)
    surface("GetWorldCursor")
    offer(id,{text},6,"")
end
local function creature(id,title)
    identity,name=id,title
    surface("GetUnit","mouseover")
    offer(7,{title,"Lv.42"},2)
end
local function titleOnly(b,key,long)
    local label=b.pool[1].left
    requireShape(not b.rule:IsShown() and not b.topLine:IsShown(),key.." has divider")
    requireShape(not b.signature:IsShown() and not b.watermark:IsShown(),key.." has logo")
    requireShape(not b.bottomWash:IsShown() and not (b.hint:IsShown() and b.hint.text and b.hint.text:find("%S")),key.." has footer")
    requireShape(label:GetStringHeight()<=label:GetHeight(),key.." clipped vertically")
    if long then
        requireShape(label:GetStringWidth()<=label:GetWidth() or label.wrap,key.." needs wrapping")
    else
        requireShape(label:GetStringWidth()<=label:GetWidth(),key.." short title wrapped")
    end
end
local card
local function scene(key,make,low,high,title)
    local hides,shows,writes
    if card then hides,shows,writes=card.hides,card.shows,card.sizes end
    identity,name=nil,nil
    make();step(1,.001)
    local b=live()
    if card then
        eq(card,b,key.." recreated card")
        eq(b.hides,hides,key.." hidden during transition")
        eq(b.shows,shows,key.." reopened during transition")
        expect(b.sizes-writes<=1,key.." measured more than once")
    end
    card=b
    requireShape(b.width>=low and b.width<=high,key.." width "..b.width)
    requireShape(b.x==mx and b.y==my,key.." displaced "..(b.x-mx)..","..(b.y-my))
    inside(b)
    if title then
        eq(b.pool[1].left.text,title,key.." lost text")
        titleOnly(b,key,key=="long")
        requireShape(not visible():find("ID%s*:?%s*%d"),key.." has unrelated ID")
    end
    local rectKey=b.width.."x"..b.height
    if sizes[key] then eq(rectKey,sizes[key],key.." changed on revisit") end
    sizes[key]=rectKey
    local position=rect()
    make();stable(position,2,.001)
    stable(position,1,.075);stable(position,1,.25);stable(position,1,.8)
    mx,my=mx+8,my-5;step(1,.001)
    requireShape(b.x==mx and b.y==my,key.." lost cursor")
    mx,my=mx-8,my+5;step(1,.001)
    eq(rect(),position,key.." cursor changed shape")
    if title then titleOnly(b,key,key=="long") end
end

local sentence="임무의 조건을 만족하려면 모든 목표를 완수한 후 동료에게 돌아가야 합니다."
for _,area in ipairs({false,true}) do
    zone=area;fire("ZONE_CHANGED_NEW_AREA")
    for _,locked in ipairs({false,true}) do
        fighting=locked;fire(locked and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        scene("mail",function()object("우체통",88)end,80,200,"우체통")
        scene("item",function()surface("GetItemByID",68);offer(68,{"약초","재료"},1)end,220,327)
        has("약초",visible());has("재료",visible())
        scene("player",function()creature("Player-1-32","순찰자")end,340,376)
        scene("button",function()plain("열기")end,80,200,"열기")
        scene("npc",function()creature("Creature-0-2-3-1-987-00","경비병")end,260,320)
        scene("skill",function()surface("GetAction",4);offer(35,{"회복","치유"},3,"spell:35")end,220,327)
        has("회복",visible());has("치유",visible())
        scene("pet",function()creature("Pet-1-2-4-31","회색발")end,230,270)
        expect(N.active.petLayout,"combat pet not recognized")
        scene("object",function()object("문")end,80,200,"문")
        scene("long",function()plain(sentence)end,201,UIParent:GetWidth()-18,sentence)
        scene("multi",function()plain("열기","두 번째 줄")end,80,327)
        has("두 번째 줄",visible())
        scene("mail",function()object("우체통",88)end,80,200,"우체통")
    end
end
stop()
eq(A.metrics.errors,0)
local result={}
for _,k in ipairs({"mail","button","long","item","skill","npc","player","pet"}) do result[#result+1]=k.." "..sizes[k] end
report="field/party x combat/rest: "..table.concat(result,", ")
expect(#errors==0,table.concat(errors,"\n"))
