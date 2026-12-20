local other=CreateFrame("Frame","ChatFrame2")
local button=CreateFrame("Button","LinkTestButton")
local over=false
button.IsMouseOver=function() return over end
local a,b="item:100001","item:100002"
local zone=false
IsInInstance=function()return zone,zone and "party" or "none" end
local native=t.SetHyperlink
local calls=0
function t:SetHyperlink(link)
    calls=calls+1
    surface("GetHyperlink",link)
    return native(self,link)
end
login()
local function go(f,link) f:dispatch("OnHyperlinkEnter",link) end
local function gone(f,link) f:dispatch("OnHyperlinkLeave",link) end
local function confirm(f,id)
    live();eq(t:GetOwner(),f);eq(N.active.id,id)
end
local function closed() expect(not N.active and not t.on,"still open") end
local rounds=0
for _,inParty in ipairs({false,true}) do
    zone=inParty;fire("ZONE_CHANGED_NEW_AREA")
    for _,combat in ipairs({false,true}) do
        fighting=combat;fire(combat and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")

        for _,link in ipairs({a,"spell:123","quest:23","currency:55"}) do
            local before=calls
            go(ChatFrame1,link);eq(calls,before+1,link);eq(t:GetOwner(),ChatFrame1)
            gone(ChatFrame1,link);step(1);closed()
        end

        local before=calls
        go(ChatFrame1,"dungeonScore:12");eq(calls,before+1,"mixed case type")
        gone(ChatFrame1,"dungeonScore:12");step(1);closed()
        go(ChatFrame1,"http:1");go(ChatFrame1,secret);go(ChatFrame1,"item:"..("1"):rep(2050))
        go(ChatFrame1,"trade:Player-1:7411:300:300:AAAA");go(ChatFrame1,"TRADE:Player-1:7411:300:300:AAAA")
        eq(calls,before+1,"foreign, private, trade and oversized links");closed()

        go(ChatFrame1,a);confirm(ChatFrame1,100001)
        go(ChatFrame1,"trade:Player-1:7411:300:300:AAAA");step(1);closed()

        go(ChatFrame1,a);confirm(ChatFrame1,100001)
        go(other,b);step(1);confirm(other,100002)
        gone(ChatFrame1,a);step(3);confirm(other,100002)
        gone(other,b);stop()

        go(other,a);confirm(other,100001)
        go(other,b);step(1);confirm(other,100002)
        gone(other,a);step(3);confirm(other,100002)
        gone(other,b);step(1);closed()

        over=true
        t.owner=button;surface("GetItemByID",3931);item(3931)
        local old=N.active
        before=calls
        go(other,b);eq(calls,before);eq(N.active,old);eq(t:GetOwner(),button)

        over=false;t:Hide();step(2);confirm(other,100002)
        gone(other,b);stop()

        over=true
        t.owner=button;surface("GetItemByID",3931);item(3931)
        before=calls
        go(other,b);gone(other,b);t:Hide();step(5);eq(calls,before,"left while waiting");closed()
        t.owner=button;surface("GetItemByID",3931);item(3931)
        go(other,b);step(40);t:Hide();step(5);eq(calls,before,"expired request");closed()
        over=false
        gone(other,b)

        t.owner=button;t.on=true;t.alpha=.4;over=true
        local setOwner=t.SetOwner
        function t:SetOwner(o,k) self.alpha=1;return setOwner(self,o,k) end
        go(other,b);t.SetOwner=nil;confirm(other,100002)
        over=false;gone(other,b);stop()

        fighting=false;fire("PLAYER_REGEN_ENABLED")
        go(ChatFrame1,a);confirm(ChatFrame1,100001)
        fighting=true;fire("PLAYER_REGEN_DISABLED");step(3)
        live();gone(ChatFrame1,a);step(1);closed()

        before=calls
        for _,f in ipairs({ChatFrame1,t}) do
            f.protected=true;go(ChatFrame1,a);f.protected=false
            f.blocked=true;go(ChatFrame1,a);f.blocked=false
        end
        N.prefs.chat=false;go(ChatFrame1,a);N.prefs.chat=true
        eq(calls,before,"declined");closed()
        rounds=rounds+1
    end
end
fighting=false;fire("PLAYER_REGEN_ENABLED")

local temp=CreateFrame("Frame","TestWhisperWindow")
CHAT_FRAMES={"ChatFrame1","TestWhisperWindow"}
fire("UPDATE_CHAT_WINDOWS")
go(temp,a);confirm(temp,100001);gone(temp,a);stop()
eq(A.metrics.errors,0)
report=rounds.." scenes: combat links, mixed-case type, window handover, late leave, waiting request and temporary window OK"
