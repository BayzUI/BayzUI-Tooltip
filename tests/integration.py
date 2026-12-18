"""Extra integration pass against the local client simulator when available."""
from pathlib import Path
import sys
from lupa.lua51 import LuaRuntime
p=Path(__file__).resolve().parents[1]
fake=Path(sys.argv[1])
vm=LuaRuntime(unpack_returned_tuples=True)
vm.execute(fake.read_text(encoding="utf-8-sig"))
ns=vm.table()
vm.globals().N=ns
for line in (p/"BayzUI-Tooltip.toc").read_text(encoding="utf-8-sig").splitlines():
    if line.endswith(".lua"):
        vm.execute((p/line.replace("\\","/")).read_text(encoding="utf-8-sig"), "BayzUI-Tooltip", ns, name="@"+line)
vm.execute("""
FIRE('ADDON_LOADED','BayzUI-Tooltip')
LOGGED_IN=true
FIRE('PLAYER_LOGIN')
TICKS(2)
SLOT=CreateFrame('Button','BagSlot',UIParent)
SLOT.rect={300,350,40,40}
GameTooltip:SetOwner(SLOT,'ANCHOR_RIGHT')
BAG_ITEMS={[1]=2589,[2]=6948}
ITEMS[2589]={name='리넨 옷감',quality=1,maxStack=20,sellPrice=13}
ITEMS[6948]={name='귀환석',quality=1}
CACHED[2589]=true
CACHED[6948]=true
local function chk(cond,where)
    assert(#ERRORS==0,ERRORS[1])
    assert(not N.lastError,N.lastError)
    assert(cond,where)
end
GameTooltip:SetBagItem(0,1)
TICK()
chk(N.active and N.active.id==2589 and N.active.claimed,'initial bag item')
local tick=N.active.serial
local x,y,w,h=N.active.x,N.active.y,N.active.width,N.active.height
GameTooltip:AddLine('추가 효과')
TICK()
chk(N.active.width==w and N.active.height==h and N.active.x==x and N.active.y==y,'late line')
chk(#N.active.body==2,'missing line')
GameTooltip:SetBagItem(0,2)
TICK()
chk(N.active.id==6948 and tick~=N.active.serial,'bag A to B')
GameTooltip:SetUnit('player')
TICK()
chk(N.active and N.active.guid==UnitGUID('player'),'unit')
GameTooltip:SetSpellByID(17)
TICK()
chk(N.active and N.active.id==17,'spell')
GameTooltip:SetHyperlink('quest:116')
TICK()
chk(N.active and N.active.kind=='quest','quest')
GameTooltip:Hide()
TICK()
chk(not N.active and GameTooltip:GetAlpha()==1,'restore')
GameTooltip:SetOwner(SLOT,'ANCHOR_RIGHT')
GameTooltip:SetItemByID(6948)
TICK()
GameTooltip:FadeOut()
TICK()
chk(not N.active and not N.card:IsShown(),'fade never leaves a floating outline')
GameTooltip:SetOwner(SLOT,'ANCHOR_RIGHT')
GameTooltip:SetBagItem(0,1)
TICK()
local primary=N.active.serial
FILL(GameTooltip,ITEM_DATA(2589),{getter='GetBagItem',args={0,1},appended={type=Enum.TooltipDataType.Spell,id=211}})
TICK()
chk(N.active and N.active.kind=='item' and N.active.serial==primary,'secondary payload displaced item')
local h=N.card:GetHeight()
for i=1,100 do
    GameTooltip:SetBagItem(0,i%2+1)
    TICK()
    chk(N.active.id==BAG_ITEMS[i%2+1],'focus hopping')
end
GameTooltip:Hide()
TICK()
SlashCmdList.BAYZUIREADOUT('')
chk(BayzUIReadoutPreferences and BayzUIReadoutPreferences:IsShown(),'config')
""")
print("client integration OK")
