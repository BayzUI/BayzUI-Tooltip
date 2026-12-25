t.AddLine=function(self,text)
    self.lines=self.lines+1
    local line=_G["GameTooltipTextLeft"..self.lines]
    line:SetText(text);line:Show()
end
login()
mx,my=400.5,380.35
local function plain(more)
    t:dispatch("OnTooltipCleared")
    t.owner=UIParent;t.data,t.link=nil,nil
    surface()
    describe({"열기"});t:Show();callbacks.Show(t)
    if more then
        t:AddLine(more);callbacks.AddLine(t,more);callbacks.Show(t)
    end
    step(2)
end
plain()
local b=live()
eq(b.x,401);eq(b.y,381)
expect(b.width<=100 and not b.signature.on and not b.topLine.on)
local before=b.sizes
local hidden,shown=b.hides,b.shows
plain("두 번째 줄")
eq(live(),b);has("두 번째 줄",visible())
expect(b.sizes<=before+1)
local p=rect()
for i=1,20 do
    plain("달라진 설명 "..i)
    has("달라진 설명 "..i,visible())
    local now=rect()
    if now~=p then expect(b.height==tonumber((p:match("^[^,]+,[^,]+,[^,]+,([^,]+)"))),"short text grew taller") end
    stable(now,2)
    p=now
end
expect(b.sizes<=before+3,"short text kept resizing")
eq(b.hides,hidden);eq(b.shows,shown)
stop()
N.prefs.anchors={normal={all={position="cursor",point="TOPRIGHT",offsetX=0,offsetY=0}}}
plain();eq(b.x,401);eq(b.y,381)
stop()
N.prefs.anchors={}
mx,my=600,405
location="INVTYPE_TRINKET"
UIParent:SetSize(2050,940)
GetInventoryItemLink=function(_,slot)
    if slot==13 or slot==14 then return "item:"..(9000+slot) end
end
C_TooltipInfo.GetInventoryItem=function(_,slot)
    local rows={{leftText="장신구 "..slot},{leftText=slot==13 and "아이템 레벨 50" or "Item Level",rightText=slot==14 and "50" or nil}}

    if slot==14 then for i=1,57 do rows[#rows+1]={leftText="비교 설명 "..i} end end
    return {lines=rows}
end
item(12345,{"장신구 후보","장신구","효과"});step(2)
local s=N.active
expect(s.compare and s.other and s.compare.on and s.other.on)
local function widths()
    for _,panel in ipairs({s.compare,s.other}) do expect(panel.width>=220 and panel.width<=327) end
    return table.concat({s.compare.width,s.compare.height,s.other.width,s.other.height},",")
end
local dims=widths()
local levels=0
for _,row in ipairs(s.compareRows) do
    if row[1]:find("아이템 레벨",1,true) or row[1]:find("Item Level",1,true) then levels=levels+1 end
end
eq(levels,2);has("/bzt detail",s.other.footer.text);has("비교 설명 57",full())
local nextRow=s.other.after
N.turn(s,1)
eq(s.compare.start,1);eq(s.other.start,nextRow)
eq(widths(),dims);eq(A.metrics.errors,0)
stop()
report="one-line labels, late body, no repeated resize or hide, fractional cursor, both worn panels, single level per slot"
