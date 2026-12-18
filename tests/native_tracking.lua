local insideZone=false
IsInInstance=function()return insideZone,insideZone and "party" or "none" end
local illegal=0
local function configure(win)
    win.owner=UIParent
    win.where,win.moves="ANCHOR_NONE",0
    win.NineSlice=CreateFrame("Frame",nil,win)
    win.GetAnchorType=function(self)return self.where end
    win.SetAnchorType=function(self,k)
        if self.blocked or self.protected then illegal=illegal+1;return false end
        self.moves=self.moves+1;self.where=k
    end
    win.SetOwner=function()illegal=illegal+1 end
    return win
end
configure(t)
local aux={}
for _,name in ipairs({"BuffFrameTooltip","PartyMemberBuffTooltip","GameSmallHeaderTooltip","NamePlateTooltip",
    "ItemRefTooltip","ShoppingTooltip1","ShoppingTooltip2"}) do
    local f=configure(CreateFrame("GameTooltip",name,UIParent))
    f:Hide();aux[#aux+1]=f
end
login()
local p=N.prefs
p.position,p.forceCursor,p.anchors="cursor",false,{}
local failures,checks={},0
local function check(win,expected,case)
    checks=checks+1
    if expected=="ANCHOR_CURSOR" and (case:find("private unit",1,true) or case:find("private object",1,true)
        or case:find("no getter money",1,true) or win==NamePlateTooltip) then expected="ANCHOR_CURSOR_RIGHT" end
    if win.where~=expected or win.NineSlice:GetAlpha()~=0 then
        failures[#failures+1]=(insideZone and "party" or "field")..(fighting and "/combat " or "/rest ")..
            case.." "..win.where.." slice="..win.NineSlice:GetAlpha()
    end
end
local function reset(win,label)
    win.where="ANCHOR_NONE"
    step(1)
    check(win,"ANCHOR_CURSOR",label.." after reset")
    local n=win.moves
    step(30)
    eq(win.moves,n,"redundant anchor write")
end
local function close(win)
    win:Hide();step(1)
    eq(win.NineSlice:GetAlpha(),1,"lost stock decoration on release")
    expect(not N.pump.on and not N.active)
end
for _,area in ipairs({false,true}) do
    insideZone=area
    fire("ZONE_CHANGED_NEW_AREA")
    for _,locked in ipairs({false,true}) do
        fighting=locked;fire(locked and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        for _,entry in ipairs({
            {"GetWorldCursor",2,"private unit"},
            {"GetAction",3,"private action"},
            {"GetUnitAura",4,"private aura"},
            {"GetQuestByID",5,"private quest"},
            {"GetWorldCursor",6,"private object"},
            {"GetItemByID",1,"money item"},
            {false,1,"no getter money"},
        }) do
            surface(entry[1] or nil)
            t.where="ANCHOR_NONE"
            if entry[2]==1 then t.hasMoney=true end
            if entry[2]==2 then
                t:dispatch("OnTooltipCleared");t.data={type=2,guid=secret}
                describe({secret,secret});post[2](t,t.data);t:Show()
            else offer(35,{"원문",secret},entry[2]) end
            step(2)
            expect(not N.active and not (N.card and N.card.on),"expected restricted fill "..entry[3])
            eq(t:GetAlpha(),1);expect(rawequal(GameTooltipTextLeft2.text,secret))
            check(t,"ANCHOR_CURSOR",entry[3]);reset(t,entry[3]);close(t);t.hasMoney=nil
        end
        for i,win in ipairs(aux) do
            win.where="ANCHOR_NONE";win:Show();step(1)
            local label=win:GetName()
            check(win,i<=4 and "ANCHOR_CURSOR" or "ANCHOR_NONE",label)
            if i<=4 then reset(win,label) end
            close(win)
            win.where="ANCHOR_RIGHT";win:Show();step(1)
            check(win,"ANCHOR_RIGHT",label.." explicit")
            close(win)
        end
    end
end
eq(illegal,0,"forbidden mutation or owner replacement")
eq(A.metrics.errors,0)
report=string.format("%d checks, %d mismatches. Field/party x combat/rest, fallback and secondary anchors, reset and release",checks,#failures)
probeFailures=table.concat(failures,"\n")
expect(#failures==0,report.."\n"..probeFailures)
