login()
UIParent:SetSize(2520,990)
mx,my=1060,400
location="INVTYPE_TRINKET"
GetInventoryItemLink=function(_,slot) if slot==13 or slot==14 then return "item:"..slot end end
C_TooltipInfo.GetInventoryItem=function(_,slot)
    return {lines={{leftText="장비 "..slot},{leftText="효과"}}}
end
item(88,{"장신구","효과"})
step(4,.55)
local s=N.active
local p,q=s.compare,s.other
expect(p and q and p:IsShown() and q:IsShown(),"both comparisons required")
local base=rect()
local original=N.card.hint.text
local x,y=p.x,p.y
local function clear(a,b)
    expect(a.x+a.width<=b.x or b.x+b.width<=a.x or a.y+a.height<=b.y or b.y+b.height<=a.y,"panels overlap")
end
local win={x=x,y=y,width=p.width,height=p.height}
local avoid=s.blocks
s.blocks={x,y,x+p.width,y+p.height}
N.positionCompare(s)
eq(rect(),base)
for _,panel in ipairs({p,q}) do
    expect(panel:IsShown(),"no alternate placement")
    inside(panel);clear(panel,win);clear(panel,N.card)
end
clear(p,q)
local a,b=p.points,q.points
for i=1,100 do N.positionCompare(s) end
eq(p.points,a);eq(q.points,b)
s.blocks={0,0,2520,990}
N.positionCompare(s)
expect(s.noSpace and not p:IsShown() and not q:IsShown())
N.draw(s);has("/bzt detail",N.card.hint.text)
s.blocks=avoid
N.positionCompare(s)
eq(N.card.hint.text,original)
eq(p.x,x);eq(p.y,y);eq(rect(),base)
expect(not s.noSpace and p:IsShown() and q:IsShown())
s.blocks={0,0,2520,990}
N.positionCompare(s);N.closeSide(s)
eq(N.card.hint.text,original)
stop()
local list=CreateFrame("Frame",nil,UIParent)
EncounterJournalEncounterFrameInfo={LootContainer={ScrollBox={ScrollTarget=list}}}
N.prefs.hideJournalCompare=true
t.owner=CreateFrame("Button",nil,list)
item(89,{"안내서 장신구","효과"});step(2)
expect(N.active.journalMuted and not N.active.compare)
change("alt",true);expect(not N.active.compare)
change("alt",false);expect(not N.active.compare);stop()
t.owner=CreateFrame("Button",nil,UIParent)
item(89,{"같은 장신구","효과"});step(2)
expect(not N.active.journalMuted and N.active.compare and N.active.other)
stop()
report="two equipped items, stationary cursor, tight viewport, footer recovery, scoped journal suppression"

do
    local pref=N.prefs
    EncounterJournalEncounterFrameInfo=nil
    local journal=CreateFrame("Frame",nil,UIParent)
    local loot=CreateFrame("Frame",nil,journal)
    local sets=CreateFrame("Frame",nil,journal)
    local row=CreateFrame("Frame",nil,sets)
    local button=CreateFrame("Button","OwnedSetItem",row)
    local container=CreateFrame("Frame",nil,journal)
    local box=CreateFrame("Frame",nil,container)
    function box:GetScrollTarget()return loot end
    container.ScrollBox=box
    journal.encounter={info={LootContainer=container}}
    journal.LootJournalItems={ItemSetsFrame={ScrollBox={ScrollTarget=sets}}}
    EncounterJournal=journal
    t.owner=button
    local r=item(117,{"세트 단계","설명"})
    expect(N.active.journalMuted);expect(not N.active.compare and not N.active.compareRows)
    change("shift",true);stable(r,1);expect(not N.active.compare);change("shift",false)
    change("alt",true);stable(r,1);expect(not N.active.compare)
    has("세트 단계");lacks("착용 비교");change("alt",false)
    pref.hideJournalCompare=false;stable(r,1)
    expect(not N.active.journalMuted and N.active.compare and N.active.other)
    pref.hideJournalCompare=true;stable(r,1,.22)
    expect(N.active.journalMuted and not N.active.compare)
    row.parent=container;stable(r,1,.22)
    expect(not N.active.journalMuted and N.active.compare)
    row.parent=loot;stable(r,1,.22)
    expect(N.active.journalMuted and not N.active.compare)
    loot.protected=true;stable(r,1,.22);expect(not N.active.journalMuted)
    loot.protected=false;loot.blocked=true;stable(r,1,.22);expect(not N.active.journalMuted)
    loot.blocked=false;stable(r,1,.22);expect(N.active.journalMuted)
    EncounterJournal=nil;stable(r,1,.22);expect(not N.active.journalMuted and N.active.compare)
    stop()
    EncounterJournal=journal
    t.owner=CreateFrame("Button","EncounterJournalLootItem",container)
    item(117,{"같은 세트","설명"})
    expect(not N.active.journalMuted and N.active.compare)
    stop();eq(A.metrics.errors,0)
