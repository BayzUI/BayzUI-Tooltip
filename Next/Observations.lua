local _,N=...
local T,num,str,ask=N.text,N.num,N.str,N.ask
local keys,index={},0
N.sources={}

function N.itemExtras(s,emit,expansion)
    if not num(expansion) or expansion<0 or expansion%1~=0 then return end
    if not s.detail and (not N.prefs.showExpansionIcon or N.prefs.hideIcon) then return end
    local label=str(_G["EXPANSION_NAME"..expansion])
    if not label and not s.detail then return end
    label=label or ("ID "..expansion)
    if N.prefs.showExpansionIcon and not N.prefs.hideIcon and GetExpansionDisplayInfo then
        if s.releaseKey~=expansion or (s.releaseRetry and GetTime()>=s.releaseRetry) then
            local info=ask(GetExpansionDisplayInfo,expansion)
            local logo=num(N.read(info,"logo"))
            s.releaseKey=expansion
            s.releaseMark=logo and logo>0 and logo%1==0 and ("|T"..logo..":16:24|t ") or nil
            s.releaseRetry=nil
            if not s.releaseMark then s.releaseRetry=GetTime()+.5 end
        end
        if s.releaseMark then label=s.releaseMark..label end
    end
    if s.detail or s.releaseMark then emit(T("확장팩","Expansion"),label,s.detail and 0 or 9) end
end

