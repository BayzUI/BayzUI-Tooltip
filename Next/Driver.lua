local _,N=...
local ask,str,num=N.ask,N.str,N.num
local root=CreateFrame("Frame")
local pump=CreateFrame("Frame")
pump:Hide()
N.pump=pump
N.bagRev=N.bagRev or 0
N.itemInfoRev=N.itemInfoRev or 0
local tip=GameTooltip
local queuedNPC,waitingNPC,nameDeadline
local chat=setmetatable({},{__mode="k"})
local function writable(frame)
    return type(N.public(frame))=="table" and (not frame.IsForbidden or ask(frame.IsForbidden,frame)==false)
        and (not frame.IsProtected or ask(frame.IsProtected,frame)==false)
end
local function mutable()
    return writable(tip)
end

local styled,retryStyle,awaitOpacity,resetSurfaces

local unitFill,nativeContext
local function liveUnitKind(code,getter)
    local types=Enum and Enum.TooltipDataType
    if not code then return getter=="GetUnit" or unitFill end
    if not types or (not getter and not unitFill) then return end
    return code==types.Unit or ((code==types.BattlePet or code==types.CompanionPet)
        and (getter=="GetWorldCursor" or getter=="GetUnit"))
end
local function unstyle()
    retryStyle,awaitOpacity,nativeContext=nil,nil,nil
    if styled then
        styled=nil
        if N.unskinSurface then N.unskinSurface(tip) end
    end
end
local function decorate()
    if not N.skinSurface or not N.prefs or N.prefs.disabled or not mutable()
        or ask(tip.IsShown,tip)~=true or not N.linesEnabled() or N.opacity then return end
    if ask(tip.GetAlpha,tip)~=1 then retryStyle,awaitOpacity=true,true;return end
    awaitOpacity=nil

    local info=ask(tip.GetPrimaryTooltipInfo,tip)
    local getter=str(N.read(info,"getterName"))
    local code=num(N.read(ask(tip.GetPrimaryTooltipData,tip),"type"))
    local isUnit=liveUnitKind(code,getter)==true

    local token=isUnit and getter=="GetUnit" and str(N.read(N.read(info,"getterArgs"),1)) or nil
    local types=Enum and Enum.TooltipDataType
    local kind=isUnit and "unit"
    if not kind and code and getter and types then
        kind=code==types.Item and "item" or code==types.Spell and "spell"
            or code==types.UnitAura and "aura" or code==types.PetAction and "petaction"
    end

    local owner=ask(tip.GetOwner,tip)
    kind=kind or "text"
    if not nativeContext or nativeContext.kind~=kind or nativeContext.owner~=owner or nativeContext.getter~=getter then
        nativeContext={kind=kind,getter=getter,owner=owner,plain=not getter}
    end
    nativeContext.spread,nativeContext.lift=0,0
    if isUnit and N.surfaceRoom then nativeContext.spread,nativeContext.lift=N.surfaceRoom(tip,getter,token) end
    N.nativeCursor(tip,nativeContext)

    styled=N.skinSurface(tip,isUnit,getter,token) or nil
    retryStyle=not styled
end
local function release()

    if N.opacity and mutable() then
        if ask(tip.GetAlpha,tip)==0 then pcall(tip.SetAlpha,tip,N.opacity) end
        N.opacity=nil
    end
end

local function bagEnd(s,reason)
    if not s or not s.bagView then return end
    local duration=math.floor((GetTime()-s.started)*1000+.5)
    local draws=N.api.metrics.paints-(s.initialDraws or N.api.metrics.paints)
    N.lastBag=string.format("%d   %dms   %s   %s %d",s.id or 0,duration,reason or "reset",N.text("그리기","draws"),draws)
end
function N.abort(reason)
    queuedNPC,waitingNPC,nameDeadline=nil,nil,nil
    if N.invalidateAuctionScope then N.invalidateAuctionScope() end
    local s=N.active
    bagEnd(s,reason)
    if s and N.purgeGuildNotes then N.purgeGuildNotes(s) end
    N.active=nil
    N.clearing,N.dirty,N.changed,N.providers=nil,nil,nil,nil
    pump:Hide()
    release()
    if N.prefs and N.prefs.disabled then
        unstyle()
        if resetSurfaces then resetSurfaces() end
    end
    if N.card then N.card:Hide() end
    if s then N.releaseFigure();N.closeSide(s) end
end
local function native()
    if N.active then N.api.metrics.fallback=N.api.metrics.fallback+1 end
    N.abort("fallback")
    decorate()
end
local function unsupported()
    if not mutable() or not tip.SetAlpha then return true end
    local embedded=tip.ItemTooltip or tip.embeddedItemTooltip
    if embedded and ask(embedded.IsShown,embedded) then return true end
    if issecretvalue and issecretvalue(tip.hasMoney) then return true end
    if tip.hasMoney and tip.hasMoney~=0 then

        local s=N.active
        if not s or s.getter~="GetBagItem" then return true end
        if not s.sale then
            local amount=num(s.sell)
            if not amount then
                local _,_,_,_,_,_,_,_,_,_,v=ask(_G.BayzUICatalogV1 and _G.BayzUICatalogV1.info,s.link or s.id)
                amount=num(v)
            end
            if not amount then
                local _,_,_,_,_,_,_,_,_,_,v=ask(C_Item and C_Item.GetItemInfo or GetItemInfo,s.link or s.id)
                amount=num(v)
            end
            if not amount or amount<=0 then return true end
            s.sale=true;N.dirty=true
        end
    elseif N.active and N.active.sale then
        N.active.sale=nil;N.dirty=true
    end
    return false
end
local function valid(s)
    if s.dungeonHover then
        return not N.prefs.disabled and N.linesEnabled() and mutable() and ask(tip.IsShown,tip)==false
            and str(ask(UnitGUID,"mouseover"))==s.guid
    end
    if unsupported() or ask(tip.GetOwner,tip)~=(s.worldOwner or s.owner) then return false end
    if ask(s.owner.IsForbidden,s.owner) or (s.owner.IsShown and ask(s.owner.IsShown,s.owner)==false) then return false end
    if s.unit and s.guid~=str(ask(UnitGUID,s.unit)) then return false end
    if s.kind=="aura" and s.guid and str(ask(UnitGUID,s.arg1))~=s.guid then return false end
    return true
end
local function claim(s)
    if s.dungeonHover then
        s.claimed=true
        return true
    end
    local alpha=num(ask(tip.GetAlpha,tip))
    if not N.opacity then
        if alpha~=1 then return false end
        N.opacity=alpha
    end
    if alpha~=0 and not pcall(tip.SetAlpha,tip,0) then return false end
    if ask(tip.GetAlpha,tip)~=0 then return false end
    unstyle()
    s.claimed=true
    return true
end

local function matches(mode,s)
    if not mode then return false end
    local kind=s.unitText and "unit" or s.kind
    if mode=="all" or mode==kind or mode==N.contextSource(s) then return true end
    if mode=="spell" then return kind=="aura" or kind=="petaction" or kind=="spellcell" end
    if mode=="item" then return kind=="toy" or kind=="equipmentset" end
    if mode=="actionBar" then

        return s.getter=="GetAction" or s.getter=="GetPetAction" or s.kind=="petaction"
    end

    local world=s.getter=="GetWorldCursor" or s.owner==UIParent or s.owner==WorldFrame
    if kind=="unit" then return mode==(world and "worldUnit" or "frameUnit") end
    return mode==(world and "worldTip" or "frameTip")
end
local function selected(flags,s)
    if not flags then return false end
    local kind=s.unitText and "unit" or s.kind
    if flags.all or flags[kind] or flags[N.contextSource(s)] then return true end
    if flags.spell and (kind=="aura" or kind=="petaction" or kind=="spellcell") then return true end
    if flags.item and (kind=="toy" or kind=="equipmentset") then return true end
    return flags[N.contextFamily(s)]==true
end

local watchModes,watchingModes
local function updateScene(s,now)
    local p=N.prefs
    local rows,flags=p.anchors,p.hiddenTypes
    if s.sceneDue and now<s.sceneDue and s.flightOnly==p.airborneOnly
        and s.sceneRows==rows and s.sceneFlags==flags then return end
    local special=(rows.challenge or rows.challengeCombat or rows.skyriding or
        flags.challenge or flags.challengeCombat or flags.skyriding) and true or false
    if N.monitoring and special~=watchingModes then watchModes(special) end
    local fighting,inside=N.sceneCombat(),N.sceneInstance()
    local key=fighting and "challengeCombat" or "challenge"
    local challenge=special and (N.sceneApplies(s,rows[key]) or selected(flags[key],s)) and N.challengeActive() or false
    local flight=special and (N.sceneApplies(s,rows.skyriding) or selected(flags.skyriding,s)) and N.skyridingActive() or false
    if s.sceneDue and (s.sceneCombat~=fighting or s.sceneInstance~=inside
        or s.challengeNow~=challenge or s.flightNow~=flight) then N.dirty=true end

    local recheck=special or rows.combat or rows.instance or rows.instanceCombat
        or flags.combat or flags.instance or flags.instanceCombat
        or p.hideInCombat or p.hideInInstance or p.hideInInstanceCombat
    s.sceneDue,s.flightOnly=recheck and now+.125 or math.huge,p.airborneOnly
    s.sceneCombat,s.sceneInstance,s.specialModes=fighting,inside,special
    s.challengeNow,s.flightNow=challenge,flight
    s.sceneRows,s.sceneFlags=rows,flags