end
report=report..", live Journal descendants and owner reuse"

do
    local s1,s2=CreateFrame("GameTooltip"),CreateFrame("GameTooltip")
    local target=EncounterJournal.LootJournalItems.ItemSetsFrame.ScrollBox.ScrollTarget
    local own=CreateFrame("Button",nil,CreateFrame("Frame",nil,target))
    t.owner=own
    ShoppingTooltip1,ShoppingTooltip2=s1,s2
    s1:SetOwner(own);s1:SetAlpha(.8);s2:SetOwner(s1)
    GameTooltip_SuppressAutomaticCompareItem=function(frame)frame.suppressAutomaticCompareItem=true end
    t.suppressAutomaticCompareItem=false
    local r=item(119,{"하위 항목","장착 효과"})
    stable(r,1);eq(s1:GetAlpha(),0);eq(s2:GetAlpha(),0);eq(t.suppressAutomaticCompareItem,true)
    t.suppressAutomaticCompareItem=false
    N.preCompare(t,{id=701});eq(t.suppressAutomaticCompareItem,false)
    N.preCompare(t,{id=119});eq(t.suppressAutomaticCompareItem,true)
    s1:SetOwner(UIParent);stable(r,1);eq(s1:GetAlpha(),.8);eq(s2:GetAlpha(),1)
    s1:SetOwner(t);stable(r,1);eq(s1:GetAlpha(),0);eq(s2:GetAlpha(),0)
    fighting=true;fire("PLAYER_REGEN_DISABLED");stable(r,1)
    eq(s1:GetAlpha(),.8);eq(s2:GetAlpha(),1);eq(t.suppressAutomaticCompareItem,false)
    s2.protected=true;fighting=false;fire("PLAYER_REGEN_ENABLED");stable(r,1)
    eq(s1:GetAlpha(),0);eq(s2:GetAlpha(),1)
    s2.protected=false;stable(r,1);eq(s2:GetAlpha(),0)
    s2:Hide();stable(r,1);eq(s2:GetAlpha(),1)
    stop();eq(s1:GetAlpha(),.8);eq(t.suppressAutomaticCompareItem,false)
    ShoppingTooltip1,ShoppingTooltip2,GameTooltip_SuppressAutomaticCompareItem=nil,nil,nil
    t.owner=UIParent;eq(A.metrics.errors,0)
end
report=report..", comparison ownership, alpha restoration and combat"
journalCoverage={[232]="hideJournalCompare"}

do
    C_GlyphInfo={GetGlyphInfoByID=function(id)
        if id==333 then return "보호 문양",1,true,880,812,"|Hglyph:0:333|h[보호 문양]|h" end
    end}
    local function glyph()
        surface("GetGlyphByID",333)
        offer(333,{"보호 문양","원문"},1,"glyph:0:333")
        change("alt",true)
        expect(N.active.special and not N.active.compareRows)
        has("원문");lacks("착용 비교")
    end
    N.prefs.showIDs=true;N.prefs.noGlyphID=false
    local calls=0
    A.RegisterProvider({id="equipment-test",kinds="item",slot="gear",rows=function()
        calls=calls+1
        return {"일반 장비 평가"}
    end})
    glyph();local record=archived();has("문양 ID    333",record);has("주문 ID    812",record)
    lacks("일반 장비 평가")
    expect(not A.Publish(N.active.serial,"gear","일반 장비 평가","100",true))
    step(1);lacks("일반 장비 평가")
    local _,n=record:gsub("333","");eq(n,1,"duplicate generic identifier")
    change("alt",false);stop()
    N.prefs.noGlyphID=true;glyph();record=archived();lacks("333",record);has("주문 ID    812",record)
    change("alt",false);stop()
    N.prefs.showIDs=false;glyph();record=archived();lacks("333",record);lacks("812",record);change("alt",false);stop()
    N.prefs.showIDs=true;N.prefs.noGlyphID=false;surface()
    item(334,{"장신구","원문"});has("ID    334")
    step(1);has("일반 장비 평가");expect(calls>0)
    expect(N.active.compare and N.active.other);stop();eq(A.metrics.errors,0)
end
report=report..", typed-link ID visibility"

