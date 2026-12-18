Enum.TooltipDataType.PetAction=11
login()
local p=N.prefs
local insideInstance=false
IsInInstance=function()return insideInstance,insideInstance and "party" or "none" end
local player=CreateFrame("Button","PlayerFrame",UIParent)
local plate=CreateFrame("Button","NamePlate2",UIParent)
local function showAt(parent,getter,id,kind,visible)
    t:SetOwner(parent)
    surface(getter,kind==2 and "mouseover" or 1)
    offer(id,{"내용","변경 전"},kind)
    step(2)
    eq(D.Snapshot().shown,visible,getter)
    if visible then live() else
        expect(N.active.filtered and not (N.card and N.card.on))
        eq(t:GetAlpha(),0)
    end
end
local function check(parent,getter,kind,visible)
    showAt(parent,getter,32,kind,visible)
    stop()
end
p.hideAlways="worldUnit"
check(plate,"GetWorldCursor",2,false)
check(UIParent,"GetUnit",2,false)
check(player,"GetUnit",2,true)
check(UIParent,"GetWorldCursor",6,true)
p.hideAlways="frameUnit"
check(player,"GetUnit",2,false)
check(plate,"GetWorldCursor",2,true)
p.hideAlways="actionBar"
check(player,"GetAction",1,false)
check(player,"GetAction",3,false)
check(player,"GetPetAction",11,false)
check(player,"GetSpellByID",3,true)
check(player,"GetBagItem",1,true)
p.hideAlways="worldTip"
check(plate,"GetWorldCursor",6,false)
check(plate,"GetWorldCursor",2,true)
check(player,"GetAction",3,true)
p.hideAlways="frameTip"
check(player,"GetSpellByID",3,false)
check(player,"GetUnit",2,true)
check(plate,"GetWorldCursor",6,true)
p.hideAlways="item";p.hideInInstance="spell";p.hideInCombat="worldUnit"
p.hideInInstanceCombat="frameUnit"
insideInstance=false;fighting=true
check(player,"GetUnit",2,true)
check(plate,"GetWorldCursor",2,false)
check(player,"GetSpellByID",3,true)
insideInstance=true;fighting=false
check(player,"GetUnit",2,true)
check(player,"GetSpellByID",3,false)
showAt(player,"GetUnit",32,2,true)
local size=N.card.sizes
fighting=true;fire("PLAYER_REGEN_DISABLED");step(1)
expect(N.active.filtered and not N.card.on)
hp=254;fire("UNIT_HEALTH","mouseover");step(1)
change("shift",true);live();eq(N.card.sizes,size);has("254",N.card.healthValue.text)
change("shift",false);expect(not N.card.on)
fighting=false;fire("PLAYER_REGEN_ENABLED");step(1);live();eq(N.card.sizes,size)
stop()

local providers=0
register("onscreen",function()providers=providers+1;return {"즉시 반영"} end)
ShoppingTooltip1=CreateFrame("GameTooltip")
ShoppingTooltip1:SetOwner(t)
ShoppingTooltip2=CreateFrame("GameTooltip")
ShoppingTooltip2:SetOwner({})
showAt(player,"GetItemByID",32,1,false)
step(160,.1);eq(providers,0)
eq(ShoppingTooltip1:GetAlpha(),0);eq(ShoppingTooltip2:GetAlpha(),1)
describe({"내용","갱신됨"})
change("shift",true);live();has("갱신됨",visible())
expect(providers>0)
lacks("16000ms",N.timing())
change("shift",false);expect(not N.card.on)
ShoppingTooltip1:SetOwner({});step(1);eq(ShoppingTooltip1:GetAlpha(),1)
stop()

t.protected=true
offer(9,{"기본"},1);step(2);eq(t:GetAlpha(),1);expect(not N.active)
t.protected=false;stop()
eq(A.metrics.errors,0)
report="context, Shift, owner, combat, provider sleep OK"