end
local padOffline=false
local function padReveal(key,s)
    local pad=C_GamePad
    if not pad or padOffline or not pad.ButtonBindingToIndex or not pad.GetDeviceMappedState then return false end
    local now=GetTime()
    if s and s.padKey==key and s.padUntil and now<s.padUntil then return s.padDown end
    local down=false
    if ask(pad.IsEnabled)~=false then
        local index=num(ask(pad.ButtonBindingToIndex,key))
        if index then
            local device=num(ask(pad.GetActiveDeviceID))
            local state=ask(pad.GetDeviceMappedState,device)
            local buttons=N.read(state,"buttons")

            if N.read(buttons,0)==nil and ask(pad.ButtonBindingToIndex,"PAD1")==0 then index=index+1 end
            down=N.read(buttons,index)==true
        end
    end
    if s then s.padKey,s.padUntil,s.padDown=key,now+.025,down end
    return down
end
function N.revealPressed(s)
    local key=N.prefs.revealKey or "shift"
    if key=="shift" then return ask(IsShiftKeyDown)==true end
    if key=="ctrl" then return ask(IsControlKeyDown)==true end
    return key~="none" and padReveal(key,s)
end
local function wantsHidden(s)
    local p=N.prefs
    local types=p.hiddenTypes
    local off=matches(p.hideAlways,s) or selected(types.normal,s)
        or (s.challengeNow and selected(types[s.sceneCombat and "challengeCombat" or "challenge"],s))
        or (s.flightNow and selected(types.skyriding,s))
        or ((matches(p.hideInCombat,s) or selected(types.combat,s)) and N.sceneCombat(s))
        or ((matches(p.hideInInstance,s) or selected(types.instance,s)
            or ((matches(p.hideInInstanceCombat,s) or selected(types.instanceCombat,s)) and N.sceneCombat(s)))
            and N.sceneInstance(s))
    local reveal=off and N.revealPressed(s)
    s.padReveal=reveal and p.revealKey and p.revealKey:sub(1,3)=="PAD"
    return off and not reveal
end
local function hiddenByContext(s)
    if wantsHidden(s) then
        if not s.filtered then
            if N.purgeGuildNotes then N.purgeGuildNotes(s) end
            if s.kind=="unit" then N.pauseInspection(s) end
            N.releaseFigure()
            if N.card then N.card:Hide() end
            N.closeSide(s)
            s.filtered=true
            s.pollAt,s.providerJob,s.providerRows,s.slots,s.answers=nil,nil,nil,nil,nil
        end
        return true
    elseif s.filtered then
        s.filtered=nil
        s.equipment=true

        if not s.measured then s.revealed=GetTime() end
    end
end

local function waitingForCursor(s)
    if s.mx then return false end
    local rule=N.anchorRule(s)
    local mode=rule and rule.position or s.opts.position
    if mode~="cursor" and not (s.dungeonHover and mode=="game") then return false end
    local x,y=ask(GetCursorPosition)
    return not num(x) or not num(y)
end
local function display(s,readBody,compare)
    if N.active~=s then return end
    if not valid(s) then native();return end
    if not s.dungeonHover and not tip:IsShown() then return end
    if not s.dungeonHover and (readBody or not s.body) then
        local result=N.capture(s)
        if result=="native" then native();return end
        if result=="wait" and not s.body then

            release()
            if not styled and not retryStyle then decorate() end
            if N.card and N.card:IsShown() then N.card:Hide() end
            if s.incoming or s.incomingOther then N.closeSide(s) end
            return
        end
    end
    if hiddenByContext(s) then
        if not claim(s) then native();return end
        if s.kind=="item" then N.attachShopping(s) end
        N.changed,N.dirty=nil,nil
        return
    end
    if waitingForCursor(s) then
        s.waitingCursor,s.claimed=true,nil
        if N.card then N.card:Hide() end
        if not s.dungeonHover then release();decorate() end
        return
    end
    s.waitingCursor=nil
    N.summarize(s)
    if N.active~=s or N.clearing then return end

    if s.labelOnly and (s.body[2] or s.body[1][2]~="" or (s.top and s.top~=s.idSummary)) then
        s.plan=nil
    end
    N.draw(s)
    if N.active~=s then return end
    if not claim(s) then native();return end
    N.firstPaint(s)
    N.syncSide(s,compare or s.equipment)
    N.dirty,N.changed=nil,nil
end

local function ownedBag(s)
    if s.kind~="item" or s.getter~="GetBagItem" or (not s.parked and N.combat()) or not s.owner.IsMouseOver then return false end
    local name=str(ask(s.owner.GetName,s.owner))
    return name and name:match("^BayzUIBagsSlot%d+$") and ask(s.owner.IsMouseOver,s.owner)==true
end
local function takeBag(s)
    if not s.bagView or s.parked or s.loading or not s.place or not s.body or #s.body<3
        or not mutable() or N.combat() or ask(tip.GetOwner,tip)~=s.owner or not tip:IsShown() then return end
    local info=ask(C_Container and C_Container.GetContainerItemInfo,s.arg1,s.arg2)
    if num(N.read(info,"itemID"))~=s.id then return end
    local link=str(N.read(info,"hyperlink"))
    if link and N.itemLinkID(link)~=s.id then return end
    s.parked=true
    s.focusGap=nil
    if s.opts.position~="cursor" then s.heldX,s.heldY=ask(GetCursorPosition) end
    if s.padReveal and not N.revealPressed(s) then N.dirty=true end
    s.bagLink=link
    s.refreshAt=nil
    if not pcall(tip.Hide,tip) or tip:IsShown() then s.parked=nil;return end
    if N.active~=s then return end
    N.clearing=nil
    release()
    N.attachShopping(s)
end

local function sameBagSlot(s,now)
    local entry=N.read(s.owner,"bzEntry")
    local source=N.read(N.read(entry,"sources"),1) or entry
    local bag,slot,id=num(N.read(source,"bag")),num(N.read(source,"slot")),num(N.read(entry,"id"))
    if (bag and bag~=s.arg1) or (slot and slot~=s.arg2) or (id and id~=s.id) then
        return false,"button"
    end
    local data=ask(C_Container and C_Container.GetContainerItemInfo,s.arg1,s.arg2)
    local actual=num(N.read(data,"itemID")) or num(ask(C_Container and C_Container.GetContainerItemID,s.arg1,s.arg2))
    if actual~=s.id then return false,actual and "changed" or "empty" end
    local link=str(N.read(data,"hyperlink"))
    if s.bagLink and not link then
        link=str(ask(C_Container and C_Container.GetContainerItemLink,s.arg1,s.arg2))
    end
    if s.bagLink and not link then

        if not now then return false,"unreadable" end
        s.linkDeadline=s.linkDeadline or now+.4
        if now>=s.linkDeadline then return false,"timeout" end
        s.linkRetry=now+.05
        return nil
    end
    s.linkRetry,s.linkDeadline=nil,nil
    if s.bagLink and s.bagLink~=link then
        local key=N.itemToken(link)
        if not key or key~=N.itemToken(s.bagLink) then return false,"variant" end
        s.bagLink=link
    elseif not s.bagLink and link then
        if N.itemLinkID(link)~=s.id then return false,"variant" end
        s.bagLink=link
        if not s.link then s.link,s.equipment=link,true end
    end
    return true
end

local function reread(s,fn,...)

    s.shiftRefill=true
    pcall(fn,tip,...)
    if not N.changed then s.shiftRefill=nil end
end
local function refillSource(s)
    if s.special or s.dungeonHover or s.awaitBag or not mutable() then return end
    if s.parked then
        if N.combat() or tip:IsShown() or not ownedBag(s) or sameBagSlot(s)~=true then return end
        if not pcall(tip.SetOwner,tip,s.owner,"ANCHOR_NONE") then return end
        pcall(tip.SetPoint,tip,"BOTTOMRIGHT",s.owner,"TOPLEFT",0,0)
        reread(s,tip.SetBagItem,s.arg1,s.arg2)
        return
    end
    if not s.claimed or N.clearing or not tip:IsShown()
        or ask(tip.GetOwner,tip)~=(s.worldOwner or s.owner) then return end
    if tip.RefreshData then reread(s,tip.RefreshData)
    elseif s.getter=="GetBagItem" and tip.SetBagItem and ownedBag(s) then
        reread(s,tip.SetBagItem,s.arg1,s.arg2)
    end
