login()
UIParent:SetSize(1508,782)
location="INVTYPE_HOLDABLE"
local ids={[16]=13360,[17]=21001}
local links={[16]="item:13360",[17]="item:11928"}
local names={[13360]="엘프 마술사의 선물",[11928]="제왕 타우릿산의 왕실 홀",[21001]="다른 보조장비",[21002]="교체된 보조장비"}
local reads=0
GetInventoryItemID=function(unit,index)
    reads=reads+1
    return ids[index]
end
GetInventoryItemLink=function(unit,index)return links[index]end
C_TooltipInfo.GetInventoryItem=function(_,slot)
    local id=N.itemLinkID(links[slot])
    if id then return {id=id,hyperlink=links[slot],lines={{leftText=names[id]},{leftText="체력 +7"}}} end
end
surface("GetHyperlink","item:11928")
local box=item(11928,{names[11928],"보조장비","체력 +7"})
local function empty(reason)
    live();eq(rect(),box)
    expect(not N.active.compare or not N.active.compare:IsShown(),reason)
end
local function shown(id,slot,tag)
    local s=N.active
    live();eq(rect(),box)
    expect(s.compare and s.compare:IsShown(),"missing current comparison "..id)
    local head=s.compareRows[1]
    eq(head.id,id);eq(head.wornSlot,slot)
    has(names[id],head[1]);has(tag,s.compare.worn)
end
empty("stale 11928 appeared despite a different equipped ID")
links[17]="item:21001"
step(3,.16);shown(21001,17,"보조장비")

local before=reads
fire("UNIT_INVENTORY_CHANGED","party1");step(1)
eq(reads,before,"unrelated inventory re-read")
ids[17],links[17]=11928,"item:11928"
fire("UNIT_INVENTORY_CHANGED","player");step(1)
empty("identical item shown twice")
links[17]="|cff0070dd|Hitem:11928:79|h[장착한 보조장비]|h|r"
fire("UNIT_INVENTORY_CHANGED","player");step(1)
shown(11928,17,"보조장비")
eq(N.active.compareRows[1].itemKey,"item:11928:79")
ids[17]=secret
fire("PLAYER_EQUIPMENT_CHANGED",17);step(1)
empty("private equipped ID was replaced by an old link")
ids[17],links[17]=21001,"item:21001"
fire("PLAYER_EQUIPMENT_CHANGED",17);step(1)
shown(21001,17,"보조장비")

step(2,.25);fire("PLAYER_EQUIPMENT_CHANGED",17);step(1)
ids[17],links[17]=21002,"item:21002"
step(2,.2);shown(21002,17,"보조장비")
ids[17]=nil;fire("PLAYER_EQUIPMENT_CHANGED",17);step(1)
empty("unequipped slot retained a previous link")
links[17]=nil;step(20,.16)
before=reads;step(30,.2);eq(reads,before,"empty slot kept polling")
stop()
location="INVTYPE_WEAPONMAINHAND"
surface("GetHyperlink","item:21003")
box=item(21003,{"다른 단검","주장비","체력 +8"})
shown(13360,16,"주장비")
stop()
report="11928 off-hand vs 13360 main hand, stale links, duplicate, delayed swap, empty slot and idle"
