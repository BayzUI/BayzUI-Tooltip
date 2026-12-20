local _,N=...
local ask,str,num,T=N.ask,N.str,N.num,N.text

local function traits(inspect)
    if not C_Traits then return end
    local config
    if inspect then
        config=num(N.read(N.read(Constants,"TraitConsts"),"INSPECT_TRAIT_CONFIG_ID")) or -1
    else
        config=num(ask(C_ClassTalents and C_ClassTalents.GetActiveConfigID))
    end
    if not config then return end
    local info=ask(C_Traits.GetConfigInfo,config)
    local tree=num(N.read(N.read(info,"treeIDs"),1))
    if not tree then return end
    local list=ask(C_Traits.GetGroupDisplayInfoByTreeID,tree)
    if type(list)~="table" or #list==0 or #list>5 then return end
    local index,keys,points={},{},{}
    for pos=1,#list do
        local g=list[pos]
        local id=num(N.read(g,"groupID"))
        local label=str(N.read(g,"displayName"))
        if not id or not label or index[id] then return end
        index[id]={order=num(N.read(g,"orderIndex")) or pos,label=label,icon=N.read(g,"icon")}
        keys[pos]=id
    end
    table.sort(keys,function(a,b) return index[a].order<index[b].order end)
    local result=ask(C_Traits.GetGroupCurrencyInfo,config,keys)
    if type(result)~="table" or #result==0 then return end
    for i=1,math.min(5,#result) do
        local entry=result[i]
        local row=index[N.read(entry,"traitNodeGroupID")]
        local c=N.read(N.read(entry,"currencyInfos"),1)
        if not row or row.n then return end
        row.n=num(N.read(c,"spent")) or num(N.read(c,"spentInTree"))
        if row.n==nil then return end
    end
    local best,maximum=nil,0
    for i,id in ipairs(keys) do
        local r=index[id]

        r.n=r.n or 0
        if r.n<0 then return end
        points[i]=tostring(r.n)
        if r.n>maximum then maximum=r.n;best=r end
    end
    return best and best.label,table.concat(points," / "),best and (num(best.icon) or str(best.icon))
end
local function talent(inspect)
    local tree,spread,texture=traits(inspect)
    if spread then return tree,spread,texture end
    local count=num(ask(GetNumTalentTabs,inspect)) or 0
    local winner,total,points,icon=nil,0,{}
    for tab=1,math.min(count,5) do
        local a,b,c,d,e=ask(GetTalentTabInfo,tab,inspect)
        local title,spent=str(a) or str(b),num(a) and num(e) or num(c)
        if spent then
            points[#points+1]=tostring(spent)
            if title and spent>total then
                local t=num(a) and d or b
                winner,total,icon=title,spent,num(t) or str(t)
            end
        end
    end
    return winner,table.concat(points," / "),icon
end
function N.api.GetPlayerTalentTreeName() return talent(false) end
local function setTalents(s,remote)
    local spec,spend,icon=talent(remote)
    s.talentName,s.talentSplit=spec,str(spend)
    s.specialization=spec and spec.."  "..spend or nil
    if not spec and str(spend) then s.specialization=T("특성  ","Talents  ")..spend end
    s.talentIcon=icon
end
local function scoreMode()
    local mode=N.prefs.gearScore
    if mode=="curve" or mode=="segment" then return mode end
end
local function scoreLabel(mode)
    return T("장비 점수","Gear score").." ("..(mode=="curve" and T("곡선식","curve") or T("구간식","steps"))..")"
end
local slotValue={[2]=.5625,[3]=.75,[6]=.75,[8]=.75,[9]=.5625,[10]=.75,
    [11]=.5625,[12]=.5625,[13]=.5625,[14]=.5625,[15]=.5625,[18]=.3164}

local function piece(mode,slot,effective,base,quality,kind)
    local scale=quality<2 and .005 or quality==5 and 1.3 or 1
    local weight=slotValue[slot] or 1
    if mode=="curve" then
        if kind=="INVTYPE_RANGED" or kind=="INVTYPE_RANGEDRIGHT" or kind=="INVTYPE_THROWN" then weight=.3164 end
        if quality==6 then scale=1.69 end
        return 65*1.01^(effective-65)*scale*weight
    end
    if not base or base<=0 or quality>5 then return end
    if kind=="INVTYPE_2HWEAPON" then weight=2 end
    local origin,step
    if quality>=4 then
        if base<100 then origin,step=.25,1.6275
        elseif base<168 then origin,step=26,1.2
        else origin,step=91.45,.65 end
    elseif quality==3 then
        if base<148 then origin,step=.75,1.8 else origin,step=81.375,.8125 end
    elseif base<138 then origin,step=8,2 else origin,step=73,1 end
    return math.max(0,math.floor((base-origin)/step*weight*1.8618*scale))
end

local function waitingFor(s,id)
    if id then
        s.gearGaveUp=true
        s.missingGear=s.missingGear or {}
        s.missingGear[id]=true
    end
end

local mine,theirs,fits={},{},{}
local function wornLevels(u,into,s)
    local count,sum,all=0,0,true
    into.two=false
    for slot=1,18 do
        into[slot]=nil
        if slot~=4 then
            local ok,raw=pcall(GetInventoryItemLink,u,slot)
            local hidden=not ok or (issecretvalue and issecretvalue(raw))
            local link=not hidden and str(raw)
            if hidden then all=false
            elseif link then
                local value=N.itemLevel(link,nil,true)
                if value then
                    into[slot]=value;count=count+1;sum=sum+value
                    if slot==16 then
                        local _,_,_,hold=ask(C_Item and C_Item.GetItemInfoInstant or GetItemInfoInstant,link)
                        into.two=hold=="INVTYPE_2HWEAPON"
                    end
                else
                    all=false
                    if s then waitingFor(s,N.itemLinkID(link)) end
                end
            else
                local id=num(ask(GetInventoryItemID,u,slot))
                if id and id>0 then
                    all=false
                    if s then waitingFor(s,id) end
                end
            end
        end
    end
    return count,sum,all
end

local function averaged(levels,count,sum,way)
    if count==0 then return end
    if way==1 then return sum/count end
    local total=sum-(way==2 and (levels[18] or 0) or 0)
    if levels.two and not levels[17] then total=total+(levels[16] or 0) end
    return total/(way==2 and 16 or 17)
end
local function ownWays()
    local _,own=ask(GetAverageItemLevel)
    own=num(own)
    if not own or own<=0 then return end
    local count,sum,all=wornLevels("player",mine)
    if not all then return end
    local any
    for way=1,3 do
        local value=averaged(mine,count,sum,way)
        fits[way]=value and math.abs(value-own)<.051 or false
        any=any or fits[way]
    end
    return any and fits or nil
end

local function tenths(s,level)
    if level~=math.floor(level) or N.prefs.hideItemLevel then return end
    local count,sum,all=wornLevels(s.unit,theirs,s)
    if not all then return nil,s.missingGear~=nil end
    if count==0 then return end
    local known=ownWays()
    for way=1,3 do
        if not known or known[way] then
            local value=averaged(theirs,count,sum,way)
            if value and (math.floor(value)==level or math.floor(value+.5)==level) then return value end
        end
    end
end

local GEAR_WAIT=4
local function readLevel(s,remote)
    s.levelInfo,s.gearLevel,s.missingGear=nil,nil,nil
    local mode=scoreMode()
    s.scoreMode,s.gearScore,s.gearQuality=mode,nil,nil
    if N.prefs.hideItemLevel and not mode then return end
    local level
    if N.prefs.hideItemLevel then
        level=nil
    elseif remote then
        level=num(ask(C_PaperDollInfo and C_PaperDollInfo.GetInspectItemLevel,s.unit))
    else
        local _,worn=ask(GetAverageItemLevel)
        level=num(worn)
    end
    if level and level>0 then
        local exact,coming
        if remote then exact,coming=tenths(s,level) end
        if coming and not s.gearGaveUp then
            s.gearPending=true
        else
            s.gearLevel=string.format("%.1f",exact or level)
            s.levelInfo=s.gearLevel
        end
        if not mode then return end
    end
    local u=remote and s.unit or "player"
    local count,sum,score,grades,pieces=0,0,0,0,0
    local complete,hands,both,two=true,0,0,false
    local _,class=ask(UnitClass,u)
    for slot=1,18 do
        if slot~=4 then
            local ok,raw=pcall(GetInventoryItemLink,u,slot)
            local link=ok and str(raw)
            local scoring=mode and (slot~=18 or mode=="segment")
            if not ok or (issecretvalue and issecretvalue(raw)) then
                if scoring then complete=false end
            elseif link then
                local id=N.itemLinkID(link)
                local quality,base,kind
                if scoring then
                    local _,returned,q,b,_,_,_,_,k=ask(_G.BayzUICatalogV1 and _G.BayzUICatalogV1.info,link)
                    if q==nil then
                        _,returned,q,b,_,_,_,_,k=ask(C_Item and C_Item.GetItemInfo or GetItemInfo,link)
                    end
                    if id and N.itemLinkID(returned)==id then
                        quality,base,kind=num(q),num(b),str(k)
                    end
                end
                local value=N.itemLevel(link,base,true)
                if value then
                    count=count+1;sum=sum+value
                elseif not s.gearLevel and not N.prefs.hideItemLevel then waitingFor(s,id) end
                if scoring then
                    if not value or not quality or not kind then
                        complete=false;waitingFor(s,id)
                    else
                        if quality==7 and mode=="curve" then quality=3 end
                        local points=quality>=0 and quality<=6 and num(piece(mode,slot,value,base,quality,kind))
                        if not points then complete=false
                        else
                            pieces,grades=pieces+1,grades+quality
                            if mode=="segment" and slot>=16 then
                                if not str(class) then complete=false end
                                if class=="HUNTER" then points=points*(slot==18 and 5.3224 or .3164) end
                                if slot~=18 then
                                    both,hands=both+1,hands+points
                                    two=two or kind=="INVTYPE_2HWEAPON"
                                    points=0
                                end
                            end
                            score=score+points
                        end
                    end
                end
            elseif scoring or (remote and not s.gearLevel and not N.prefs.hideItemLevel) then
                local id=num(ask(GetInventoryItemID,u,slot))
                if id and id>0 then
                    if scoring then complete=false end
                    waitingFor(s,id)
                end
            end
        end
    end
    if not s.gearLevel and not s.gearPending and not N.prefs.hideItemLevel then
        if remote and s.missingGear and not s.gearGaveUp then
            s.gearPending=true
        elseif count>0 then
            s.gearLevel=string.format("%.1f",sum/count)
            s.levelInfo=s.gearLevel.."  ("..count..")"
        end
    end
    if mode and complete and pieces>0 and num(score) then
        s.gearScore=math.floor(score+hands*(both==2 and two and .5 or 1))
        s.gearQuality=math.floor(grades/pieces+.5)
    end
end
local function equippedLevel(s,remote)
    s.gearPending=nil
    readLevel(s,remote)
    if s.gearPending then s.gearWait=s.gearWait or GetTime()+GEAR_WAIT else s.gearWait=nil end
end
local function inspect(s,remote)
    if not N.prefs.hideTalent and N.api.db.unit.player.showTalent~=false then setTalents(s,remote) end
    equippedLevel(s,remote)
end
local lockUntil=0

local recent
local function inScope(u)
    return not N.prefs.partyInspect or ask(UnitInParty,u)==true or num(ask(UnitInRaid,u))~=nil
end
local function wantsTraits()
    return not N.prefs.hideTalent and N.api.db.unit.player.showTalent~=false
end
local function inReach(s)
    if not N.prefs.hideDistantTalent then return true end
    if N.combat() then return false end
    local now=GetTime()
    if not s.rangeCheck or now>=s.rangeCheck then
        s.rangeCheck=now+.5
        local nearby=ask(CheckInteractDistance,s.unit,1)
        if nearby==nil then nearby=ask(CanInspect,s.unit) end
        s.inReach=nearby~=false
    end
    return s.inReach
end
local function remoteAllowed(s,scope)
    return s==N.active and not N.clearing and not s.filtered and not N.combat()
        and s.guid:match("^Player%-") and (scope==true or (scope==nil and inScope(s.unit)))
        and (not N.prefs.hideItemLevel or wantsTraits() or scoreMode())
        and not (InspectFrame and ask(InspectFrame.IsShown,InspectFrame)~=false)
        and inReach(s)
end
local function remember(s)
    local gear=not s.missingGear and s.gearLevel or nil
    recent=nil
    if gear or s.specialization or s.gearScore then
        recent={guid=s.guid,expires=GetTime()+6,level=gear,info=gear and s.levelInfo,
            mode=s.scoreMode,score=s.gearScore,quality=s.gearQuality,
            spec=s.specialization,icon=s.talentIcon,tree=s.talentName,split=s.talentSplit}
    end
end

function N.pauseInspection(s)
    if not s.inspection and not s.inspectAt then return end
    s.inspection,s.inspectAt,s.inspectEnd,s.prepared,s.inspectSent=nil,nil,nil,nil,nil
end
function N.inspectReady(guid)
    local s=N.active
    if not s or s.kind~="unit" or not s.inspection or s.guid~=str(guid) or ask(UnitGUID,s.unit)~=s.guid then return end
    s.inspection=nil
    if not remoteAllowed(s) or not s.inspectEnd or GetTime()>=s.inspectEnd then return end
    s.cachedUntil,s.specialization,s.talentIcon,s.talentName,s.talentSplit=nil,nil,nil,nil,nil
    s.gearGaveUp,s.gearWait=nil,nil
    inspect(s,true)
    remember(s)
    N.dirty=true
end
function N.requestInspection(s)
    if s~=N.active or s.kind~="unit" or not s.unit or ask(UnitGUID,s.unit)~=s.guid then return end
    s.inspectAt=nil
    if s.unit=="player" or ask(UnitIsUnit,"player",s.unit) then inspect(s,false); return end
    if s.inspection or s.inspectSent or not NotifyInspect or not remoteAllowed(s) then return end
    local now=GetTime()

    if now<lockUntil then s.inspectAt=lockUntil;return end
    if ask(CanInspect,s.unit)~=true then return end
    lockUntil=now+3
    s.inspectSent=true
    s.inspection=pcall(NotifyInspect,s.unit)
    s.inspectEnd=now+2.6
end

local races={Human=true,Dwarf=true,Scourge=true,Undead=true,Gnome=true,Tauren=true,Orc=true,
    Troll=true,NightElf=true,Skyborne=true}
local roleIcons={TANK="RoleTank",HEALER="RoleHealer",DAMAGER="RoleDamager"}
local function badge(asset)
    if not asset then return "" end
    return "|TInterface\\AddOns\\BayzUI-Tooltip\\Media\\"..asset..":17:17|t "
end
local function own(u)
    return u=="player" or ask(UnitIsUnit,"player",u)==true
end
local function tint(text,c)
    local r,g,b=num(N.read(c,"r")),num(N.read(c,"g")),num(N.read(c,"b"))
    if not r or not g or not b or math.min(r,g,b)<0 or math.max(r,g,b)>1 then return text end
    if N.readableColor then r,g,b=N.readableColor(r,g,b) end
    return string.format("|cff%02x%02x%02x%s|r",r*255+.5,g*255+.5,b*255+.5,text)
end
local function gradeText(s,text)
    if N.prefs.noGearColor or not s.gearQuality then return text end
    local color=N.read(ITEM_QUALITY_COLORS,s.gearQuality)
    if not color then
        local r,g,b=ask(C_Item and C_Item.GetItemQualityColor or GetItemQualityColor,s.gearQuality)
        color={r=r,g=g,b=b}
    end
    return tint(text,color)
end
local function scoreText(s)
    if not s.gearScore or scoreMode()~=s.scoreMode then return end
    return gradeText(s,tostring(s.gearScore))
end
local hostile,neutral,friendly={r=1,g=.31,b=.26},{r=1,g=.82,b=.25},{r=.32,g=.91,b=.42}
local white,gold={r=1,g=1,b=1},{r=1,g=.84,b=.41}
local sides={Alliance={r=.4,g=.74,b=1},Horde={r=1,g=.38,b=.32},Neutral=neutral}
local function classColor(key)
    if not str(key) then return end
    return (N.unitClassColor and N.unitClassColor(key)) or N.read(RAID_CLASS_COLORS,key)
        or ask(C_ClassColor and C_ClassColor.GetClassColor,key)
end
local function reactionColor(rep)
    if rep and rep>=1 and rep<=8 then
        return N.read(FACTION_BAR_COLORS,rep) or (rep<4 and hostile or rep==4 and neutral or friendly)
    end
end
local function styled(value,style,key)
    if not value or value=="" or not style or style=="auto" then return value end
    local c
    if style=="gold" then c=gold
    elseif style=="plain" then c=white
    elseif style=="class" then c=classColor(key)
    elseif style=="reaction" then c=reactionColor(key)
    elseif style=="faction" then c=sides[key]
    elseif style=="difficulty" and key and key>0 then c=ask(GetQuestDifficultyColor,key) end
    return c and tint(value,c) or value
end

local function cleanLabel(text,max)
    if not str(text) or #text>512 then return end
    text=text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")

    if text:find("[|%z\1-\31\127]") or text:find("\194[\128-\159]") then return end
    text=N.clean(text):gsub("%s+$","")
    local last,count=0,0
    for start,finish in text:gmatch("()[%z\1-\127\194-\244][\128-\191]*()") do
        if start~=last+1 then return end
        count=count+1
        last=finish-1
        if count==max then break end
    end
    if last>0 then return text:sub(1,last) end
end

local function roleplayName(s)
    if N.prefs.nameType~="rp" or N.combat() then return end
    local provider=N.public(msp) or N.public(msptrp)
    if type(provider)~="table" then return end
    local now=GetTime()
    if s.rpCheck and now<s.rpCheck then return s.rpName end
    s.rpCheck,s.rpName=now+.5,nil
    local name,realm=ask(UnitFullName,s.unit)
    if not str(name) or not str(realm) then return end
    local key=name.."-"..realm:gsub("%s","")
    local chars=ask(rawget,provider,"char")
    local player=ask(rawget,chars,key)
    local fields=ask(rawget,player,"field")
    s.rpName=cleanLabel(ask(rawget,fields,"NA"),32)
    return s.rpName
end
local function displayName(unit,original)
    local style=N.prefs.nameType
    if style=="short" then return str(ask(UnitName,unit)) or original end
    if style=="title" then return str(ask(UnitPVPName,unit)) or original end
    if style=="realm" then
        local name,realm=ask(UnitFullName,unit)
        if not str(name) then name,realm=ask(UnitName,unit) end
        if str(name) then return name..(str(realm) and ("-"..realm) or "") end
    end
    return original
end
local function rankText(rank,index)
    local style=N.prefs.guildRankFormat
    if style=="hidden" then return end
    if style=="bracket" and rank then return "["..rank.."]" end
    if style=="level" then return index and tostring(index) or nil end
    if style=="both" and index then return rank and (rank.." ("..index..")") or tostring(index) end
    return rank
end
local function talentText(s)
    if N.prefs.talentFormat=="points" then return s.talentSplit end
    if N.prefs.talentFormat=="name" then return s.talentName end
    return s.specialization
end
local function bound(value,lo,hi,default)
    return math.max(lo,math.min(hi,math.floor(num(value) or default)))
end
local function header(s,name,tag,code,race,side,rep)
    local p=N.prefs
    local size=bound(p.headerIconSize,12,20,17)
    local x,y=bound(p.headerIconX,-4,4,0),bound(p.headerIconY,-3,3,0)
    local limit=bound(p.headerIconMax,1,5,3)
    local media="Interface\\AddOns\\BayzUI-Tooltip\\Media\\"
    local icons={}
    local function icon(path,clip)
        if #icons>=limit then return end
        local offset=(x~=0 or y~=0 or clip) and (":"..x..":"..y) or ""
        local texture="|T"..path..":"..size..":"..size..offset..(clip or "").."|t "
        if p.reverseHeaderIcons then table.insert(icons,1,texture) else icons[#icons+1]=texture end
    end
    if s.restrictedBadge then icon("Interface\\PetBattles\\PetBattle-LockIcon") end
    if s.combatBadge then icon("Interface\\CharacterFrame\\UI-StateIcon",":64:64:32:64:0:32") end
    if p.reactionIcon and rep and rep>=1 and rep<=8 then
        icon("Interface\\Icons\\"..(rep<4 and "Ability_DualWield" or rep==4 and "INV_Misc_Note_01" or "Spell_Holy_BlessingOfProtection"))
    end
    if code and not p.hideClassIcon then icon(media.."Class_"..code) end
    if races[race] and not p.hideRaceIcon then icon(media.."Race_"..race) end
    if code and sides[side] and not p.hideFactionIcon and (not p.factionPvpOnly or s.pvpBadge) then
        icon(media.."Faction"..side)
    end
    local badges=table.concat(icons)
    s.headerRightSpace=nil
    if p.headerIconSide=="left" then return badges..name,tag end
    if size>17 or limit>3 or (not code and #icons>0) then
        s.headerRightSpace=math.max(114,(size+3)*limit+(code and 43 or 72))
    end
    return name,badges..tag
end

local appearanceKeys={"nameType","guildRankFormat","keepClassText","guildTint","sameGuildTint","raceTint",
    "levelTint","factionText","factionTint","reactionText","reactionTint","reactionIcon","rankFormat",
    "talentClassColor","talentFormat","hideFactionIcon","hideRaceIcon","hideClassIcon","headerIconSize",
    "headerIconMax","headerIconSide","reverseHeaderIcons","headerIconX","headerIconY","hideDistantTalent",
    "hideTalentIcon","factionPvpOnly","rankMinus","rankTrivial","rankNormal","rankElite","rankWorldboss","rankRare","rankRareelite"}
local function sameStyle(profile,s,rep)
    if profile.badge~=s.combatBadge or profile.reaction~=rep or profile.pvp~=s.pvpBadge
        or profile.restricted~=s.restrictedBadge then return false end
    for i,key in ipairs(appearanceKeys) do if profile[i]~=N.prefs[key] then return false end end
    return true
end
local function rememberStyle(profile,s,rep)
    profile.badge,profile.reaction=s.combatBadge,rep
    profile.pvp,profile.restricted=s.pvpBadge,s.restrictedBadge
    for i,key in ipairs(appearanceKeys) do profile[i]=N.prefs[key] end
end
local function identity(s,level,role,guild,rank,realm,show,self,scope)
    local u=s.unit
    if not s.guid:match("^Player") or not s.body or not s.body[1] then return end
    local flags=N.api.db.unit.player
    local gear=not N.prefs.hideItemLevel and scope
    local mode=scope and scoreMode() or nil
    local allowed=self or remoteAllowed(s,scope)
    if not self then
        local expired=s.cachedUntil and GetTime()>=s.cachedUntil
        if not allowed or expired or not gear then s.levelInfo,s.gearLevel=nil,nil end
        if not allowed or expired or not mode then s.gearScore,s.gearQuality=nil,nil end
        if not allowed or expired or not (gear or mode) then
            s.missingGear,s.gearPending,s.gearWait,s.gearGaveUp=nil,nil,nil,nil
        end
        if not allowed or expired or not show then
            s.specialization,s.talentIcon,s.talentName,s.talentSplit=nil,nil,nil,nil
        end
        if expired then s.cachedUntil=nil end
        if not allowed then
            s.prepared,s.inspectAt,s.inspection,s.inspectSent,s.cachedUntil=nil,nil,nil,nil,nil
        end
    end
    if allowed and (show or gear or mode) and not s.prepared then
        s.prepared=true
        if self then
            inspect(s,false)
        else
            local now=GetTime()
            if recent and now>=recent.expires then recent=nil end
            if recent and recent.guid==s.guid then
                if gear then s.gearLevel,s.levelInfo=recent.level,recent.info end
                if mode and recent.mode==mode then s.gearScore,s.gearQuality,s.scoreMode=recent.score,recent.quality,mode end
                if show then
                    s.specialization,s.talentIcon=recent.spec,recent.icon
                    s.talentName,s.talentSplit=recent.tree,recent.split
                end
                s.cachedUntil=recent.expires
            end
            if NotifyInspect and not s.inspectSent then
                s.inspectAt=math.max(s.started+.24,lockUntil)
                s.inspectable=ask(CanInspect,s.unit)==true
            end
        end
    end
    if s.gearRefresh then
        s.gearRefresh=nil
        if (gear or mode) and allowed and (self or s.missingGear) then
            equippedLevel(s,not self)
            if not self then remember(s) end
        end
    end
    local name,code=ask(UnitClass,u)
    if not str(name) or not str(code) then

        s.profile,s.faceBody,s.headerRightSpace=nil,nil,nil
        return
    end
    local ilvl=gear and s.gearLevel or nil

    local loading=gear and not ilvl and not self
        and (s.gearPending or s.inspection or (s.inspectAt and s.inspectable)) and true or false
    local points=mode and s.scoreMode==mode and s.gearScore or nil
    local spec=show and talentText(s) or nil
    local distant=not self and N.prefs.hideDistantTalent and not inReach(s)
    local reaction=num(ask(UnitReaction,u,"player"))
    local waiting=show and (s.inspectAt or s.inspection) and true or false
    local visible=flags.showRaceName~=false
    local rpName=roleplayName(s)
    local p=s.profile
    if p and p.native==s.body and p.rp==rpName and p.class==code and p.level==level and p.role==role and p.guild==guild and p.rank==rank
        and p.realm==realm and p.hideGuild==N.prefs.hideGuild and p.gear==gear and p.ilvl==ilvl and p.loading==loading
        and p.show==show and p.visible==visible and p.spec==spec and p.waiting==waiting
        and p.mode==mode and p.points==points and p.quality==s.gearQuality and p.noColor==N.prefs.noGearColor
        and p.distant==distant and sameStyle(p,s,reaction) then return end
    local race,token=ask(UnitRace,u)
    local side,faction=ask(UnitFactionGroup,u)
    local first=s.body[1]
    local tag=level and level>0 and styled("Lv."..level,N.prefs.levelTint,level) or first[2]
    local title,right=header(s,rpName or displayName(u,first[1]),tag,code,visible and token,side,reaction)

    local _,family=ask(UnitName,u)
    family=str(family)
    local broken
    if family and #title>#family+1 and title:sub(-#family-1)==" "..family then
        broken=title:sub(1,-#family-2).."\n"..family
    end
    local rows={{title,right,nil,nil,nil,.74,.84,.9,broken=broken}}
    if guild and not N.prefs.hideGuild then
        local same=guild==str(ask(GetGuildInfo,"player")) and (not realm or realm==ask(GetNormalizedRealmName) or realm==ask(GetRealmName))
        local style=N.prefs.guildTint
        if same then style=N.prefs.sameGuildTint end
        local description=styled("<"..guild..">"..(rank and "  "..rank or ""),style,reaction)
        rows[#rows+1]={"|TInterface\\Icons\\INV_Shirt_GuildTabard_01:17:17|t "..description,"",same and .60 or .36,.9,same and .51 or .84}
    end
    local labels={}
    if N.prefs.keepClassText then
        if visible and str(race) then labels[#labels+1]=styled(race,N.prefs.raceTint,code) end
        labels[#labels+1]=name
    end
    if N.prefs.factionText=="show" and str(faction) then labels[#labels+1]=styled(faction,N.prefs.factionTint,side) end
    local standing=reaction and str(_G["FACTION_STANDING_LABEL"..reaction])
    if N.prefs.reactionText=="show" and standing then labels[#labels+1]=styled(standing,N.prefs.reactionTint,reaction) end
    if #labels>0 then rows[#rows+1]={table.concat(labels,"  "),"",.78,.86,.94} end

    local summary=ilvl and gradeText(s,T("아이템 레벨  ","Item level  ")..ilvl)
        or (loading and T("불러오는 중…","Loading…")) or ""
    if show then
        local icon=s.talentIcon or "Interface\\Icons\\Ability_Marksmanship"
        local value=spec or (waiting and T("특성 확인 중","Checking talents") or T("특성 정보 없음","Talents unavailable"))
        if N.prefs.talentClassColor and spec then value=styled(value,"class",code) end
        local portrait=N.prefs.hideTalentIcon and "" or "|T"..icon..":17:17|t "
        rows[#rows+1]={distant and "" or portrait..value,summary,.97,.81,.51,1,.85,.36,fixed=true,gear=gear}
    elseif gear then
        rows[#rows+1]={summary,"",1,.85,.36,fixed=true}
    end
    if mode then
        local score=scoreText(s)
        rows[#rows+1]={score and (scoreLabel(mode).."  "..score) or "","",.9,.9,.9,fixed=true}
    end
    for i=2,#s.body do
        local row=s.body[i]
        local text=row[1]:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
        local matchGuild=guild and (text==guild or text=="<"..guild..">" or text:find("<"..guild.."> ",1,true)==1)
        local matchLevel=level and level>0 and (text:find("^레벨 %d+") or text:find("^Level %d+") or text:find("^Lv%.%d+$"))
        local matchSpec=s.talentName and text==s.talentName.." "..name
        local matchStanding=N.prefs.reactionText and N.prefs.reactionText~="auto" and text==standing
        if row[2]~="" or not (matchGuild or matchLevel or text==name or text==race or text==faction or matchSpec or matchStanding) then
            rows[#rows+1]=row
        end
    end
    s.faceBody=rows
    s.profile={native=s.body,rp=rpName,class=code,level=level,role=role,guild=guild,rank=rank,realm=realm,hideGuild=N.prefs.hideGuild,
        mode=mode,points=points,quality=s.gearQuality,noColor=N.prefs.noGearColor,distant=distant,
        show=show,visible=visible,spec=spec,waiting=waiting,gear=gear,ilvl=ilvl,loading=loading}
    rememberStyle(s.profile,s,reaction)
end
local function plain(text)
    return (text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub("^%s+",""):gsub("%s+$",""))
end

local function npcLine(text,level,rank)
    local line=plain(text)
    if rank and (line==rank or line=="("..rank..")") then return "" end
    if not level then return text end
    local v,tail=line:match("^레벨%s*([%d?]+)(.*)$")
    if not v then v,tail=line:match("^Level%s+([%d?]+)(.*)$") end
    if not v then v,tail=line:match("^Lv%.%s*([%d?]+)(.*)$") end
    if not v then v,tail=line:match("^([%d?]+)%s*레벨(.*)$") end
    if v~=level then return text end
    tail=tail:gsub("^%s+","")
    if rank then
        if tail==rank then return "" end
        tail=tail:gsub("%s*%("..rank.."%)$",""):gsub("^%("..rank.."%)%s*","")
        tail=tail:gsub("^"..rank.."%s+",""):gsub("%s+"..rank.."$","")
    end
    return tail
end
local rankKeys={minus="rankMinus",trivial="rankTrivial",normal="rankNormal",elite="rankElite",
    worldboss="rankWorldboss",rare="rankRare",rareelite="rankRareelite"}
local function rankLabel(classification,rank)
    local style=N.prefs.rankFormat
    if style=="hidden" then return nil end
    local key=rankKeys[classification]
    local custom=key and cleanLabel(N.prefs[key],16)
    if custom then return custom end
    if style=="full" then
        if classification=="minus" then return T("약체","Minor") end
        if classification=="trivial" then return T("하급","Trivial") end
        if classification=="normal" then return T("일반","Normal") end
    elseif style=="short" then
        if classification=="elite" then return "+" end
        if classification=="worldboss" then return T("보스","Boss") end
        if classification=="rareelite" then return T("희귀+","Rare+") end
        if classification=="rare" then return T("희귀","Rare") end
        if classification=="minus" or classification=="trivial" then return "-" end
    end
    return rank
end
local function npcIdentity(s,u,level,family,kind,classification,rank)
    local raw=s.body
    if not raw or not raw[1] then return end
    local side,faction=ask(UnitFactionGroup,u)
    faction=str(faction)
    if not faction then
        if side=="Alliance" then faction=T("얼라이언스","Alliance")
        elseif side=="Horde" then faction=T("호드","Horde") end
    end
    local reaction=num(ask(UnitReaction,u,"player"))
    local standing=reaction and str(_G["FACTION_STANDING_LABEL"..reaction])
    local old=s.npcProfile
    if old and old.raw==raw and old.level==level and old.family==family and old.kind==kind
        and old.classification==classification and old.faction==faction and old.standing==standing
        and sameStyle(old,s,reaction) then return end
    local skull=level==-1 or classification=="worldboss"
    local value=level and level>0 and tostring(level) or (skull and "??" or nil)
    local tag=value and styled("Lv."..value,N.prefs.levelTint,level) or ""
    if skull then tag="|TInterface\\TargetingFrame\\UI-TargetingFrame-Skull:15:15|t "..tag end
    local shownRank=rankLabel(classification,rank)
    if shownRank then tag=tag..(value and "  " or "")..shownRank end
    local title=raw[1]
    local right=tag~="" and npcLine(title[2],value,rank) or ""
    local name,label=header(s,displayName(u,title[1]),tag~="" and tag or npcLine(title[2],value,rank),nil,nil,side,reaction)
    local rows={{name,label,title[3],title[4],title[5],1,.83,.48}}
    if right~="" then rows[#rows+1]={"",right,nil,nil,nil,title[6],title[7],title[8]} end
    local function found(label)
        if not label then return true end
        for i=1,#rows do
            if rows[i][1]:find(label,1,true) or rows[i][2]:find(label,1,true) then return true end
        end
    end
    local function detail(text)
        local display=npcLine(text,value,rank)
        local match=plain(display)
        if faction and match==faction then
            return N.prefs.factionText=="hide" and "" or styled(display,N.prefs.factionTint,side)
        end
        if standing and match==standing then
            return N.prefs.reactionText=="hide" and "" or styled(display,N.prefs.reactionTint,reaction)
        end
        return display
    end
    for i=2,#raw do
        local row=raw[i]
        local left=detail(row[1])
        local other=detail(row[2])
        if left~="" or other~="" then
            if left==row[1] and other==row[2] then rows[#rows+1]=row
            else rows[#rows+1]={left,other,row[3],row[4],row[5],row[6],row[7],row[8]} end
        end
    end
    local info={}
    if not found(kind) then info[#info+1]=kind end
    if family~=kind and not found(family) then info[#info+1]=family end
    if N.prefs.factionText~="hide" and not found(faction) then info[#info+1]=styled(faction,N.prefs.factionTint,side) end
    if N.prefs.reactionText~="hide" and standing~=faction and not found(standing) then
        info[#info+1]=styled(standing,N.prefs.reactionTint,reaction)
    end
    if #info>0 then rows[#rows+1]={table.concat(info,"  "),"",.78,.86,.94} end
    s.faceBody=rows
    s.npcProfile={raw=raw,level=level,family=family,kind=kind,classification=classification,faction=faction,standing=standing}
    rememberStyle(s.npcProfile,s,reaction)
end
function N.coloredUnit(unit,name)
    if not str(name) or not str(unit) then return str(name) end
    local player=ask(UnitIsPlayer,unit)
    if player or (player==nil and (str(ask(UnitGUID,unit)) or ""):match("^Player%-")) then
        local _,key=ask(UnitClass,unit)
        if str(key) then
            local color=classColor(key)
            if color then return tint(name,color) end
        end
    end
    local rep=num(ask(UnitReaction,unit,"player"))
    if rep and rep>=1 and rep<=8 then
        return tint(name,reactionColor(rep))
    end
    return name
end

local function mountSpeed(unit,aura,spell,index)
    local instance=num(N.read(aura,"auraInstanceID"))
    local data=instance and ask(C_TooltipInfo and C_TooltipInfo.GetUnitAuraByAuraInstanceID,unit,instance)
    if not data then data=ask(C_TooltipInfo and C_TooltipInfo.GetUnitAura,unit,index,"HELPFUL") end
    local source=num(N.read(data,"spellID"))
    if source and source~=spell then return end
    local function percent(text)
        if not str(text) then return end
        if not (text:find("속도",1,true) or text:lower():find("speed",1,true)) then return end
        local values={}
        for value in text:gmatch("(%d+)%s*%%") do
            values[#values+1]=value.."%"
            if #values==3 then break end
        end
        if #values>0 then return table.concat(values," / ") end
    end
    local lines=N.read(data,"lines")
    for i=2,10 do
        local line=N.read(lines,i)
        if not line then break end
        local speed=percent(N.read(line,"leftText"))
        if speed then return speed end
    end
    return percent(ask(C_Spell and C_Spell.GetSpellDescription,spell))
end

local function effects(s,unit)
    local pref=N.prefs
    local mode=(pref.hideBuffs and 1 or 0)+(pref.hideDebuffs and 2 or 0)+(pref.ownAuras and 4 or 0)
    if not pref.hideMountSpeed then mode=mode+8 end
    if pref.plainCaster then mode=mode+16 end
    if pref.hideMount then mode=mode+32 end
    local showCaster=not pref.hideCaster and N.api.db.unit.showAuraCaster~=false
    if showCaster then mode=mode+64 end
    if pref.hideStack then mode=mode+128 end

    if s.effects and s.effectUnit==unit and mode==s.effectMode and s.effectPriority==pref.auraPriority then return end
    s.effectUnit,s.effectMode,s.effectPriority=unit,mode,pref.auraPriority
    s.mount=nil
    local rows,others,casters={},nil,{}
    s.effectsClipped=nil
    s.effects=rows
    local lookup=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if not lookup then return end
    for group=1,2 do
        local helpful=group==(pref.auraPriority=="buff" and 1 or 2)
        local skip=(helpful and pref.hideBuffs) or (not helpful and pref.hideDebuffs)
        for i=1,skip and 0 or 255 do
            local aura=ask(lookup,unit,i,helpful and "HELPFUL" or "HARMFUL")
            if not aura then break end
            if i==255 then s.effectsClipped=true end
            local icon=num(N.read(aura,"icon"))
            local name=str(N.read(aura,"name"))
            local source=str(N.read(aura,"sourceUnit"))
            local mine=N.read(aura,"isFromPlayerOrPlayerPet")==true or source=="player" or source=="pet"
                or source=="vehicle" or (source and pref.auraPriority=="own" and own(source))
            if icon and icon>0 and name and (not pref.ownAuras or mine or (source and own(source))) then
                local count=not pref.hideStack and num(N.read(aura,"applications")) or nil
                local endAt=num(N.read(aura,"expirationTime"))
                local id=num(N.read(aura,"spellId"))
                if helpful and id and not pref.hideMount and not s.mount and C_MountJournal and C_MountJournal.GetMountFromSpell and not N.combat() then
                    local key=num(ask(C_MountJournal.GetMountFromSpell,id))
                    if key and key>0 then
                        local title,_,art,_,_,_,_,_,_,_,collected=ask(C_MountJournal.GetMountInfoByID,key)
                        local _,lore,where=ask(C_MountJournal.GetMountInfoExtraByID,key)
                        s.mount={id=key,spell=id,name=str(title) or name,icon=num(art) or icon,owned=collected,
                            source=str(where),lore=str(lore),speed=not pref.hideMountSpeed and mountSpeed(unit,aura,id,i) or nil}
                    end
                end
                local dest=rows
                if showCaster and source and casters[source]==nil then
                    local from=N.playerName(source)
                    casters[source]=(pref.plainCaster and from or N.coloredUnit(source,from)) or false
                end
                if pref.auraPriority=="own" and not mine then others=others or {};dest=others end
                dest[#dest+1]={icon=icon,name=name,buff=helpful,count=count,finish=endAt,
                    duration=num(N.read(aura,"duration")),spell=id,dispel=str(N.read(aura,"dispelName")),
                    caster=source and casters[source] or nil}
            end
        end
    end
    if others then for i=1,#others do rows[#rows+1]=others[i] end end
end
local function ownerLabel(body,original,companion)
    if type(body)~="table" then return end
    local found,friend,level
    for i=2,math.min(#body,10) do
        local text=str(N.read(body[i],1))
        if text then
            local value=plain(text):gsub("^<([^<>]+)>$","%1")
            local name=value:match("^(.+)의 애완동물$") or value:match("^(.+)의 친구$") or value:match("^(.+)'s Companion$")
            if name then friend=true end
            if not name and not companion then
                name=value:match("^(.+)의 소환수$") or value:match("^(.+)의 야수$") or value:match("^(.+)의 하수인$")
                    or value:match("^(.+)'s Pet$") or value:match("^(.+)'s Minion$")
            end
            name=name or value:match("^주인%s*:%s*(.+)$") or value:match("^Owner%s*:%s*(.+)$")
            if name then
                local label=cleanLabel(name,32)
                if not label or label==original or label==UNKNOWN or label==UNKNOWNOBJECT
                    or label==RETRIEVING_ITEM_INFO or label==SEARCHING_FOR_ITEMS or (found and found~=label) then return end
                found=label
            elseif companion and (value:match("^%d+%s*레벨%s+.+애완동물$") or value:match("^Pet Level %d+")) then
                level=true
            end
        end
    end
    return found,found and friend and level
end
local function companionPacket(s)
    if s.dungeonHover or not s.tip then return false end
    if s.petPacketBody==s.body and s.petPacketUnit==s.unit then return s.petCompanionPacket end
    s.petPacketBody,s.petPacketUnit,s.petCompanionPacket=s.body,s.unit,false
    local companion=Enum and Enum.TooltipDataType and Enum.TooltipDataType.CompanionPet
    if companion then
        local data=ask(s.tip.GetPrimaryTooltipData,s.tip)
        if num(N.read(data,"type"))==companion and str(N.read(data,"guid"))==s.guid then
            s.petCompanionPacket=true
            return true
        end
    end

    if not UnitIsBattlePetCompanion and s.body and s.body[1] then
        local _,paired=ownerLabel(s.body,s.body[1][1],true)
        s.petCompanionPacket=paired==true
    end
    return s.petCompanionPacket
end
local function petKind(s)
    if not s or (s.kind and s.kind~="unit") or not str(s.unit) or not str(s.guid) then return false end
    local u=s.unit
    if s.guid:match("^Pet%-") or u=="pet" or u:match("^partypet%d+$") or u:match("^raidpet%d+$") then return true end
    local battle=s.guid:match("^BattlePet%-")
    if not battle and not s.guid:match("^Creature%-") then return false end

    if ask(UnitIsUnit,"pet",u)==true then return true end
    if ask(UnitIsWildBattlePet,u)==true then return true,true end
    if s.companionGUID==s.guid or ask(UnitIsBattlePetCompanion,u)==true or companionPacket(s) then return true,true,true end
    if battle or ask(UnitIsBattlePet,u)==true then return true,true end
    return false
end
function N.isPetUnit(s)
    return (petKind(s))
end

local function petIdentity(s,u,level,family)
    local body=s.body
    if not body or not body[1] then return end
    local rep=num(ask(UnitReaction,u,"player"))
    local old=s.petProfile
    if old and old.body==body and old.level==level and old.family==family and sameStyle(old,s,rep) then return end
    local tag=level and level>0 and styled("Lv."..level,N.prefs.levelTint,level) or ""
    local original=plain(body[1][1])
    if family and #family<=15 and not original:find(family,1,true) then
        tag=tag..(tag~="" and "  " or "")..family
    end
    local title,right=header(s,displayName(u,original),tag,nil,nil,nil,rep)
    s.faceBody={{title,right,nil,nil,nil,.74,.84,.9}}
    s.petProfile={body=body,level=level,family=family}
    rememberStyle(s.petProfile,s,rep)
    s.petOwnerText=ownerLabel(body,original,false)
end
local function companionLabel(s)
    local body=s.body
    local title=str(N.read(N.read(body,1),1))
    if body==s.companionBody and title==s.companionTitle and s.faceBody then return end
    local name=cleanLabel(title,64) or cleanLabel(ask(UnitName,s.unit),64)
    s.companionBody,s.companionTitle=body,title
    s.faceBody={{name or "",""}}
    s.petOwnerText=name and ownerLabel(body,name,true) or nil
end

local function readVital(s,fn,u)
    if not N.prefs.restrictedIcon or not issecretvalue then return num(ask(fn,u)) end
    if not fn then return end
    local ok,value=pcall(fn,u)
    if not ok then return end
    if issecretvalue(value) then s.restrictedBadge=true;return end
    return num(value)
end
local function situation(s,u,add,level)
    local power,token,current,limit
    if not N.prefs.hidePower then
        power,token=ask(UnitPowerType,u)
        current,limit=readVital(s,UnitPower,u),readVital(s,UnitPowerMax,u)
    end
    s.resource,s.ratio=nil,nil
    local key=str(token)
    s.resourceName=key and str(_G[key]) or T("자원","Power")
    s.powerType=num(power)
    s.noPowerPool=limit and limit<=0 or nil
    if current and limit and limit>0 then
        s.resource=current.." / "..limit
        s.ratio=math.max(0,math.min(current/limit,1))
        add(s.resourceName,s.resource,0)
    end
    local mark=not N.prefs.hideRaidIcon and num(ask(GetRaidTargetIndex,u))
    local engaged=ask(UnitAffectingCombat,u)==true
    s.combatBadge=N.prefs.combatIcon and engaged or false
    s.pvpBadge=N.prefs.factionPvpOnly and (ask(UnitIsPVP,u)==true or ask(UnitIsPVPFreeForAll,u)==true) or false
    local status
    if ask(UnitIsConnected,u)==false then status=T("오프라인","Offline")
    elseif ask(UnitIsDeadOrGhost,u) then status=T("사망","Dead")
    elseif ask(UnitIsAFK,u) then status=T("자리 비움","AFK")
    elseif ask(UnitIsDND,u) then status=T("다른 용무","DND")
    elseif engaged then status=T("전투 중","Combat")
    elseif ask(UnitIsPVPFreeForAll,u) then status=T("자유 전투","FFA")
    elseif ask(UnitIsPVP,u) then status="PvP" end
    if mark and mark>=1 and mark<=8 then status="|TInterface\\TargetingFrame\\UI-RaidTargetingIcon_"..mark..":16:16|t "..(status or "") end
    s.status=not N.prefs.hideStatus and status or nil
    if s.status then add(T("상태","Status"),s.status,0) end
    local family=str(ask(UnitCreatureFamily,u))
    local kind=str(ask(UnitCreatureType,u))
    if family or kind then add(T("종류","Type"),family or kind,0) end
    local rank=str(ask(UnitClassification,u))
    local rare=rank=="rareelite" and T("희귀 정예","Rare elite") or rank=="rare" and T("희귀","Rare")
        or rank=="elite" and T("정예","Elite") or rank=="worldboss" and T("우두머리","Boss")
    local npc=s.guid:match("^Creature%-") or s.guid:match("^Vehicle%-")
    if s.petUnit then petIdentity(s,u,level,family)
    elseif npc then npcIdentity(s,u,level,family,kind,rank,rare) end
    local shownRank=rankLabel(rank,rare)
    if shownRank and (npc or rare) then add(T("등급","Rank"),shownRank,(npc or s.petUnit) and 0 or 52) end
    effects(s,u)
    local mount=s.mount
    if mount then
        local icon=N.prefs.hideMountIcon and "" or "|T"..mount.icon..":15:15|t "
        local name=N.prefs.hideMountName and "" or mount.name
        local text=icon..name..(mount.speed and (name~="" and " ("..mount.speed..")" or mount.speed) or "")
        if text~="" then add(T("탈것","Mount"),text,48) end
        if s.detail then
            add(T("탈것 ID","Mount ID"),mount.id,0)
            if not N.prefs.hideOwned and type(mount.owned)=="boolean" then
                add(T("내 수집품","My collection"),mount.owned and T("보유","Known") or T("미보유","Missing"),0)
            end
            if not N.prefs.hideSource and (not N.prefs.mountMissingOnly or mount.owned==false) then
                add(T("탈것 획득처","Mount source"),mount.source,0)
            end
            if not N.prefs.hideMountLore then add(T("탈것 설명","Mount lore"),mount.lore,0) end
        end
    end
    if not s.detail then
    else
        for i,a in ipairs(s.effects) do
            local count=not N.prefs.hideStack and a.count and a.count>1 and (" ×"..a.count) or ""
            local label="|T"..a.icon..":15:15|t "..a.name..count
            local from=a.caster and not N.prefs.hideCaster and N.api.db.unit.showAuraCaster~=false and "  "..a.caster or ""
            local left=a.finish and a.finish>0 and ("  "..math.max(0,math.ceil(a.finish-GetTime()))..T("초","s")) or ""
            add(label,(a.buff and T("버프","Buff") or T("약화","Debuff"))..(a.dispel and (" · "..a.dispel) or "")..left..from..(a.spell and ("  #"..a.spell) or ""),0)
        end
    end
end

local function companions(s,u,add)
    local pet=s.petUnit
    local watchers=not N.prefs.hideTargetedBy and type(GetNumGroupMembers)=="function" and type(UnitIsUnit)=="function"
    if not pet and not watchers then
        if s.watched then s.groupTime,s.watched,s.watchCount,s.watchNames=nil,nil,nil,nil end
        return
    end
    local now=GetTime()
    local detail=s.detail==true
    local combat=N.combat()
    if not s.groupTime or s.groupTime<=now or watchers~=s.watched or u~=s.groupUnit
        or detail~=s.groupDetail or combat~=s.groupCombat then
        s.groupUnit,s.groupDetail,s.groupCombat=u,detail,combat
        s.groupTime,s.watched=now+.5,watchers
        local names
        local count=0
        local owner=pet and (u=="pet" or ask(UnitIsUnit,"pet",u)) and "player" or nil
        if pet and not owner and (u:match("^partypet%d+$") or u:match("^raidpet%d+$")) then
            owner=u:gsub("pet","")
        end
        local raid=ask(IsInRaid)
        local n=math.min(40,num(ask(GetNumGroupMembers)) or 0)
        for i=1,raid and n or math.min(4,n-1) do
            local party=(raid and "raid" or "party")..i
            if pet and not owner and ask(UnitIsUnit,(raid and "raidpet" or "partypet")..i,u) then owner=party end
            if watchers and ask(UnitIsUnit,party.."target",u)==true and ask(UnitIsUnit,"player",party)==false then
                count=count+1
                if detail or count<=2 then
                    local name
                    if detail then name=N.playerName(party) else name=str(ask(UnitName,party)) end
                    if name then
                        names=names or {}
                        names[#names+1]=N.coloredUnit(party,name)
                    end
                end
            end
            if owner and not watchers then break end
        end
        s.ownerName=owner and N.playerName(owner)
        s.watchCount=count
        s.watchNames=names and table.concat(names,", ") or nil
    end
    if pet then add(T("주인","Owner"),s.ownerName or s.petOwnerText,62) end
    if watchers and s.watchCount and s.watchCount>0 then
        local label=T("선택한 파티원","Targeted by")
        if s.watchNames then label=label.." ("..s.watchCount..")" end
        add(label,s.watchNames or tostring(s.watchCount),46)
    end
end

local function groupDistance(s,u,add)
    if not UnitDistanceSquared or not IsInInstance or N.combat() or N.sceneInstance(s) then
        s.distanceUntil,s.distanceText=nil,nil
        return
    end
    local now=GetTime()
    if s.distanceUnit~=u or not s.distanceUntil or now>=s.distanceUntil then
        s.distanceUnit,s.distanceUntil,s.distanceText=u,now+.5,nil
        if ask(IsInInstance)~=false or not (ask(UnitInParty,u)==true or num(ask(UnitInRaid,u))) then return end
        local squared,checked=ask(UnitDistanceSquared,u)
        if checked==true and num(squared) and squared>=1 then
            s.distanceText=math.floor(math.sqrt(squared)+.5)..T("미터"," yd")
        end
    end
    if s.distanceText then add(T("거리","Distance"),s.distanceText,44) end
end
local function location(s,u,add)
    if N.combat() or not C_Map then return end
    local now=GetTime()
    if not s.mapTime or now>=s.mapTime then
        s.mapTime=now+1
        local map=num(ask(C_Map.GetBestMapForUnit,u))
        local zone=map and str(N.read(ask(C_Map.GetMapInfo,map),"name"))
        if not zone and own(u) then zone=str(ask(GetRealZoneText)) end
        s.region=zone
        if zone and map then
            local pos=ask(C_Map.GetPlayerMapPosition,map,u)
            local x,y=num(N.read(pos,"x")),num(N.read(pos,"y"))
            if x and y and x>=0 and y>=0 and x<=1 and y<=1 and x+y>0 then
                s.region=string.format("%s  %.1f, %.1f",zone,x*100,y*100)
            end
        end
    end
    add(T("위치","Location"),s.region,0)
end
local function roleName(role)
    if role=="TANK" then return T("방어","Tank") end
    if role=="HEALER" then return T("치유","Heal") end
    if role=="DAMAGER" then return T("공격","DPS") end
end

function N.castEvent(s,event,guid)
    if s.companionOnly or N.prefs.hideCast or ask(UnitGUID,s.unit)~=s.guid then return end
    local key=str(guid) or num(guid)
    if event=="UNIT_SPELLCAST_START" or event=="UNIT_SPELLCAST_CHANNEL_START" or event=="UNIT_SPELLCAST_EMPOWER_START" then
        s.castKey,s.castName,s.castResult,s.castEnded,s.channelOK=key,nil,nil,nil,nil
        return
    end
    if not s.castName or (s.castKey and key~=s.castKey) or (s.castEnded and GetTime()>=s.castEnded) then return end
    if event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_FAILED_QUIET" or event=="UNIT_SPELLCAST_INTERRUPTED" then
        s.castResult="failed"
    elseif event=="UNIT_SPELLCAST_SUCCEEDED" and s.castResult~="failed" then
        if s.isChannel and not s.castEnded then s.channelOK=true;return end
        s.castResult="success"
    elseif event=="UNIT_SPELLCAST_STOP" or event=="UNIT_SPELLCAST_CHANNEL_STOP" or event=="UNIT_SPELLCAST_EMPOWER_STOP" then
        if s.isChannel and s.channelOK and not s.castResult and s.channelEnd and GetTime()+.08>=s.channelEnd then
            s.castResult="success"
        end
    else return end
    s.castEnded=GetTime()+.35
end
local function castInfo(s,u,add)
    s.castState,s.castProgress=nil,nil
    local now=GetTime()
    if N.prefs.hideCast or (s.castEnded and now>=s.castEnded) then
        s.castKey,s.castName,s.castResult,s.castEnded,s.channelOK=nil,nil,nil,nil,nil
        if N.prefs.hideCast then return end
    end
    local cast,_,icon,start,finish,_,key=ask(UnitCastingInfo,u)
    local channel=not str(cast)
    local empowered
    if channel then
        cast,_,icon,start,finish,_,_,_,empowered=ask(UnitChannelInfo,u)
        key=nil
    end
    cast,start,finish=str(cast),num(start),num(finish)
    if cast then
        s.channelEnd=channel and finish and finish*.001 or nil
        if cast~=s.castName or channel~=s.isChannel or (key and s.castKey and key~=s.castKey) then
            s.castEnded,s.castResult,s.channelOK=nil,nil,nil
        end
        s.castKey,s.castName,s.isChannel=str(key) or num(key) or s.castKey,cast,channel
    end
    if s.castResult then
        s.castState,s.castProgress=s.castResult,1
        add(s.castResult=="success" and T("시전 완료","Succeeded") or T("시전 실패","Failed"),s.castName,99)
    elseif cast then
        s.castState=empowered and "charging" or channel and "channel" or "cast"
        if start and finish and finish>start then
            local f=math.min(1,math.max(0,(now*1000-start)/(finish-start)))
            s.castProgress=channel and not empowered and (1-f) or f
        end
        add(empowered and T("충전 중","Charging") or channel and T("정신 집중","Channel") or T("시전 중","Casting"),(num(icon) and ("|T"..icon..":16:16|t ") or "")..cast,99)
        if s.detail and finish then add(T("남은 시전","Remaining cast"),string.format("%.1f",math.max(0,finish*.001-now))..T("초","s"),0) end
    elseif not s.castEnded then
        s.castName,s.castKey,s.channelOK=nil,nil,nil
    end
end
function N.unitInfo(s,add)
    local u=s.unit
    if str(ask(UnitGUID,u))~=s.guid then return end
    local pet,battle,companion=petKind(s)
    s.petUnit,s.restrictedBadge=pet,false
    if s.companionOnly~=companion then

        s.companionOnly,s.companionGUID=companion,companion and s.guid or nil
        s.plan,s.figure,s.live,s.faceBody,s.petProfile,s.npcProfile=nil,nil,nil,nil,nil,nil
        s.companionBody,s.companionTitle,s.petOwnerText,s.ownerName=nil,nil,nil,nil
        s.groupTime,s.watchCount,s.watchNames,s.speedText=nil,nil,nil,nil
        s.vital,s.healthString,s.resource,s.ratio,s.powerType,s.noPowerPool=nil,nil,nil,nil,nil,nil
        s.castState,s.castName,s.castKey,s.castProgress,s.castEnded,s.castResult=nil,nil,nil,nil,nil,nil
        s.effects,s.effectList,s.mount,s.status=nil,nil,nil,nil
    end
    if companion then
        companionLabel(s)
        return
    end
    local lvl=num(ask(battle and UnitBattlePetLevel or UnitLevel,u))
    local hp,cap
    if not N.prefs.hideHealth then hp,cap=readVital(s,UnitHealth,u),readVital(s,UnitHealthMax,u) end
    situation(s,u,add,lvl)
    local token=u.."target"
    local target=not N.prefs.hideUnitTarget and N.playerName(token)
    if target and own(token) and N.prefs.targetYouText~="name" then
        local me=cleanLabel(N.prefs.targetYouLabel,16) or T("나","You")
        target=me..(N.prefs.targetYouText=="you" and "" or ("  "..target))
    end
    local role=str(ask(UnitGroupRolesAssigned,u))
    local roleText=roleName(role)
    local player=s.guid:match("^Player%-")
    local guild,rank,rankIndex,guildRealm

    local self=player and own(u)
    local scope=player and (self or inScope(u))
    local show=scope and wantsTraits()
    if player then
        guild,rank,rankIndex,guildRealm=ask(GetGuildInfo,u)
        rank=rankText(str(rank),num(rankIndex))
        identity(s,lvl,role,str(guild),str(rank),str(guildRealm),show,self,scope)
    end
    local label=roleText and badge(roleIcons[role])..roleText or T("대상","Target")
    if lvl and lvl>0 and not s.faceBody and not (s.body and s.body[2]) then label=label.."  Lv."..lvl end

    if not N.prefs.hideUnitTarget then
        local shown=target and N.coloredUnit(token,target)
        if not shown then
            shown=ask(UnitExists,token)==false and T("대상 없음","No target") or T("확인 불가","Unknown")
        end
        add(label,shown,58)
    end
    companions(s,u,add)
    if s.restrictedBadge then add(T("수치","Values"),T("표시 제한","Restricted"),0) end
    if hp and cap and cap>0 then
        s.vital=math.min(1,math.max(0,hp/cap))
        s.healthString=hp.." / "..cap
        add(T("생명력","Health"),s.healthString,0)
    else s.vital=nil;s.healthString=nil end
    castInfo(s,u,add)
    local tank,_,pct=ask(UnitDetailedThreatSituation,"player",u)
    if num(pct) then add(tank and T("방어 중","Tanking") or T("위협","Threat"),math.floor(pct).."%",53) end
    local speed=num(ask(GetUnitSpeed,u))
    local movement=speed and math.floor(speed*100/7+.5).."%" or nil
    s.speedText=N.prefs.showSpeed and movement or nil
    if movement then add(T("이동 속도","Speed"),movement,s.speedText and 54 or 0) end
    if not N.prefs.hideGuild then
        add(T("길드","Guild"),str(guild),0)
        add(T("길드 계급","Guild rank"),str(rank),0)
        if not N.prefs.hideGuildRealm then add(T("길드 서버","Guild realm"),str(guildRealm),0) end
    end
    if show then add(T("특성","Talents"),talentText(s),0) end
    if scope and not N.prefs.hideItemLevel then
        add(T("평균 아이템 레벨","Average item level"),s.levelInfo,0)
    end
    if scope and s.gearScore then
        add(scoreLabel(s.scoreMode),scoreText(s),0)
    end
    add(T("이름","Name"),N.playerName(u),0)
    if player and not self then groupDistance(s,u,add) end
    if s.detail then
        local className,class=ask(UnitClass,u)
        add(T("직업","Class"),str(className) or str(class),0)
        if N.api.db.unit.player.showRaceName~=false then add(T("종족","Race"),styled(str(ask(UnitRace,u)),N.prefs.raceTint,class),0) end
        add(T("역할","Role"),roleText,0)
        if ask(UnitIsGroupLeader,u) then add(T("그룹","Group"),T("파티장","Leader"),0)
        elseif ask(UnitIsGroupAssistant,u) then add(T("그룹","Group"),T("부공대장","Assistant"),0) end
        local _,realm=ask(UnitFullName,u)
        add(T("서버","Realm"),str(realm),0)
        local gender=not N.prefs.hideGender and num(ask(UnitSex,u))
        if gender==2 or gender==3 then add(T("성별","Gender"),gender==2 and T("남성","Male") or T("여성","Female"),0) end
        local reaction=num(ask(UnitReaction,u,"player"))
        if reaction and N.prefs.reactionText~="hide" then
            add(T("관계","Reaction"),styled(str(_G["FACTION_STANDING_LABEL"..reaction]),N.prefs.reactionTint,reaction),0)
        end
        location(s,u,add)
    end
end