function N.enchantValue(s,value)
    if not N.prefs.showEnchantInfo then return end
    local tag=Enum and Enum.TooltipDataLineType and num(Enum.TooltipDataLineType.ItemEnchantmentPermanent)
    local item,tail=N.itemPayload(s.link)
    local shown,variant=N.itemPayload(N.read(s.data,"hyperlink"))
    local lines=N.read(s.data,"lines")
    if not tag or not item or item~=s.id or shown~=item or variant~=tail or type(lines)~="table" then return end
    local enchant=tail:match("^:(%d+)$") or tail:match("^:(%d+):")
    if not enchant or enchant~=value or tonumber(enchant)<=0 then return end
    for i=1,math.min(80,#lines) do
        local line=N.read(lines,i)
        if num(N.read(line,"type"))==tag then
            local text=str(N.read(line,"leftText"))
            if not text then return end
            local detail=N.clean(text)
            local right=str(N.read(line,"rightText"))
            if right then detail=detail.."  "..N.clean(right) end
            if detail~="" then return s.detail and value.."   "..detail or detail end
        end
    end
end

function N.petLevel(s,emit)
    if s.kind~="battlepet" then return end
    local link=str(N.read(s.data,"hyperlink")) or (s.getter=="GetHyperlink" and str(s.arg1))
    if not link then return end
    local key=link:match("|H(battlepet:[^|]+)|h") or link
    local species,level,quality=key:match("^battlepet:(%d+):(%d+):(%d+):")
    local rank=num(tonumber(level))
    if tonumber(species)~=s.id then return end
    s.quality=num(tonumber(quality))
    if N.prefs.showBattlePetLevel and rank and rank>0 then emit(T("애완동물 레벨","Pet level"),rank,62) end
    if not s.detail or not N.prefs.showIDs or N.prefs.noPetAbilityID or N.combat() or not C_PetJournal then return end
    local spells=ask(C_PetJournal.GetPetAbilityListTable,s.id)
    if type(spells)~="table" or #spells>12 then return end
    for i=1,#spells do
        local entry=N.read(spells,i)
        local id=num(N.read(entry,"abilityID"))
        local name=N.petAbility(id)
        if name then emit(T("애완동물 기술 ID","Pet ability ID"),name.."  "..id,0) end
    end
end

local function positive(x)
    local n=num(x)
    if n and n>0 and n%1==0 and n<2147483648 then return n end
end
function N.petAbility(id)
    if not positive(id) or N.combat() then return end
    local name,icon=ask(C_PetJournal and C_PetJournal.GetPetAbilityInfo,id)
    if str(name) and positive(icon) then return name,icon end

    local found,title,file=ask(C_PetBattles and C_PetBattles.GetAbilityInfoByID,id)
    if positive(found)==id and str(title) and positive(file) then return title,file end
end
local function unpackLink(value)
    if not str(value) or #value>2048 then return end
    local raw=value:match("^|c%x%x%x%x%x%x%x%x|H([^|]+)|h") or value:match("^|cn[%w_]+:|H([^|]+)|h")
        or value:match("^|H([^|]+)|h") or value
    local kind,id,tail=raw:match("^(%a+):(%d+)(.*)$")
    if not kind or (tail~="" and not tail:match("^:")) then return end
    return kind:lower(),positive(tonumber(id)),tail,raw
end

local function parseItem(link)
    local tag,id,tail,raw=unpackLink(link)
    if tag=="item" and id and not tail:find("[|%s%c]") then return id,tail,raw end
    return nil
end
function N.itemLinkID(link)
    local id=parseItem(link)
    return id
end
function N.itemToken(link)
    local _,_,raw=parseItem(link)
    return raw
end
function N.itemPayload(link)
    local id,tail=parseItem(link)
    if id then return id,tail end
    return nil
end
local function linkTone(s,ref)
    if not str(ref) then return end
    local r,g,b=ref:match("^|c%x%x(%x%x)(%x%x)(%x%x)|H")
    if r then s.linkTint={tonumber(r,16)/255,tonumber(g,16)/255,tonumber(b,16)/255} end
end
local function numberLine(add,label,id,disabled)
    if N.prefs.showIDs and not disabled then add(label,id,35) end
end
local function petPower(s,add,id,link)
    local name,icon=N.petAbility(id)
    if not name then return end
    s.icon=icon
    if link then linkTone(s,link) end
    numberLine(add,T("애완동물 기술 ID","Pet ability ID"),id,N.prefs.noPetAbilityID)
end
local function ownedLine(add,owned)
    if not N.prefs.hideOwned and type(owned)=="boolean" then
        add(T("수집","Collected"),owned and T("보유","Yes") or T("미보유","No"),65)
    end
end
local function quality(value)
    if num(value) and value>=0 and value%1==0 and value<256 then return value end
end
local function sourceArt(api,id)
    local data,_,_,icon,_,ref=ask(api.GetAppearanceSourceInfo,id)
    if type(data)=="table" then return positive(N.read(data,"icon")),str(N.read(data,"itemLink")) end
    return positive(icon),str(ref)
end
local function appearanceSource(s,add,api,id)
    local info=ask(api.GetSourceInfo,id)
    local source=N.read(info,"sourceID")
    if source and source~=id then return end
    local icon,ref=sourceArt(api,id)
    local tag,linked,requested=unpackLink(ref)
    local item=positive(ask(api.GetSourceItemID,id))
    local recorded=positive(N.read(info,"itemID"))
    if ref and (tag~="item" or not linked) then return end
    item=item or linked or (source==id and recorded)
    if not item or (linked and linked~=item) or (recorded and recorded~=item) then return end
    local grade=quality(N.read(info,"quality"))

    if ref or not icon or not grade then
        local _,actual,tier,_,_,_,_,_,_,file=ask(_G.BayzUICatalogV1 and _G.BayzUICatalogV1.info,ref or item)
        if not actual and not tier and not file then
            _,actual,tier,_,_,_,_,_,_,file=ask(C_Item and C_Item.GetItemInfo or GetItemInfo,ref or item)
        end
        local kind,key,returned=unpackLink(actual)
        if kind=="item" and key==item and (not requested or requested=="" or requested==returned) then
            grade=(ref and quality(tier)) or grade or quality(tier)
            icon=positive(file) or icon
        end
    end
    s.icon=icon
    if not N.prefs.noAppearanceBorder then s.quality=grade end
    ownedLine(add,N.read(info,"isCollected"))
    if N.prefs.showIDs and not N.prefs.noAppearanceID then
        add(T("형상 출처 / 아이템 ID","Appearance source / item ID"),id.." / "..item,44)
    end
end
local function setAppearance(s,add,id,api)
    local sets=C_TransmogSets
    local record=ask(sets and sets.GetSetInfo,id)
    if num(N.read(record,"setID"))~=id or not str(N.read(record,"name")) then return end
    numberLine(add,T("형상 세트 ID","Appearance set ID"),id,N.prefs.noWardrobeSetID)
    ownedLine(add,N.read(record,"collected"))
    local members=ask(sets.GetSetPrimaryAppearances,id)
    if type(members)~="table" or #members==0 or #members>32 then return end
    local grades=api and not N.prefs.noWardrobeSetBorder and {}
    local first,total,mixed,owned=nil,0,false,0
    for i=1,#members do
        local member=N.read(members,i)
        local source=positive(N.read(member,"appearanceID"))
        local collected=N.read(member,"collected")
        if type(collected)~="boolean" then owned=nil
        elseif owned and collected then owned=owned+1 end
        if api and source and not s.icon and not N.prefs.hideIcon then s.icon=sourceArt(api,source) end
        if grades then
            local grade=source and grades[source]
            if source and not grade then
                local info=ask(api.GetSourceInfo,source)
                local found=N.read(info,"sourceID")
                if not found or found==source then grade=quality(N.read(info,"quality")) end
                grades[source]=grade
            end
            if grade then
                first=first or grade
                total=total+grade
                if first~=grade then mixed=true end
            else grades=nil end
        end
    end

    if owned and not N.prefs.hideOwned then add(T("형상 수집","Appearances"),owned.." / "..#members,67) end
    if not grades then return end
    if not mixed then s.quality=first;return end

    local tint=N.read(ITEM_QUALITY_COLORS,math.floor(total/#members+.5))
    local r,g,b=num(N.read(tint,"r")),num(N.read(tint,"g")),num(N.read(tint,"b"))
    if r and g and b then s.linkTint={r,g,b} end
end
local function wardrobe(s,add,kind,id)
    local api=C_TransmogCollection
    if kind=="transmogset" then return setAppearance(s,add,id,api) end
    if not api then return end
    if kind=="transmogappearance" then
        appearanceSource(s,add,api,id)
    elseif kind=="transmogillusion" then
        local info=ask(api.GetIllusionInfo,id)
        if not positive(N.read(info,"icon")) or (N.read(info,"illusionID") and N.read(info,"illusionID")~=id) then return end
        local name,ref,where=ask(api.GetIllusionStrings,id)
        local tag,source=unpackLink(ref)
        if not str(name) or tag~=kind or source~=id then return end
        s.icon=positive(N.read(info,"icon"))
        if not N.prefs.noIllusionBorder then linkTone(s,ref) end
        numberLine(add,T("환영 ID","Illusion ID"),id,N.prefs.noIllusionID)
        ownedLine(add,N.read(info,"isCollected"))
        if not N.prefs.hideSource then add(T("획득처","Source"),str(where),58) end
    end
end

local function keyColumn(s,index,value)
    local raw=s.body and s.body[index]
    if not value or not raw or not str(raw[1]) or raw[2]~="" then return end
    if not s.keyFace then
        local view=s.keyView or {}
        for i,row in ipairs(s.body) do view[i]=row end
        for i=#view,#s.body+1,-1 do view[i]=nil end
        s.keyView=view
        s.keyFace,s.faceBody=view,view
    end
    local fields=s.keyColumns or {{},{}};s.keyColumns=fields
    local cell=fields[index]
    cell[1],cell[2],cell[3],cell[4],cell[5]=raw[1],value,raw[3],raw[4],raw[5]
    cell[6],cell[7],cell[8]=1,.84,.46
    s.keyFace[index]=cell
    return true
end
local function challenge(s,add,item,tail)
    local plus,mode=C_MythicPlus,C_ChallengeMode
    if not mode or not plus then return end
    if not tail then
        if s.getter~="GetBagItem" or s.notKeystone==item then return end
        local eligible=ask(C_Item and C_Item.IsItemKeystoneByID,item)
        if eligible==false then s.notKeystone=item end
        if eligible~=true then return end
    end
    if ask(plus.IsMythicPlusActive)~=true then return end
    local map,level,affixes
    if tail then
        map,level,affixes=tail:match("^:(%d+):(%d+)([:%d]*)$")
        map,level=positive(tonumber(map)),positive(tonumber(level))
    else

        local slot=ask(C_Container and C_Container.GetContainerItemInfo,s.arg1,s.arg2)
        if N.read(slot,"itemID")~=item or not str(s.link) or N.read(slot,"hyperlink")~=s.link then return end
        map=positive(ask(plus.GetOwnedKeystoneChallengeMapID))
        level=positive(ask(plus.GetOwnedKeystoneLevel))
    end
    if not map or not level or (s.id and s.id~=item) then return end
    local name,confirmed,limit,icon=ask(mode.GetMapUIInfo,map)
    if not str(name) or map~=num(confirmed) then return end
    local p=N.prefs
    s.icon=positive(icon) or s.icon
    add(T("쐐기돌","Keystone"),name.."  +"..level,74)
    if positive(limit) and not p.hideKeyTime then
        local clock=string.format("%d:%02d",math.floor(limit/60),limit%60)
        local inline=p.rewriteKeystone and keyColumn(s,1,T("제한 ","Limit ")..clock)
        add(T("제한 시간","Time limit"),clock,inline and 0 or 73)
    end
    if not p.hideKeyReward then
        local weekly,finish=ask(plus.GetRewardLevelForDifficultyLevel,level)
        weekly,finish=positive(weekly),positive(finish)
        local inline
        if p.rewriteKeystone and (weekly or finish) then
            local value=finish and T("완료 ","Run ")..finish or ""
            if weekly then value=value..(finish and "  " or "")..T("주간 ","Week ")..weekly end
            inline=keyColumn(s,2,value)
        end
        if weekly and finish and not inline and not s.detail then
            add(T("보상 레벨","Rewards"),T("완료 ","Run ")..finish..T("  주간 ","  Week ")..weekly,72)
        else
            if weekly then add(T("주간 보상 레벨","Weekly level"),weekly,inline and 0 or 71) end
            if finish then add(T("완료 보상 레벨","End-of-run level"),finish,inline and 0 or 72) end
        end
    end
    if affixes and affixes~="" and not p.hideKeyAffix then
        local n,shown,titles=0,{},nil
        for token in affixes:gmatch(":(%d+)") do
            n=n+1
            if n>4 then break end
            local key=positive(tonumber(token))
            if key and not shown[key] then
                shown[key]=true
                local title,detail,file=ask(mode.GetAffixInfo,key)
                if str(title) then
                    local mark=not p.hideIcon and positive(file) and ("|T"..file..":14:14|t ") or ""
                    if s.detail then
                        add(T("속성","Affix"),mark..title..(str(detail) and "  "..detail or ""),68)
                    else
                        titles=titles and titles.." · "..mark..title or mark..title
                    end
                end
            end
        end
        if titles then add(T("속성","Affix"),titles,68) end
    end
    return true
end
local function rankIn(tail)
    if tail then return tonumber(tail:match("^:(%d+)$") or tail:match("^:(%d+):")) end
end
local function milestone(slot)
    if not num(slot) or slot<0 or slot%1~=0 or N.combat() then return end
    local api=C_AzeriteEssence
    local slots=ask(api and api.GetMilestones)
    if type(slots)~="table" or #slots>64 then return end
    for i=1,#slots do
        local row=N.read(slots,i)
        if N.read(row,"slot")==slot then
            local id=positive(N.read(row,"ID"))
            if id and N.read(row,"unlocked")==true then return positive(ask(api.GetMilestoneEssence,id)) end
            return
        end
    end
end
local function alreadyShown(s,level)
    local line=str(ITEM_LEVEL) and str(ask(string.format,ITEM_LEVEL,level))
    local plus=str(ITEM_LEVEL_PLUS) and str(ask(string.format,ITEM_LEVEL_PLUS,level))
    for i=2,math.min(10,#(s.body or {})) do
        local left=str(s.body[i][1])
        if left then
            left=left:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
            if left==line or left==plus then return true end
        end
    end
end
local function ranked(s,add,kind,id,rank)
    local conduit=kind=="conduit"
    local api,entry,ref
    if conduit then
        api=C_Soulbinds
        if not api or not num(rank) or rank<0 or rank%1~=0 then return end
        ref=ask(api.GetConduitHyperlink,id,rank)
    else
        api=C_AzeriteEssence
        entry=ask(api and api.GetEssenceInfo,id)
        local primary,alternate=N.read(entry,"ID"),N.read(entry,"essenceID")
        if (primary or alternate)~=id or (alternate and alternate~=id) then return end
        local current=num(N.read(entry,"rank"))
        if s.getter=="GetAzeriteEssenceSlot" and current and rank and current~=rank then return end
        if rank==nil then rank=current end
        if not num(rank) or rank<0 or rank%1~=0 then return end
        ref=ask(api.GetEssenceHyperlink,id,rank)
    end
    local tag,key,rest=unpackLink(ref)
    if tag~=kind or key~=id or rankIn(rest)~=rank then return end
    local p=N.prefs
    if conduit then
        local spell=positive(ask(api.GetConduitSpellID,id,rank))
        if not spell then return end
        if not p.hideConduitLevel then
            entry=ask(api.GetConduitCollectionData,id)
            if N.read(entry,"conduitID")==id and N.read(entry,"conduitRank")==rank then
                local level=positive(N.read(entry,"conduitItemLevel"))
                if level and not alreadyShown(s,level) then add(T("도관 아이템 레벨","Conduit level"),level,55) end
            end
        end
        if not p.noConduitBorder then
            s.quality=quality(ask(api.GetConduitQuality,id,rank))
            if not s.quality then linkTone(s,ref) end
        end
        s.icon=positive(N.read(ask(C_Spell and C_Spell.GetSpellInfo,spell),"iconID"))
        numberLine(add,T("도관 ID","Conduit ID"),id,p.noConduitID)
    else
        if not p.noEssenceBorder then
            linkTone(s,ref)
            if not s.linkTint and rank>=1 and rank<=4 and N.read(ITEM_QUALITY_COLORS,rank+1) then
                s.quality=rank+1
            end
        end
        s.icon=positive(N.read(entry,"icon"))
        numberLine(add,T("정수 ID","Essence ID"),id,p.noEssenceID)
    end
end
local function runeforge(s,add,data)
    local api=C_LegendaryCrafting
    if not api or not api.GetRuneforgePowerInfo or N.combat() then return end
    local owner=s.owner
    if not owner or (owner.IsForbidden and ask(owner.IsForbidden,owner)~=false)
        or (owner.IsProtected and ask(owner.IsProtected,owner)~=false) then return end
    local id=positive(ask(owner.GetPowerID,owner))
    if not id or (issecretvalue and issecretvalue(s.runeforgeID)) or (s.runeforgeID and id~=s.runeforgeID) then return end
    local lineType=num(N.read(Enum and Enum.TooltipDataLineType,"RuneforgeLegendaryPowerDescription"))
    local rows=N.read(data,"lines")
    local typed=false
    if lineType and type(rows)=="table" then
        for i=1,math.min(80,#rows) do
            if N.read(N.read(rows,i),"type")==lineType then typed=true;break end
        end
    end
    if not typed and s.kind~="text" then return end
    local record=ask(api.GetRuneforgePowerInfo,id)
    local name=str(N.read(record,"name"))
    local current=N.read(record,"runeforgePowerID")
    if not name or (current and current~=id) then return end

    if not typed then
        local title=str(N.read(N.read(s.body,1),1))
        if not title or title:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")~=name then return end
    end
    numberLine(add,T("룬벼리기 능력 ID","Runeforge power ID"),id,N.prefs.noRuneforgeID)
    if not N.prefs.noRuneforgeBorder then
        local color=LEGENDARY_ORANGE_COLOR
        local r,g,b=num(N.read(color,"r")),num(N.read(color,"g")),num(N.read(color,"b"))
        if r and g and b then s.linkTint={r,g,b} end
    end
    if s.kind=="text" then
        s.icon=positive(N.read(record,"iconFileID"))
        s.special=true
        return true
    end
end
local function glyphID(link)
    local kind,_,tail=unpackLink(link)
    if kind=="glyph" then return positive(tonumber(tail:match("^:(%d+)$") or tail:match("^:(%d+):"))) end
end
local function glyph(s,add,getter,arg,group,shown)
    if not C_GlyphInfo or not C_GlyphInfo.GetGlyphInfoByID or N.combat() then return end
    local id,spell
    if getter=="GetGlyph" then
        if not positive(arg) or not GetGlyphSocketInfo then return end
        local enabled,_,_,ability,_,glyph=ask(GetGlyphSocketInfo,arg,num(group))
        if enabled~=true and enabled~=1 then return end
        id,spell=positive(glyph),positive(ability)
    elseif getter=="GetGlyphByID" then id=positive(arg)
    else id=glyphID(arg) end
    if not id or (shown and glyphID(shown)~=id) then return end
    local name,_,_,icon,ability,ref=ask(C_GlyphInfo.GetGlyphInfoByID,id)
    if not str(name) or glyphID(ref)~=id or (spell and spell~=positive(ability)) then return end
    local title=str(N.read(N.read(s.body,1),1))
    if not title or title:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")~=name then return end
    s.icon=positive(icon)
    numberLine(add,T("문양 ID","Glyph ID"),id,N.prefs.noGlyphID)
    if N.prefs.showIDs and s.detail and positive(ability) then
        local rank=str(ask(C_Spell and C_Spell.GetSpellSubtext or GetSpellSubtext,ability))
        add(T("주문 ID","Spell ID"),rank and (ability.."  "..rank) or ability,0)
    end
end
local supported={mawpower=true,keystone=true,battlepetabil=true,transmogappearance=true,transmogillusion=true,transmogset=true,
    azessence=true,conduit=true}
function N.specialLink(s,add)
    if s.kind=="unit" or s.kind=="unittext" or s.kind=="spellcell" then return end
    if s.keyFace then
        if s.faceBody==s.keyFace then s.faceBody=nil end
        s.keyFace=nil
    end
    if s.special then s.icon,s.quality,s.special=nil,nil,nil end
    s.linkTint,s.shownSpell=nil,nil
    if positive(s.petAbilityID) then
        s.special=true
        petPower(s,add,s.petAbilityID)
        return true
    end
    if positive(s.wardrobeID) and (s.wardrobeKind=="transmogappearance" or s.wardrobeKind=="transmogillusion"
        or s.wardrobeKind=="transmogset") then
        s.special=true
        if not N.combat() then wardrobe(s,add,s.wardrobeKind,s.wardrobeID) end
        return true
    end
    local data=s.data
    local arg=s.arg1
    local getter=s.getter
    local rank=s.arg2
    if s.kind=="text" and getter and s.tip then
        local info=ask(s.tip.GetPrimaryTooltipInfo,s.tip)
        if N.read(info,"getterName")~=getter then return end
        local args=N.read(info,"getterArgs")
        arg,rank=N.read(args,1),N.read(args,2)
        data=ask(s.tip.GetPrimaryTooltipData,s.tip)
        if issecretvalue and type(data)=="table" and (issecretvalue(data.id) or issecretvalue(data.hyperlink)) then
            s.special=true
            return true
        end
    end
    if (s.kind=="text" or s.kind=="item" or s.kind=="spell") and s.owner and s.owner.GetPowerID
        and runeforge(s,add,data) then return true end
    local kind,id,rest
    local displayed=str(N.read(data,"hyperlink"))
    if getter=="GetGlyph" or getter=="GetGlyphByID" then
        s.special=true
        glyph(s,add,getter,arg,rank,displayed)
        return true
    end
    if getter=="GetEnhancedConduit" or getter=="GetConduit" or getter=="GetAzeriteEssence"
        or getter=="GetAzeriteEssenceSlot" then
        s.special=true
        if N.combat() then return true end
        if getter=="GetAzeriteEssenceSlot" then
            kind,id,rank="azessence",milestone(arg),nil
        else
            kind=getter=="GetAzeriteEssence" and "azessence" or "conduit"
            id=positive(arg)
        end
        local current=num(N.read(data,"id"))
        if not id or (current and current~=id) then return true end
        if displayed then
            local tag,key,tail=unpackLink(displayed)
            local actual=rankIn(tail)
            if tag~=kind or key~=id or not actual or (rank~=nil and rank~=actual) then return true end
            rank=actual
        end
    else
        local link=getter=="GetHyperlink" and str(arg) or displayed or (s.kind=="item" and str(s.link))
        if not link then return end
        kind,id,rest=unpackLink(link)
        if kind=="spell" and (s.kind=="spell" or s.kind=="aura" or s.kind=="petaction") then
            s.shownSpell=id or 0
            if displayed and displayed~=link then
                local tag,shown=unpackLink(displayed)
                if tag~="spell" or shown~=id then s.shownSpell=0 end
            end
            return
        end
        if s.kind=="item" and kind=="item" then
            if not id or id~=s.id or rest:find("[|%s%c]") then s.special=true;return true end
            if s.getter=="GetBagItem" and C_MythicPlus and C_Item and C_Item.IsItemKeystoneByID
                and positive(s.id) and not N.combat() and challenge(s,add,s.id) then
                s.special=true
                return true
            end
            return
        end
        if kind=="glyph" then
            s.special=true
            glyph(s,add,getter,link,nil,displayed)
            return true
        end
        if not supported[kind] then return end
        if not id or (kind=="battlepetabil" and rest:find("[^:%d]")) then s.special=true;return true end
        local shown=displayed
        if shown and shown~=link then
            local actual,ref,tail=unpackLink(shown)
            if actual~=kind or ref~=id or tail~=rest then s.special=true;return true end
        end
        rank=rankIn(rest)
        if (kind=="conduit" or kind=="azessence") and not rank then s.special=true;return true end
    end
    if not id then return end

    if kind=="mawpower" then
        if N.combat() or (s.kind~="spell" and s.kind~="aura") or not positive(s.id) or not C_Spell then return end
        local tag,shown=unpackLink(ask(C_Spell.GetMawPowerLinkBySpellID,s.id))
        local rarity,atlas=ask(C_Spell.GetMawPowerRarityInfoBySpellID,s.id)
        if tag==kind and shown==id and num(rarity) and str(atlas) then

            s.special=true
            numberLine(add,T("나락 능력 ID","Maw power ID"),id,N.prefs.noMawID)
        end
        return
    end

    s.special=true
    if N.combat() then return true end
    if kind=="battlepetabil" then
        petPower(s,add,id,displayed or arg)
    elseif kind=="keystone" then challenge(s,add,id,rest)
    elseif kind=="conduit" or kind=="azessence" then ranked(s,add,kind,id,rank)
    else wardrobe(s,add,kind,id) end
    return true
end
local function add(link,label)
    if not str(link) or not str(label) then return end
    local id=N.itemLinkID(link)
    if not id or N.sources[id]==label then return end
    if not N.sources[id] then
        index=index%256+1
        local previous=keys[index]
        if previous then N.sources[previous]=nil end
        keys[index]=id
    end
    N.sources[id]=label
    if N.active and N.active.kind=="item" and not N.active.special and N.active.id==id then N.dirty=true end
end
function N.observe(event)
    if event=="LOOT_READY" then
        local count=num(ask(GetNumLootItems)) or 0
        local place=str(ask(GetRealZoneText))
        if place then
            for i=1,math.min(count,48) do
                add(ask(GetLootSlotLink,i),T("전리품 · ","Loot · ")..place)
            end
        end
    elseif event=="QUEST_COMPLETE" then
        local title=str(ask(GetTitleText))
        if not title then return end
        local label=T("보상 · ","Reward · ")..title
        for i=1,math.min(16,num(ask(GetNumQuestRewards)) or 0) do add(ask(GetQuestItemLink,"reward",i),label) end
        for i=1,math.min(16,num(ask(GetNumQuestChoices)) or 0) do add(ask(GetQuestItemLink,"choice",i),label) end
    else
        local merchant=N.playerName("npc")
        if not merchant then return end
        local count=num(ask(GetMerchantNumItems)) or 0
        for i=1,math.min(100,count) do
            add(ask(GetMerchantItemLink,i),T("판매 · ","Vendor · ")..merchant)
        end
    end
end

local function import(s,add,key,priority)
    if s.external[key] then return end
    local source=BayzUI_Data
    if not source or type(source.PeekVerifiedTooltip)~="function" then return end
    if key=="npc" and (not str(s.unit) or not str(s.guid) or ask(UnitGUID,s.unit)~=s.guid) then return end
    s.facts=s.facts or {}
    local answer=s.facts[key]
    if not answer then
        local record=ask(source.PeekVerifiedTooltip,s.kind,s.id,key,s.link,s.factShift,s.variant)
        if N.read(record,"verified")~=true then return end
        local title,value=str(N.read(record,"label")),str(N.read(record,"value"))
        if not title or not value then return end
        answer={title,value,N.str(N.read(record,"sourceKey"))}
        s.facts[key]=answer
    end
    add(answer[1],answer[2],priority)
    if key=="source" then s.primarySource=answer[3] end
    return true
end

local function appearance(s,add)
    local link=str(s.link)
    if not s.place or not link or not C_TransmogCollection then return end
    if N.itemLinkID(link)~=s.id then return end
    local facts=s.facts
    local known=facts and facts.collection
    if known and known.client then
        add(known[1],known[2],0)
        return
    end
    if N.combat() then return end
    local now=GetTime()
    if s.appearanceRetry and now<s.appearanceRetry then return end
    s.appearanceRetry=now+.5
    local api=C_TransmogCollection
    local visual,source=ask(api.GetItemInfo,link)
    if not positive(source) or not positive(visual) then return end
    local matchedItem=positive(ask(api.GetSourceItemID,source))
    if matchedItem and matchedItem~=s.id then
        s.sourceRetry=s.appearanceRetry
        return
    end
    local owned=ask(api.PlayerHasTransmogItemModifiedAppearance,source)
    if type(owned)~="boolean" then
        local info=ask(api.GetSourceInfo,source)
        local item,matched,skin=N.read(info,"itemID"),N.read(info,"sourceID"),N.read(info,"visualID")
        if (item and item~=s.id) or (matched and matched~=source) or (skin and skin~=visual) then return end
        owned=N.read(info,"isCollected")
    end
    if type(owned)~="boolean" then return end
    s.appearanceRetry=nil
    local label=T("수집 상태","Collection")
    local value=owned and T("|cffb6e76d[형상 수집 완료]|r","|cffb6e76d[Appearance collected]|r")
        or T("|cffff938b[형상 미수집]|r","|cffff938b[Appearance not collected]|r")
    s.facts=facts or {}
    s.facts.collection={label,value,client=true,modified=source,item=matchedItem}
    add(label,value,0)
end

local function appearanceItem(s,emit)
    local api=C_TransmogCollection
    if not s.detail or not N.prefs.showIDs or N.prefs.noAppearanceID or not s.place or not str(s.link)
        or not api or not api.GetSourceItemID or N.combat() then return end
    local facts=s.facts
    local entry=facts and facts.appearanceItem
    if not entry then
        if s.sourceRetry and s.sourceRetry>GetTime() then return end
        s.sourceRetry=GetTime()+.5
        local known=facts and facts.collection
        local modified=known and known.client and known.modified
        if not modified then
            local _,source=ask(api.GetItemInfo,s.link)
            modified=num(source)
        end
        if not positive(modified) or ((not known or not known.client or known.item~=s.id)
            and positive(ask(api.GetSourceItemID,modified))~=s.id) then return end
        entry=modified.." / "..s.id
        s.facts=facts or {}
        s.facts.appearanceItem=entry
        s.sourceRetry=nil
    end
    emit(T("형상 출처 / 아이템 ID","Appearance source / item ID"),entry,0)
end
local function points(r)
    return string.format("%.1f  %+.1f",r.score,r.delta)
end
local function options(build,add)
    for _,v in ipairs(build.options) do
        local value=points(v)
        if v.prior>0 then value=value..string.format("  (%+.1f%%)",100*v.delta/v.prior) end
        add(v.label,value,0)
        if v.oldEnchant then add(T("착용 마법부여","Worn enchant"),v.oldEnchant,0) end
        if v.offEnchant then add(T("보조 마법부여","Off-hand enchant"),v.offEnchant,0) end
        for _,tier in ipairs(v.sets) do
            local tag=tier.change>0 and T("세트 활성","Set gained") or T("세트 해제","Set lost")
            add(tag.." "..tier.count,tier.effect..(tier.known and "" or T(" (점수 제외)"," (unscored)")),0)
        end
    end
end
local function groupGain(s,add)
    local finder=BayzUI_BestGear
    local row=ask(finder and finder.PeekGroupUpgrades,s.link or s.id)
    local label,text=str(N.read(row,"label")),str(N.read(row,"text"))
    if label and text and s.getter~="GetInventoryItem" then add(label,text,77) end
end
local function assessment(s,add)
    local finder=BayzUI_BestGear
    local choice=ask(finder and finder.PeekTooltipComparison,s.link or s.id,s.getter,s.arg1,s.arg2,s.detail)
    if N.read(choice,"verified")~=true then return end
    local role=str(N.read(choice,"spec"))
    local score,gain=num(N.read(choice,"score")),num(N.read(choice,"delta"))
    if not role then return end
    local internal=N.read(choice,"review")==true
    if internal and choice.wish then add(T("희망 목록","Wish list"),T("등록됨","Saved"),68) end
    if not score or not gain then
        if internal then add(T("장비 평가","Gear"),T("효과 직접 확인","Check effects"),0) end
        return
    end
    local value=string.format("%.1f  %+.1f",score,gain)
    local rank=num(N.read(choice,"rank"))
    if rank and rank>0 and N.read(choice,"rankingComplete")==true then value=value.."  #"..math.floor(rank) end
    if not internal then add(role,value,100);return end
    local now=N.read(choice,"current")
    local level=N.read(now,"level")
    if not num(level) and not str(level) then

        add(role,value,100)
        return
    end
    local label=role.." "..level
    if choice.profileSource=="default" then label=role..T(" 기준"," preset") end
    if not choice.ready then label=role..T(" 60 가정"," at 60") end
    if choice.ready and choice.profileSource~="default" then label=label..T(" 점수"," pts") end
    if gain<-.049 then
        value=string.format("%.1f  |cffff9387%+.1f|r",score,gain)
    end
    if choice.partial then value=value..T("  일부","  partial") end

    local duplicate=false
    for _,row in ipairs(s.body or {}) do
        if row[2]:find("BayzUI - Best Gear",1,true) then duplicate=true;break end
        local text=(row[1].." "..row[2]):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^%s+","")
        if text:sub(1,#role)==role and text:sub(#role+1):match("^%s*:?%s*[%+%-]?%d") then duplicate=true;break end
    end
    add(label,value,duplicate and 0 or 100)
    if not s.detail then

        if duplicate or not choice.ready then return end
        local best=N.read(now,"best")
        local sets=N.read(best,"sets")
        if type(sets)=="table" then
            for i=1,math.min(2,#sets) do
                local row=N.read(sets,i)
                local change,count=num(N.read(row,"change")),num(N.read(row,"count"))
                local effect=str(N.read(row,"effect"))
                if change and change~=0 and count and effect then
                    local tag=change>0 and T("세트 활성","Set gained") or T("세트 해제","Set lost")
                    add(tag.." "..count,effect,78)
                end
            end
        end
        return
    end
    add(T("평가 기준","Evaluation"),role.."  "..now.level..T("레벨 · 장비 기여점"," · gear points"),0)
    if not choice.ready then add(T("지금 착용","Wear now"),T("조건 미달","Requirements not met"),0) end
    if type(N.read(now,"options"))~="table" or type(N.read(now,"best"))~="table" then return end
    options(now,add)
    local best=now.best
    if best.hit>0 or best.oldHit>0 then
        local caps=tostring(best.cap).."%"
        if best.second>best.cap then caps=caps.." / "..best.second.."%" end
        add(T("장비 적중","Gear hit"),string.format("%.1f%% → %.1f%%  (%s)",best.oldHit,best.hit,caps),0)
    end
    if choice.sixty then
        add(role..T(" · 60 가정"," · at 60"),points(choice.sixty.best),0)
        add(T("60 기준","60 model"),T("현재 장비·환산율 / 공격대 우두머리","Current gear and rating conversion / raid boss"),0)
    end
    for _,other in ipairs(choice.others or {}) do add(other.spec.." "..other.level,points(other.best),0) end
    if choice.enchant and not N.prefs.showEnchantInfo then add(T("마법부여","Enchant"),choice.enchant,0) end
    if choice.partial then add(T("점수 제외","Unscored"),T("수치 확인이 어려운 효과","Unverified effects"),0) end
end
local FALLBACK_GATHER = {
    peacebloom = { "herb", 1 }, ["평온초"] = { "herb", 1 },
    silverleaf = { "herb", 1 }, ["은엽수 잎"] = { "herb", 1 }, ["은엽수 덤불"] = { "herb", 1 },
    ["wilted peacebloom"] = { "herb", 1 }, ["시든 평온초"] = { "herb", 1 },
    ["stunted silverleaf"] = { "herb", 1 }, ["성장이 더딘 은엽수잎"] = { "herb", 1 },
    earthroot = { "herb", 15 }, ["뱀뿌리"] = { "herb", 15 },
    mageroyal = { "herb", 50 }, ["마법초"] = { "herb", 50 },
    briarthorn = { "herb", 70 }, ["찔레가시"] = { "herb", 70 },
    stranglekelp = { "herb", 85 }, ["갈래물풀"] = { "herb", 85 },
    bruiseweed = { "herb", 100 }, ["생채기풀"] = { "herb", 100 },
    ["wild steelbloom"] = { "herb", 115 }, ["야생 철쭉"] = { "herb", 115 },
    ["grave moss"] = { "herb", 120 }, ["무덤이끼"] = { "herb", 120 },
    kingsblood = { "herb", 125 }, ["왕꽃잎풀"] = { "herb", 125 },
    liferoot = { "herb", 150 }, ["생명의 뿌리"] = { "herb", 150 },
    fadeleaf = { "herb", 160 }, ["미명초"] = { "herb", 160 },
    goldthorn = { "herb", 170 }, ["황금가시"] = { "herb", 170 },
    ["khadgar's whisker"] = { "herb", 185 }, ["카드가의 수염"] = { "herb", 185 },
    wintersbite = { "herb", 195 }, ["겨울서리풀"] = { "herb", 195 },
    firebloom = { "herb", 205 }, ["화염초"] = { "herb", 205 },
    ["purple lotus"] = { "herb", 210 }, ["보라 연꽃"] = { "herb", 210 },
    ["arthas' tears"] = { "herb", 220 }, ["아서스의 눈물"] = { "herb", 220 },
    sungrass = { "herb", 230 }, ["태양풀"] = { "herb", 230 },
    blindweed = { "herb", 235 }, ["실명초"] = { "herb", 235 },
    ["ghost mushroom"] = { "herb", 245 }, ["유령버섯"] = { "herb", 245 },
    gromsblood = { "herb", 250, true }, ["그롬의 피"] = { "herb", 250, true },
    ["golden sansam"] = { "herb", 260, true }, ["황금 산삼"] = { "herb", 260, true },
    dreamfoil = { "herb", 270, true }, ["꿈풀"] = { "herb", 270, true },
    ["mountain silversage"] = { "herb", 280, true }, ["은초롱이"] = { "herb", 280, true },
    plaguebloom = { "herb", 285, true }, ["역병초"] = { "herb", 285, true }, ["슬픔이끼"] = { "herb", 285, true },
    icecap = { "herb", 290, true }, ["얼음송이"] = { "herb", 290, true },
    ["black lotus"] = { "herb", 300, true }, ["검은 연꽃"] = { "herb", 300, true },
    demonsage = { "herb", 300, true }, ["악마현자"] = { "herb", 300, true },
    marefoil = { "herb", 300, true }, ["악몽풀"] = { "herb", 300, true },
    ["copper vein"] = { "mine", 1 }, ["구리 광맥"] = { "mine", 1 },
    ["poor copper vein"] = { "mine", 1 }, ["빈약한 구리 광맥"] = { "mine", 1 },
    ["chunk of amber"] = { "mine", 1 }, ["호박석 덩어리"] = { "mine", 1 },
    ["large chunk of amber"] = { "mine", 1 }, ["커다란 호박석 덩어리"] = { "mine", 1 },
    ["tin vein"] = { "mine", 65 }, ["주석 광맥"] = { "mine", 65 },
    ["incendicite mineral vein"] = { "mine", 65 }, ["발연 광맥"] = { "mine", 65 },
    ["lesser bloodstone deposit"] = { "mine", 75 }, ["저급 혈석 광맥"] = { "mine", 75 },
    ["silver vein"] = { "mine", 75 }, ["은 광맥"] = { "mine", 75 },
    ["ooze covered silver vein"] = { "mine", 75 }, ["진흙으로 덮인 은 광맥"] = { "mine", 75 },
    ["iron deposit"] = { "mine", 125 }, ["철 광맥"] = { "mine", 125 },
    ["gold vein"] = { "mine", 155 }, ["금 광맥"] = { "mine", 155 },
    ["ooze covered gold vein"] = { "mine", 155 }, ["진흙으로 덮인 금 광맥"] = { "mine", 155 },
    ["mithril deposit"] = { "mine", 175 }, ["미스릴 광맥"] = { "mine", 175 },
    ["ooze covered mithril deposit"] = { "mine", 175 }, ["진흙으로 덮인 미스릴 광맥"] = { "mine", 175 },
    ["truesilver deposit"] = { "mine", 230 }, ["진은 광맥"] = { "mine", 230 },
    ["ooze covered truesilver deposit"] = { "mine", 230 }, ["진흙으로 덮인 진은 광맥"] = { "mine", 230 },
    ["dark iron deposit"] = { "mine", 230 }, ["검은무쇠 광맥"] = { "mine", 230 },
    ["small thorium vein"] = { "mine", 245 }, ["작은 토륨 광맥"] = { "mine", 245 },
    ["ooze covered thorium vein"] = { "mine", 245 }, ["진흙으로 덮인 토륨 광맥"] = { "mine", 245 },
    ["rich thorium vein"] = { "mine", 275 }, ["풍부한 토륨 광맥"] = { "mine", 275 },
    ["ooze covered rich thorium vein"] = { "mine", 275 }, ["진흙으로 덮인 풍부한 토륨 광맥"] = { "mine", 275 },
    ["heavy thorium vein"] = { "mine", 300 }, ["육중한 토륨 광맥"] = { "mine", 300 },
}

local function gatherFallback(variant, add)
    local raw = str(variant)
    if not raw then return end
    local parts, seen = {}, {}
    for line in raw:gmatch("[^\r\n]+") do
        local clean = line:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
        clean = clean:match("^[ \t]*(.-)[ \t]*$")
        if clean and clean ~= "" then
            local lower = clean:lower()
            local info = FALLBACK_GATHER[lower]
            if not info then
                local stripped = lower:match("^%S+%s+(.+)$")
                if stripped then info = FALLBACK_GATHER[stripped] end
            end
            if info then
                local prof = info[1] == "herb" and T("약초채집", "Herbalism") or T("채광", "Mining")
                local entry = prof .. " " .. info[2]
                if info[3] then
                    entry = entry .. " · " .. T("검은 연꽃 보너스 (1~3%)", "Black Lotus bonus (1–3%)")
                end
                if not seen[entry] then
                    seen[entry] = true
                    parts[#parts + 1] = entry
                end
            end
        end
    end
    if #parts > 0 then
        add(T("채집", "Gathering"), table.concat(parts, " / "), 86)
        return true
    end
end

function N.checkedFacts(s,add)
    s.primarySource=nil
    local shift=ask(IsShiftKeyDown)==true
    local link=str(s.link)
    if s.factShift~=shift or s.factLink~=link or s.factID~=s.id or s.factGUID~=s.guid or s.factVariant~=s.variant then
        s.factShift,s.factLink,s.factID,s.factGUID,s.factVariant=shift,link,s.id,s.guid,s.variant
        s.facts=nil
        s.appearanceRetry,s.sourceRetry=nil,nil
    end
    if s.kind=="unit" and N.dungeonInfo then N.dungeonInfo(s,add) end
    if s.special or (not s.id and not (s.variant and (s.kind=="object" or s.kind=="minimap"))) then return end
    if s.kind=="item" then
        if s.place and not s.external.gear then assessment(s,add);groupGain(s,add) end
        if not s.dropLine and not N.prefs.hideSource and N.api.db.item.showSourceInfo~=false and not N.sources[s.id] and s.id~=274030 then import(s,add,"source",76) end
        import(s,add,"craft",57)
        if not N.prefs.hideOwned and N.api.db.item.showCollectionStatus~=false and not s.external.collection
            and not import(s,add,"collection",0) then appearance(s,add) end
        appearanceItem(s,add)
    elseif s.kind=="unit" then import(s,add,"npc",52)
    elseif s.kind=="spell" then import(s,add,"craft",49)
    elseif s.kind=="quest" then import(s,add,"objective",87)
    elseif s.kind=="object" or s.kind=="minimap" then
        if not import(s,add,"gather",86) and s.variant then gatherFallback(s.variant,add) end
    end
end
