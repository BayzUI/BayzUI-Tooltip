login()
local quality,level,class,bind,vendor=3,30,4,2,1000
location="INVTYPE_WRIST"
C_Item.GetItemInfo=function(id)
    if id==11084 then return "큰 눈부신 결정",id end
    return "시험 팔보호구",id,quality,level,1,"","",1,location,132000,vendor,class,1,bind
end
C_Item.GetItemInfoInstant=function() return 1,"","",location,132000,class end
C_Item.GetDetailedItemLevelInfo=function() return level end

local function odds(id) return N.disenchantValue(id,quality,level,class) end
listing(11084,40000)
eq(odds(500),40000,"one sure material")
expect(not odds(4614),"blocked by the game")
class=0;expect(not odds(500),"not gear");class=4
quality=1;expect(not odds(500),"white item");quality=5;expect(not odds(500),"legendary");quality=3
level=4;expect(not odds(500),"too low");level=30

quality=2
expect(not odds(500),"dust price unknown")
listing(11083,100);listing(11082,1000)
N.marketRev=(N.marketRev or 0)+1
local value=odds(500)
eq(math.floor(value+.5),math.floor(100*.75*1.5+1000*.2*1.5+40000*.05+.5),"armor odds")
class=2
eq(math.floor(odds(500)+.5),math.floor(1000*.75*1.5+100*.2*1.5+40000*.05+.5),"weapon odds")
class=4

eq(N.disenchantVerdict(1000,900,100),"best")
eq(N.disenchantVerdict(1000,1200,100),"ah")
eq(N.disenchantVerdict(1000,nil,980),"vendor","auction cut counts")
eq(N.disenchantVerdict(1000,nil,nil),nil)

quality=3
item(501,{"시험 팔보호구","손목"},"item:501")
has("마력 추출 예상");has("추출 이득")
stop()
listing(502,90000)
item(502,{"시험 팔보호구","손목"},"item:502")
has("마력 추출 예상");has("경매 이득");stop()
bind=1
item(502,{"시험 팔보호구","손목"},"item:502")
has("추출 이득");stop()
N.prefs.hideDisenchant=true
item(501,{"시험 팔보호구","손목"},"item:501")
lacks("마력 추출 예상");stop()
N.prefs.hideDisenchant=false
item(501,{"시험 팔보호구","손목"},"item:501")
has("100% · ×1",archived());stop()

for lang,words in pairs(N.disenchantWords) do
    for key in pairs(N.disenchantWords.enUS) do expect(type(words[key])=="string" and words[key]~="",lang.." "..key) end
end
local n=0;for _ in pairs(N.disenchantWords) do n=n+1 end
eq(n,8)
