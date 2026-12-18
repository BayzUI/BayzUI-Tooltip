login()
local f=CreateFrame("Frame","WardrobeCollectionFrame")
local tab=CreateFrame("Frame",nil,f)
local sets=CreateFrame("Frame",nil,f)
local try=CreateFrame("Frame",nil,f)
local model=CreateFrame("Frame",nil,tab)
f.ItemsCollectionFrame,f.SetsCollectionFrame,f.SetsTransmogFrame=tab,sets,try
f.tooltipSourceIndex=1
tab.tooltipVisualID=44
model.visualInfo={visualID=44,sourceID=19}
tab.GetActiveCategory=function()return 3 end
tab.RefreshAppearanceTooltip=function() end
local illusions=false
tab.transmogLocation={IsIllusion=function()return illusions end}
local source={{sourceID=901},{sourceID=902}}
CollectionWardrobeUtil={
    GetSortedAppearanceSources=function(v,c) if v==44 and c==3 then return source end end,
    SortSources=function(list)list[1],list[2]=list[2],list[1] end,
}
ITEM_QUALITY_COLORS={[3]={r=.3,g=.4,b=.9},[4]={r=.8,g=.2,b=.9}}
C_TransmogCollection={
    GetSourceItemID=function(i)return i+100 end,
    GetSourceInfo=function(i)return {sourceID=i,itemID=i+100,quality=i==901 and 3 or 4,invType=8,visualID=44} end,
    GetAppearanceSourceInfo=function(i)return {icon=i+100} end,
    GetIllusionInfo=function(i)if i==19 then return {icon=345} end end,
    GetIllusionStrings=function(i)return "마력","|cffabcdef|Htransmogillusion:19|h[마력]|h|r","보상" end,
}
C_Transmog={GetSlotForInventoryType=function(t) if t==8 then return 9 end end}
C_TransmogSets={
    GetSetInfo=function(id)return {setID=id,name="별"} end,
    GetSetPrimaryAppearances=function(id)return {{appearanceID=901,collected=true},{appearanceID=902,collected=false}} end,
    GetSourcesForSlot=function(id,slot) if id==80 and slot==9 then return source end end,
}
fire("ADDON_LOADED","Blizzard_Collections")
local function plain(owner,title)
    t:SetOwner(owner);surface();t.data=nil;t.link=nil;describe({title,"설명"});t:Show();step(1);live()
end
plain(model,"형상");has("901 / 1001",visible());eq(N.active.quality,3)
local initial=rect()
f.tooltipSourceIndex=2;callbacks.RefreshAppearanceTooltip(tab);step(1)
has("902 / 1002",visible());lacks("901 / 1001",visible());eq(N.active.quality,4)
eq(rect(),initial,"changing source must not resize")
eq(N.card.accent[1],.8,"new source colour")
stop()
model.visualInfo.visualID=50;plain(model,"다른 형상");lacks("형상 출처");stop()
model.visualInfo.visualID=44;f.tooltipSourceIndex=3;plain(model,"형상");lacks("형상 출처");stop()
f.tooltipSourceIndex=1
source[1].visualID=45
plain(model,"이전 형상");lacks("형상 출처");stop()
source[1].visualID=secret
plain(model,"제한 출처");lacks("형상 출처");stop()
source[1].visualID=44
model.visualInfo.visualID=secret
plain(model,"제한 형상");lacks("형상 출처");stop()
model.visualInfo.visualID=44
local saved=issecrettable
issecrettable=function(v)return v==model.visualInfo end
plain(model,"제한 목록");lacks("형상 출처");stop()
issecrettable=saved
illusions=true;plain(model,"마력");has("환영 ID",visible());stop()
illusions=false
sets.tooltipPrimarySourceID=901
sets.GetSelectedSetID=function() return 80 end
local piece=CreateFrame("Frame",nil,sets)
plain(piece,"세트 부위");has("902 / 1002");eq(source[1].sourceID,901);stop()
local trial=CreateFrame("Frame",nil,try);trial.setID=80
plain(trial,"별");has("형상 세트 ID    80");has("1 / 2");stop()
local fake=CreateFrame("Frame");fake.setID=80
plain(fake,"별");lacks("형상 세트 ID");stop()
t:SetOwner(model);surface("GetBagItem",0,1);item(1001,{"장비","손목"});lacks("형상 출처")
N.changed=nil;callbacks.RefreshAppearanceTooltip(tab);expect(not N.changed,"unrelated bag repaint");stop()
t:SetOwner(fake);surface();item(1001,{"장비","손목"})
N.changed=nil;callbacks.RefreshAppearanceTooltip(tab);expect(not N.changed,"unrelated item repaint");stop()
t:SetOwner(model);surface("GetInventoryItem","player",5);item(205,{"다른 장비","손목"});lacks("형상 출처");stop()
fighting=true;plain(model,"형상");lacks("형상 출처");stop();fighting=false
report="wardrobe source selection, paired sets, illusion, recycled models, combat and unrelated frames"