end
local function pointerStayed(s)
    local x,y=ask(GetCursorPosition)
    if not num(x) or not num(y) then return false end
    if s.opts.position~="cursor" then return x==s.heldX and y==s.heldY end
    local scale=num(ask(UIParent.GetEffectiveScale,UIParent))
    return scale and scale>0 and x/scale==s.mx and y/scale==s.my
end
local function bagTick(s,now)
    if tip:IsShown() then N.abort("native");return end

    local locked=N.combat()
    if (s.owner.IsForbidden and ask(s.owner.IsForbidden,s.owner)~=false) or
        (locked and s.owner.IsProtected and ask(s.owner.IsProtected,s.owner)~=false) then N.abort("protected");return end
    if not ownedBag(s) then N.abort("leave");return end
    if ask(s.owner.IsVisible,s.owner)==false or not N.linesEnabled() then N.abort("hidden");return end

    local focused=ask(s.owner.IsMouseMotionFocus,s.owner)
    if locked and s.owner.IsMouseMotionFocus and focused~=true then N.abort("focus");return end
    if focused==false then
        if s.focusGap then N.abort("focus");return end
        if not pointerStayed(s) then N.abort("move");return end
        if not sameBagSlot(s) then N.abort("slot");return end
        s.focusGap=true
        return
    end
    if s.focusGap then
        if not sameBagSlot(s) then N.abort("slot");return end
        s.focusGap=nil
    end
    if s.opts.position~="cursor" then s.heldX,s.heldY=ask(GetCursorPosition) end
    if s.padReveal and not N.revealPressed(s) then N.dirty=true end
    if s.filtered or N.changed or N.dirty or N.providers then
        local hidden=s.filtered
        if hiddenByContext(s) then
            if N.changed or N.dirty then
                if s.linkRetry and now<s.linkRetry then return end
                local match,reason=sameBagSlot(s,now)
                if match==false then N.abort(reason) end
                if match then N.changed,N.dirty=nil,nil end
            end
            return
        end
        if hidden then N.dirty,N.providers=true,true end
    end
    if N.providers or (s.pollAt and now>=s.pollAt) then
        if N.providers then s.waitStart=now;s.providerJob=nil end
        N.providers=nil;s.pollAt=nil
        N.collectProviders(s)
        if N.active~=s then return end
        N.dirty=true
    end
    if s.compareRetry and now>=s.compareRetry then
        s.compareRetry=nil;s.equipment=true;N.dirty=true
    end
    if s.timed and now>=s.nextLive then s.nextLive=now+.5;N.dirty=true end
    if N.dirty or N.changed then
        if s.linkRetry and now<s.linkRetry then
            if not s.filtered then N.position(s) end
            return
        end
        local match,reason=sameBagSlot(s,now)
        if match==nil then return end
        if not match then N.abort(reason);return end
        N.summarize(s)
        N.draw(s)
        N.syncSide(s,s.equipment)
        s.equipment,N.changed,N.dirty=nil,nil,nil
    end
    if not s.filtered then N.position(s);N.watchShopping(s,true) end
end
local function activate(subject)
    local kind=subject.kind
    local s=N.active
    queuedNPC,waitingNPC,nameDeadline=nil,nil,nil
    if s then s.nextNPC,s.nextNPCUntil=nil,nil end
    if s and s.dungeonHover and not subject.dungeonHover and kind=="unit" and s.guid==subject.guid then

        s.dungeonHover,s.focusUntil,s.worldOwner=nil,nil,subject.worldOwner
        s.owner,s.data,s.unit,s.getter=subject.owner,subject.data,subject.unit,subject.getter
        s.arg1,s.arg2,s.arg3=subject.arg1,subject.arg2,subject.arg3
        s.sceneDue,s.claimed,s.count=nil,nil,nil
        N.changed,N.dirty,N.providers=true,true,true
    elseif not subject.dungeonHover and N.same(s,subject) then
        s.parked=nil
        s.data=subject.data
        if subject.variant and s.variant~=subject.variant then s.facts=nil;N.providers=true end
        if not s.variant or (subject.variant and subject.variant~="item:"..tostring(s.id)) then
            s.variant=subject.variant or s.variant
            s.link=subject.link or s.link
        end
        if s.checkVersions then N.providers=true end
        N.changed=true
    else
        if s then
            bagEnd(s,"switch")
            if N.purgeGuildNotes then N.purgeGuildNotes(s) end
            N.releaseFigure()
            if s.bagView and ownedBag(subject) then
                N.passSides(s,subject)
            else
                N.closeSide(s)
            end
        end
        s=N.begin(subject)

        if chat[s.owner] or chat[ask(s.owner.GetParent,s.owner)] then s.chatLink=true end
        N.changed,N.dirty,N.providers=true,true,true
        s.awaitBag=N.bagHook and kind=="item" and s.getter=="GetBagItem"
        s.bagView=ownedBag(s)
        if s.bagView then s.initialDraws=N.api.metrics.paints end
        s.nextLive=0
        s.refreshAt=s.started+.06
        s.readStage=1
    end
    N.clearing=nil
    updateScene(s,GetTime())
    pump:Show()
    if s.dungeonHover then
        s.refreshAt=nil
        return
    elseif s.plain and kind=="text" and not s.getter then

        if subject.headerOnly then
            if not valid(s) or not claim(s) then native() end
        else
            display(s,true,false)
        end
        return
    elseif s.claimed then
        if tip:IsShown() and ask(tip.GetAlpha,tip)==1 and not claim(s) then native();return end
        if s.compareRows or s.sameWorn or s.compareOff then N.attachShopping(s) end
    elseif not s.bagView and not s.awaitBag and tip:IsShown() then display(s,true,true) end
end

local function textSubject(owner,kind,getter)
    if not owner or ask(owner.IsForbidden,owner) or (owner.IsShown and ask(owner.IsShown,owner)==false) then return end
    local title=str(ask(GameTooltipTextLeft1 and GameTooltipTextLeft1.GetText,GameTooltipTextLeft1))
    if not title then return end
    return {kind=kind,owner=owner,tip=tip,getter=getter,variant=title,plain=true}
end
local function present(frame,data,kind)
    if frame~=tip then return end
    if N.prefs and N.prefs.disabled and not N.active and not styled then return end
    if not mutable() or not N.linesEnabled() or not N.prefs or N.prefs.disabled then native();return end
    local original=ask(frame.GetPrimaryTooltipData,frame)
    local a,b=N.read(original,"type"),N.read(data,"type")
    if a and b and a~=b and N.active and not N.clearing then return end
    local getter
    if kind=="battlepet" or kind=="companionpet" then
        getter=str(N.read(ask(frame.GetPrimaryTooltipInfo,frame),"getterName"))
        if getter=="GetWorldCursor" or getter=="GetUnit" then kind="unit" end
    end
    unitFill=kind=="unit"
    if type(N.public(data))~="table" then native();return end
    local subject
    if kind~="text" then subject=N.subject(frame,kind,data) end
    if not subject and (kind=="text" or kind=="unit") then
        getter=getter or str(N.read(ask(frame.GetPrimaryTooltipInfo,frame),"getterName"))

        local private=issecretvalue and issecretvalue(data.guid)
        if not private or (unitFill and getter=="GetWorldCursor" and a and a==b) then
            subject=textSubject(ask(frame.GetOwner,frame),unitFill and "unittext" or "text",getter)
            if subject and unitFill then subject.unitText,subject.typedOnly=true,true end
        end
    end
    if not subject then native();return end
    activate(subject)
end

local function boardName(frame)
    if not frame or ask(frame.IsForbidden,frame) then return end
    local name=str(ask(frame.GetName,frame))
    if name and (name:find("^BayzUIBuffDispelCell") or name:find("^BayzUICleanseSlotCell")) then return true end
end

local function experienceFrame(f)
    for _=1,4 do
        if not f or f==UIParent or f==WorldFrame or ask(f.IsForbidden,f) then break end
        if f==MainMenuExpBar or f==MainMenuBarExpBar or f==ExperienceBar then return true end
        if N.read(f,"ExhaustionTick") or (ExpBarMixin and ExpBarMixin.OnEnter
            and N.read(f,"OnEnter")==ExpBarMixin.OnEnter) then return true end
        f=ask(f.GetParent,f)
    end
    return false
end
local function experienceOwner(owner)
    if experienceFrame(owner) then return true end
    if owner~=UIParent and owner~=MainStatusTrackingBarContainer then return false end
    local focus=ask(GetMouseFoci)
    return experienceFrame(N.read(focus,1) or ask(GetMouseFocus))
end

local function routePin(owner)
    local enter=N.read(_G.BayzUIRouteGuideWorldPinMixin,"OnMouseEnter")
    if enter and N.read(owner,"OnMouseEnter")==enter then return true end
    if N.read(owner,"pinTemplate")=="BayzUIRouteGuideWorldPinTemplate" then return true end
    return type(N.read(owner,"entries"))=="table" and
        str(ask(GameTooltipTextLeft1 and GameTooltipTextLeft1.GetText,GameTooltipTextLeft1))=="BayzUI - Dungeon Guide"
end

