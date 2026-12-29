local _,N=...
local ask,read,str,num=N.ask,N.read,N.str,N.num
local function primitive(x)
    return str(x) or num(x)
end

local function excludesNPC(check)
    if not check then return false end
    local ok,value=pcall(check,"mouseover")

    return not ok or (issecretvalue and issecretvalue(value)) or value
end
function N.dungeonNPC()
    local inside,kind=ask(IsInInstance)
    local field=inside==false and kind=="none"
    if not field and (inside~=true or (kind~="party" and kind~="raid")) then return end
    local guid=str(ask(UnitGUID,"mouseover"))
    if not guid or ask(UnitExists,"mouseover")~=true or excludesNPC(UnitIsPlayer) then return end
    if guid:match("^Pet%-") then
        if str(ask(UnitGUID,"pet"))~=guid or ask(UnitIsUnit,"pet","mouseover")~=true then return end
    elseif not (guid:match("^Creature%-") or guid:match("^Vehicle%-")) then return
    elseif excludesNPC(UnitPlayerControlled) and ask(UnitIsBattlePetCompanion,"mouseover")~=true then return end

    if field and not read(C_NamePlate,"GetNamePlateForUnit") then return end
    return guid,field
end
local function visibleObject(frame)
    return type(N.public(frame))=="table" and (not frame.IsForbidden or ask(frame.IsForbidden,frame)==false)
        and (not frame.IsVisible or ask(frame.IsVisible,frame)==true)
end
local function blockedMarker(value)
    return (issecretvalue and issecretvalue(value)) or value
end
function N.dungeonFocus(guid,field)
    local focus
    if GetMouseFoci then
        local stack=ask(GetMouseFoci)
        if type(stack)~="table" then return end
        focus=read(stack,1)

        if not field and not focus and #stack==0 then return UIParent end
    elseif GetMouseFocus then focus=ask(GetMouseFocus)
    else return end
    if not focus then return end
    if focus==WorldFrame or focus==UIParent then
        if not field then return UIParent end
        return
    end
    if not visibleObject(focus) then return end
    local lookup=read(C_NamePlate,"GetNamePlateForUnit")
    local plate=ask(lookup,"mouseover")
    local frame,verified=focus,false
    for _=1,4 do
        if not frame or frame==UIParent or frame==WorldFrame or not visibleObject(frame) then return end

        if blockedMarker(frame.auraInstanceID) or blockedMarker(frame.spellID) or blockedMarker(frame.auraIndex) then return end
        if issecretvalue and (issecretvalue(frame.namePlateUnitToken) or issecretvalue(frame.unit)) then return end
        local ownToken=str(read(frame,"namePlateUnitToken"))
        local token=str(read(frame,"unit")) or ownToken
        if token then
            if (ownToken and ownToken~=token) or not token:match("^nameplate%d+$") or str(ask(UnitGUID,token))~=guid then return end
            verified=true
            if not plate then plate=ask(lookup,token) end
        end

        if (frame==plate and (verified or not field)) or (not lookup and not field and ownToken and WorldFrame and ask(frame.GetParent,frame)==WorldFrame) then return frame end
        frame=ask(frame.GetParent,frame)
    end
end
function N.dungeonName()
    local ok,value=pcall(UnitName,"mouseover")
    if not ok or (issecretvalue and issecretvalue(value)) then return end
    local name=str(value)
    if not name then return nil,true end
    name=N.clean(name):gsub("%s+$","")
    if not str(name) or name==UNKNOWN or name==UNKNOWNOBJECT or name==RETRIEVING_ITEM_INFO or name==SEARCHING_FOR_ITEMS then
        return nil,true
    end
    return name
