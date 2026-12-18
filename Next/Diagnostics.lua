local _,N=...
local D={api=1}

local waits,head={},0
function N.firstPaint(s)
    if s.measured then return end
    s.measured=true
    head=head%1000+1
    waits[head]=math.max(0,math.floor(1000*(GetTime()-(s.revealed or s.started))+.5))
    s.firstMs=waits[head]
end
function N.timing()
    local samples={}
    for i=1,#waits do samples[i]=waits[i] end
    table.sort(samples)
    local n=#samples
    if n==0 then return N.text("첫 표시 표본 없음","No first paints") end
    local label=N.text("첫 표시 %d회   P95 %dms   최장 %dms","First paint n=%d   P95 %dms   max %dms")
    return string.format(label,n,samples[math.ceil(n*.95)],samples[n])
end

local visits,visitIndex={},0
function N.observeBagFrame(s)
    local card=N.card
    if not card or not s.plan or not s.place then return end
    local v=s.visit
    if not v then
        visitIndex=visitIndex%8+1
        v=visits[visitIndex] or {}
        visits[visitIndex]=v

        v.id,v.width,v.height=s.id,card:GetWidth(),card:GetHeight()
        v.firstMs=s.firstMs or 0
        v.drop,v.stock=s.dropY,s.stockY
        v.frames,v.gaps,v.changes,v.leaks,v.sideGaps=0,0,0,0,0
        s.visit=v
    end
    v.frames=v.frames+1
    if not card:IsShown() then v.gaps=v.gaps+1 end
    if math.abs(card:GetWidth()-v.width)>.01 or math.abs(card:GetHeight()-v.height)>.01 then v.changes=v.changes+1 end
    v.drop,v.stock=s.dropY,s.stockY
    if not s.parked and s.tip:IsShown() and N.num(s.tip:GetAlpha())==1 then v.leaks=v.leaks+1 end
    if s.compare and not s.noSpace and (not s.compare:IsShown() or s.other and not s.other:IsShown()) then
        v.sideGaps=v.sideGaps+1
    end
end
local function yes(v)
    return v and "+" or "-"
end
local function installedModules()

    local info=C_AddOns and C_AddOns.GetAddOnInfo or GetAddOnInfo
    local count=N.num(N.ask(C_AddOns and C_AddOns.GetNumAddOns or GetNumAddOns)) or 0
    local found={}
    for i=1,count do
        local row=N.ask(info,i)
        local name=N.str(row) or N.str(N.read(row,"name"))
        if name then found[name]=true end
    end
    return function(name)
        return found[name] or N.ask(C_AddOns and C_AddOns.IsAddOnLoaded or IsAddOnLoaded,name)==true
    end
end

