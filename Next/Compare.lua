local _,N=...
local ask,T,str=N.ask,N.text,N.str
local slots={
    HEAD={1},NECK={2},SHOULDER={3},BODY={4},CHEST={5},ROBE={5},WAIST={6},
    LEGS={7},FEET={8},WRIST={9},HAND={10},FINGER={11,12},TRINKET={13,14},
    CLOAK={15},WEAPON={16,17},["2HWEAPON"]={16,17},WEAPONMAINHAND={16},
    WEAPONOFFHAND={17},SHIELD={17},HOLDABLE={17},RANGED={18},RANGEDRIGHT={18},
    THROWN={18},RELIC={18},TABARD={19},
}
function N.equipmentSlot(loc)
    return str(loc) and slots[loc:gsub("^INVTYPE_","")]~=nil
end
local function replacement(s)
    if not C_TooltipComparison or not s.link or not C_TooltipComparison.GetItemComparisonDelta
        or not Enum.TooltipComparisonMethod then return end
    local guid=str(N.read(s.data,"guid"))
    local item=guid and {guid=guid} or {hyperlink=s.link}
    item.overrideItemLevel=N.num(N.read(s.data,"overrideItemLevel"))
    local info=ask(C_TooltipComparison.GetItemComparisonInfo,item)
    local single=N.num(Enum.TooltipComparisonMethod.Single)
    if single and N.num(N.read(info,"method"))==single then return item end