end
function N.dungeonSubject(frame,guid,owner)
    local id
    if not guid:match("^Pet%-") then
        id=tonumber(guid:match("^%a+%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
        if not num(id) or id<=0 then return end
    end
    local name,waiting=N.dungeonName()
    if not name then return nil,waiting end
    return {kind="unit",unit="mouseover",id=id,guid=guid,owner=owner,tip=frame,
        getter="GetWorldCursor",dungeonHover=true,body={{name,""}}}
end

local function bind(s,token)
    token=str(token)
    if not token then return end
    local guid=str(ask(UnitGUID,token))
    if not guid or (s.guid and guid~=s.guid) then return end
    s.unit,s.guid=token,guid
    return true
end
local function resolveUnit(s,args)
    local data=s.data
    s.guid=str(read(data,"guid"))
    local expected=s.guid

    if s.worldOwner then
        if not expected or ask(UnitExists,"mouseover")~=true then return end
        if s.getter=="GetUnit" then

            local token=str(s.arg1)
            if not token or not token:match("^nameplate[1-9]%d*$") or ask(UnitExists,token)~=true
                or str(ask(UnitGUID,token))~=expected then return end
        elseif s.getter~="GetWorldCursor" then return end
        return bind(s,"mouseover")
    end
    if not expected and issecretvalue then

        if issecretvalue(data.unitToken) or (s.getter=="GetUnit" and type(args)=="table" and issecretvalue(args[1])) then return end
        local first=read(read(data,"lines"),1)
        if type(first)=="table" and issecretvalue(first.unitToken) then return end
    end
    if s.getter=="GetUnit" and str(s.arg1) then
        if bind(s,s.arg1) then return true end
        if not expected then return end
    end
    local token=str(read(data,"unitToken")) or str(read(read(read(data,"lines"),1),"unitToken"))
    if token then
        if bind(s,token) then return true end
        if not expected then return end
    end
    local owner=s.owner
    local plate=str(read(owner,"namePlateUnitToken")) or str(read(owner,"unit"))
        or str(read(read(owner,"UnitFrame"),"unit"))
    if plate and plate:match("^nameplate%d+$") then
        if bind(s,plate) then return true end
        if not expected then return end
    end
    if s.getter=="GetWorldCursor" then
        if bind(s,"mouseover") then return true end
        if not expected then return end
    end
    local _,shown=ask(TooltipUtil and TooltipUtil.GetDisplayedUnit,s.tip)
    if bind(s,shown) then return true end
    local _,fromTip=ask(s.tip.GetUnit,s.tip)
    if fromTip~=shown and bind(s,fromTip) then return true end
    if not expected then return end

    return bind(s,ask(UnitTokenFromGUID,expected)) or bind(s,"mouseover")
end
local function spellNumber(value)
    if num(value) and value>0 and value%1==0 and value<2147483648 then return value end
end

local function spellIdentity(s)
    local data=s.data
    if spellNumber(s.id) then return s.id end
    if issecretvalue and (issecretvalue(data.spellID) or issecretvalue(data.spellId)) then return end
    local packet=spellNumber(read(data,"spellID")) or spellNumber(read(data,"spellId"))
    if packet then return packet end
    local getter,slot=s.getter,spellNumber(s.arg1)
    if getter=="GetSpellByID" then return slot end
    if getter=="GetAction" then
        if not slot or not GetActionInfo then return end
        local ok,kind,id,sub=pcall(GetActionInfo,slot)
        if ok and str(kind)=="spell" and not (issecretvalue and issecretvalue(sub)) and sub~="pet" then
            return spellNumber(id)
        end
        return
    end
    if getter=="GetSpellBookItem" then
        local bank=s.arg2
        if not slot or bank==nil then return end
        local query=C_SpellBook and C_SpellBook.GetSpellBookItemInfo
        if query then
            local info=ask(query,slot,bank)
            if type(info)~="table" or (issecretvalue and issecretvalue(info.itemType)) then return end
            local kind=read(info,"itemType")
            local types=read(Enum,"SpellBookItemType")
            if kind~=nil and kind~=read(types,"Spell") and kind~=read(types,"FutureSpell") then return end
            return spellNumber(read(info,"spellID"))
        end
        local kind,id=ask(GetSpellBookItemInfo,slot,bank)
        if kind=="SPELL" or kind=="FUTURESPELL" then return spellNumber(id) end
        return
    end
    local _,id=ask(TooltipUtil and TooltipUtil.GetDisplayedSpell or s.tip.GetSpell,s.tip)
    return spellNumber(id)
end
local function identity(s)
    local tip,data=s.tip,s.data
    local info=ask(tip.GetPrimaryTooltipInfo,tip)
    local args=read(info,"getterArgs")
    s.getter=str(read(info,"getterName"))
    s.arg1,s.arg2,s.arg3=primitive(read(args,1)),primitive(read(args,2)),primitive(read(args,3))
    s.slot=s.arg2 or s.arg1
    if s.getter=="GetHyperlink" then s.slot=nil end
    s.id=num(read(data,"id"))

    if (s.kind=="object" or s.kind=="minimap") and s.id==0 then s.id=nil end
    if s.kind=="unit" then
        if not resolveUnit(s,args) then return false end

        s.data=nil
        s.id=tonumber(s.guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-")
            or s.guid:match("^Vehicle%-%d+%-%d+%-%d+%-%d+%-(%d+)%-"))
    elseif s.kind=="item" then
        local _,link,id=ask(TooltipUtil and TooltipUtil.GetDisplayedItem,tip)
        if not str(link) then _,link=ask(tip.GetItem,tip) end
        s.link=str(read(data,"hyperlink")) or (s.getter=="GetHyperlink" and str(s.arg1)) or str(link)
        local embedded,tail=N.itemPayload(s.link)

        if embedded and s.id and embedded~=s.id then return false end
        s.id=s.id or embedded or num(id)
        s.variant=embedded and ("item:"..embedded..tail) or s.link
        if not s.id then return false end
    elseif s.kind=="aura" or s.kind=="spell" then
        if s.getter=="GetAction" or s.getter=="GetSpellBookItem" then s.slot=s.arg1 end
        s.id=spellIdentity(s)
        if s.kind=="aura" and str(s.arg1) then s.guid=str(ask(UnitGUID,s.arg1)) end
        if not s.id then return false end
    elseif not s.id then
        if s.kind=="quest" then return false end
        s.variant=str(ask(GameTooltipTextLeft1 and GameTooltipTextLeft1.GetText,GameTooltipTextLeft1))
        if not s.variant then return false end
    end
    return true
end
function N.subject(tip,kind,data)
    if not tip or (tip~=GameTooltip and tip~=_G.BayzUIDevCheckTip) or type(N.public(data))~="table" or not N.prefs or N.prefs.disabled then return nil end
    if ask(tip.IsForbidden,tip) or ask(tip.IsProtected,tip) then return nil end
    local owner=ask(tip.GetOwner,tip)
    if not owner then return nil end
    if issecretvalue and (issecretvalue(data.guid) or
        (kind~="unit" and (issecretvalue(data.id) or issecretvalue(data.hyperlink)))) then return nil end
    local s={tip=tip,kind=kind,owner=owner,data=data}
    if owner.IsForbidden and ask(owner.IsForbidden,owner)~=false then
        if kind~="unit" then return nil end

        s.worldOwner,s.owner=owner,UIParent
    elseif owner.IsShown and ask(owner.IsShown,owner)==false then return nil end
    if identity(s) then return s end
end
local function sameItem(a,b)
    if a.variant==b.variant then return true end
    if a.kind~="item" then return false end
    local plain="item:"..tostring(a.id)
    return not a.variant or not b.variant or a.variant==plain or b.variant==plain
end
function N.same(a,b)
    return a and b and a.owner==b.owner and a.worldOwner==b.worldOwner and a.mapPin==b.mapPin
        and a.kind==b.kind and a.id==b.id and a.guid==b.guid
        and a.unit==b.unit and a.getter==b.getter and a.arg1==b.arg1 and a.arg2==b.arg2
        and a.arg3==b.arg3 and sameItem(a,b)
end
function N.clean(v)

    local out=v:gsub("^%s+","")
    local pre,rest=out:match("^(|c%x%x%x%x%x%x%x%x)(.*)$")
    if not pre then pre,rest="",out end
    rest=rest:gsub("^%s+",""):gsub("^\226\151\143%s*",""):gsub("^\226\151\139%s*",""):gsub("^\226\128\162%s*","")
    return pre..rest
end
local function readSide(region)
    if not region or not region:IsShown() then return "" end
    local v=region:GetText()
    if issecretvalue and issecretvalue(v) then return nil end
    local r,g,b=ask(region.GetTextColor,region)
    return N.clean(str(v) or ""),num(r),num(g),num(b)
end
local function pendingUnitName(text)
    if not text then return true end
    if text:find("|",1,true) then text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","") end
    text=text:gsub("%s+$","")
    return text=="" or text==UNKNOWNOBJECT or text==UNKNOWN or text==SEARCHING_FOR_ITEMS or text==RETRIEVING_ITEM_INFO
end
local function publicUnitTitle(s)
    if not str(s.unit) or not str(s.guid) or (UnitExists and ask(UnitExists,s.unit)~=true)
        or str(ask(UnitGUID,s.unit))~=s.guid then return end
    local name=str(ask(UnitName,s.unit))
    if name then name=N.clean(name) end
    if not pendingUnitName(name) then return name end
end
local function creatureCard(s)
    return s.kind=="unit" and str(s.guid) and (s.guid:match("^Creature%-") or s.guid:match("^Vehicle%-")
        or s.guid:match("^Pet%-") or s.guid:match("^BattlePet%-"))
end

local function earlyTitle(s)
    if s.kind=="spell" then
        local title
        if C_Spell and C_Spell.GetSpellInfo then
            title=str(read(ask(C_Spell.GetSpellInfo,s.id),"name"))
        else
            title=str(ask(C_Spell and C_Spell.GetSpellName or GetSpellInfo,s.id))
        end
        if title and not pendingUnitName(title) then return str(N.clean(title)) end
        return
    end
    if creatureCard(s) then return publicUnitTitle(s) end
    if s.kind~="item" then return end
    local title
    if s.getter=="GetBagItem" then
        local info=ask(C_Container and C_Container.GetContainerItemInfo,s.arg1,s.arg2)
        if num(read(info,"itemID"))==s.id then title=str(read(info,"itemName")) end
    end
    title=title or str(ask(_G.BayzUICatalogV1 and _G.BayzUICatalogV1.name,s.id))
    if title and title~=RETRIEVING_ITEM_INFO and title~=SEARCHING_FOR_ITEMS then return N.clean(title) end
end

local sets,order,at={},{},0
function N.clearSets() sets,order,at={},{},0 end
local function setSection(s,rows,n)
    if not s.variant then return n end
    for i=2,n do
        local label,worn,total=rows[i][1]:match("^(.+)%s+%((%d+)%s*/%s*(%d+)%)%s*$")
        if label then
            total=tonumber(total)
            local key=table.concat({s.getter or "",s.arg1 or "",s.arg2 or "",s.variant,label},"|")
            local endRow
            for j=i+1,n do
                local line=rows[j][1]
                if line:find("세트 효과",1,true) or line:find("Set:",1,true) then endRow=j end
            end
            if total>0 and endRow and endRow-i>total and endRow-i<=32 then
                local saved={at=GetTime(),size=total}
                for j=i,endRow do saved[#saved+1]={unpack(rows[j],1,8)} end
                if not sets[key] then
                    at=at%32+1
                    if order[at] then sets[order[at]]=nil end
                    order[at]=key
                end
                sets[key]=saved
            else
                local saved=sets[key]
                if not saved or GetTime()-saved.at>60 then return n end
                if total~=0 and (saved.size~=total or saved[1][1]~=rows[i][1]) then return n end
                local tail={}
                for j=i+1,n do
                    local old=false
                    for k=2,#saved do if saved[k][1]==rows[j][1] then old=true;break end end
                    if not old and (not endRow or j>endRow) then tail[#tail+1]=rows[j] end
                end
                if i-1+#saved+#tail>80 then return n end
                for j=n,i,-1 do rows[j]=nil end
                for j=1,#saved do rows[#rows+1]={unpack(saved[j],1,8)} end
                for j=1,#tail do rows[#rows+1]=tail[j] end
                return #rows
            end
            break
        end
    end
    return n
end
local function omitRace(text,u)
    local race=str(ask(UnitRace,u))
    if not race or not text:find(race,1,true) then return text end
    local class=str(ask(UnitClass,u))
    if text~=race and not (class and text:find(class,1,true)) and not text:find("레벨 ",1,true)
        and not text:find("Level ",1,true) then return text end
    return (text:gsub(race:gsub("(%W)","%%%1"),""):gsub("%s+"," "):gsub("^%s+",""):gsub("%s+$",""))
end

local function completeBag(s,rows,used,pending)
    if not s.bagView or s.plan then return used end
    local slot=ask(C_Container and C_Container.GetContainerItemInfo,s.arg1,s.arg2)
    if num(read(slot,"itemID"))~=s.id then return nil end
    local link=str(read(slot,"hyperlink"))
    local name=str(read(slot,"itemName"))
    if not s.link and link then
        local id,tail=N.itemPayload(link)
        if id and id==s.id then
            s.link=link
            s.variant="item:"..id..tail
            s.equipment=true
        end
    end

    if pending and s.owner.UpdateTooltip and GetTime()-s.started<.28 then return nil end
    local function source(data)
        if not data or (num(read(data,"id")) or s.id)~=s.id then return end

        local packet=str(read(data,"hyperlink"))
        local current=link or s.link
        if packet and current and packet~=current then
            local id,tail=N.itemPayload(packet)
            local live,variant=N.itemPayload(current)
            if id and (id~=s.id or (id==live and tail~="" and variant~="" and tail~=variant)) then return end
        end
        local lines=read(data,"lines")
        if type(lines)~="table" or #lines<2 or #lines>64 then return end
        local first=str(read(read(lines,1),"leftText"))
        if not first or first==RETRIEVING_ITEM_INFO or first==SEARCHING_FOR_ITEMS then return end
        if name and N.clean(first):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")~=name then return end
        return lines
    end
    local lines=source(s.data)
    local function plain(text)
        return N.clean(text):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("%s+"," ")
    end
    local need=pending or used<3
    if not need and lines then
        local second=str(read(read(lines,2),"leftText"))
        if second and plain(rows[2][1])~=plain(second) then need=true end
    end
    if not need then return used end
    if not lines and C_TooltipInfo then
        local now=GetTime()
        if not s.tryBagAt or now>=s.tryBagAt then
            s.tryBagAt=now+.06
            lines=source(ask(C_TooltipInfo.GetBagItem,s.arg1,s.arg2))
            if not lines and link then lines=source(ask(C_TooltipInfo.GetHyperlink,link)) end
        end
    end
    if not lines then
        if pending then return nil end
        return used
    end
    local filled,seen={},{}
    for i=1,#lines do
        local data=read(lines,i)
        local l,r=str(read(data,"leftText")) or "",str(read(data,"rightText")) or ""
        if l~="" or r~="" then
            local c,d=read(data,"leftColor"),read(data,"rightColor")
            filled[#filled+1]={N.clean(l),N.clean(r),num(read(c,"r")),num(read(c,"g")),num(read(c,"b")),
                num(read(d,"r")),num(read(d,"g")),num(read(d,"b"))}
            seen[plain(l).."\031"..plain(r)]=true
        end
    end
    if #filled<2 then return nil end
    for i=2,used do
        local old=rows[i]
        if not seen[plain(old[1]).."\031"..plain(old[2])] and #filled<80 then filled[#filled+1]=old end
    end
    for i=1,#filled do rows[i]=filled[i] end
    return #filled
end

local function plainHint(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^%s+",""):gsub("%s+$",""))
end
local function hideHint(kind,text)
    if text=="" then return false end
    local p=N.prefs
    if kind=="unit" and (p.hidePvpText or p.hideFrameHint) then
        local line=plainHint(text)
        return (p.hidePvpText and str(PVP_ENABLED) and line==plainHint(PVP_ENABLED))
            or (p.hideFrameHint and str(UNIT_POPUP_RIGHT_CLICK) and line==plainHint(UNIT_POPUP_RIGHT_CLICK))
    end
    return kind=="currency" and p.hideCurrencyHint and str(CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION)
        and plainHint(text)==plainHint(CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION)
end

local function fromBag(row,known)
    if row.mine or row[1]:find("PetBattle-LockIcon:",1,true) then return true end
    if known then
        for i=1,#known do
            if row[1]==known[i][1] and row[2]==known[i][2] then return true end
        end
    end
end
function N.bagSections(s,trendLine)
    if not s.body then return end
    local storage=s.answers and s.answers["BayzUI-Bags:storage"]
    local known=storage and storage.rows
    local rows=s.body
    if s.foldedBody==rows and s.foldedBag==known and s.foldedTrend==trendLine then return end
    s.foldedBody,s.foldedBag,s.foldedTrend=rows,known,trendLine
    local equipment=s.bagView and s.place
    s.bagSection,s.dropLine,s.moreBagLines=nil,nil,nil
    local take=s.itemFace or {}
    s.itemFace=take
    local used=0
    for i=1,#rows do
        local row=rows[i]
        local tag=i>1 and row[1]=="" and plainHint(row[2])
        if tag=="BayzUI - Bags" and not equipment then

            local first=s.bagTagStart
            if first and i==s.bagTagIndex then
                local write=first-1
                for j=first,used do
                    local part=take[j]
                    if not part.mine and not (trendLine and part[1]==trendLine and part[2]=="") then
                        write=write+1;take[write]=part
                    else s.bagSection=true end
                end
                used=write
            end
            if not s.bagSection then used=used+1;take[used]=row end
        elseif tag=="BayzUI - Bags" then
            while used>1 and fromBag(take[used],known) do
                local part=take[used]
                if not part.mine and not part[1]:find("PetBattle-LockIcon:",1,true) then s.moreBagLines=true end
                used=used-1
            end
            s.bagSection=true
        elseif equipment and tag=="BayzUI - Data Sharing" and used>1 and not s.dropLine and take[used][2]=="" then
            local line=plainHint(take[used][1])
            local value=line:match("^드롭:%s*(.+)$") or line:match("^Drop:%s*(.+)$")
            if value then
                s.dropLine=value
                used=used-1
            else
                used=used+1
                take[used]=row
            end
        else
            used=used+1
            take[used]=row
        end
    end
    for i=#take,used+1,-1 do take[i]=nil end
    s.faceBody=take
end

function N.capture(s)
    local count=num(ask(s.tip.NumLines,s.tip)) or 0
    if count>80 then return "native" end
    local rows=s.scratch or {}
    local used=0
    local tagged=false
    local nativeStock,bagTagIndex,unitTitle,ownTag
    local sectionStart,bagTagStart=2
    local probes=s.effectProbe
    local effects=0

    local player=s.kind=="item" and (str(ask(NameUtil and NameUtil.FormatUnitNameForDisplay,"player")) or N.rawPlayerName("player"))
    for i=1,count do
        local l,lr,lg,lb=readSide(_G["GameTooltipTextLeft"..i])
        local r,rr,rg,rb=readSide(_G["GameTooltipTextRight"..i])
        if not l or not r then

            if s.kind~="unit" then return "native" end
            unitTitle=unitTitle or publicUnitTitle(s)
            if not unitTitle then return "native" end
            l,r,lr,lg,lb,rr,rg,rb=i==1 and unitTitle or "",""
        elseif i==1 and l=="" and creatureCard(s) then
            unitTitle=publicUnitTitle(s)
            if not unitTitle then return "wait" end
            l=unitTitle
        end
        if i>1 and (s.kind=="unit" or s.kind=="currency") and hideHint(s.kind,l) then l="" end
        if i>1 and s.kind=="unit" and N.api.db.unit.player.showRaceName==false then l=omitRace(l,s.unit) end
        local mine
        if player and i>1 and l:find(player,1,true) then
            local text=l:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            if text:sub(1,#player+1)==player.." " then
                local rest=text:sub(#player+1):gsub(" · "," "):gsub("%s+"," "):gsub("^ ",""):gsub(" $","")
                if rest:find(N.text("가방 ","Bags "),1,true)==1 then nativeStock=rest;mine=true end
            end
        end

        if i>1 and s.kind=="item" and (l:find("사용 효과",1,true) or l:find("착용 효과",1,true)
                or l:find("Use:",1,true) or l:find("Equip:",1,true)) then
            if not probes then probes={};s.effectProbe=probes end
            probes[effects+1],probes[effects+2],probes[effects+3]=i,l,r
            effects=effects+3
        end
        local tag=l=="BayzUI - Tooltip" or r=="BayzUI - Tooltip"
        if tag and tagged then l,r="","" end
        if tag then tagged=true end
        if l~="" or r~="" then
            used=used+1
            local row=rows[used] or {}
            row[1],row[2],row[3],row[4],row[5],row[6],row[7],row[8]=l,r,lr,lg,lb,rr,rg,rb
            if s.kind=="item" and l=="" and r~="" then
                local tag=plainHint(r)
                if tag=="BayzUI - Bags" then bagTagIndex,bagTagStart=used,sectionStart end
                if tag:find("BayzUI - ",1,true)==1 then sectionStart=used+1 end
            end
            row.mine=mine
            rows[used]=row
            if tag and s.kind=="item" and l=="" then ownTag=used end
        end
    end
    -- a line added after our signature goes above it
    if ownTag and ownTag<used then
        local row=rows[ownTag]
        for i=ownTag,used-1 do rows[i]=rows[i+1] end
        rows[used]=row
        if bagTagIndex and bagTagIndex>ownTag then
            bagTagIndex=bagTagIndex-1
            if bagTagStart and bagTagStart>ownTag then bagTagStart=bagTagStart-1 end
        end
    end
    if probes then s.effectCount=effects end
    if s.bagView and not s.plan then
        local head=used>0 and rows[1][1]
        used=completeBag(s,rows,used,not head or head=="" or head==RETRIEVING_ITEM_INFO or head==SEARCHING_FOR_ITEMS)
        if not used then return "wait" end
    end

    local borrowed=false
    if used==0 or rows[1][1]=="" then
        if s.body then return "wait" end
        local label=earlyTitle(s)
        if not label then return "wait" end
        if used==0 then used=1;rows[1]={label,""} else rows[1][1]=label end
        borrowed=true
    end
    for i=#rows,used+1,-1 do rows[i]=nil end
    local first=rows[1][1]

    if creatureCard(s) and pendingUnitName(first) then
        first=unitTitle or earlyTitle(s)
        if not first then return "wait" end
        rows[1][1]=first
    end
    local loading=first==RETRIEVING_ITEM_INFO or first==SEARCHING_FOR_ITEMS
    if s.body and not s.loading and loading then return "wait" end
    if loading then
        local label=earlyTitle(s)
        if label then rows[1][1]=label; first=label; loading=false; borrowed=true end
    end
    if s.kind=="item" then used=setSection(s,rows,used) end

    local shifted=s.shiftRefill
    s.shiftRefill=nil
    if s.body and s.kind=="item" and not s.noOldSet and not shifted and #s.body>used and first==s.body[1][1] then
        if used==1 then return "wait" end

        local prefix=true
        for i=2,used do
            if s.body[i][1]~=rows[i][1] or s.body[i][2]~=rows[i][2] then prefix=false;break end
        end
        if prefix and not s.equipment then return "wait" end
    end
    s.noOldSet=nil
    s.foldedBody=nil
    s.nativeStock=nativeStock
    s.bagTagIndex,s.bagTagStart=bagTagIndex,bagTagStart
    s.loading=loading
    s.borrowedTitle=borrowed

    if (s.mapPin or shifted) and s.plan and s.body then
        if #s.body~=used then s.plan=nil
        else
            for i=1,used do
                if rows[i][1]~=s.body[i][1] or rows[i][2]~=s.body[i][2] then s.plan=nil;break end
            end
        end
    end
    s.scratch,s.body=s.body,rows
    return "ok"
end

local function seasonText(score)
    if not score or score<=0 then return end
    local text=tostring(score)
    local color=ask(read(C_ChallengeMode,"GetDungeonScoreRarityColor"),score)
    local r,g,b=num(read(color,"r")),num(read(color,"g")),num(read(color,"b"))
    if not r or not g or not b or math.min(r,g,b)<0 or math.max(r,g,b)>1 then return text end
    if N.readableColor then r,g,b=N.readableColor(r,g,b) end
    return string.format("|cff%02x%02x%02x%s|r",r*255+.5,g*255+.5,b*255+.5,text)
end
local function timedLevel(runs)
    if type(runs)~="table" then return end
    local best,count=0,0
    for _,run in pairs(runs) do
        count=count+1
        if count>128 then return end
        local success=read(run,"finishedSuccess")
        if success==true then
            local level=num(read(run,"bestRunLevel"))
            if not level or level<0 or level%1~=0 then return end
            best=math.max(best,level)
        elseif success~=false then return end
    end
    if best>0 then return "+"..best end
end
local function rating(s,mode,provider)
    local summary=ask(provider,s.unit)
    local score=mode~="best" and seasonText(num(read(summary,"currentSeasonScore")))
    local level=mode~="score" and timedLevel(read(summary,"runs"))
    if score then
        return score..(level and ("  ("..level..")") or ""),N.text("쐐기돌 평점","Mythic+ rating")
    end
    if level then return level,N.text("최고 성공 단수","Best timed key") end
end
local function forceText(count,percent)
    if not num(count) or count<=0 or count%1~=0 then return end
    if num(percent) and percent>0 and percent<=100 then
        return string.format("%d  (%.2f%%)",count,percent)
    end
    return tostring(count)
end
function N.resetDungeon(s)
    s.dungeonValue,s.dungeonLabel,s.dungeonMode,s.dungeonCheck,s.dungeonProvider=nil,nil,nil,nil,nil
    s.dungeonMap,s.dungeonIndex,s.enemyIndex=nil,nil,nil
end
local function enemyValue(s)
    if N.prefs.hideForces or not s.guid:match("^Creature%-") or not num(s.id) or s.id<=0 then return end
    local direct=read(C_ScenarioInfo,"GetUnitCriteriaProgressValues")
    if type(direct)~="function" then return end
    local inside,kind=ask(IsInInstance)
    if inside~=true or kind~="party" or not N.hasChallenge() then return end
    if ask(read(C_MythicPlus,"IsMythicPlusActive"))~=true or ask(UnitCanAttack,"player",s.unit)~=true then return end
    if N.hasChallenge() and not N.challengeActive() then return end
    local map=num(ask(read(C_ChallengeMode,"GetActiveChallengeMapID")))
    if not map or map<=0 then return end
    if s.dungeonMap~=map or s.dungeonProvider~=direct then
        N.resetDungeon(s)
        s.dungeonMode,s.dungeonMap,s.dungeonProvider="forces",map,direct
    end
    local now=GetTime()
    if not s.dungeonCheck or now>=s.dungeonCheck then
        local amount,percent=ask(direct,s.unit)
        s.dungeonValue=forceText(amount,percent)
        s.dungeonCheck=now+.35
    end
    s.dungeonLabel=N.text("적 병력","Enemy forces")
    return true
end
function N.dungeonInfo(s,add)
    if not str(s.unit) or not str(s.guid) or N.combat() then
        if s.dungeonMode then N.resetDungeon(s) end
        return
    end
    local player=s.guid:match("^Player%-")
    local mode=player and (N.prefs.ratingMode or "both") or "forces"
    if player then
        local source=read(C_PlayerInfo,"GetPlayerMythicPlusRatingSummary")
        if type(source)~="function" or (mode~="score" and mode~="best" and mode~="both")
            or ask(UnitGUID,s.unit)~=s.guid then
            if s.dungeonMode then N.resetDungeon(s) end
            return
        end
        local now=GetTime()
        if s.dungeonMode~=mode or s.dungeonProvider~=source or not s.dungeonCheck or now>=s.dungeonCheck then
            s.dungeonMode,s.dungeonProvider=mode,source
            s.dungeonValue,s.dungeonLabel=ask(rating,s,mode,source)
            s.dungeonCheck=now+(s.dungeonValue and 1 or .35)
        end
    else
        if s.petUnit or not C_MythicPlus or not C_ChallengeMode or not s.id
            or ask(UnitGUID,s.unit)~=s.guid or not enemyValue(s) then
            if s.dungeonMode then N.resetDungeon(s) end
            return
        end
    end
    if s.dungeonValue then add(s.dungeonLabel,s.dungeonValue,47) end
end
local subscribedPrivacy
local function onPrivacyChange()
    local s=N.active
    if s then
        if s.guildView and s.faceBody==s.guildView then s.faceBody=s.guildBase end
        if s.privacyView and s.faceBody==s.privacyView then s.faceBody=s.privacyBase end
        s.privacyView,s.privacyBase,s.privacySig=nil,nil,nil
        if s.privacyOwnerSaved then
            if s.companionBody==s.privacyOwnerBody then s.petOwnerText=s.privacyOwnerRaw end
            s.privacyOwnerSaved,s.privacyOwnerRaw,s.privacyOwnerBody=nil,nil,nil
        end
        s.profile,s.petProfile,s.npcProfile=nil,nil,nil
        s.companionBody,s.companionTitle=nil,nil
        s.groupTime,s.effects,s.effectUnit=nil,nil,nil
        s.plan=nil
    end
    N.dirty=true
end
function N.privacy()
    local priv=rawget(_G,"BayzUI_Privacy")
    if type(priv)~="table" then return nil end
    if subscribedPrivacy~=priv and type(priv.OnChange)=="function" then
        subscribedPrivacy=priv
        pcall(priv.OnChange,"Tooltip",onPrivacyChange)
    end
    if type(priv.Active)~="function" then return nil end
    if ask(priv.Active,"tooltip")~=true then return nil end
    return priv
end
function N.privacyUnitKind(unit,guid,s)
    unit=str(unit)
    if not unit then return false,false end
    local g=str(guid) or str(ask(UnitGUID,unit))
    if g and g:match("^Player%-") then return true,false end
    if ask(UnitIsPlayer,unit)==true then return true,false end
    if g and g:match("^Pet%-") then return false,true end
    if unit=="pet" or unit:match("^partypet%d+$") or unit:match("^raidpet%d+$") then
        return false,true
    end
    if ask(rawget(_G,"UnitIsWildBattlePet"),unit)==true then return false,false end
    if s and s.petUnit then
        if s.companionOnly or ask(rawget(_G,"UnitIsBattlePetCompanion"),unit)==true
            or ask(rawget(_G,"UnitPlayerControlled"),unit)==true or ask(UnitIsUnit,"pet",unit)==true
            or s.ownerName~=nil or s.petOwnerText~=nil then
            return false,true
        end
        return false,false
    end
    if ask(rawget(_G,"UnitPlayerControlled"),unit)==true or ask(rawget(_G,"UnitIsBattlePetCompanion"),unit)==true
        or ask(UnitIsUnit,"pet",unit)==true then
        return false,true
    end
    return false,false
end
function N.privacyTransform(priv,method,unit,rawText,isPet)
    local fn=priv and priv[method]
    if type(fn)~="function" then return rawText,false end
    local ok,out,changed=pcall(fn,unit,rawText,"tooltip",isPet==true)
    if not ok then return rawText,false end
    if issecretvalue and (issecretvalue(out) or issecretvalue(changed)) then return rawText,false end
    if changed==true and type(out)=="string" then return out,true end
    return rawText,false
end
function N.rawPlayerName(unit)
    local first,last=ask(UnitName,unit)
    if not str(first) then return nil end
    if str(last) and last~=ask(GetRealmName) and last~=ask(GetNormalizedRealmName) then return first.." "..last end
    return first
end
function N.playerName(unit)
    local raw=N.rawPlayerName(unit)
    if not raw then return nil end
    local priv=N.privacy()
    if not priv then return raw end
    local isPlayer,isPet=N.privacyUnitKind(unit)
    if not isPlayer and not isPet then return raw end
    local base=str(ask(UnitName,unit)) or raw
    local display,changed=N.privacyTransform(priv,"TransformPrimary",unit,base,isPet)
    if not changed then return raw end
    if display=="" then return "—" end
    return display
end