local function plainShown()
    if not mutable() or not tip:IsShown() or not N.prefs or N.prefs.disabled or not N.linesEnabled() then return end
    local owner=ask(tip.GetOwner,tip)
    local s=N.active
    if s and not s.dungeonHover and not N.clearing and (s.worldOwner or s.owner)==owner and not s.plain then return end
    local info=ask(tip.GetPrimaryTooltipInfo,tip)
    local getter=str(N.read(info,"getterName"))
    local opaque=not owner or (owner.IsForbidden and ask(owner.IsForbidden,owner)~=false)
    local kind,mapPin
    if opaque then
        if getter~="GetWorldCursor" and getter~="GetUnit" then native();return true end
    elseif routePin(owner) then
        kind,mapPin,getter="text",true,nil
    elseif boardName(owner) or boardName(ask(owner.GetParent,owner)) then
        kind="spellcell"
    elseif experienceOwner(owner) then
        kind="expBar"
    end
    if not kind then
        local data=ask(tip.GetPrimaryTooltipData,tip)
        local code=num(N.read(data,"type"))
        if liveUnitKind(code,getter)
            or (not code and getter=="GetWorldCursor" and str(N.read(data,"guid"))) then
            if not data then native();return true end
            present(tip,data,"unit")
            return true
        end
        if opaque then native();return true end
        if code and getter then

            decorate()
            return true
        end
        kind="text"
    end
    local subject=textSubject(owner,kind,getter)
    local count=num(ask(tip.NumLines,tip)) or 0
    if not subject or count<1 then
        if s and N.clearing then N.abort("empty") end
        decorate()
        return true
    end
    if kind=="text" and not getter then
        if mapPin or (WorldMapFrame and owner.GetMap and ask(owner.GetMap,owner)==WorldMapFrame) then
            subject.mapPin,subject.typedOnly=true,true
        end
        subject.headerOnly=count==1 and (subject.mapPin or type(tip.AddLine)=="function")
    end
    activate(subject)
    return true
end
local function start()
    if plainShown() then return end

    local s=N.active
    if s and not N.clearing and s.bagView and s.claimed and not s.parked
        and mutable() and ask(tip.GetOwner,tip)==s.owner then

        if not claim(s) then native() end
        return
    end
    if s and not N.clearing and not s.awaitBag and not s.bagView then display(s,true,not s.claimed) end
end
local function cleared()
    unitFill=nil
    unstyle()
    if N.active then N.clearing=true end
end
local function hidden()
    unitFill=nil
    unstyle()

    local s=N.active
    if s then
        N.clearing=true

        if s.nextNPC and s.nextNPCUntil>=GetTime() then queuedNPC=s.nextNPC end
        s.nextNPC,s.nextNPCUntil=nil,nil
    end
end
local function mark() if N.active then N.changed=true end end
local function fade()
    local s=N.active

    if s and s.parked and not tip:IsShown() then return end
    if s and not s.dungeonHover and s.claimed and mutable() and (s.worldOwner or s.owner)==ask(tip.GetOwner,tip) then

        tip:Hide()
        N.abort("fade")
    end
end

local function requestDungeonHover()
    queuedNPC,waitingNPC,nameDeadline=nil,nil,nil
    if N.prefs.disabled or not mutable() or not N.linesEnabled() then return end
    local s=N.active
    if s then s.nextNPC,s.nextNPCUntil=nil,nil end
    if s and s.dungeonHover then s.focusUntil=nil end

    local guid=N.dungeonNPC()
    if not guid or (s and s.dungeonHover and s.guid==guid) then return end
    queuedNPC=guid
    pump:Show()
end
local function resolveDungeonHover()
    local guid=queuedNPC
    queuedNPC=nil
    if not mutable() or N.prefs.disabled or not N.linesEnabled() then return end
    if ask(tip.IsShown,tip)~=false then
        local old=N.active
        if old and not old.unit and not old.unitText and not old.parked and not N.clearing then
            old.nextNPC,old.nextNPCUntil=guid,GetTime()+.15
        end
        return
    end
    local current,field=N.dungeonNPC()
    if current~=guid then return end
    local owner=N.dungeonFocus(guid,field)
    if not owner then return end
    local s=N.active
    if s and (s.parked or s.awaitBag) then
        if (s.owner.IsForbidden and ask(s.owner.IsForbidden,s.owner)~=false)
            or ask(s.owner.IsMouseOver,s.owner)~=false then return end
    end
    local subject,pending=N.dungeonSubject(tip,guid,owner)
    if not subject then

        if pending then
            if s then N.abort("npc name");pump:Show() end
            waitingNPC,nameDeadline=guid,nameDeadline or GetTime()+.75
        end
        return
    end
    if s and not s.dungeonHover then release() end
    activate(subject)
    subject.focusUntil=GetTime()+.05
end
local function tick()
    if nameDeadline and GetTime()>=nameDeadline then queuedNPC,waitingNPC,nameDeadline=nil,nil,nil end
    if queuedNPC then resolveDungeonHover() end
    if waitingNPC then return end
    local s=N.active
    if not s then pump:Hide();return end
    local now=GetTime()
    updateScene(s,now)
    if s.verifyEquipment and now>=s.verifyEquipment then

        s.verifyEquipment=nil
        if s.wantCompare and not s.filtered and not N.clearing then
            s.compareRetry=nil
            s.noWornReuse,s.equipment,N.dirty=true,true,true
        end
    end
    if s.parked then bagTick(s,now);return end
    if s.dungeonHover and (not s.focusUntil or now>=s.focusUntil) then
        local current,field=N.dungeonNPC()
        local owner=current==s.guid and N.dungeonFocus(s.guid,field)
        local name=owner and N.dungeonName()
        if not name then N.abort("npc leave");return end
        s.owner=owner
        if name~=s.body[1][1] then
            s.body[1][1],s.npcProfile,N.dirty=name,nil,true
        end
        s.focusUntil=now+.05
    end
    if N.clearing or (not s.dungeonHover and not tip:IsShown()) or not valid(s) then
        N.abort(N.clearing and "clear" or "invalid")
        decorate()
        return
    end
    if not s.dungeonHover and s.claimed then
        local alpha=ask(tip.GetAlpha,tip)
        if alpha~=0 and (alpha~=1 or not claim(s)) then native();return end
    end
    s.awaitBag=nil
    if s.waitingCursor then
        if waitingForCursor(s) then return end
        s.waitingCursor=nil
        N.changed=true
    elseif not s.claimed and now-s.started>1 then native();return end
    if s.padReveal and not N.revealPressed(s) then N.dirty=true end

    if s.filtered or ((s.dungeonHover or s.claimed) and (N.changed or N.dirty or N.providers)) then
        local hidden=s.filtered
        if hiddenByContext(s) then
            if s.dungeonHover then s.claimed=true end
            if s.kind=="item" then N.attachShopping(s) end
            return
        end
        if hidden then N.changed,N.dirty,N.providers=true,true,true end
    end
    if s.inspectAt and now>=s.inspectAt then
        s.inspectAt=nil
        N.requestInspection(s)
        N.dirty=true
    end
    if s.inspection and s.inspectEnd and now>=s.inspectEnd then
        s.inspection=nil;N.dirty=true
    end
    if s.gearWait and now>=s.gearWait then

        s.gearWait=nil;s.gearGaveUp=true;s.gearRefresh=true;N.dirty=true
    end
    if s.compareRetry and now>=s.compareRetry then
        s.compareRetry=nil
        if s.wantCompare and not s.filtered then N.syncSide(s,true) end
    end
    if N.providers or (s.pollAt and now>=s.pollAt) then
        if N.providers then s.waitStart=now;s.providerJob=nil end
        N.providers=nil;s.pollAt=nil
        if N.linesEnabled() then N.collectProviders(s) end
        if N.active~=s or N.clearing then return end
        N.dirty=true
    end

    local count=not s.dungeonHover and num(ask(tip.NumLines,tip)) or nil
    if count~=s.count then N.changed=true;s.count=count end
    if s.refreshAt and now>=s.refreshAt then
        N.changed=true

        if s.readStage==1 then s.refreshAt=s.started+.27
        elseif s.readStage==2 then s.refreshAt=s.started+1.02
        else s.refreshAt=nil end
        s.readStage=s.readStage+1
    end
    local timed=now>=s.nextLive
    if timed then
        s.nextLive=now+(s.castProgress and .06 or s.kind=="unit" and .16 or .5)
        if s.kind=="aura" or s.kind=="spell" or (s.kind=="unit" and not s.companionOnly) or s.timed then N.dirty=true end
    end
    if N.changed or N.dirty or not s.claimed then display(s,N.changed,s.equipment) end
    s.equipment=nil
    if s.claimed and not s.filtered and s==N.active then N.position(s);N.watchShopping(s);takeBag(s) end
end
local function update()
    tick()
    local s=N.active
    if s and s.bagView and s.claimed and not s.filtered then N.observeBagFrame(s) end
