login()
fighting=true
fire("PLAYER_REGEN_DISABLED")
t.owner,t.token=UIParent,"mouseover"
surface("GetWorldCursor")
local npc="Creature-0-1-2-3-90123-00001"
local companion="Creature-0-1-2-3-90124-00002"
local id,name=npc,"대법관 그림스톤"
local exists,wild,pet=true,false,false
UnitExists=function(u) return u=="mouseover" and exists end
UnitGUID=function(u) if u=="mouseover" then return id end end
UnitName=function(u) if u=="mouseover" then return name end end
UnitIsPlayer=function() return false end
UnitIsWildBattlePet=function(u) return u=="mouseover" and wild end
UnitIsBattlePetCompanion=function(u) return u=="mouseover" and pet end
UnitBattlePetLevel=function() return 13 end
UnitLevel=function() return 56 end
local function packet(lines,right,data)
    t:dispatch("OnTooltipCleared")
    t.data=data or {type=2,guid=id}
    describe(lines)
    for i,text in pairs(right or {}) do
        local region=_G["GameTooltipTextRight"..i]
        region:SetText(text);region:Show()
    end
    post[2](t,t.data)
    t:Show();step(2)
end
local function card(compact)
    live()
    eq(N.active.kind,"unit");eq(N.active.unit,"mouseover");eq(N.active.guid,id)
    eq(N.active.body[1][1],name);eq(N.active.data,nil)
    eq(N.active.petLayout==true,compact)
    has(name,visible())
end
local function native()
    eq(t:GetAlpha(),1);expect(not N.card.on and not N.active)
    stop()
end
packet({name,secret,"재판소","불완전한 행"},{[2]="잘못된 값",[4]=secret})
card(false);eq(#N.active.body,2);has("재판소");lacks("잘못된 값");lacks("불완전한 행")
expect(rawequal(GameTooltipTextLeft2.text,secret));expect(rawequal(GameTooltipTextRight4.text,secret))
local anchor=rect()
describe({secret,"새 설명",secret});post[2](t,t.data)
stable(anchor,3);card(false);has("새 설명");lacks("재판소")
stop()
packet({"","둘째 줄"});card(false);has("둘째 줄");stop()
packet({"제목 일부","인간형"},{[1]=secret});card(false);lacks("제목 일부");stop()

id,name,pet=companion,"파치마리",true
packet({secret,"노을의 애완동물","설명"})
card(true);has("노을",visible());lacks("Lv.13",visible());lacks("설명",visible());has("설명")
stop()
pet,wild=false,true
packet({name,secret});card(true);has("Lv.13",visible());stop()
pet,wild=secret,secret
packet({name,secret});card(false);stop()
id="Pet-0-1-2-3-90125-00003"
surface("GetUnit","mouseover")
packet({});card(true);stop()
id="BattlePet-0-90126-00004"
packet({secret});card(true);has("Lv.13",visible());stop()
N.prefs.largePets=true
packet({name,secret});card(false);stop()

id,name=npc,"대법관 그림스톤"
packet({name,secret},nil,{type=2,guid=secret});native()
packet({name,secret},nil,{type=2,guid=companion});native()
id=secret
packet({name,secret},nil,{type=2,guid=npc});native()
id,exists=npc,false
packet({name,secret});native()
exists,name=true,secret
packet({"표시 중",secret});native()
name=RETRIEVING_ITEM_INFO
packet({secret,"보조 설명"});native()
name="대법관 그림스톤"
local s=N.subject(t,"unit",{guid=id})
id=companion
describe({secret,"재사용된 이름표"})
eq(N.capture(s),"native");eq(s.body,nil)
eq(A.metrics.errors,0)
report="combat NPC and pet packets, public identity, restricted rows, compact pets and stale-token rejection OK"
