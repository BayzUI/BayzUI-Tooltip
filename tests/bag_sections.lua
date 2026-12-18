t.SetBagItem=function()end
login()
UIParent:SetSize(2521,994)
local b=CreateFrame("Button","BayzUIBagsSlot201")
b.IsMouseOver=function() return true end
b.IsMouseMotionFocus=b.IsMouseOver
b.UpdateTooltip=function()error("owner re-entry")end
b:Show()
C_Container={GetContainerItemInfo=function() return {itemID=11819,hyperlink="item:11819"} end}
location="INVTYPE_TRINKET"
NameUtil={FormatUnitNameForDisplay=function()return "시험 캐릭터" end}
stock=1
C_Item.GetItemCount=function()return stock end
C_Item.GetDetailedItemLevelInfo=function(key) if key=="item:11819" then return 62 end end
local lock="|TInterface\\PetBattles\\PetBattle-LockIcon:12:12:0:0|t 잠김"
local ownerLine="시험 캐릭터   |cffe6f0f5가방 1|r"
BayzUI_Bags={Locks={Kind=function(id)if id==11819 then return "char" end end}}
A.RegisterProvider({id="BayzUI-Bags:storage",kinds="item",slot="bagstorage",
    rows=function()return {{text=lock},{text=ownerLine}} end})
local function draw(order,refill)
    if not refill then b:Hide();step(1);b:Show() end
    t:SetOwner(b);surface("GetBagItem",0,11)
    local body={"재기의 숨결","귀속 아이템","사용 효과: 회복","드롭: 이름만 같은 일반 설명"}
    local right={}
    for k in order:gmatch(".") do
        if k=="D" then
            body[#body+1]="드롭: 골렘 군주 아젤마크"
            body[#body+1]=" ";right[#body]="BayzUI - Data Sharing"
        elseif k=="B" then
            body[#body+1]=lock;body[#body+1]=ownerLine
            body[#body+1]=" ";right[#body]="BayzUI - Bags"
        elseif k=="S" then
            body[#body+1]="특성별 점수"
            body[#body+1]="회복";right[#body]="15.0"
        end
    end
    offer(11819,body,1)
    for i,r in pairs(right) do local f=_G["GameTooltipTextRight"..i];f:SetText(r);f:Show() end
    callbacks.SetBagItem(t,0,11)
    local s=N.active
    local function snapshot()
        local card=live()
        local pos={}
        for _,list in ipairs({card.pool,card.summary,card.moreFields}) do
            for _,row in ipairs(list or {}) do
                if row.left.on then
                    local text=row.left.text.." "..(row.right.on and row.right.text or "")
                    if text:find("골렘 군주",1,true) then expect(not pos[1]);pos[1]=row.left.y end
                    if text:find("특성별 점수",1,true) then expect(not pos[2]);pos[2]=row.left.y end
                    if text:find("가방 1",1,true) then expect(not pos[3]);pos[3]=row.left.y;has("잠김",text) end
                end
            end
        end
        if order:find("D") then eq(pos[1],-s.dropY,"drop") else expect(not pos[1]) end
        expect(pos[2],"score")
        eq(pos[3],-s.stockY,"stock")
        has("이름만 같은 일반 설명",visible())
        has("15.0",visible())
        return table.concat({card.height,pos[1] or "-",pos[2],pos[3]},"/")
    end
    local pos=snapshot();step(3);eq(snapshot(),pos)
    return pos
end
local expected=draw("DS")
for _,order in ipairs({"DBS","DSB","BDS","BSD","SBD","SDB","DS"}) do eq(draw(order),expected,order) end
local noSource=draw("S")
eq(noSource,(expected:gsub("/%-?%d+/","/-/",1)))
eq(draw("DBS"),expected)
eq(draw("DS",true),expected,"repeat Show")
stock=2;fire("BAG_UPDATE_DELAYED");step(1)
has("가방 2",full())
local bounds=rect()
push("gear","장비 평가","+4")
eq(rect(),bounds,"gear refresh")
local summary=visible()
for _,needle in ipairs({"골렘 군주","특성별 점수","가방 2","아이템 레벨 62","장비 평가"}) do
    has(needle,summary)
end
local s=N.active
local card=live()
local x=card.width
card.width=x+.00007;step(1);eq(s.visit.changes,0,"client rounding")
card.width=x+1;step(1);eq(s.visit.changes,1,"1 pixel resize")
card.width=x;step(1);eq(s.visit.changes,1,"recovered")
report="native/provider order, late source, count update and subpixel check: "..expected