end
local function difference(rows,item,worn)
    if not item or not worn then return end
    local diff=ask(C_TooltipComparison.GetItemComparisonDelta,item,{hyperlink=worn},nil,false)
    if type(diff)~="table" then return end
    local first=true
    for i=1,math.min(22,#diff) do
        local l=str(N.read(diff,i))
        if l then
            if first then
                rows[#rows+1]={T("아이템 교체 시 나타나는 변화","Changes on replacement"),"",1,.82,.12,section=true}
                first=false
            end
            rows[#rows+1]={N.clean(l),""}
        end
    end
end
local function texture(v)
    return str(v) or (N.num(v) and v>0 and v or nil)
end
local function wornTitle(slot,link,id,line,name,tag)
    local icon
    if not N.prefs.hideIcon then
        icon=texture(ask(GetInventoryItemTexture,"player",slot))
        if not icon then
            local _,_,_,_,file=ask(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,link)
            icon=texture(file) or (id and texture(ask(_G.BayzUICatalogV1 and _G.BayzUICatalogV1.icon,id)))
        end
    end
    local q=N.num(ask(GetInventoryItemQuality,"player",slot))
    local r,g,b
    if q then r,g,b=ask(C_Item and C_Item.GetItemQualityColor or GetItemQualityColor,q) end
    if not (N.num(r) and N.num(g) and N.num(b)) then
        local cr,cg,cb=link:match("|c%x%x(%x%x)(%x%x)(%x%x)")
        local color=N.read(line,"leftColor")
        r=cr and tonumber(cr,16)/255 or N.num(N.read(color,"r")) or .94
        g=cg and tonumber(cg,16)/255 or N.num(N.read(color,"g")) or .95
        b=cb and tonumber(cb,16)/255 or N.num(N.read(color,"b")) or 1
    end
    return {name,tag,r,g,b,header=true,icon=icon,id=id}
end

local function wornOptions()
    local prefs,settings=N.prefs,N.api.db.item
    return (N.linesEnabled() and 1 or 0)
        + (prefs.hideItemLevel and 2 or 0)
        + ((prefs.hideOwned or settings.showBagCount==false) and 4 or 0)
        + ((prefs.hideSource or settings.showSourceInfo==false) and 8 or 0)
        + (prefs.hideIcon and 16 or 0)
        + (prefs.showIDs and 32 or 0)
end
local function facts(rows,head,link)
    if not N.linesEnabled() then return end
    local id,prefs,settings=head.id,N.prefs,N.api.db.item
    local level=not prefs.hideItemLevel and not head.hasLevel and N.itemLevel(link,nil,true)
    if level and level>0 then
        rows[#rows+1]={T("아이템 레벨","Item level"),"|cffffdf36"..level.."|r",.74,.82,.86,group=T("정보","Info")}
    end
    if not id then return end
    local source=not prefs.hideSource and settings.showSourceInfo~=false and str(N.sources[id])
    if source then
        rows[#rows+1]={T("획득처","Source"),"|cffffce76"..source.."|r",.74,.82,.86,group=T("획득","Source")}
    end
    if not prefs.hideOwned and settings.showBagCount~=false then
        local count=N.num(ask(C_Item and C_Item.GetItemCount or GetItemCount,id,false))
        if count and count>0 then
            rows[#rows+1]={T("보유 수량","Owned"),"|cffffffff"..count.."|r",.74,.82,.86,group=T("보유","Owned")}
        end
    end
end
local function readyTitle(text)
    return text and text~=RETRIEVING_ITEM_INFO and text~=SEARCHING_FOR_ITEMS
        and not text:find("[]",1,true)
end

local function keepWorn(s,rows,slot,key)
    local old=s.compareRows
    if not old or not key or s.noWornReuse or old.options~=rows.options then return false end
    for i=1,#old do
        local prior=old[i]
        if prior.wornSlot==slot and prior.itemKey==key and not prior.pending and prior.complete then
            for j=i,#old do
                if j>i and old[j].header then break end
                rows[#rows+1]=old[j]
            end
            return true
        end
    end
    return false
end

local function private(value)
    return (issecretvalue and issecretvalue(value))
        or (issecrettable and type(value)=="table" and issecrettable(value))
end
local function wornLines(fetch,id,tail,...)
    if type(fetch)~="function" then return end
    local ok,data=pcall(fetch,...)

    if not ok or private(data) then return nil,true end
    if type(data)~="table" then return end
    if private(data.id) or private(data.hyperlink) or private(data.lines) then return nil,true end
    local packet=N.num(N.read(data,"id"))
    if packet and packet~=id then return end
    local item,variant=N.itemPayload(N.read(data,"hyperlink"))
    if item and (item~=id or (tail~="" and variant~="" and variant~=tail)) then return end
    local lines=N.read(data,"lines")
    if type(lines)~="table" then return end
    local head=lines[1]
    if private(head) or (type(head)=="table" and private(head.leftText)) then return nil,true end
    return lines,false,packet
end

local function equipped(slot)
    local check=type(GetInventoryItemID)=="function"
    local current
    if check then
        local ok,id=pcall(GetInventoryItemID,"player",slot)
        if not ok or private(id) then return nil,nil,nil,false,true end
        current=N.num(id)
        if current and current<=0 then current=nil end
    end
    local ok,link=pcall(GetInventoryItemLink,"player",slot)
    if not ok or private(link) then return nil,nil,nil,false,true end
    local id,tail=N.itemPayload(link)
    if check and id~=current then return nil,nil,nil,true end
    return id,tail,link
end
local function inventory(s)
    s.sameWorn=nil
    local ids=s.place and slots[s.place:gsub("^INVTYPE_","")]
    if not ids then return nil end
    local rows={options=wornOptions()}
    local item=replacement(s)
    local candidate,variant=N.itemPayload(s.link)
    local override=N.num(N.read(s.data,"overrideItemLevel"))
    local equal,unknown=false,false
    local incomplete,missingText=false,false
    for i=1,#ids do
        local slot=ids[i]
        local id,tail,link,pending,restricted=equipped(slot)
        if pending then incomplete=true end
        if restricted then unknown=true end
        if id and id==s.id and id==candidate and variant==tail and not (override and override>0) then
            equal=true
        elseif id and not (s.getter=="GetInventoryItem" and s.arg1=="player" and s.arg2==slot) then
            local key="item:"..id..tail
            local list,blocked=wornLines(C_TooltipInfo and C_TooltipInfo.GetInventoryItem,id,tail,"player",slot)
            local first=str(N.read(N.read(list,1),"leftText"))

            local cold=not readyTitle(first) or (type(list)=="table" and #list<2)
            if cold and not blocked then
                local alt,restricted,packet=wornLines(C_TooltipInfo and C_TooltipInfo.GetHyperlink,id,tail,link)
                blocked=restricted
                local title=str(N.read(N.read(alt,1),"leftText"))
                if packet==id and type(alt)=="table" and #alt>1
                    and readyTitle(title) then

                    list,first,cold=alt,title,false
                elseif not blocked then missingText=true end
                if not blocked then incomplete=true end
            end
            local label=readyTitle(first) and N.clean(first) or (readyTitle(link) and link or T("장비 정보 확인 중","Loading equipment"))
            local tag=T("장착","Worn")
            if #ids>1 then tag=tag.." "..i end
            if slot==16 then tag=tag..T(" · 주장비"," · Main hand")
            elseif slot==17 then tag=tag..T(" · 보조장비"," · Off hand") end
            if blocked then unknown=true end
            if not blocked and #rows>0 then rows.split=#rows+1 end
            if not blocked and not (cold and keepWorn(s,rows,slot,key)) then
                local head=wornTitle(slot,link,id,N.read(list,1),label,tag)
                head.wornSlot,head.itemKey=slot,key
                head.complete=not cold and type(list)=="table" and #list>1
                rows[#rows+1]=head
                if not head.icon and not N.prefs.hideIcon and GetInventoryItemTexture then incomplete=true end
                if not cold and type(list)=="table" then
                    for j=2,math.min(60,#list) do
                        local row=N.read(list,j)
                        local left=str(N.read(row,"leftText"))
                        local right=str(N.read(row,"rightText"))
                        if left or right then

                            local have,total=(left or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):match("%((%d+)/(%d+)%)%s*$")
                            if have=="0" and total then incomplete,head.complete=true,false end
                            if left and not head.hasLevel then
                                local label=left:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")

                                local text=label.." "..(right or ""):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
                                head.hasLevel=text:match("^%s*아이템%s*레벨%s*:?%s*%d") or
                                    text:match("^%s*Item%s+[Ll]evel%s*:?%s*%d")
                            end
                            local c=N.read(row,left and "leftColor" or "rightColor")
                            rows[#rows+1]={left and N.clean(left) or "",right and N.clean(right) or "",
                                N.num(N.read(c,"r")),N.num(N.read(c,"g")),N.num(N.read(c,"b"))}
                        end
                    end
                end
                if not cold then
                    difference(rows,item,link)
                    facts(rows,head,link)
                else head.pending=true end
            end
        end
    end
    s.sameWorn=equal and #rows==0 and not incomplete and not unknown or nil
    s.wornPending=incomplete
    local now=GetTime()
    local age=now-(s.compareSince or s.started)
    if missingText and s.bagView and not s.compare and age<.12 then

        s.compareRetry=now+.025
        return
    end
    if incomplete and age<2 then s.compareRetry=now+.15
    else s.compareRetry=nil end
    if #rows>0 then return rows end
end
N.inventory=inventory
local panes={}

local skinArt="Interface\\AddOns\\BayzUI-Tooltip\\Libs\\BayzUISkin\\Media\\"
local function makeTab(p)
    local parts={}
    local function bar(x,y,w,h,r,g,b,art)
        local t=p:CreateTexture(nil,"ARTWORK",nil,art=="stripes" and 3 or 2)
        t:SetPoint("BOTTOMLEFT",p,"TOPLEFT",x,19-y-h)
        t:SetSize(w,h)
        if art then
            t:SetTexture(skinArt..art,"REPEAT","REPEAT")
            t:SetTexCoord(0,w/32,0,h/32)
            t:SetVertexColor(r,g,b,art=="stripes" and .21 or 1)
        else t:SetColorTexture(r,g,b,1) end
        parts[#parts+1]=t
    end
    local function shape(x,y,width,height,r,g,b)
        bar(x,y,10,10,r,g,b,"cut10-tl")
        bar(x+10,y,width-10,height,r,g,b)
        bar(x,y+10,10,height-10,r,g,b)
    end
    shape(10,0,68,19,.973,.647,.11)
    shape(12,2,64,15,.29,.227,.118)
    bar(22,2,54,15,.973,.647,.11,"stripes")
    p.badge=parts
    p.tabWidth=68
    p.tag=N.label(p,"GameFontNormalSmall")
    p.tag:SetTextColor(1,.94,.78)
    p.tag:SetJustifyH("CENTER")
    N.placeText(p.tag,p,15,-16,60,15,false)
end
local function panel(k)
    local p=panes[k]
    if not p then
        p=N.window()
        p.rows={}
        p.labels={}
        p.footer=N.label(p,"GameFontNormalSmall")
        p.stamp=N.label(p,"GameFontNormalSmall")
        p.stamp:SetJustifyH("RIGHT")
        p.stamp:SetTextColor(.7,.74,.76,.85)
        p.icon=p:CreateTexture(nil,"OVERLAY")
        p.icon:SetPoint("TOPLEFT",p,"TOPLEFT",10,-8)
        p.icon:SetSize(16,16)
        p.icon:SetTexCoord(.05,.95,.05,.95)
        makeTab(p)
        panes[k]=p
    end
    return p
end
local function section(p,i,name,y,width)
    local group=p.labels[i]
    if not group then
        group={name=N.label(p,"GameFontHighlightSmall"),line=p:CreateTexture(nil,"ARTWORK")}
        group.line:SetColorTexture(.68,.76,.79,.48)
        group.name:SetTextColor(.66,.74,.78)
        p.labels[i]=group
    end
    local span=N.ko and 28 or 46
    N.placeText(group.name,p,10,y,span,14,false)
    group.name:SetText(name)
    group.name:Show()
    group.line:ClearAllPoints()
    group.line:SetPoint("TOPLEFT",p,"TOPLEFT",10+span,-y-6)
    group.line:SetSize(math.max(1,width-span),1)
    group.line:Show()
end
local function comparisonWidth(p,rows,limit)
    if rows[1].pending then return limit end
    local probe=p.measure
    if not probe then
        probe=N.label(p)
        probe:Hide()
        p.measure=probe
    end
    local span=220
    for i=1,#rows do
        local row=rows[i]
        local text=row[1]
        if i>1 and row[2] and row[2]~="" then text=text.."   "..row[2] end
        probe:SetText(text)
        local size=N.num(ask(probe.GetUnboundedStringWidth or probe.GetStringWidth,probe)) or 0
        local icon=i==1 and not N.prefs.hideIcon and not N.prefs.hideCompareIcon
        local inset=icon and ((N.prefs.compareIconSize or 16)+4+math.abs(N.prefs.compareIconX or 0)) or 0
        span=math.max(span,math.ceil(size)+24+inset)
        if span>=limit then return limit end
    end
    return span
end
local function fill(p,s,rows,title,reset,width)
    if reset or not p.lockWidth then
        p.lockWidth=comparisonWidth(p,rows,width or (s.opts.skin=="compact" and 304 or 327))
    end
    local area=math.min(p.lockWidth,UIParent:GetWidth()-16)

    local height=math.max(120,UIParent:GetHeight()-32)
    if reset then
        p.banner=32
        p.start=1
        p.needsShape=true
        p.lockHeight=nil
    end
    local head=rows[1].header and rows[1]
    local wide=area-20
    local pref=N.prefs
    local icons=not pref.hideIcon and not pref.hideCompareIcon
    local dim=pref.compareIconSize or 16
    local onRight=pref.compareIconRight
    local compact=s.opts.skin=="compact"
    local borderInset=(compact and 2 or 3)+((pref.edgeSize and pref.edgeSize>0) and pref.edgeSize or (s.opts.skin=="contrast" and 2 or 1))
    local titleLeft=math.max(10,(compact and 10 or 14)+3)
    local titleWide=math.max(1,area-titleLeft-10)
    local y=head and math.max(borderInset+3,8) or 12
    local slot=1
    local index=math.min(p.start or 1,#rows)
    p.start=index
    p.worn=head and head[2] or nil
    if head then
        local tabWidth=(head.wornSlot==16 or head.wornSlot==17) and 132 or 68
        if tabWidth~=p.tabWidth then
            p.tabWidth=tabWidth
            p.badge[2]:SetWidth(tabWidth-10)
            p.badge[5]:SetWidth(tabWidth-14)
            p.badge[7]:SetWidth(tabWidth-14)
            p.badge[7]:SetTexCoord(0,(tabWidth-14)/32,0,15/32)
            p.tag:SetWidth(tabWidth-8)
        end
        p.tag:SetText(p.worn)
        local c=p.accent
        if not c or c[1]~=head[3] or c[2]~=head[4] or c[3]~=head[5] then
            p.accent={head[3],head[4],head[5]}
            p.needsShape=true
        end
        if index==1 and icons then
            local x=(onRight and area-dim-10 or titleLeft)+(pref.compareIconX or 0)
            local align=pref.compareIconAlign
            local minIconY=borderInset+2
            local top=align=="top" and minIconY or align=="bottom" and math.max(minIconY,27-dim) or math.max(minIconY,8+math.floor((16-dim)/2))
            local iy=math.max(minIconY,top+(pref.compareIconY or 0))
            if p.iconX~=x or p.iconY~=iy or p.iconDim~=dim then
                p.icon:ClearAllPoints()
                p.icon:SetPoint("TOPLEFT",p,"TOPLEFT",x,-iy)
                p.icon:SetSize(dim,dim)
                p.iconX,p.iconY,p.iconDim=x,iy,dim
            end
            local icon=head.icon or 134400
            if p.file~=icon then p.icon:SetTexture(icon);p.file=icon end
            p.icon:Show()
        else p.icon:Hide() end
        if p.lockHeight then height=math.min(height,p.lockHeight) end
    else p.accent=nil;p.icon:Hide() end
    local banner=head and math.max(27,borderInset+dim+6) or 32
    local groups=0
    local foot=head and 23 or 31
    while index<=#rows do
        local r=rows[index]
        local titleRow=head and index==1
        local rowLeft=titleRow and titleLeft or 10
        local rowWide=titleRow and titleWide or wide
        local inset=titleRow and icons and (dim+4+math.abs(pref.compareIconX or 0)) or 0
        local gap=r.section and 10 or r.group and 15 or 0
        local line=p.rows[slot] or N.label(p)
        p.rows[slot]=line
        line:SetHeight(0)
        line:SetWidth(math.max(1,rowWide-inset))
        line:SetWordWrap(true)
        if line.SetNonSpaceWrap then line:SetNonSpaceWrap(true) end
        local text=r[1]..((not titleRow and r[2] and r[2]~="") and "   "..r[2] or "")
        line:SetText(text)
        local required=math.max(14,math.ceil(N.num(ask(line.GetStringHeight,line)) or 0))
        if y+gap+required>height-foot and slot>1 then break end
        if r.group then
            groups=groups+1
            section(p,groups,r.group,y+1,wide)
        end
        y=y+gap
        if titleRow then banner=math.max(banner,y+required+3,icons and p.iconY+dim+3 or 0);required=banner-y+1 end
        N.placeText(line,p,rowLeft+(onRight and 0 or inset),y,math.max(1,rowWide-inset),math.min(required,height-y-foot),true)
        line:SetTextColor(r[3] or .94,r[4] or .95,r[5] or 1)
        line:Show()
        slot=slot+1; index=index+1; y=y+required+2
    end
    for i=slot,#p.rows do p.rows[i]:Hide() end
    for i=groups+1,#p.labels do p.labels[i].line:Hide();p.labels[i].name:Hide() end
    if p.banner~=banner then p.banner=banner;p.needsShape=true end
    p.bottomBand=head and 0 or 30
    if head and not p.lockHeight then
        if not head.pending and index>#rows and p.start==1 then height=math.min(height,y+26) end
        p.lockHeight=height
    end
    if p.needsShape or p:GetHeight()~=height or p:GetWidth()~=area then N.shape(p,area,height,s.opts.skin);p.needsShape=nil end
    p.count,p.after=#rows,index
    N.placeText(p.footer,p,10,height-20,wide,17,false)
    if head and index>#rows and p.start==1 then
        p.footer:SetText(N.prefs.showIDs and head.id and "ID  "..head.id or "")
        N.placeText(p.stamp,p,area-146,height-20,130,17,false)
        p.stamp:Show()
    else
        p.stamp:Hide()
        p.footer:SetText(title.."  "..p.start.."–"..(index-1).." / "..#rows..(index<=#rows and "   /bzt detail" or ""))
    end
    p.footer:SetTextColor(.77,.83,.88)
end
local function detailRows(s)
    local rows={}
    for i=1,#s.body do rows[#rows+1]=s.body[i] end

    if not s.special and N.num(s.id) and s.id>0 then rows[#rows+1]={"ID",tostring(s.id)} end
    for i=1,s.used do rows[#rows+1]=s.rows[i] end
    if not s.special and not s.journalMuted and s.compareRows then
        rows[#rows+1]={T("착용 비교","Equipped"),""}
        for i=1,#s.compareRows do rows[#rows+1]=s.compareRows[i] end
    end
    return rows
end

local function publicFrame(p)
    return p and (not p.IsForbidden or ask(p.IsForbidden,p)==false)
end
local function writable(p)
    return publicFrame(p) and (not p.IsProtected or ask(p.IsProtected,p)==false)
end
local function belongs(p,s)
    local owner=ask(p.GetOwner,p)
    if not owner then return nil end
    if owner==s.tip or owner==s.owner then return true end
    if p~=ShoppingTooltip2 or owner~=ShoppingTooltip1 then return false end
    if not publicFrame(owner) or not ask(owner.IsShown,owner) then return nil end
    local root=ask(owner.GetOwner,owner)
    if not root then return nil end
    return root==s.tip or root==s.owner
end
local function related(p,s)
    return publicFrame(p) and ask(p.IsShown,p)==true and belongs(p,s)==true
end
local function either(s)
    return related(ShoppingTooltip1,s) or related(ShoppingTooltip2,s)
end

local function resume(s)
    if not s.stopped then return end
    if writable(s.tip)
        and N.read(s.tip,"suppressAutomaticCompareItem")==true then
        s.tip.suppressAutomaticCompareItem=s.beforeCompare
    end
    s.stopped,s.beforeCompare=nil,nil
end

local function scrollTarget(container)
    local box=N.read(container,"ScrollBox")
    if type(box)~="table" or ask(box.IsForbidden,box) or ask(box.IsProtected,box) then return end
    local target=ask(box.GetScrollTarget,box) or N.read(box,"ScrollTarget")
    if type(target)=="table" and target~=UIParent and target~=WorldFrame then return target end
end
local function journalOwner(s)
    if not N.prefs.hideJournalCompare or s.kind~="item" or s.special or not s.owner then return false end
    local info=N.read(N.read(EncounterJournal,"encounter"),"info")
    local loot=scrollTarget(N.read(info,"LootContainer"))
    if not loot then loot=scrollTarget(N.read(EncounterJournalEncounterFrameInfo,"LootContainer")) end
    local sets=N.read(N.read(EncounterJournal,"LootJournalItems"),"ItemSetsFrame")
    local set=scrollTarget(sets)
    if not loot and not set then return false end
    local parent=s.owner
    for i=1,12 do
        if type(parent)~="table" or parent==UIParent or parent==WorldFrame or ask(parent.IsForbidden,parent)
            or ask(parent.IsProtected,parent) or ask(parent.IsShown,parent)==false then return false end
        if parent==loot or parent==set then return true end
        parent=ask(parent.GetParent,parent)
    end
    return false
end
local function suppress(s)
    if s.parked or not GameTooltip_SuppressAutomaticCompareItem or not writable(s.tip) then return end
    if issecretvalue and issecretvalue(s.tip.suppressAutomaticCompareItem) then return end
    local previous=N.read(s.tip,"suppressAutomaticCompareItem")
    if previous==true then return end
    if pcall(GameTooltip_SuppressAutomaticCompareItem,s.tip) then
        s.stopped=true
        s.beforeCompare=previous
    end
end
function N.preCompare(frame,data)
    local s=N.active
    if s and frame==s.tip and s.claimed and not s.special
        and (s.compareOff or s.journalMuted or s.sameWorn or (s.compareRows and s.compare and s.compare:IsShown()))
        and s.owner==ask(frame.GetOwner,frame) and s.id and N.num(N.read(data,"id"))==s.id and not N.combat() then
        suppress(s)
    end
end
local function closeNative(s)
    local m=TooltipComparisonManager
    if s.parked or not s.stopped or not m or m.tooltip~=s.tip or not m.Clear or N.combat() then return end
    if not either(s) then return end
    for i=1,2 do
        local p=i==1 and ShoppingTooltip1 or ShoppingTooltip2
        if p and (not writable(p) or (ask(p.IsShown,p) and not related(p,s))) then return end
    end

    pcall(m.Clear,m,s.tip)
end
local function restore(s,p)
    local set=s.muted
    local alpha=set and set[p]
    if not alpha or not writable(p) then return end
    set[p]=nil
    if ask(p.GetAlpha,p)==0 then pcall(p.SetAlpha,p,alpha) end
end
local vault
local held={}
local function letGo(p)
    local was=held[p]
    if not was or not writable(p) then return end
    held[p]=nil
    if ask(p.GetParent,p)~=vault then return end
    N.returning=true
    pcall(p.SetParent,p,was.parent)
    if was.strata then pcall(p.SetFrameStrata,p,was.strata) end
    if was.level then pcall(p.SetFrameLevel,p,was.level) end
    N.returning=nil
end
local function hold(s,p)
    if not p or not writable(p) or not p.SetParent then return end
    if ask(p.IsShown,p) and belongs(p,s)~=true then
        if belongs(p,s)==false then letGo(p) end
        return
    end
    local parent=ask(p.GetParent,p)
    if vault and parent==vault then return end
    if not parent then return end
    if not vault then
        vault=CreateFrame("Frame",nil,UIParent)
        vault:SetAllPoints(UIParent)
        vault:Hide()
    end
    held[p]={parent=parent,strata=str(ask(p.GetFrameStrata,p)),level=N.num(ask(p.GetFrameLevel,p))}
    pcall(p.SetParent,p,vault)
end
local function release(s)
    resume(s)
    if s.muted then
        for p in pairs(s.muted) do restore(s,p) end
        if not next(s.muted) then s.muted=nil end
    end
    letGo(ShoppingTooltip1)
    letGo(ShoppingTooltip2)
end
local function mask(s,p)
    if not p then return end
    if not related(p,s) or not writable(p) or not p.SetAlpha then restore(s,p);return end
    local a=N.num(ask(p.GetAlpha,p))
    if a==1 or ((s.compareOff or s.journalMuted or s.sameWorn) and a and a>0 and a<1) then
        if pcall(p.SetAlpha,p,0) and N.num(ask(p.GetAlpha,p))==0 then
            s.muted=s.muted or {}
            s.muted[p]=a
        else

            s.deniedMask=p
            return false
        end
    elseif a~=0 and s.muted then s.muted[p]=nil end
end

local function candidate(s,p)
    if not publicFrame(p) or not ask(p.IsShown,p) then return end
    local own=belongs(p,s)
    if own==false then return end
    local a=N.num(ask(p.GetAlpha,p))
    if a==0 and not (s.muted and s.muted[p]) then return end
    if not own or s.deniedMask==p or not writable(p) or not p.SetAlpha or (a~=0 and a~=1) then return false end
    return true
end
local function confirmed(p)
    return publicFrame(p) and p.IsForbidden and p.IsProtected and writable(p)
end
local function nativeOnly(s)
    local first,second=candidate(s,ShoppingTooltip1),candidate(s,ShoppingTooltip2)
    if s.deniedMask and ((first==nil and s.deniedMask==ShoppingTooltip1) or
        (second==nil and s.deniedMask==ShoppingTooltip2)) then s.deniedMask=nil end
    if first==false or second==false then return true end
    if not first and not second then return false end
    if not writable(s.tip) or ask(s.tip.GetOwner,s.tip)~=s.owner then return true end
    if not N.combat() then return false end

    local ids=s.place and slots[s.place:gsub("^INVTYPE_","")]
    local rows=s.compareRows
    if not first or not ids or not rows or not rows[1] or not rows[1].complete or rows[1].wornSlot~=ids[1]
        or not confirmed(s.tip) or not confirmed(s.owner) or not confirmed(ShoppingTooltip1) then return true end
    if #ids==1 then return second~=nil or rows.split~=nil end
    local other=rows.split and rows[rows.split]
    return not second or not other or not other.complete or other.wornSlot~=ids[2] or not confirmed(ShoppingTooltip2)
end
local function yieldPair(s)
    s.yielded=true
    N.closeSide(s)
end
function N.attachShopping(s,checked)
    local pair=not s.filtered and not s.compareOff and not s.journalMuted and not s.sameWorn
    if not s.claimed or s.kind~="item" or (s.special and not s.filtered)
        or (pair and (not s.compareRows or not s.compare or not s.compare:IsShown())) then release(s);return end
    if pair and not checked and nativeOnly(s) then yieldPair(s);return end
    local locked=N.combat()
    if s.parked or locked then resume(s) end
    if not writable(s.tip) or ask(s.tip.GetOwner,s.tip)~=s.owner then release(s);return end
    if locked and not pair then

        if not s.compareOff or s.filtered or s.journalMuted or not confirmed(s.tip) or not confirmed(s.owner) then
            release(s)
            return
        end
        for i=1,2 do
            local p=i==1 and ShoppingTooltip1 or ShoppingTooltip2
            if p and confirmed(p) then mask(s,p);hold(s,p) end
        end
        return
    end
    if not locked and not s.filtered then suppress(s) end
    local first=mask(s,ShoppingTooltip1)
    if pair and first==false then yieldPair(s);return end
    local second=mask(s,ShoppingTooltip2)
    if pair and second==false then yieldPair(s);return end

    hold(s,ShoppingTooltip1)
    hold(s,ShoppingTooltip2)
end
local function comparisonOff()
    return not N.prefs.compare and ask(IsShiftKeyDown)~=true
end
function N.watchShopping(s,noClear)
    if not s or not s.claimed or s.kind~="item" or s.special then return end
    if s.filtered then N.attachShopping(s);return end
    if comparisonOff()~=s.compareOff then N.syncSide(s,true);return end

    if N.prefs.hideJournalCompare or s.journalMuted then
        local now=GetTime()
        if not N.prefs.hideJournalCompare or not s.journalCheck or now>=s.journalCheck then
            s.journalCheck=now+.15
            if journalOwner(s)~=s.journalMuted then N.syncSide(s,true);return end
        end
    end
    if s.compareOff or s.journalMuted or s.sameWorn then
        N.attachShopping(s)
        if s.compareOff and not noClear then closeNative(s) end
        return
    end
    if not s.place then return end
    if s.parked and not s.yielded and not s.muted and not s.stopped and
        (not publicFrame(ShoppingTooltip1) or not ask(ShoppingTooltip1.IsShown,ShoppingTooltip1)) and
        (not publicFrame(ShoppingTooltip2) or not ask(ShoppingTooltip2.IsShown,ShoppingTooltip2)) then return end
    if nativeOnly(s) then
        if not s.yielded or s.compare or s.muted then yieldPair(s) end
        return
    elseif s.yielded then
        s.yielded=nil
        N.syncSide(s,true)
        return
    end
    if s.compareRows then
        N.attachShopping(s,true)
        if not noClear then closeNative(s) end
    end
end
local function place(p,x,y,above)

    local tab=p.worn and above and true or false
    if tab~=p.tabShown or p.worn~=p.lastTag then
        for i=1,#p.badge do
            if tab then p.badge[i]:Show() else p.badge[i]:Hide() end
        end
        if tab then p.tag:Show() else p.tag:Hide() end
        p.stamp:SetText(tab and "BayzUI - Tooltip" or p.worn or "")
        p.tabShown,p.lastTag=tab,p.worn
    end
    if x~=p.leftAt or y~=p.bottomAt then
        p:ClearAllPoints()
        p:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x,y)
        p.leftAt,p.bottomAt=x,y
    end
    if not p:IsShown() then p:Show() end
end

local function conflict(s,x,b,w,h)
    if x<4 or b<4 or x+w>UIParent:GetWidth()-4 or b+h>UIParent:GetHeight()-4 then return true end
    return s.opts.position=="cursor" and s.mx and s.my
        and x<s.mx+3 and x+w>s.mx-3 and b<s.my+3 and b+h>s.my-3
end
local function clearSide(s,p,q)
    local pw,ph=p:GetWidth(),p:GetHeight()
    local qw,qh=q and q:GetWidth() or 0,q and q:GetHeight() or 0
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local gap=7
    local rowWidth=pw+(q and gap+qw or 0)
    for pass=1,6 do
        local column=pass==3 or pass==4
        if q or not column then
            local width=column and math.max(pw,qw) or rowWidth
            local height=column and ph+gap+qh or math.max(ph,qh)
            local top=math.min(h-4,math.max(height+4,s.y+s.height))
            local left=pass%2==1 and s.side==-1 or pass%2==0 and s.side~=-1
            local base=left and s.x-gap-width or s.x+s.width+gap
            if pass>=5 then
                base=math.max(4,math.min(s.x,w-width-4))
                top=pass==5 and s.y-gap or s.y+s.height+gap+height
            elseif s.opts.position=="cursor" and s.mx and s.my and top>s.my-3 and top-height<s.my+3
                and base<s.mx+3 and base+width>s.mx-3 then

                base=left and s.mx-gap-width or s.mx+gap
            end
            if not conflict(s,base,top-height,width,height) then
                local x=base
                local xx=base
                if q and not column then
                    if left then x=base+qw+gap else xx=base+pw+gap end
                end
                return x,top,xx,column and top-ph-gap or top
            end
        end
    end
end

function N.positionCompare(s)
    local p,q=s.compare,s.other
    if not p then return end
    local x,top,xx,qt=clearSide(s,p,q)
    if not top then
        if p:IsShown() then p:Hide() end
        if q and q:IsShown() then q:Hide() end
        s.noSpace=true
        release(s)
        N.syncHint(s)
        return
    end
    if s.noSpace then s.noSpace=nil;N.syncHint(s) end
    local room=top~=s.y-7
    place(p,x,top-p:GetHeight(),room and not conflict(s,x,top,p:GetWidth(),19))
    if q then
        place(q,xx,qt-q:GetHeight(),room and qt==top and not conflict(s,xx,qt,q:GetWidth(),19))
    end
end

function N.passSides(old,new)
    release(old)
    new.incoming=old.compare or old.incoming
    new.incomingOther=old.other or old.incomingOther
    old.compare,old.other,old.incoming,old.incomingOther=nil,nil,nil,nil
end
local function retire(s)
    if s.incoming and s.incoming~=s.compare then s.incoming:Hide() end
    if s.incomingOther and s.incomingOther~=s.other then s.incomingOther:Hide() end
    s.incoming,s.incomingOther=nil,nil
end
function N.closeSide(s)
    if not s then return end
    retire(s)
    release(s)
    if s.noSpace then s.noSpace=nil;N.syncHint(s) end
    if s.compare then s.compare:Hide();s.compare=nil end
    if s.other then s.other:Hide();s.other=nil end
end
function N.syncSide(s,reset)
    if not s or not s.claimed then return end
    local journal=journalOwner(s)
    s.compareOff=s.kind=="item" and not s.special and comparisonOff()
    local compare=s.kind=="item" and not s.special and not journal and not s.compareOff
    local switched=s.wantCompare~=compare or s.journalMuted~=journal
    s.journalMuted=journal

    local candidate=s.variant or s.link
    if compare and (candidate~=s.wornCandidate or s.place~=s.wornPlace) then
        reset=true
        s.noWornReuse=true
        s.compareSince=GetTime()
    end
    if compare and s.compareRows and s.compareRows.options~=wornOptions() then reset=true end
    if not switched and not reset and s.compare and not s.pageChange then
        N.attachShopping(s)
        return
    end
    if switched or reset then
        s.wantCompare=compare
        if switched or not s.compareSince then s.compareSince=GetTime();s.compareRetry=nil end
        if not compare then s.sameWorn=nil end
        s.wornCandidate,s.wornPlace=compare and candidate or nil,compare and s.place or nil
        s.compareRows=compare and inventory(s) or nil
        s.noWornReuse=nil
    end
    if s.compareRows and nativeOnly(s) then yieldPair(s);return end
    s.yielded=nil
    if not s.compareRows then
        local muted=s.compareOff or s.journalMuted or s.sameWorn
        if not muted or s.compare or s.incoming or s.incomingOther then N.closeSide(s) end
        if muted then N.attachShopping(s) end
        return
    end
    local p=panel("side")
    local rows=s.compareRows
    local title=T("착용 비교","Worn")
    local split=rows.split and math.max(s.x,UIParent:GetWidth()-s.x-s.width)>=618
    local fresh=not s.compare or switched or (split==true)~=(s.other~=nil)
    if split then
        local first,second={},{}
        for i=1,#rows do
            local into=i<rows.split and first or second
            into[#into+1]=rows[i]
        end
        s.other=panel("other")
        fill(p,s,first,title.." 1",fresh,298)
        fill(s.other,s,second,title.." 2",fresh,298)
    else
        if s.other then s.other:Hide();s.other=nil end
        fill(p,s,rows,title,fresh)
    end
    s.compare=p
    retire(s)
    N.positionCompare(s)
    N.attachShopping(s)
end
function N.turn(s,dir)
    local p=s and s.compare
    if not p then return end
    if p.start==1 and p.after>p.count and s.other then p=s.other end
    if dir>0 then p.start=p.after<=p.count and p.after or 1
    else p.start=math.max(1,p.start-math.max(1,p.after-p.start)) end
    s.pageChange=true
    N.syncSide(s)
    s.pageChange=nil
end
function N.record(s)

    local rows=detailRows(s)
    local parts={}
    for i=1,#rows do
        local r=rows[i]
        local value=r.moneyText or r[2]
        parts[i]=r[1]..(value and value~="" and "    "..value or "")
    end
    return parts
end
