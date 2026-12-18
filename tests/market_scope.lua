local realm,side="B","Alliance"
GetRealmName=function()return realm end
UnitFactionGroup=function()return side end
BayzUI_Bags=nil
login()
surface()
local db,id=N.account,7403
local now=GetServerTime()
db.auctionLastScanMarket,db.auctionLastScan="A:Alliance",now
db.BayzUIBagsPriceScopes={}
listing(id,987)
local function missing()
    item(id);lacks("시세");lacks("최근 조회에 없음");lacks("시세",visible());stop()
end
missing()
realm,side="A","Horde"
missing()
side="Alliance"
item(id);has("9은 87동");has("시세 · ");stop()

realm="B"
db.BayzUIBagsPriceScopes[id]={market="B:Alliance",unit=987,time=now}
item(id);has("9은 87동");stop()
realm="A"
missing()
eq(db.auctionPrices[id],987)
eq(db.auctionLastScanMarket,"A:Alliance")
eq(A.metrics.errors,0)
report="Legacy price scope and explicit per-item scope OK"