do
    local host=CreateFrame("GameTooltip",nil,UIParent)
    local slice=CreateFrame("Frame",nil,host)
    host.NineSlice=slice
    slice.Center=CreateFrame("Texture",nil,slice)
    slice.TopEdge=CreateFrame("Texture",nil,slice)
    function slice.Center:GetVertexColor() return 1,1,1,1 end
    function slice.TopEdge:GetVertexColor() return 1,1,1,1 end
    host.hasMoney=secret
    host.embeddedItemTooltip=CreateFrame("GameTooltip",nil,host)
    host.ScrollFrame=CreateFrame("ScrollFrame",nil,host)
    host:SetSize(263,201)
    host:SetPoint("TOPLEFT",UIParent,"TOPLEFT",32,-45)
    host:SetAlpha(.6)
    host:EnableMouse(true)
    host:SetText(secret)
    local original=function()end
    host:SetScript("OnHide",original)
    local before=#frames
    expect(N.skinSurface(host))
    local plate=frames[before+1]
    expect(plate.passive and plate.background.on and plate.corners[1].fill.on and plate.topLine.on)
    eq(slice:GetAlpha(),0)
    eq(host:GetAlpha(),.6)
    expect(rawequal(host:GetText(),secret))
    expect(rawequal(host.hasMoney,secret))
    eq(host.script.OnHide,original)
    expect(host.mouse and host.ScrollFrame.on and host.embeddedItemTooltip.on)
    local count,draws=#frames,plate.background.sizes
    for i=1,32 do expect(N.skinSurface(host)) end
    eq(host.sizes,1);eq(host.points,1)
    eq(#frames,count);eq(plate.background.sizes,draws)
    host:SetHeight(235)
    plate:dispatch("OnSizeChanged")
    eq(plate.background.height,235);eq(host.sizes,1)
    host:Hide();plate:dispatch("OnHide")
    eq(slice:GetAlpha(),1);expect(not plate.background.on and not plate.parts)
    expect(not N.unskinSurface(host))
    host:Show();expect(N.skinSurface(host));eq(#frames,count)
    slice:SetAlpha(.43)
    expect(not N.skinSurface(host))
    eq(slice:GetAlpha(),.43)
    expect(not plate.background.on)
    slice:SetAlpha(1)
    local color=slice.TopEdge.GetVertexColor
    function slice.TopEdge:GetVertexColor() return .89,.11,.31,1 end
    expect(not N.skinSurface(host));eq(slice:GetAlpha(),1)
    function slice.TopEdge:GetVertexColor() return secret,1,1,1 end
    expect(not N.skinSurface(host));eq(slice:GetAlpha(),1)
    slice.TopEdge.GetVertexColor=color
    host.protected=true;expect(not N.skinSurface(host));host.protected=false
    host.blocked=true;expect(not N.skinSurface(host));host.blocked=false
    slice.protected=true;expect(not N.skinSurface(host));slice.protected=false
    host.width=secret;expect(not N.skinSurface(host));host.width=263
    eq(slice:GetAlpha(),1);eq(host:GetAlpha(),.6);eq(#frames,count)
    expect(N.skinSurface(host));expect(N.unskinSurface(host));eq(slice:GetAlpha(),1)
    expect(N.skinSurface(host));host.protected=true;fighting=true
    expect(not N.unskinSurface(host));expect(plate.pending);eq(slice:GetAlpha(),0)
    fighting=false;host.protected=false;fire("PLAYER_REGEN_ENABLED")
    eq(slice:GetAlpha(),1);expect(not plate.parts and not plate.pending)
    local simple=CreateFrame("GameTooltip",nil,UIParent)
    simple.Bg=CreateFrame("Texture",nil,simple)
    function simple.Bg:GetVertexColor() return 0,0,0,1 end
    expect(N.skinSurface(simple));eq(simple.Bg:GetAlpha(),0)
    function simple.Bg:GetVertexColor() return .4,.6,.8,1 end
    expect(not N.skinSurface(simple));eq(simple.Bg:GetAlpha(),1)
    local legacy=CreateFrame("GameTooltip",nil,UIParent)
    local bg,edge={0,0,0,.92},{1,1,1,.87}
    function legacy:GetBackdropColor() return unpack(bg) end
    function legacy:GetBackdropBorderColor() return unpack(edge) end
    function legacy:SetBackdropColor(...) bg={...} end
    function legacy:SetBackdropBorderColor(...) edge={...} end
    expect(N.skinSurface(legacy));eq(bg[4],0);eq(edge[4],0)
    edge={.9,.1,.3,.7}
    expect(N.unskinSurface(legacy))
    eq(bg[4],.92);eq(edge[1],.9);eq(edge[4],.7)
    expect(not N.skinSurface(legacy))
    edge={1,1,1,.87}
    function legacy:SetBackdropBorderColor() error("native border is locked") end
    expect(not N.skinSurface(legacy));eq(bg[4],.92);eq(edge[4],.87)
end
report=report.." / native surfaces OK"

do
    local raw={anchors={combat={bag={position="fixed",x=-1,y=2,player="private"},
        frameUnit={position="cursor",offsetX=100,offsetY=3},unknown={position="fixed"}},
        invalid={all={position="fixed"}}},revealKey="bad",
        hiddenTypes={normal={bag=true,item=true,unknown=true},invalid={all=true}}}
    local copy={}
    N.restoreContext(copy,raw)
    eq(copy.anchors.combat.bag.x,0);eq(copy.anchors.combat.bag.y,1)
    eq(copy.anchors.combat.bag.player,nil);eq(copy.anchors.combat.unknown,nil)
    eq(copy.anchors.combat.frameUnit.offsetX,60);eq(copy.anchors.combat.frameUnit.offsetY,3)
    eq(copy.anchors.invalid,nil);eq(copy.hiddenTypes.normal.unknown,nil)
    eq(copy.hiddenTypes.invalid,nil);eq(copy.revealKey,"shift")
    raw.hiddenTypes.normal.bag=false
    expect(copy.hiddenTypes.normal.bag and copy.hiddenTypes.normal.item)
    N.restoreContext(copy,{})
    eq(next(copy.hiddenTypes),nil);eq(next(copy.anchors),nil)
end
insideInstance=false
p.hideAlways,p.hideInInstance,p.hideInCombat,p.hideInInstanceCombat=false,false,false,false
p.hiddenTypes={normal={spell=true,bag=true},combat={frameUnit=true,item=true},
    instance={worldUnit=true},instanceCombat={actionBar=true}}
check(player,"GetSpellByID",3,false)
check(player,"GetBagItem",1,false)
check(player,"GetItemByID",1,true)
check(player,"GetUnit",2,true)
fighting=true
check(player,"GetUnit",2,false)
check(player,"GetItemByID",1,false)
check(player,"GetWorldCursor",2,true)
fighting=false
showAt(player,"GetWorldCursor",32,2,true)
insideInstance=true;fire("ZONE_CHANGED_NEW_AREA");step(1)
expect(N.active.filtered and not N.card.on)
insideInstance=false;fire("PLAYER_ENTERING_WORLD");step(1);live()
stop()
p.hiddenTypes={instanceCombat={actionBar=true}}
insideInstance=true
check(player,"GetAction",3,true)
fighting=true
check(player,"GetAction",3,false)
check(player,"GetSpellByID",3,true)
fighting=false;insideInstance=false
p.hiddenTypes={normal={item=true}}
local ctrl=false
IsControlKeyDown=function() return ctrl end
p.revealKey="ctrl"
showAt(player,"GetItemByID",32,1,false)
change("shift",true);expect(N.active.filtered)
ctrl=true;fire("MODIFIER_STATE_CHANGED","LCTRL");step(1);live()
ctrl=false;fire("MODIFIER_STATE_CHANGED","LCTRL");step(1);expect(N.active.filtered)
p.revealKey="none"
change("shift",true);expect(N.active.filtered)
change("shift",false);p.revealKey="alt"
N.restoreContext(p,p);eq(p.revealKey,"shift")
change("alt",true);expect(N.active.filtered)
change("alt",false);expect(N.active.filtered)
change("shift",true);live()
change("shift",false);expect(N.active.filtered)
local held=false
C_GamePad={
    ButtonBindingToIndex=function(key) return key=="PAD1" and 0 or key=="PADLTRIGGER" and 5 end,
    GetDeviceMappedState=function()return {buttons={[5]=false,[6]=held}} end,
}
p.revealKey="PADLTRIGGER"
held=true;step(2,.03);live()
held=false;step(2,.03);expect(N.active.filtered)
held=true;step(2,.03);live()
fire("GAME_PAD_DISCONNECTED");step(1);expect(N.active.filtered)
held=false;fire("GAME_PAD_CONNECTED");step(1);expect(N.active.filtered)
stop()
eq(A.metrics.errors,0)
report=report.." / multi-select, profiles, Ctrl, Alt, disabled and pad release OK"

do
    local oldChallenge,oldPlayer=C_ChallengeMode,C_PlayerInfo
    C_ChallengeMode,C_PlayerInfo=nil,nil
    expect(not N.hasChallenge() and not N.hasSkyriding())
    N.restoreContext(p,{anchors={
        normal={frameTip={position="fixed",x=.1,y=.1}},
        challenge={frameTip={position="fixed",x=.2,y=.2}},
        challengeCombat={all={position="fixed",x=.3,y=.3}},
        skyriding={frameTip={position="fixed",x=.4,y=.4}},
        instance={frameTip={position="fixed",x=.5,y=.5}}},
        hiddenTypes={challenge={actionBar=true},challengeCombat={unit=true},skyriding={item=true}}})
    eq(p.anchors.challenge.frameTip.y,.2);expect(p.hiddenTypes.skyriding.item)
    showAt(player,"GetSpellByID",32,3,true);eq(N.card.x,150);stop()
    check(player,"GetAction",3,true);check(player,"GetItemByID",1,true)
    local active,flight,enabled=false,false,false
    C_ChallengeMode={IsChallengeModeActive=function()return active end}
    C_PlayerInfo={GetGlidingInfo=function()return flight,enabled,secret end}
    expect(N.hasChallenge() and N.hasSkyriding())
    showAt(player,"GetSpellByID",32,3,true)
    local sizes=N.card.sizes
    enabled=true;fire("PLAYER_CAN_GLIDE_CHANGED");step(1);eq(N.card.x,600)
    insideInstance=true;fire("ZONE_CHANGED_NEW_AREA");step(1);eq(N.card.x,750)
    active=true;fire("CHALLENGE_MODE_START");step(1);eq(N.card.x,300)
    fighting=true;fire("PLAYER_REGEN_DISABLED");step(1);eq(N.card.x,450)
    fighting=false;fire("PLAYER_REGEN_ENABLED");step(1);eq(N.card.x,300)
    active=false;fire("CHALLENGE_MODE_COMPLETED");step(1);eq(N.card.x,750)
    insideInstance=false;fire("PLAYER_ENTERING_WORLD");step(1);eq(N.card.x,600)
    enabled=false;fire("PLAYER_CAN_GLIDE_CHANGED");step(1);eq(N.card.x,150)
    eq(N.card.sizes,sizes);stop()
    showAt(player,"GetAction",32,3,true)
    active=true;fire("CHALLENGE_MODE_START");step(1);expect(N.active.filtered)
    change("shift",true);live();change("shift",false);expect(N.active.filtered)
    fighting=true;fire("PLAYER_REGEN_DISABLED");step(1);live()
    fighting=false;fire("PLAYER_REGEN_ENABLED");step(1);expect(N.active.filtered)
    active=false;fire("CHALLENGE_MODE_RESET");step(1);live();stop()
    active=true
    showAt(player,"GetUnit",32,2,true)
    fighting=true;fire("PLAYER_REGEN_DISABLED");step(1);expect(N.active.filtered)
    fighting=false;fire("PLAYER_REGEN_ENABLED");step(1);live();stop()
    active=false
    showAt(player,"GetItemByID",32,1,true)
    flight=true;fire("PLAYER_CAN_GLIDE_CHANGED");step(1);expect(N.active.filtered)
    flight=false;fire("PLAYER_MOUNT_DISPLAY_CHANGED");step(1);live();stop()
    active,flight,enabled=secret,secret,secret
    check(player,"GetAction",3,true);check(player,"GetItemByID",1,true)
    local xp=CreateFrame("Frame",nil,UIParent)
    xp.ExhaustionTick=CreateFrame("Frame",nil,xp)
    local samples={{"worldUnit",UIParent,"GetWorldCursor",2},{"frameUnit",player,"GetUnit",2},
        {"worldTip",UIParent,"GetWorldCursor",6},{"frameTip",player,"GetSpellByID",3},
        {"unit",player,"GetUnit",2},{"spell",player,"GetSpellByID",3},{"item",player,"GetItemByID",1},
        {"actionBar",player,"GetAction",3},{"expBar"},{"all",player,"GetSpellByID",3}}
    for _,scene in ipairs({"challenge","challengeCombat","skyriding"}) do
        active,fighting,flight,enabled=scene~="skyriding",scene=="challengeCombat",false,scene=="skyriding"
        for i,sample in ipairs(samples) do
            local key=sample[1]
            if i<=4 then
                N.restoreContext(p,{anchors={[scene]={[key]={position="fixed",x=.2,y=.3}}}})
                showAt(sample[2],sample[3],32,sample[4],true)
                eq(N.card.x,300);eq(N.card.y,276);stop()
            end
            N.restoreContext(p,{hiddenTypes={[scene]={[key]=true}}})
            if key=="expBar" then
                surface();t:SetOwner(xp);t.data=nil;describe({"경험치"});t:Show();step(1)
                expect(N.active.filtered);eq(N.active.kind,"expBar");stop()
            else check(sample[2],sample[3],sample[4],false) end
        end
    end

    local matrix={
        {name="challengeCombat",anchor={70,76,73,79},hide={162,163,164,165,166,167,168,169,170}},
        {name="challenge",anchor={82,88,85,91},hide={172,173,174,175,176,177,178,179,180}},
        {name="skyriding",anchor={118,124,121,127},hide={203,204,205,206,207,208,209,210,211}},
    }
    contextCoverage={}
    local covered,challengeCount,flightCount=0,0,0
    local function mark(id,scene,key)
        expect(not contextCoverage[id],"duplicate CSV row "..id)
        contextCoverage[id]=scene.."."..key
        covered=covered+1
        if scene=="skyriding" then flightCount=flightCount+1 else challengeCount=challengeCount+1 end
    end
    local priorX,priorY=mx,my
    local points={{"TOPLEFT",0,1},{"TOP",.5,1},{"TOPRIGHT",1,1},
        {"LEFT",0,.5},{"CENTER",.5,.5},{"RIGHT",1,.5},
        {"BOTTOMLEFT",0,0},{"BOTTOM",.5,0},{"BOTTOMRIGHT",1,0}}
    mx,my=430,300
    for _,case in ipairs(matrix) do
        local scene=case.name
        fighting=scene=="challengeCombat"
        local function switch(on)
            active=scene~="skyriding" and on
            enabled,flight=scene=="skyriding",scene=="skyriding" and on
            fire(scene=="skyriding" and "PLAYER_IS_GLIDING_CHANGED" or
                on and "CHALLENGE_MODE_START" or "CHALLENGE_MODE_COMPLETED")
            step(1)
        end
        for i,id in ipairs(case.anchor) do
            local sample=samples[i]
            local key=sample[1]
            local context="row "..id.." "..scene.."."..key
            N.restoreContext(p,{airborneOnly=true,anchors={
                normal={all={position="fixed",x=.1,y=.2}},
                [scene]={[key]={position="fixed",x=.2,y=.3}}}})
            switch(false)
            showAt(sample[2],sample[3],32,sample[4],true)
            local serial,sizes=N.active.serial,N.card.sizes
            eq(N.card.x,150,context)
            switch(true);live();eq(N.card.x,300,context);eq(N.card.y,276,context)
            local saved=p.anchors[scene][key]
            saved.point,saved.disabled="BOTTOMLEFT",true
            N.restoreContext(p,p)
            saved=p.anchors[scene][key]
            expect(saved.disabled);eq(saved.point,"BOTTOMLEFT");eq(saved.position,"fixed")
            eq(saved.x,.2);eq(saved.y,.3)
            step(1);eq(N.card.x,150,context)
            saved.disabled=nil;N.active.sceneDue=0
            step(1);eq(N.card.x,300,context)
            mark(id,scene,key..".enable")
            saved.position="cursor";saved.offsetX=23;saved.offsetY=27;saved.point=nil
            step(1);eq(N.active.opts.position,"cursor","row "..(id+1))
            eq(N.card.x,mx+23);eq(N.card.y,my+27)
            saved.position="game";step(1)
            eq(N.active.opts.position,"game");eq(N.card.x,t:GetLeft())
            saved.position="parent";step(1)
            eq(N.active.opts.position,"parent")
            eq(N.card.x,(sample[2]==UIParent and mx or sample[2]:GetRight())+23)
            saved.position="fixed";step(1);eq(N.active.opts.position,"fixed")
            mark(id+1,scene,key..".position")
            saved.x,saved.y=.4,.5
            step(1);eq(N.card.x,600,"row "..(id+2));eq(N.card.y,460)
            saved.x=.5
            for _,entry in ipairs(points) do
                saved.point=entry[1]
                step(1)
                eq(N.card.x,math.floor(750-N.card.width*entry[2]),"row "..(id+2).." "..entry[1])
                eq(N.card.y,math.floor(460-N.card.height*entry[3]),"row "..(id+2).." "..entry[1])
            end
            switch(false);eq(N.card.x,150);eq(N.card.y,184)
            eq(N.card.sizes,sizes);eq(N.active.serial,serial)
            mark(id+2,scene,key..".point")
            stop()
        end
        for i,id in ipairs(case.hide) do
            local sample=samples[i]
            local key=sample[1]
            N.restoreContext(p,{airborneOnly=true,hiddenTypes={[scene]={[key]=true}}})
            switch(false)
            if key=="expBar" then
                surface();t:SetOwner(xp);t.data=nil;describe({"경험치"});t:Show();step(1);live()
            else showAt(sample[2],sample[3],32,sample[4],true) end
            local serial,sizes=N.active.serial,N.card.sizes
            switch(true)
            expect(N.active.filtered and not N.card.on,"row "..id.." "..scene.."."..key)
            eq(t:GetAlpha(),0)
            change("shift",true);live()
            change("shift",false);expect(N.active.filtered)
            switch(false);live();eq(N.active.serial,serial);eq(N.card.sizes,sizes)
            mark(id,scene,"hide."..key)
            stop()
        end
    end
    eq(challengeCount,42);eq(flightCount,21);eq(covered,63)
    report=report.." / CSV 63/63 (challenge 42, skyriding 21)"
    fighting,active,enabled,flight=false,false,false,false

    local button=CreateFrame("Button",nil,UIParent)
    local left=1000
    function button:GetEffectiveScale()return .5 end
    function button:GetRect()return left,600,200,100 end
    N.restoreContext(p,{anchors={normal={frameTip={position="parent",point="RIGHT",offsetX=24,offsetY=23},
        worldUnit={position="fixed",point="NO_SUCH_POINT",disabled="true"}}}})
    local ownerRule=p.anchors.normal.frameTip
    eq(ownerRule.position,"parent");eq(ownerRule.point,"RIGHT")
    eq(p.anchors.normal.worldUnit.point,nil);eq(p.anchors.normal.worldUnit.disabled,nil)
    showAt(button,"GetSpellByID",32,3,true)
    eq(N.card.x,624);eq(N.card.y,math.floor(325-N.card.height*.5))
    for _,point in ipairs(points) do
        ownerRule.point=point[1]
        step(1)
        local x=point[2]==0 and 500-24-N.card.width or point[2]==1 and 624 or 550-N.card.width*.5
        local y=point[3]==0 and 300-23-N.card.height or point[3]==1 and 373 or 325-N.card.height*.5
        eq(N.card.x,math.floor(x),"parent "..point[1])
        eq(N.card.y,math.floor(y),"parent "..point[1])
    end
    ownerRule.point="RIGHT";step(1)
    local written=N.card.points
    stable(rect(),10);eq(N.card.points,written)
    left=2600;step(1);eq(N.card.x,1300-N.card.width-24)
    left=secret;step(1);eq(N.card.x,mx+24)
    eq(N.active.mx,mx);eq(N.active.my,my);eq(N.active.dx,24);eq(N.active.dy,23)
    left=1000;button.protected=true;step(1);eq(N.card.x,mx+24)
    button.protected=false;step(1);eq(N.card.x,624)
    ownerRule.position="cursor"
    for _,point in ipairs(points) do
        ownerRule.point=point[1]
        step(1)
        local x=point[2]==0 and mx-24-N.card.width or point[2]==1 and mx+24 or mx-N.card.width*.5
        local y=point[3]==0 and my-23-N.card.height or point[3]==1 and my+23 or my-N.card.height*.5
        eq(N.card.x,math.floor(x),"cursor "..point[1])
        eq(N.card.y,math.floor(y),"cursor "..point[1])
    end
    ownerRule.point="BOTTOMLEFT";step(1)
    ownerRule.point=nil;step(1);eq(N.card.x,mx+24);eq(N.card.y,my+23)
    stop()
    mx,my=priorX,priorY
    fighting=false

    local oldFlying,oldEvents,oldCombat=IsFlying,C_EventUtils,UnitAffectingCombat
    local airborne,engaged=false,false
    local reads,flights=0,0
    C_ChallengeMode.IsChallengeModeActive=function() reads=reads+1;return active end
    C_PlayerInfo.GetGlidingInfo=function() flights=flights+1;return flight,enabled,secret end
    IsFlying=function()return airborne end
    UnitAffectingCombat=function(u)return u=="player" and engaged end
    active,flight,enabled=false,false,true
    N.restoreContext(p,{airborneOnly="yes",hiddenTypes={skyriding={item=true}}})
    eq(p.airborneOnly,false)
    showAt(player,"GetItemByID",32,1,false)
    p.airborneOnly=true;step(1);live()
    airborne=true;fire("PLAYER_IS_GLIDING_CHANGED");step(1);expect(N.active.filtered)
    airborne=false;fire("PLAYER_IS_GLIDING_CHANGED");step(1);live()
    enabled=false;airborne=true;fire("PLAYER_CAN_GLIDE_CHANGED");step(1);live()
    enabled=true;fire("UPDATE_BONUS_ACTIONBAR");step(1);expect(N.active.filtered)
    enabled=true;airborne=secret;fire("PLAYER_MOUNT_DISPLAY_CHANGED");step(1);live()
    airborne=false;flight=true;fire("PLAYER_IS_GLIDING_CHANGED");step(1);expect(N.active.filtered)
    N.restoreContext(p,{})
    step(1);live()
    local before=flights
    step(60);eq(flights,before);eq(reads,0);stop()

    C_EventUtils={IsEventValid=function(k)return k~="PLAYER_IS_GLIDING_CHANGED" end}
    enabled,flight=true,false
    N.restoreContext(p,{airborneOnly=true,hiddenTypes={skyriding={item=true}},
        anchors={skyriding={frameTip={position="fixed",x=.2,y=.2}},
            challenge={worldUnit={position="game"}}}})
    showAt(player,"GetItemByID",32,1,true)
    before=flights
    flight=true;step(9);expect(N.active.filtered)
    flight=false;step(9);live()
    step(42);expect(flights-before<=9);eq(reads,0)
    stop();before=flights;step(60);eq(flights,before)
    C_EventUtils=oldEvents

    local game=GetInstanceInfo
    GetInstanceInfo=function()return "Keystone","party",8 end
    insideInstance=true
    N.restoreContext(p,{anchors={challenge={all={position="fixed",x=.1,y=.1},
        frameTip={position="fixed",x=.2,y=.2},actionBar={position="fixed",x=.3,y=.3}},
        instance={all={position="fixed",x=.4,y=.4}}},
        hiddenTypes={challengeCombat={actionBar=true}}})
    showAt(player,"GetAction",32,3,true);eq(N.card.x,600)
    active=true;fire("WORLD_STATE_TIMER_START");step(1);eq(N.card.x,450)
    p.anchors.challenge.actionBar=nil;step(1);eq(N.card.x,300)
    p.anchors.challenge.frameTip=nil;step(1);eq(N.card.x,150)
    engaged=true;fire("UNIT_FLAGS","player");step(1);expect(N.active.filtered)
    engaged=false;fire("PLAYER_DEAD");step(1);live()
    active=false;fire("WORLD_STATE_TIMER_STOP");step(1);eq(N.card.x,600)
    active=true;step(9);eq(N.card.x,150)
    active=secret;fire("CHALLENGE_MODE_COMPLETED");step(1);eq(N.card.x,600)
    stop();insideInstance=false
    GetInstanceInfo,IsFlying,UnitAffectingCombat=game,oldFlying,oldCombat
    C_ChallengeMode,C_PlayerInfo=oldChallenge,oldPlayer
    N.restoreContext(p,{})
end
report=report.." / optional challenge, challenge combat and flight clients OK"

do
    local anchored=0
    t.GetAnchorType=function() return "ANCHOR_NONE" end
    t.SetAnchorType=function() anchored=anchored+1 end
    t:SetOwner(UIParent)
    N.restoreContext(p,{anchors={normal={worldUnit={position="game"}}}})
    N.defaultCursor(t,UIParent);eq(anchored,0)
    t:SetOwner(player)
    N.defaultCursor(t,player);eq(anchored,1)
    t.GetAnchorType=function()return secret end
    N.defaultCursor(t,player);eq(anchored,1)
    t.GetAnchorType,t.SetAnchorType=nil,nil
    N.restoreContext(p,{anchors={normal={chat={position="game"}}},hiddenTypes={combat={chat=true}}})
    surface("GetHyperlink","item:31")
    ChatFrame1:dispatch("OnHyperlinkEnter","item:31");step(1);live()
    eq(N.contextSource(N.active),"chat");eq(N.active.opts.position,"game")
    fighting=true;fire("PLAYER_REGEN_DISABLED");step(1);expect(N.active.filtered)
    fighting=false;fire("PLAYER_REGEN_ENABLED");step(1);live()
    ChatFrame1:dispatch("OnHyperlinkLeave");step(1);expect(not N.active)
    local msg=CreateFrame("ScrollingMessageFrame",nil,UIParent)
    CommunitiesFrame={Chat={MessageFrame=msg}}
    fire("ADDON_LOADED","Blizzard_Communities")
    p.hiddenTypes={normal={chat=true}}
    msg:dispatch("OnHyperlinkEnter","item:31");step(1);expect(N.active.filtered)
    msg:dispatch("OnHyperlinkLeave");step(1);expect(not N.active)
    check(player,"GetItemByID",1,true)
    N.restoreContext(p,{})
    showAt(UIParent,"GetWorldCursor",9,6,true)
    fire("CURSOR_CHANGED");step(1);live()
    p.instantWorldExit=true
    fire("CURSOR_CHANGED");step(1);expect(not t.on and not N.active and not N.pump.on)
    showAt(UIParent,"GetWorldCursor",9,2,true);fire("CURSOR_CHANGED");step(1);live();stop()
    showAt(player,"GetSpellByID",9,3,true);fire("CURSOR_CHANGED");step(1);live();stop()
    p.instantWorldExit=false
end
report=report.." / chat, communities, game anchor and cursor leave OK"

do
    local function make(name)
        local frame=CreateFrame("GameTooltip",name,UIParent)
        frame.NineSlice=CreateFrame("Frame",nil,frame)
        frame:Hide()
        return frame
    end
    local frame=make("EncounterJournalTooltip")
    frame:SetSize(0,0)
    post[1](frame,{id=34,type=1});frame:Show();eq(frame.NineSlice:GetAlpha(),1)
    frame:SetSize(270,182);frame:dispatch("OnSizeChanged")
    eq(frame.NineSlice:GetAlpha(),0);eq(frame:GetAlpha(),1)
    local count=#frames
    for i=1,40 do
        post[1](frame,{id=i,type=1})
        frame:Hide();eq(frame.NineSlice:GetAlpha(),1)
        frame:Show();eq(frame.NineSlice:GetAlpha(),0)
    end
    eq(#frames,count);eq(frame.sizes,2)
    p.disabled=true;N.abort();eq(frame.NineSlice:GetAlpha(),1);p.disabled=false;frame:Hide()
    local nested=make()
    QuestScrollFrame={StoryTooltip=nested}
    fire("ADDON_LOADED","Blizzard_QuestUI");nested:Show();eq(nested.NineSlice:GetAlpha(),0)
    nested:Hide();eq(nested.NineSlice:GetAlpha(),1)
    for _,name in ipairs({"EncounterJournalTooltipScanner","PetJournalPrimaryAbilityTooltip","CharCustomizeTooltip"}) do
        local x=make(name)
        if name=="PetJournalPrimaryAbilityTooltip" then x.protected=true end
        if name=="CharCustomizeTooltip" then x.blocked=true end
        post[1](x,{id=34,type=1});x:Show();eq(x.NineSlice:GetAlpha(),1);eq(x.script.OnShow,nil)
    end
    t.NineSlice=CreateFrame("Frame",nil,t)
    t:SetOwner(player);surface("GetSpellByID",33);t:SetSize(0,0)
    t.hasMoney=secret;offer(33,{"원본 유지",secret},3)
    eq(t.NineSlice:GetAlpha(),1);t:SetSize(278,120);t:dispatch("OnSizeChanged")
    eq(t:GetAlpha(),1);eq(t.NineSlice:GetAlpha(),0)
    expect(rawequal(GameTooltipTextLeft2.text,secret));stop()
    eq(t.NineSlice:GetAlpha(),1);t.hasMoney=nil
end
eq(A.metrics.errors,0)
report=report.." / late native tooltips, sizing, repeated shows, scanner isolation OK"
