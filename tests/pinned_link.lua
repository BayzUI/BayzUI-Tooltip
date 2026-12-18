local pinned=CreateFrame("GameTooltip","ItemRefTooltip")
pinned:Hide();pinned:SetSize(246,86);pinned.y=214
pinned.NineSlice=CreateFrame("Frame",nil,pinned)
pinned.owner=UIParent
pinned.title,pinned.link="거미 독송곳니","item:3931"
pinned.info={getterName="GetHyperlink",getterArgs={"item:3931"}}
pinned.data={type=1,id=3931,hyperlink="item:3931"}
local rows
local function fill(texts,tops)
    rows={}
    pinned.lines=#texts
    for i=1,8 do
        for _,side in ipairs({"Left","Right"}) do
            local f=_G["ItemRefTooltipText"..side..i] or CreateFrame("FontString","ItemRefTooltipText"..side..i,pinned)
            f.text,f.on=nil,false
        end
    end
    for i,text in ipairs(texts) do
        local f=_G["ItemRefTooltipTextLeft"..i]
        f.text,f.on,f.y,f.height=text,true,tops[i]-12,12
    end
end
function pinned:AddLine(text)
    self.lines=self.lines+1
    local f=_G["ItemRefTooltipTextLeft"..self.lines]
    f.text,f.on=text,true
    rows[#rows+1]=text
end
function pinned:AddDoubleLine(left,right)
    self.lines=self.lines+1
    local l,r=_G["ItemRefTooltipTextLeft"..self.lines],_G["ItemRefTooltipTextRight"..self.lines]
    l.text,l.on,r.text,r.on=left,true,right,true
    rows[#rows+1]=left.."="..right
end
local id=3931
C_Item.GetItemCount=function() return 1 end
C_Item.GetItemInfo=function(link) return pinned.title,link,1,1,1,"재료","",20,"",132000,185 end
BayzUI_TooltipDB.auctionPrices[id]=288
BayzUI_TooltipDB.auctionTimes[id]=GetServerTime()-39600
login()
local function skinOf()
    for _,v in ipairs(frames) do if v.passive and v.parent==pinned then return v end end
end
local function open()
    post[1](pinned,pinned.data);pinned:Show();step(2)
    local skin=skinOf()
    expect(skin and skin.on,"window skin")
    return skin
end

fill({pinned.title,"판매 가격: 1은 85동","드롭: 그늘돌이 타래꾼"},{293,279,265})
local skin=open()
expect(skin.topLine.on,"title rule")
local y=-skin.topLine.y
local gapTop,gapBottom=pinned:GetTop()-281,pinned:GetTop()-279
expect(y>=gapTop-1 and y<=gapBottom,"rule at "..y.." not in the gap "..gapTop.."-"..gapBottom)
local text=table.concat(rows,"\n")
has("보유 수량=가방 1",text);has("시세",text);has("88",text);lacks("획득처",text)
eq(rows[#rows]," =BayzUI - Tooltip","name line closes the block")
eq(pinned:GetAlpha(),1)

local count=#rows
post[1](pinned,pinned.data);step(1)
eq(#rows,count,"rows added twice")
pinned:Hide();step(1)

fill({pinned.title,"판매 가격: 1은 85동","드롭: 그늘돌이 타래꾼"},{293,281,269})
skin=open()
expect(not skin.topLine.on and not skin.titlePanel.on,"rule over touching rows")
pinned:Hide();step(1)

fill({pinned.title,"드롭: 그늘돌이 타래꾼"," "},{293,279,265})
ItemRefTooltipTextRight3.text,ItemRefTooltipTextRight3.on="BayzUI - Tooltip",true
open()
eq(ItemRefTooltipTextRight3.text,"","earlier name line")
eq(rows[#rows]," =BayzUI - Tooltip")
for _,row in ipairs(rows) do expect(row~=" ","second spacer") end
pinned:Hide();step(1)

fill({pinned.title,"드롭: 그늘돌이 타래꾼"," "},{293,279,265})
ItemRefTooltipTextRight3.text,ItemRefTooltipTextRight3.on="BayzUI - Data Sharing",true
open()
eq(ItemRefTooltipTextRight3.text,"BayzUI - Data Sharing","shared name line")
eq(rows[#rows]," =BayzUI - Tooltip")
for _,row in ipairs(rows) do expect(row~=" ","spacer after a name line") end
pinned:Hide();step(1)

N.prefs.hideOwned,N.prefs.hidePrices=true,true
fill({pinned.title,"판매 가격: 1은 85동"},{293,279})
open();eq(#rows,0,"hidden rows")
N.prefs.hideOwned,N.prefs.hidePrices=false,false
pinned:Hide();stop()

t.owner=owner
surface("GetHyperlink",pinned.link)
item(id,{pinned.title,"판매 가격: 1은 85동","드롭: 그늘돌이 타래꾼"},pinned.link)
has("1은 85동",visible());has("시세 · ");lacks("coin-copper:12:12:0:0|a /",visible())
stop()

item(id,{pinned.title,"판매 가격:","드롭: 그늘돌이 타래꾼"},pinned.link)
local shown=visible()
has("판매",shown);has("coin-silver",shown);has("85",shown)
stop()
eq(A.metrics.errors,0)

local counted=C_Item.GetItemCount
C_Item.GetItemCount=function()return 0 end
item(id,{pinned.title,"판매 가격: 1은 85동","드롭: 그늘돌이 타래꾼"},pinned.link)
lacks("보유 수량",visible());lacks("가방 0");stop()
fill({pinned.title,"판매 가격: 1은 85동"},{293,279})
open()
for _,row in ipairs(rows) do expect(not row:find("보유 수량",1,true),"empty stock row in the window") end
pinned:Hide();step(1)
C_Item.GetItemCount=counted
report="clicked link: rule in the title gap, own rows once, name line last; bare sell label keeps the price"