do
    UIParent:SetSize(1508,782)
    t:SetOwner(CreateFrame("Button","BayzUIBagsSlot504",UIParent))
    surface("GetBagItem",0,10)
    location="INVTYPE_TRINKET"
    GetInventoryItemLink=function(_,i)if i==13 or i==14 then return "item:"..i end end
    C_TooltipInfo.GetInventoryItem=function(_,i)
        local lines={{leftText="장신구 "..i}}
        for j=2,22 do lines[j]={leftText="효과 "..j} end
        return {id=i,lines=lines}
    end
    for _,cursor in ipairs({786,835,1100}) do
        mx,my=cursor,360
        item(55,{"장비","힘 5","요구 레벨"});step(2)
        local state=N.active
        local main,one,two=N.card,state.compare,state.other
        expect(one and two and one:IsShown() and two:IsShown(),"missing trinket comparisons")
        expect(not state.blocks or not state.blocks[1])
        local expected=state.side==1 and mx+state.dx or mx-main.width-state.dx
        eq(main.x,math.floor(expected),"equipment displaced the hovered item")
        for _,box in ipairs({one,two}) do
            inside(box);clear(box,main)
            expect(box.x>mx+3 or box.x+box.width<mx-3 or box.y>my+3 or box.y+box.height<my-3,
                "comparison under the pointer")
        end
        clear(one,two)
        local oldMain,oldOne,oldTwo=main.points,one.points,two.points
        for i=1,20 do N.positionCompare(state) end
        eq(main.points,oldMain);eq(one.points,oldOne);eq(two.points,oldTwo)
        stop()
    end
end
report=report..", cursor clearance for two tall trinkets on both sides"

do
    local ids={[16]=13360,[17]=11928,[13]=401,[14]=402}
    local links={[16]="item:13360",[17]="item:11928",[13]="item:401",[14]="item:402"}
    local reads,packets=0,0
    GetInventoryItemID=function(_,slot)return ids[slot] end
    GetInventoryItemLink=function(_,slot)reads=reads+1;return links[slot] end
    C_TooltipInfo.GetInventoryItem=function(_,slot)
        packets=packets+1
        return {id=ids[slot],hyperlink=links[slot],lines={{leftText="장비 "..slot},{leftText="수치"}}}
    end
    local sample={kind="item",id=11928,link="item:11928",place="INVTYPE_HOLDABLE",started=GetTime()}
    ids[17]=secret
    eq(N.inventory(sample),nil);eq(reads,0);eq(packets,0);expect(not sample.sameWorn)
    ids[17]=11928;links[17]=secret
    eq(N.inventory(sample),nil);eq(packets,0);expect(not sample.sameWorn)
    links[17]="item:11928";ids[17]=nil
    eq(N.inventory(sample),nil);eq(packets,0);expect(sample.compareRetry and not sample.sameWorn)
    ids[17]=11928;links[17]=nil
    eq(N.inventory(sample),nil);expect(sample.wornPending and not sample.sameWorn)
    links[17]="|cff0070dd|Hitem:11928|h[같은 보조장비]|h|r"
    eq(N.inventory(sample),nil);expect(sample.sameWorn);eq(packets,0)
    sample.link=nil
    local rows=N.inventory(sample)
    eq(rows[1].wornSlot,17);expect(not sample.sameWorn)
    sample.link="item:11928";sample.place="INVTYPE_WEAPON"
    rows=N.inventory(sample)
    eq(rows[1].wornSlot,16);eq(rows[1].id,13360);expect(not rows.split)
    has("주장비",rows[1][2])
    links[17]="item:11928:71"
    rows=N.inventory(sample)
    eq(rows[rows.split].wornSlot,17);has("보조장비",rows[rows.split][2])
    sample.place="INVTYPE_TRINKET"
    rows=N.inventory(sample)
    eq(rows[1][2],"장착 1");eq(rows[rows.split][2],"장착 2")

    local stock=CreateFrame("GameTooltip")
    ShoppingTooltip1=stock;stock:SetOwner(t);stock:SetAlpha(.8)
    GameTooltip_SuppressAutomaticCompareItem=function(frame)frame.suppressAutomaticCompareItem=true end
    t.suppressAutomaticCompareItem=false
    t.owner=UIParent;surface("GetBagItem",0,4)
    links[17]="item:11928";location="INVTYPE_HOLDABLE"
    item(11928,{"동일한 보조장비","효과"},"item:11928");step(2)
    local current=N.active
    expect(current.sameWorn and not current.compare)
    eq(stock:GetAlpha(),0);eq(t.suppressAutomaticCompareItem,true)
    change("alt",true);lacks("착용 비교");change("alt",false)
    stock:SetOwner(UIParent);t.owner=CreateFrame("Button",nil,UIParent)
    stop();eq(stock:GetAlpha(),.8);eq(t.suppressAutomaticCompareItem,false)
    stock:SetOwner(t);stock:SetAlpha(1);t.owner=UIParent
    item(11928,{"동일한 보조장비","효과"},"item:11928");step(2)
    current=N.active
    item(11928,{"동일한 보조장비","다른 마법부여"},"item:11928:79");step(2)
    eq(N.active,current);expect(not current.sameWorn and current.compare and current.compare.on)
    eq(current.compare.worn,"장착 · 보조장비");expect(current.compare.tag.width>=112)
    stop();eq(stock:GetAlpha(),1);eq(t.suppressAutomaticCompareItem,false)
    ShoppingTooltip1,GameTooltip_SuppressAutomaticCompareItem=nil,nil
end
report=report..", verified hand IDs, duplicate suppression, delayed enchant and native restoration"
