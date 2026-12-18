login()
local version,status,calls=1,"ok",0
local restricted={"숨긴 데이터"}
issecrettable=function(t) return rawequal(t,restricted) end
register("bag-test",function(ctx)
    calls=calls+1
    if status=="pending" then return A.Provider.PENDING end
    if status=="private" then return restricted end
    if status=="empty" then return nil end
    return {"보유 "..version.." "..(ctx.slot or "-")}
end,"item",{slot="bagtest",contextVersion=function()return version end})
surface("GetBagItem",0,4)
local r=item(41)
step(1)
has("보유 1 4")
version,status=2,"pending"
fire("BAG_UPDATE_DELAYED");step(1)
lacks("보유 1 4");expect(not A.Provider.Draws("bagtest","item"))
status="ok";stable(r,11)
has("보유 2 4")
status="empty";version=3
fire("BAG_UPDATE_DELAYED");step(1)
lacks("보유 2 4")
status="private";version=4
fire("BAG_UPDATE_DELAYED");step(1)
lacks("숨긴 데이터")
status="ok";version=5
fire("BAG_UPDATE_DELAYED");step(1);has("보유 5 4")
stop()
surface("GetBagItem",0,8)
item(41);step(1)
has("보유 5 8");lacks("보유 5 4")
local count=calls
stop()
surface("GetBagItem",0,8)
item(41);step(1)
has("보유 5 8");eq(calls,count,"identical public context missed the cache")
stop()
local loaded=true
register("slow",function()
    if loaded then return {"확인된 가격"} end
    return A.Provider.PENDING
end)
surface("GetItemByID",43)
item(43);step(1);has("확인된 가격")
loaded=false;fire("BAG_UPDATE_DELAYED");step(1);has("확인된 가격")
step(18,.16);lacks("확인된 가격")
expect(not N.active.pollAt and not N.active.providerJob,"expired provider kept polling")
stop()

N.prefs.hideInCombat="item"
item(44);step(1)
local ticket=A.Current()
expect(ticket and D.CardBorders() and D.Snapshot().shown and #D.Block(t)>0)
local before=calls
fighting=true;fire("PLAYER_REGEN_DISABLED");step(1)
expect(N.active.filtered and not N.card.on)
eq(calls,before,"provider ran while entering a hidden scene")
expect(not A.Current() and not D.CardBorders() and not D.Snapshot().shown)
eq(#D.Block(t),0);expect(not A.Provider.Draws("bagtest","item"))
expect(not A.Publish(ticket,"extra","방어구","닫힌 결과"))
change("shift",true)
expect(D.CardBorders() and D.Snapshot().shown and #D.Block(t)>0)
expect(A.Current() and calls>before)
before=calls
change("shift",false);step(10,.2)
eq(calls,before,"provider ran after reveal release")
expect(not D.CardBorders() and not D.Snapshot().shown)
fighting=false;fire("PLAYER_REGEN_ENABLED");step(1)
expect(D.CardBorders() and D.Snapshot().shown);lacks("닫힌 결과")
t:Hide()
expect(not D.CardBorders() and not D.IsWaiting(t) and not D.Snapshot().shown and not A.Current())
eq(#D.Block(t),0)
step(1);expect(not N.active and not N.pump.on)
report="provider versions, pending answers, private lists, bag slots, visibility and diagnostics"