end
pump:SetScript("OnUpdate",function() N.safe(update) end)
local types={Item="item",Unit="unit",Spell="spell",UnitAura="aura",Quest="quest",Object="object",MinimapMouseover="minimap",
    Currency="currency",Achievement="achievement",Mount="mount",QuestPartyProgress="quest",
    PetAction="petaction",Totem="totem",Toy="toy",EquipmentSet="equipmentset",Flyout="flyout",
    InstanceLock="instancelock",BattlePet="battlepet",CompanionPet="companionpet",
    RecipeRankInfo="recipe",Macro="macro"}
local observeSurface
local function bind(code,kind)
    return pcall(TooltipDataProcessor.AddTooltipPostCall,code,function(frame,data)
        if frame==tip then N.safe(present,frame,data,kind)
        elseif N.public(frame) then
            if kind=="item" and frame==ItemRefTooltip then N.safe(N.pinnedItem,frame,data) end
            pcall(observeSurface,frame)
        end
    end)
end

local function waitingBag(s)
    if s.claimed or s.body then return end
    if s.incoming or s.incomingOther then N.closeSide(s) end
    if N.card and N.card:IsShown() then N.card:Hide() end
    release()
    if not styled and not retryStyle then decorate() end
end
local function bagFilled()
    local s=N.active
    if not s or N.clearing then return end
    if s.claimed and (s.compareRows or s.sameWorn or s.compareOff) and ask(tip.GetOwner,tip)==s.owner then N.attachShopping(s) end
    if not s.awaitBag then return end
    if s.bagView then

        if not s.owner.UpdateTooltip or not tip:IsShown() then return end
        if (num(ask(tip.NumLines,tip)) or 0)<3 then waitingBag(s);return end
        local head=str(ask(GameTooltipTextLeft1 and GameTooltipTextLeft1.GetText,GameTooltipTextLeft1))
        if not head or head==RETRIEVING_ITEM_INFO or head==SEARCHING_FOR_ITEMS then waitingBag(s);return end
        local info=ask(C_Container and C_Container.GetContainerItemInfo,s.arg1,s.arg2)
        if num(N.read(info,"itemID"))~=s.id or not str(N.read(info,"hyperlink")) then waitingBag(s);return end
    end
    s.awaitBag=nil
    if tip:IsShown() then display(s,true,true) end
end

local function filledPrimary(info)
    local s=N.active
    if not s or not s.awaitBag or not s.bagView or s.claimed or N.clearing or N.combat() then return end
    if N.read(info,"getterName")~="GetBagItem" or N.read(info,"append") then return end
    local args=N.read(info,"getterArgs")
    if num(N.read(args,1))~=s.arg1 or num(N.read(args,2))~=s.arg2 then return end
    if not mutable() or ask(tip.GetOwner,tip)~=s.owner or not ownedBag(s) then return end
    bagFilled()
end

local function refreshFill()
    if not N.prefs or N.prefs.disabled or not mutable() or not N.linesEnabled()
        or ask(tip.IsShown,tip)~=true then return end
    local data=ask(tip.GetPrimaryTooltipData,tip)
    local getter=str(N.read(ask(tip.GetPrimaryTooltipInfo,tip),"getterName"))
    if data and liveUnitKind(num(N.read(data,"type")),getter) then
        present(tip,data,"unit")
    elseif N.clearing then

        native()
    elseif not N.active then
        decorate()
    end
end
local function refreshed(manager)
    local s=N.active
    if not s then
        if nativeContext and not manager and not N.clearing and not styled then decorate() end
        return
    end
    if not s.claimed or s.dungeonHover then return end
    if manager and (manager.tooltip~=tip or s.kind~="item") then return end
    if not mutable() or ask(tip.GetOwner,tip)~=(s.worldOwner or s.owner) then return end

    if s.kind=="item" and (manager or s.compareRows or s.sameWorn or s.compareOff or s.filtered) then N.attachShopping(s) end
    if not N.clearing and tip:IsShown() and ask(tip.GetAlpha,tip)==1 and not claim(s) then native() end
end
local function hookTip()
    if not tip then return end
    local seen={}
    local codes=Enum and Enum.TooltipDataType
    if codes and TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall then
        for key,kind in pairs(types) do
            local code=codes[key]
            if code and not seen[code] then seen[code]=bind(code,kind) end
        end

        for _,code in pairs(codes) do
            if num(code) and not seen[code] then seen[code]=bind(code,"text") end
        end
    end
    if codes and TooltipDataProcessor and TooltipDataProcessor.AddTooltipPreCall and codes.Item then
        pcall(TooltipDataProcessor.AddTooltipPreCall,Enum.TooltipDataType.Item,function(frame,data)
            if frame==tip and N.active then N.safe(N.preCompare,frame,data) end
        end)
    end
    tip:HookScript("OnShow",function() N.safe(start) end)
    tip:HookScript("OnHide",function() N.safe(hidden) end)
    tip:HookScript("OnSizeChanged",function()
        if retryStyle and not N.clearing and not N.opacity then N.safe(decorate) end
    end)
    tip:HookScript("OnUpdate",function(frame)
        local s=N.active
        if s and s.claimed and not s.parked and not s.dungeonHover and not N.clearing
            and mutable() and ask(frame.GetAlpha,frame)==1 then N.safe(refreshed)
        elseif not N.clearing and not N.opacity then
            if awaitOpacity and mutable() and ask(frame.GetAlpha,frame)==1 then
                N.safe(decorate)
            elseif nativeContext then
                N.checkNativeAnchor(frame,nativeContext)
                if styled and N.checkSurface(frame) then N.safe(decorate) end
            end
        end
    end)
    if not tip.HasScript or tip:HasScript("OnTooltipCleared") then pcall(tip.HookScript,tip,"OnTooltipCleared",cleared) end
    if hooksecurefunc then
        if GameTooltip_SetDefaultAnchor then
            pcall(hooksecurefunc,"GameTooltip_SetDefaultAnchor",N.defaultCursor)
        end
        if tip.SetBagItem then N.bagHook=pcall(hooksecurefunc,tip,"SetBagItem",function() N.safe(bagFilled) end) end
        if tip.ProcessInfo then
            local ok=pcall(hooksecurefunc,tip,"ProcessInfo",function(frame,info)
                if frame~=tip or N.read(info,"append") then return end
                if N.active and N.active.awaitBag then N.safe(filledPrimary,info)
                elseif (not N.active or N.clearing) and tip:IsShown() then N.safe(plainShown) end
            end)
            if ok then N.bagHook=true end
        end
        if TooltipComparisonManager and TooltipComparisonManager.AnchorShoppingTooltips then
            pcall(hooksecurefunc,TooltipComparisonManager,"AnchorShoppingTooltips",function(manager) N.safe(refreshed,manager) end)
        end
        if tip.Show then pcall(hooksecurefunc,tip,"Show",function()
            if not N.active or N.clearing or (N.active.plain and N.changed) then N.safe(plainShown) end
            if N.active and N.active.claimed and not N.clearing and ask(tip.GetAlpha,tip)==1 then N.safe(refreshed) end
        end) end
        if tip.RefreshData then pcall(hooksecurefunc,tip,"RefreshData",function()
            N.safe(refreshFill)
            if N.active then N.safe(refreshed) end
        end) end
        if tip.SetAlpha then
            pcall(hooksecurefunc,tip,"SetAlpha",function(_,v)
                if N.public(v)~=1 or N.clearing then return end
                if N.opacity then N.safe(refreshed)
                elseif retryStyle then N.safe(decorate) end
            end)
        end
        if tip.FadeOut then pcall(hooksecurefunc,tip,"FadeOut",function() N.safe(fade) end) end
        for _,method in ipairs({"AddLine","AddDoubleLine","AppendText","SetText","ClearLines"}) do
            if type(tip[method])=="function" then pcall(hooksecurefunc,tip,method,method=="ClearLines" and cleared or mark) end
        end
    end
end
local chatLinks={item=true,quest=true,spell=true,enchant=true,currency=true,achievement=true,
    talent=true,mount=true,recipe=true,instancelock=true,glyph=true,petaction=true,flyout=true,
    battlepet=true,battlepetabil=true,transmogappearance=true,transmogset=true,transmogillusion=true,
    pvptal=true,keystone=true,conduit=true,mawpower=true,dungeonscore=true,azessence=true}

local chatWant
local chatRetry=CreateFrame("Frame")
chatRetry:Hide()
local function staleOwner(owner,frame)
    if not owner or owner==frame then return true end

    if chat[owner] or owner==UIParent or owner==WorldFrame then return true end
    if (owner.IsForbidden and ask(owner.IsForbidden,owner)~=false) then return true end
    if owner.IsVisible and ask(owner.IsVisible,owner)~=true then return true end
    if not owner.IsMouseOver or ask(owner.IsMouseOver,owner)~=true then return true end
    local s=N.active

    if not (s and s.claimed) and num(ask(tip.GetAlpha,tip)) and ask(tip.GetAlpha,tip)<1 then return true end
    return false
