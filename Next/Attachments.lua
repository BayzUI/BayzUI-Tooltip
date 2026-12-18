local _,N=...
local ask,num,read=N.ask,N.num,N.read
local badges,waiting,installed={},{},{}
local function accessible(frame)
    return type(N.public(frame))=="table"
        and (not frame.IsForbidden or ask(frame.IsForbidden,frame)==false)
        and (not frame.IsProtected or ask(frame.IsProtected,frame)==false)
end
local function enabled(frame)
    local p=N.prefs
    return p and not p.disabled and N.linesEnabled() and accessible(frame)
end
local function forget(frame)
    waiting[frame]=nil
    local box=badges[frame]
    if box and box:IsShown() then
        box:Hide()
        box.label:SetText("")
    end
end
function N.clearNativeExtraSource(frame)
    if frame then forget(frame);return end
    for target in pairs(badges) do forget(target) end
    for target in pairs(waiting) do waiting[target]=nil end
end
local function showLabel(frame,text)
    local box=badges[frame]
    if not box then
        box=CreateFrame("Frame",nil,frame)
        box:Hide()
        box:EnableMouse(false)
        box.bg=box:CreateTexture(nil,"BACKGROUND")
        box.bg:SetAllPoints(box)
        box.bg:SetColorTexture(.075,.102,.137,.98)
        box.line=box:CreateTexture(nil,"ARTWORK")
        box.line:SetColorTexture(.42,.74,.94,1)
        box.line:SetPoint("TOPLEFT",box,"TOPLEFT",0,0)
        box.line:SetPoint("TOPRIGHT",box,"TOPRIGHT",0,0)
        box.line:SetHeight(1)
        box.label=N.label(box,"GameFontHighlightSmall")
        box.label:SetPoint("CENTER",box,"CENTER",0,0)
        badges[frame]=box
    end
    local old=box.label:GetText()
    local width=num(ask(frame.GetWidth,frame)) or 0
    if width<60 then return forget(frame) end
    local below=(num(ask(frame.GetBottom,frame)) or 0)>22
    if old~=text or box.available~=width or box.below~=below then
        box.available,box.below=width,below
        box.label:SetText(text)
        box.label:SetWidth(0)
        local size=num(ask(box.label.GetStringWidth,box.label)) or width
        local fit=math.min(width,math.ceil(size)+16)
        box.label:SetWidth(fit-10)
        box:SetSize(fit,19)
        box:ClearAllPoints()
        box:SetPoint(below and "TOPRIGHT" or "BOTTOMRIGHT",frame,below and "BOTTOMRIGHT" or "TOPRIGHT",0,below and -1 or 1)
    end
    if not box:IsShown() then box:Show() end
end
local function petWindow(frame)
    return frame and (frame==PetJournalPrimaryAbilityTooltip or frame==PetJournalSecondaryAbilityTooltip
        or frame==PetBattlePrimaryAbilityTooltip or frame==PetBattleAbilityTooltip or frame==FloatingPetBattleAbilityTooltip)
end
local function ability(frame,id)
    if not petWindow(frame) then return end
    id=num(id)
    if not enabled(frame) or not N.prefs.showIDs or N.prefs.noPetAbilityID or not id or id<1
        or id%1~=0 or not N.petAbility or N.combat() then return forget(frame) end
    if ask(frame.IsShown,frame)~=true then

        forget(frame)
        waiting[frame]={id,GetTime()}
        return
    end
    if ask(frame.GetAlpha,frame)~=1 or not N.petAbility(id) then return forget(frame) end
    waiting[frame]=nil
    showLabel(frame,N.text("기술 ID  ","Ability ID  ")..id)
end

local handlers={
    {"PetJournal_ShowAbilityTooltip",function(_,id)
        ability(PetJournalPrimaryAbilityTooltip,id)
    end},
    {"PetJournal_ShowAbilityCompareTooltip",function(first,second)
        ability(PetJournalPrimaryAbilityTooltip,first)
        ability(PetJournalSecondaryAbilityTooltip,second)
    end},
    {"SharedPetBattleAbilityTooltip_SetAbility",function(frame,info)
        if petWindow(N.public(frame)) then ability(frame,ask(read(info,"GetAbilityID"),info)) end
    end},
    {"FloatingPetBattleAbility_Show",function(id)
        ability(FloatingPetBattleAbilityTooltip,id)
    end},
}

local function idOf(v)
    local n=num(v)
    if n and n>0 and n%1==0 and n<2147483648 then return n end
end
local function appearance(s,id)
    id=idOf(id)
    if not id then return end
    if s.kind=="item" then
        local item=ask(C_TransmogCollection and C_TransmogCollection.GetSourceItemID,id)
        if not s.id or item~=s.id then return end
    end
    return "transmogappearance",id