function N.checkRuntime()
    local T=N.text
    local installed=installedModules()
    local version,build=N.ask(GetBuildInfo)
    local types=Enum and Enum.TooltipDataType or {}
    local mount=C_MountJournal
    local spell=N.num(N.ask(mount and mount.GetDynamicFlightModeSpellID))
    local flight=spell and spell>0 and N.ask(C_Spell and C_Spell.DoesSpellExist,spell)
    local rows={
        T("가방 검사  ·  ","Bag check  ·  ")..(N.str(version) or "?").."  "..(N.str(build) or "?"),
        T("ID   크기   프레임   숨김/크기/원본/비교   획득/보유 Y   ms","ID   Size   Frames   Hide/Size/Native/Side   Source/Bag Y   ms"),
    }
    for offset=0,math.min(3,#visits-1) do
        local v=visits[(visitIndex-1-offset)%8+1]
        rows[#rows+1]=string.format("%d   %.2fx%.2f   %d   %d/%d/%d/%d   %s/%s   %d",
            v.id,v.width,v.height,v.frames,v.gaps,v.changes,v.leaks,v.sideGaps,
            v.drop or "-",v.stock or "-",v.firstMs)
    end
    rows[#rows+1]=N.timing()
    rows[#rows+1]=T("오류 ","Errors ")..N.api.metrics.errors.."    "..T("연동 오류 ","Provider errors ")..(N.api.metrics.providerErrors or 0)
    rows[#rows+1]=T("클라이언트 기능 확인    + 있음    - 미검출","Client probes     + present     - not detected")
    local function check(a,b,c,d,e,f)
        rows[#rows+1]=a.." "..yes(b).."    "..c.." "..yes(d)..(e and "    "..e.." "..yes(f) or "")
    end
    check("M+ rating",C_PlayerInfo and C_PlayerInfo.GetPlayerMythicPlusRatingSummary,"Scenario",C_ScenarioInfo and C_ScenarioInfo.GetUnitCriteriaProgressValues,"EJ",installed("Blizzard_EncounterJournal"))
    check("Challenge UI",ChallengeMode_LoadUI,"Active API",C_ChallengeMode and C_ChallengeMode.IsChallengeModeActive,"Keystone",types.Keystone)
    check("Flight spell",spell and spell>0,"Maps API",C_ChallengeMode and C_ChallengeMode.GetMapTable,"Affix API",C_ChallengeMode and C_ChallengeMode.GetAffixInfo)
    check("Skyriding",flight,"Swap",mount and mount.SwapDynamicFlightMode,"XP bar",MainStatusTrackingBarContainer or MainMenuExpBar)
    check("Pet journal",C_PetJournal and C_PetJournal.GetPetInfoBySpeciesID,"Pet",types.BattlePet,"Pet ability",types.BattlePetAbility)
    check("Transmog",C_TransmogCollection and C_TransmogCollection.GetSourceInfo,"Illusion",types.TransmogIllusion,"Set",types.TransmogSet)
    check("Glyph UI",installed("Blizzard_GlyphUI"),"Maw",types.MawPower,"Conduit",types.Conduit or types.EnhancedConduit)
    check("Azerite",types.AzeriteEssence,"Runeforge",types.RuneforgePower,"Appearance",types.TransmogAppearance)
    check("Item expansion",GetExpansionDisplayInfo,"Enchant",Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.ItemEnchantmentPermanent,"Guild",GetGuildRosterInfo)
    check("Guild club",C_Club and C_Club.GetGuildClubId,"Note API",C_GuildInfo and C_GuildInfo.CanViewOfficerNote,"Currency",N.str(CURRENCY_BUTTON_TOOLTIP_CLICK_INSTRUCTION))
    check("Illusion API",C_TransmogCollection and C_TransmogCollection.GetIllusionInfo,"Set API",C_TransmogSets and C_TransmogSets.GetSetInfo,"Source API",C_TransmogCollection and C_TransmogCollection.GetSourceItemID)
    N.openText(rows)
end
local function visibleSession()
    local s=N.active
    if s and s.claimed and not s.filtered and not N.clearing and N.card and N.card:IsShown() then return s end
end
local function sample(frame)
    if frame==GameTooltip then return visibleSession() end
    if not frame or frame~=_G.BayzUIDevCheckTip or N.ask(frame.IsForbidden,frame) then return nil end
    local data=N.ask(frame.GetPrimaryTooltipData,frame)
    local code=N.read(data,"type")
    local types=Enum and Enum.TooltipDataType
    if not code or not types then return nil end
    local name
    for _,k in ipairs({"Item","Quest","Unit","Spell","Object"}) do
        if types[k]==code then name=k:lower();break end
    end
    if not name then return nil end
    local s=N.subject(frame,name,data)
    if not s then return nil end
    s.external={}
    N.summarize(s)
    return s
end
function D.IsOwnTooltip(frame) return frame==GameTooltip or (frame~=nil and frame==_G.BayzUIDevCheckTip) end
function D.IsWaiting(frame) return frame==GameTooltip and N.api.IsTooltipWaiting(frame) end
function D.CardBorders() return visibleSession()~=nil end
function D.TagText() return "BayzUI - " end
function D.Windows() return {"BayzUIFullReadout","BayzUIReadoutPreferences"} end
function D.Slash() return {"BAYZUIREADOUT"} end
function D.Block(frame)
    local s=sample(frame)
    if not s or not N.linesEnabled() then return {} end
    local data={}
    for i=1,2 do
        local row=i==1 and s.top or s.next
        if row then data[#data+1]={text=row[1],right=row[2]} end
    end

    if frame~=GameTooltip then
        data[#data+1]={text="",right="BayzUI - Tooltip",tag=true}
    end
    return data
end
function D.Snapshot()
    local m=N.api.metrics
    local s=visibleSession()
    return {ticket=s and s.serial,kind=s and s.kind,shown=s~=nil,
        width=s and s.width,height=s and s.height,left=s and s.x,bottom=s and s.y,
        opens=m.opens,paints=m.paints,stale=m.stale,fallback=m.fallback,errors=m.errors}
end
function N.registerDiagnostics()
    if type(BayzUI_DevAPI)~="table" then BayzUI_DevAPI={} end
    if type(BayzUI_DevAPI.addons)~="table" then BayzUI_DevAPI.addons={} end
    BayzUI_DevAPI.addons[N.name]=D
end