end
local function openChat(want)
    local frame,link=want.frame,want.link
    if N.prefs.disabled or not N.prefs.chat or not mutable() or not writable(frame) then return false end
    if ask(frame.IsVisible,frame)~=true then return false end
    if tip:IsShown() and not staleOwner(ask(tip.GetOwner,tip),frame) then return nil end
    if not pcall(tip.SetOwner,tip,frame,"ANCHOR_CURSOR") then return false end
    if not pcall(tip.SetHyperlink,tip,link) then return false end
    N.chatOwner,N.chatLinkText=frame,link
    tip:Show()
    return true
end
chatRetry:SetScript("OnUpdate",function(self)
    local want=chatWant
    if not want or GetTime()>want.deadline then chatWant=nil;self:Hide();return end
    local ok,done=pcall(openChat,want)
    if not ok or done~=nil then chatWant=nil;self:Hide() end
end)
local function dismissChat(frame)
    if chatWant and chatWant.frame==frame then
        chatWant=nil;chatRetry:Hide()
    end
    if N.chatOwner==frame then
        N.chatOwner,N.chatLinkText=nil,nil
        if mutable() and ask(tip.GetOwner,tip)==frame then tip:Hide() end
    end
end
local function enter(frame,link)
    if N.prefs.disabled or not N.prefs.chat or not str(link) or not mutable() or not writable(frame) then return end
    local tag=link:match("^(%a+):")
    if not tag or not chatLinks[tag:lower()] or #link>2048 then
        dismissChat(frame)
        return
    end
    local want={frame=frame,link=link,deadline=GetTime()+.5}
    chatWant=nil;chatRetry:Hide()
    if openChat(want)==nil then chatWant=want;chatRetry:Show() end
end
local function leave(frame,link)
    if chatWant and chatWant.frame==frame and (not str(link) or chatWant.link==link) then
        chatWant=nil;chatRetry:Hide()
    end
    if N.chatOwner~=frame then return end

    if str(link) and N.chatLinkText and link~=N.chatLinkText then return end
    N.chatOwner,N.chatLinkText=nil,nil
    if mutable() and ask(tip.GetOwner,tip)==frame then tip:Hide() end
end
local function bindChat(frame)
    if not frame or chat[frame] or not writable(frame) or not frame.HookScript then return end
    if pcall(frame.HookScript,frame,"OnHyperlinkLeave",leave)
        and pcall(frame.HookScript,frame,"OnHyperlinkEnter",enter) then chat[frame]=true end