end
local function matchesVisual(row,expected)
    if not row then return true end
    if type(row)~="table" then return false end
    local value=row.visualID
    if issecretvalue and issecretvalue(value) then return false end
    return value==nil or idOf(value)==expected
end
local function pick(s,sources,index,visual)
    if type(sources)~="table" or not index or index>#sources then return end
    local row=read(sources,index)
    if visual and not matchesVisual(row,visual) then return end
    return appearance(s,read(row,"sourceID"))
end
function N.collectionSource(s)
    local frame=WardrobeCollectionFrame
    if not frame or s.getter=="GetHyperlink" or s.bagView or s.chatLink or N.combat()
        or s.getter=="GetBagItem" or not accessible(frame) or ask(frame.IsVisible,frame)~=true then return end
    local itemTab,setTab,tryTab=read(frame,"ItemsCollectionFrame"),read(frame,"SetsCollectionFrame"),read(frame,"SetsTransmogFrame")
    local node,model=s.owner,s.owner
    for _=1,7 do
        if not node or node==UIParent or not accessible(node) then return end
        if node==itemTab then
            local slot=read(node,"transmogLocation")
            if issecretvalue and issecretvalue(model.visualInfo) then return end
            if issecrettable and type(model.visualInfo)=="table" and issecrettable(model.visualInfo) then return end
            local visual=read(model,"visualInfo")
            if ask(read(slot,"IsIllusion"),slot)==true then
                local id=idOf(read(visual,"sourceID"))
                if id and s.kind=="text" then return "transmogillusion",id end
                return
            end
            local view=idOf(read(node,"tooltipVisualID"))
            if not view or not matchesVisual(visual,view) then return end
            local index=idOf(read(frame,"tooltipSourceIndex"))
            if not index then return end
            local category=ask(node.GetActiveCategory,node)
            local sources=ask(read(CollectionWardrobeUtil,"GetSortedAppearanceSources"),view,category,slot)
            return pick(s,sources,index,view)
        elseif node==setTab then
            local primary=idOf(read(node,"tooltipPrimarySourceID"))
            local index=idOf(read(frame,"tooltipSourceIndex"))
            local set=idOf(ask(node.GetSelectedSetID,node))
            if not primary or not set or not index then return end
            local info=ask(read(C_TransmogCollection,"GetSourceInfo"),primary)
            if read(info,"sourceID")~=primary then return end
            local slot=ask(read(C_Transmog,"GetSlotForInventoryType"),read(info,"invType"))
            if not slot then return end
            local list=ask(read(C_TransmogSets,"GetSourcesForSlot"),set,slot)
            if type(list)~="table" or #list>128 then return end
            if #list==0 and index==1 then return appearance(s,primary) end

            local order=read(CollectionWardrobeUtil,"SortSources")
            if #list>1 then
                local copy={}
                for i=1,#list do
                    copy[i]=read(list,i)
                    if not copy[i] then return end
                end
                if not order or not pcall(order,copy,read(info,"visualID"),primary) then return end
                list=copy
            end

            return pick(s,list,index)
        elseif node==tryTab then
            local set=idOf(read(model,"setID"))
            if set and s.kind=="text" then return "transmogset",set end
            return
        end
        if read(node,"visualInfo") or read(node,"setID") then model=node end
        node=ask(node.GetParent,node)
    end
end
local collectionWatch=setmetatable({},{__mode="k"})
local function watchCollection(panel)
    if not panel or collectionWatch[panel] or not accessible(panel) or type(panel.RefreshAppearanceTooltip)~="function" then return end
    collectionWatch[panel]=pcall(hooksecurefunc,panel,"RefreshAppearanceTooltip",function()
        local s=N.active
        if not s or (s.kind~="text" and s.kind~="item") or N.clearing or s.getter=="GetBagItem"
            or s.getter=="GetHyperlink" or s.bagView or s.chatLink or N.combat() then return end

        local at=s.owner
        for _=1,7 do
            if not at or at==UIParent or not accessible(at) then return end
            if at==panel then N.changed=true;return end
            at=ask(at.GetParent,at)
        end
    end)
end
function N.registerExtraSources()
    if not hooksecurefunc then return end
    watchCollection(read(WardrobeCollectionFrame,"ItemsCollectionFrame"))
    watchCollection(read(WardrobeCollectionFrame,"SetsCollectionFrame"))
    for i=1,#handlers do
        local name,handler=handlers[i][1],handlers[i][2]
        if not installed[name] and type(_G[name])=="function" then
            installed[name]=pcall(hooksecurefunc,name,function(...) N.safe(handler,...) end)
        end
    end
end
function N.nativeExtraSource(frame)
    local pending=waiting[frame]
    if pending then
        waiting[frame]=nil
        if pending[2]==GetTime() then ability(frame,pending[1]) end
    end
end