end
local function bindChats()
    for i=1,math.min(NUM_CHAT_WINDOWS or 10,30) do
        bindChat(_G["ChatFrame"..i])
    end

    local names=N.public(CHAT_FRAMES)
    if type(names)=="table" then
        for i=1,math.min(#names,40) do
            local name=str(names[i])
            if name then bindChat(_G[name]) end
        end
    end
    bindChat(N.read(N.read(CommunitiesFrame,"Chat"),"MessageFrame"))
end

local surfaces={
    "GameNoHeaderTooltip","GameSmallHeaderTooltip","BuffFrameTooltip","EmbeddedItemTooltip",
    "NamePlateTooltip","WorldMapTooltip","ItemRefTooltip","ItemRefShoppingTooltip1","ItemRefShoppingTooltip2",
    "ShoppingTooltip1","ShoppingTooltip2","PartyMemberBuffTooltip","SettingsTooltip","QuickKeybindTooltip",
    "LootHistoryExtraTooltip","HelpPlateTooltip","CatalogShopTooltip","FloatingBattlePetTooltip",
    "FloatingPetBattleAbilityTooltip","PetBattlePrimaryAbilityTooltip","PetBattlePrimaryUnitTooltip",
    "BattlePetTooltip","PetBattleAbilityTooltip","FriendsTooltip","QueueStatusFrame","QueueStatusFrameTooltip",
    "GarrisonFollowerAbilityTooltip","GarrisonFollowerTooltip","FloatingGarrisonFollowerAbilityTooltip",
    "GarrisonFollowerAbilityWithoutCountersTooltip","GarrisonFollowerMissionAbilityWithoutCountersTooltip",
    "GarrisonShipyardFollowerTooltip","FloatingGarrisonShipyardFollowerTooltip","FloatingGarrisonFollowerTooltip",
    "FloatingGarrisonMissionTooltip","CharCustomizeTooltip","CharCustomizeNoHeaderTooltip",
    "PetJournalPrimaryAbilityTooltip","PetJournalSecondaryAbilityTooltip","ContributionBuffTooltip",
    "EncounterJournalTooltip","PerksProgramTooltip",
}
local known={}
for _,key in ipairs(surfaces) do known[key]=true end
local hooked=setmetatable({},{__mode="k"})
local secondary=setmetatable({},{__mode="k"})
local function separateShown(frame)
    hooked[frame]="waiting"
    if not N.skinSurface or not N.prefs or N.prefs.disabled or not N.linesEnabled() then return end
    if (frame==ShoppingTooltip1 or frame==ShoppingTooltip2) and N.active and N.active.kind=="item"
        and not N.clearing and not N.returning and (not frame.IsForbidden or ask(frame.IsForbidden,frame)==false) then

        N.safe(N.watchShopping,N.active,true)
    end
    if not writable(frame) or ask(frame.IsShown,frame)~=true then return end
    if ask(frame.GetAlpha,frame)~=1 then
        if N.hoverFrame(frame) then hooked[frame]="fading" end
        return
    end
    if N.hoverFrame(frame) and frame.GetAnchorType and frame.SetAnchorType then
        local owner=ask(frame.GetOwner,frame)
        if owner and (not owner.IsForbidden or ask(owner.IsForbidden,owner)==false) then
            local context={owner=owner,kind=frame==_G.NamePlateTooltip and "unit" or "text"}
            secondary[frame]=context
            N.nativeCursor(frame,context)
        end
    end
    local ok,shown=pcall(N.skinSurface,frame)
    if ok and shown then hooked[frame]="styled" end
    if N.nativeExtraSource then N.safe(N.nativeExtraSource,frame) end
end
local function separateHidden(frame)
    hooked[frame]="idle"
    secondary[frame]=nil
    if N.unskinSurface then pcall(N.unskinSurface,frame) end
    if N.clearNativeExtraSource then N.safe(N.clearNativeExtraSource,frame) end
end
local resetting
resetSurfaces=function()
    if resetting then return end
    resetting=true
    for frame,state in pairs(hooked) do
        if state=="styled" or state=="fading" or secondary[frame] then separateHidden(frame) end
    end
    if N.clearNativeExtraSource then N.safe(N.clearNativeExtraSource) end
    resetting=nil
end
local function separateResize(frame)

    if hooked[frame]=="waiting" then separateShown(frame) end
end
local function hookSurface(frame)
    if not frame or frame==tip or hooked[frame] or not writable(frame) or not frame.HookScript then return end
    if not pcall(frame.HookScript,frame,"OnHide",separateHidden)
        or not pcall(frame.HookScript,frame,"OnShow",separateShown) then return end
    hooked[frame]="idle"
    pcall(frame.HookScript,frame,"OnSizeChanged",separateResize)
    if N.hoverFrame(frame) then
        pcall(frame.HookScript,frame,"OnUpdate",function(win)
            if hooked[win]=="fading" and writable(win) and ask(win.GetAlpha,win)==1 then
                separateShown(win)
                return
            end
            local context=secondary[win]
            if context then N.checkNativeAnchor(win,context) end
            if hooked[win]=="styled" then N.checkSurface(win) end
        end)
    end
    if ask(frame.IsShown,frame) then separateShown(frame) end
end
observeSurface=function(frame)

    if hooked[frame] then
        if hooked[frame]=="waiting" then separateShown(frame) end
        return
    end
    if not writable(frame) then return end
    local key=str(ask(frame.GetName,frame))
    if (known[key] and _G[key]==frame) or frame==N.read(QuestScrollFrame,"StoryTooltip")
        or frame==N.read(QuestScrollFrame,"CampaignTooltip") then hookSurface(frame) end
end
local function hookSurfaces()
    if N.registerExtraSources then N.safe(N.registerExtraSources) end
    for i=1,#surfaces do hookSurface(_G[surfaces[i]]) end
    hookSurface(N.read(QuestScrollFrame,"StoryTooltip"))
    hookSurface(N.read(QuestScrollFrame,"CampaignTooltip"))
end
local function boot()
    if N.ready then return end
    N.load()
    N.ready=true
    N.connect()
    N.installControls()
    N.registerDiagnostics()
    hookTip()
    hookSurfaces()
end
local unitSignals={"UNIT_INVENTORY_CHANGED","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_TARGET","UNIT_AURA","UNIT_SPELLCAST_START",
    "UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_STOP",
    "UNIT_SPELLCAST_EMPOWER_START","UNIT_SPELLCAST_EMPOWER_UPDATE","UNIT_SPELLCAST_EMPOWER_STOP",
    "UNIT_SPELLCAST_INTERRUPTED","UNIT_SPELLCAST_DELAYED","UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_POWER_UPDATE","UNIT_MAXPOWER","UNIT_DISPLAYPOWER","UNIT_CONNECTION","UNIT_NAME_UPDATE","UNIT_FACTION",
    "UNIT_THREAT_SITUATION_UPDATE","UNIT_FLAGS","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_FAILED_QUIET","UNIT_SPELLCAST_SUCCEEDED"}
local signals={"BAG_UPDATE_DELAYED","GET_ITEM_INFO_RECEIVED","ITEM_DATA_LOAD_RESULT",
    "CURSOR_CHANGED",
    "MODIFIER_STATE_CHANGED","SPELL_DATA_LOAD_RESULT","SPELL_UPDATE_COOLDOWN","SPELL_UPDATE_CHARGES","SPELL_UPDATE_USABLE",
    "CURRENCY_DISPLAY_UPDATE","ACHIEVEMENT_EARNED","BAG_UPDATE_COOLDOWN","ACTIONBAR_UPDATE_COOLDOWN","QUEST_LOG_UPDATE","QUEST_WATCH_UPDATE",
    "ACTIONBAR_UPDATE_USABLE","PET_BAR_UPDATE","PET_BAR_UPDATE_COOLDOWN",
    "GROUP_ROSTER_UPDATE","PLAYER_FLAGS_CHANGED","RAID_TARGET_UPDATE","PLAYER_TARGET_CHANGED","ACTIVE_TALENT_GROUP_CHANGED","PLAYER_TALENT_UPDATE","TRAIT_CONFIG_UPDATED"}
local modeEvents={
    CHALLENGE_MODE_START="challenge",CHALLENGE_MODE_RESET="challenge",CHALLENGE_MODE_COMPLETED="challenge",
    WORLD_STATE_TIMER_START="challenge",WORLD_STATE_TIMER_STOP="challenge",
    PLAYER_CAN_GLIDE_CHANGED="flight",PLAYER_IS_GLIDING_CHANGED="flight",PLAYER_MOUNT_DISPLAY_CHANGED="flight",
    UPDATE_BONUS_ACTIONBAR="flight",
    PLAYER_DEAD="player",PLAYER_ALIVE="player",PLAYER_UNGHOST="player",
}
local registeredModes={}
watchModes=function(on)
    if on==watchingModes then return end
    watchingModes=on
    if on then
        local challenge,flight=N.hasChallenge(),N.hasSkyriding()
        if not challenge and not flight then return end
        for event,mode in pairs(modeEvents) do
            if mode=="player" or (mode=="challenge" and challenge) or (mode=="flight" and flight) then
                if (not C_EventUtils or not C_EventUtils.IsEventValid or ask(C_EventUtils.IsEventValid,event)==true)
                    and pcall(root.RegisterEvent,root,event) then registeredModes[event]=true end
            end
        end
    else
        for event in pairs(registeredModes) do
            pcall(root.UnregisterEvent,root,event)
            registeredModes[event]=nil
        end
    end
end
local allSignals={}
for i=1,#unitSignals do allSignals[#allSignals+1]=unitSignals[i] end
for i=1,#signals do allSignals[#allSignals+1]=signals[i] end
local function monitor(on)
    if on==N.monitoring then return end
    N.monitoring=on
    local fn=on and root.RegisterEvent or root.UnregisterEvent
    for i=1,#allSignals do pcall(fn,root,allSignals[i]) end
    watchModes(on and N.active and N.active.specialModes or false)
end
pump:HookScript("OnShow",function() monitor(true) end)
pump:HookScript("OnHide",function() monitor(false) end)
local function forUnit(token,arg)
    return str(token) and str(arg) and (arg==token or ask(UnitIsUnit,arg,token)==true)
end

local function itemClockChanged(s)
    if N.changed or N.dirty then return false end
    return N.itemSeconds(s.id)~=s.itemSeconds
end

local function itemSpellArrived(s,id)
    if N.changed then return false end
    if id==s.requestSpell then return true end
    if s.eventSpell==nil then
        local _,spell=ask(C_Item and C_Item.GetItemSpell or GetItemSpell,s.link or s.id)
        s.eventSpell=num(spell) or false
    end
    if id==s.eventSpell then return true end
    local probes=s.effectProbe
    if not probes or s.parked or not s.body or not mutable() or ask(tip.GetOwner,tip)~=s.owner then return false end
    for j=1,s.effectCount or 0,3 do
        local i=probes[j]
        for side=1,2 do
            local line=_G[(side==1 and "GameTooltipTextLeft" or "GameTooltipTextRight")..i]
            if line then
                local text=""
                if ask(line.IsShown,line) then
                    local v=ask(line.GetText,line)
                    if str(v) then text=N.clean(v) end
                end
                if text~=probes[j+side] then return true end
            end
        end
    end
    return false
end
local function receive(event,arg,baseID)
    if event=="ADDON_LOADED" then
        if arg==N.name then boot() end
        if N.ready then
            N.connect()
            if str(arg) and arg:match("^Blizzard_") then hookSurfaces() end
            if str(arg)=="Blizzard_Communities" then bindChats() end
        end
        return
    end
    if event=="PLAYER_LOGIN" then
        boot();N.connect();bindChats();hookSurfaces()
        if N.invalidateAuctionScope then N.invalidateAuctionScope() end
        if type(FCF_OpenTemporaryWindow)=="function" then
            pcall(hooksecurefunc,"FCF_OpenTemporaryWindow",function() N.safe(bindChats) end)
        end
        return
    end
    if not N.ready then return end
    if event=="MODIFIER_STATE_CHANGED" and str(arg) and arg:upper():find("ALT",1,true) then return end
    if event=="UPDATE_MOUSEOVER_UNIT" then requestDungeonHover();return end
    if waitingNPC then
        if event=="UNIT_NAME_UPDATE" and forUnit("mouseover",arg) then
            queuedNPC,waitingNPC=waitingNPC,nil
            return
        elseif event=="ZONE_CHANGED_NEW_AREA" or event=="PLAYER_ENTERING_WORLD" then
            N.abort("npc zone")
        end
    end
    if event=="UNIT_INVENTORY_CHANGED" then
        local s=N.active
        if str(arg)~="player" or not s or s.kind~="item" or not s.place or not s.wantCompare then return end
        event="PLAYER_EQUIPMENT_CHANGED"
    end
    if event=="PLAYER_EQUIPMENT_CHANGED" then N.clearSets() end
    if event=="MERCHANT_SHOW" or event=="MERCHANT_UPDATE" or event=="LOOT_READY" or event=="QUEST_COMPLETE" then N.observe(event);return end
    if event=="UPDATE_CHAT_WINDOWS" then bindChats();return end
    if event=="PLAYER_LEAVING_WORLD" or event=="PLAYER_LOGOUT" then
        N.clearNativeExtraSource()
        unstyle();unitFill=nil
        N.abort();N.stopMarket();return
    end
    if event=="PLAYER_ENTERING_WORLD" and N.invalidateAuctionScope then N.invalidateAuctionScope() end
    if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" or event=="PLAYER_ENTERING_WORLD"
        or event=="ZONE_CHANGED_NEW_AREA" then
        for win,context in pairs(secondary) do N.nativeCursor(win,context) end
    end
    if event=="PLAYER_REGEN_DISABLED" then N.clearNativeExtraSource() end
    if event=="INSPECT_READY" then N.inspectReady(arg);return end
    if event:find("AUCTION_",1,true)==1 or event=="REPLICATE_ITEM_LIST_UPDATE" then N.auctionEvent(event);return end
    if event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" or event=="GAME_PAD_DISCONNECTED"
       or event=="GAME_PAD_CONNECTED" or event=="GAME_PAD_ACTIVE_CHANGED" or event=="CVAR_UPDATE" then
        if event=="CVAR_UPDATE" and str(arg)~="GamePadEnable" then return end
        N.padFocus(event,N.public(arg))
        if event=="GAME_PAD_DISCONNECTED" then padOffline=true
        elseif event=="GAME_PAD_CONNECTED" or event=="GAME_PAD_ACTIVE_CHANGED" then
            padOffline=event=="GAME_PAD_ACTIVE_CHANGED" and N.public(arg)==false
        end
        if N.active and N.active.padKey then N.active.padUntil=nil;N.dirty=true end
        if event~="PLAYER_REGEN_DISABLED" and event~="PLAYER_REGEN_ENABLED" then return end
    end
    local s=N.active
    if not s then
        if N.opacity then release() end
        if nativeContext and (event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED"
            or event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA") and mutable()
            and ask(tip.IsShown,tip)==true and ask(tip.GetOwner,tip)==nativeContext.owner then

            if nativeContext.kind=="unit" then refreshFill() else decorate() end
        end
        return
    end
    local kind=s.kind
    if modeEvents[event] then
        if s.sceneDue then s.sceneDue=0 end
        return
    end
    if s.sceneDue and (event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED"
        or event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA"
        or ((event=="PLAYER_FLAGS_CHANGED" or event=="UNIT_FLAGS") and str(arg)=="player")) then
        s.sceneDue=0
        if (s.unit or s.unitText) and not s.dungeonHover and not N.clearing and mutable()
            and ask(tip.IsShown,tip)==true and ask(tip.GetOwner,tip)==(s.worldOwner or s.owner) then

            local data=ask(tip.GetPrimaryTooltipData,tip)
            if data and liveUnitKind(num(N.read(data,"type")),s.getter) then
                if s.unitText or str(N.read(data,"guid"))~=s.guid then
                    present(tip,data,"unit")
                    if N.active~=s then return end
                end
                N.changed=true
            end
        end
    end
    if event=="CURSOR_CHANGED" then

        if N.prefs.instantWorldExit and not N.clearing and s.claimed and not s.parked
            and (s.owner==UIParent or s.owner==WorldFrame) and N.contextSource(s)=="worldTip" then
            fade()
        end
        return
    elseif event:find("UNIT_",1,true)==1 then
        if kind=="aura" then
            if event~="UNIT_AURA" or not forUnit(s.arg1,arg) then return end
        elseif kind~="unit" or not forUnit(s.unit,arg) then return end
        if s.companionOnly then
            if event~="UNIT_NAME_UPDATE" and event~="UNIT_PET" then return end
            N.changed=true
        end
        if event=="UNIT_AURA" or event=="UNIT_NAME_UPDATE" then s.effects=nil end
        if event=="UNIT_NAME_UPDATE" and s.dungeonHover then s.focusUntil=nil end
        if kind=="unit" and event:find("UNIT_SPELLCAST_",1,true)==1 then
            N.castEvent(s,event,N.public(baseID))
        end
    elseif event=="PLAYER_FLAGS_CHANGED" then
        if kind~="unit" or not forUnit(s.unit,str(arg) or "player") then return end
    elseif event=="PLAYER_TARGET_CHANGED" then
        if kind~="unit" or not forUnit(s.unit,"player") then return end
    elseif event=="GROUP_ROSTER_UPDATE" then
        if kind~="unit" then return end
        s.groupTime,s.distanceUntil=nil,nil
    elseif event=="RAID_TARGET_UPDATE" then
        if kind~="unit" then return end
    elseif event=="ACTIONBAR_UPDATE_USABLE" then
        if kind~="spell" or s.getter~="GetAction" or N.changed or N.dirty or s.filtered then return end
        local ok,low=ask(C_Spell and C_Spell.IsSpellUsable or IsUsableSpell,s.id)
        if ok==s.spellUsable and low==s.spellLow then return end
    elseif event=="PET_BAR_UPDATE" or event=="PET_BAR_UPDATE_COOLDOWN" then
        if s.getter~="GetPetAction" or (kind~="petaction" and kind~="spell") then return end
    elseif event=="ACTIONBAR_UPDATE_COOLDOWN" or event=="BAG_UPDATE_COOLDOWN" then
        if kind=="item" then
            if not itemClockChanged(s) then return end
        elseif event~="ACTIONBAR_UPDATE_COOLDOWN" or (kind~="petaction" and
            not (kind=="spell" and s.getter=="GetAction")) then return end
    elseif event=="GET_ITEM_INFO_RECEIVED" or event=="ITEM_DATA_LOAD_RESULT" then
        N.itemInfoRev=(N.itemInfoRev or 0)+1
        local id=num(arg)
        if kind=="unit" then
            if id and s.missingGear and s.missingGear[id] then

                if event=="ITEM_DATA_LOAD_RESULT" and baseID==false then s.gearGaveUp=true end
                s.gearRefresh=true;N.dirty=true
            end
            return
        end
        if kind~="item" or not id then return end
        if id~=s.id then
            if s.wornPending and s.compareRows and not s.equipment then
                for i=1,#s.compareRows do
                    local row=s.compareRows[i]
                    if row.header and row.id==id then s.equipment=true;N.dirty=true;break end
                end
            end
            return
        end
        s.eventSpell=nil
        s._inspectKey=nil

        if s.parked and s.place and (s.wornPending or not s.compareRows) and not s.refilled then
            s.equipment=true;s.refilled=true
        end
        N.changed=true
    elseif event=="SPELL_DATA_LOAD_RESULT" then
        local id=num(arg)
        if not id or id<=0 then return end
        if kind=="item" then
            if not itemSpellArrived(s,id) then return end
        elseif (kind~="spell" and kind~="aura") or id~=s.id then return end
        N.changed=true
    elseif event=="SPELL_UPDATE_COOLDOWN" or event=="SPELL_UPDATE_CHARGES" or event=="SPELL_UPDATE_USABLE" then
        if kind=="item" and event=="SPELL_UPDATE_USABLE" and s.useAbility and not s.timed then
            if N.changed or N.dirty then return end
            local ok,low=ask(C_Item and C_Item.IsUsableItem or IsUsableItem,s.link or s.id)
            if ok==s.itemUsable and low==s.itemResource then return end
        elseif kind=="petaction" then
            if event=="SPELL_UPDATE_USABLE" or not s.petSpellID then return end
            local id=num(arg)
            if id~=s.petSpellID and num(baseID)~=s.petSpellID
                and (event~="SPELL_UPDATE_CHARGES" or (id and id>0)) then return end
        else
            if kind~="spell" then return end
            local id=num(arg)
            if id and id>0 and id~=s.id and num(baseID)~=s.id then return end
        end
    elseif event=="PLAYER_EQUIPMENT_CHANGED" then
        if kind~="item" and kind~="equipmentset" and not (kind=="unit" and forUnit(s.unit,"player")) then return end
        if kind=="unit" then s.gearRefresh=true end
        s.equipment=true;s.noOldSet=true;s.facts=nil;s.external.gear=nil
        s.noWornReuse=true;s.compareSince=GetTime();s.refilled=nil
        if kind=="item" and s.wantCompare then s.verifyEquipment=s.compareSince+.16 end
    elseif event=="PLAYER_ENTERING_WORLD" or event=="ZONE_CHANGED_NEW_AREA" then
        if s.dungeonHover then s.focusUntil=nil end
        s.mapTime,s.distanceUntil=nil,nil

        updateScene(s,GetTime())
        if not s.filtered then N.position(s,true) end
    elseif event=="PLAYER_REGEN_DISABLED" or event=="PLAYER_REGEN_ENABLED" then
        N.providers=true
        if s.kind=="unit" then s.prepared=nil;s.inspectAt=nil;s.inspection=nil;s.effects=nil end
        s.equipment=true
    elseif event=="ACTIVE_TALENT_GROUP_CHANGED" or event=="PLAYER_TALENT_UPDATE" or event=="TRAIT_CONFIG_UPDATED" then
        if s.kind~="unit" or (s.unit~="player" and not ask(UnitIsUnit,"player",s.unit)) then return end
        s.prepared=nil
    elseif event=="MODIFIER_STATE_CHANGED" then
        if str(arg) and arg:upper():find("CTRL",1,true) and N.prefs.revealKey~="ctrl" then return end
        if s.factShift~=N.ask(IsShiftKeyDown) then s.facts=nil end
        if kind=="item" and str(arg) and arg:upper():find("SHIFT",1,true) then refillSource(s) end
    elseif event=="CURRENCY_DISPLAY_UPDATE" then
        if kind~="currency" or (num(arg) and arg~=s.id) then return end
    elseif event=="ACHIEVEMENT_EARNED" then
        if kind~="achievement" or (num(arg) and arg~=s.id) then return end
    elseif event=="BAG_UPDATE_DELAYED" then
        N.bagRev=(N.bagRev or 0)+1
        if kind~="item" then return end
        s.facts=nil;s.linkRetry=nil
        s._stockInit,s._bagCount,s._mktInit=nil,nil,nil
    elseif event=="QUEST_LOG_UPDATE" or event=="QUEST_WATCH_UPDATE" then
        if kind~="quest" then return end
    else return end
    if event=="MODIFIER_STATE_CHANGED" or event=="BAG_UPDATE_DELAYED" or event=="PLAYER_EQUIPMENT_CHANGED" then N.providers=true end
    N.dirty=true
end
root:SetScript("OnEvent",function(_,event,...) N.safe(receive,event,...) end)
for _,key in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_LEAVING_WORLD","PLAYER_LOGOUT","UPDATE_CHAT_WINDOWS","UPDATE_MOUSEOVER_UNIT",
    "PLAYER_ENTERING_WORLD","ZONE_CHANGED_NEW_AREA","CVAR_UPDATE","GAME_PAD_ACTIVE_CHANGED","GAME_PAD_CONNECTED","GAME_PAD_DISCONNECTED","LOOT_READY","QUEST_COMPLETE","PLAYER_EQUIPMENT_CHANGED","MERCHANT_SHOW","MERCHANT_UPDATE","INSPECT_READY","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED","AUCTION_HOUSE_SHOW","AUCTION_HOUSE_CLOSED",
    "AUCTION_ITEM_LIST_UPDATE","REPLICATE_ITEM_LIST_UPDATE"}) do pcall(root.RegisterEvent,root,key) end
