local hooks,registrations={},{}
local base=hooksecurefunc
function hooksecurefunc(obj,key,handler)
    if type(obj)=="table" then return base(obj,key,handler) end
    hooks[obj]=key
    registrations[obj]=(registrations[obj] or 0)+1
end
login()
local p=N.prefs
local function window(name)
    local f=CreateFrame("Frame",name)
    f:SetSize(224,140)
    f:Hide()
    return f
end
local a,b=window("PetJournalPrimaryAbilityTooltip"),window("PetJournalSecondaryAbilityTooltip")
local battle,floating=window("PetBattlePrimaryAbilityTooltip"),window("FloatingPetBattleAbilityTooltip")
local one,pair,both,pin="PetJournal_ShowAbilityTooltip","PetJournal_ShowAbilityCompareTooltip","SharedPetBattleAbilityTooltip_SetAbility","FloatingPetBattleAbility_Show"
for _,k in ipairs({one,pair,both,pin}) do _G[k]=function() end end
C_PetJournal={GetPetAbilityInfo=function(id)
    if id==123 or id==456 then return "기술 "..id,101 end
end}
for i=1,3 do fire("ADDON_LOADED","Blizzard_Collections") end
for _,k in ipairs({one,pair,both,pin}) do eq(registrations[k],1,k) end
local function child(f)
    for _,v in ipairs(frames) do if v.parent==f and v.label and v.line then return v end end
end
local function id(f,value)
    local box=child(f)
    if value then
        expect(box and box.on and not box.mouse,"visible, passive badge")
        eq(box.label:GetText(),"기술 ID  "..value)
    else expect(not box or not box.on,"badge should be hidden") end
    eq(f.width,224);eq(f.height,140);eq(f.sizes,1);eq(f:GetAlpha(),1)
end
a:Show();hooks[one](nil,123);id(a,123)
b:Show();hooks[pair](123,456);id(a,123);id(b,456)
hooks[pair](456,123);id(a,456);id(b,123)
hooks[pair](nil,secret);id(a);id(b)
hooks[one](nil,123);a:Hide();id(a);a:Show();id(a)
local info={GetAbilityID=function() return 456 end}
hooks[both](battle,info);battle:Show();id(battle,456)
battle:Hide();hooks[both](battle,info);step(1);battle:Show();id(battle)
hooks[both](battle,info);id(battle,456)
hooks[both](battle,secret);id(battle)
floating:Show();hooks[pin](123);id(floating,123)
local writes=0
local line=child(floating).line
local initial=line.SetColorTexture
line.SetColorTexture=function(self,...)writes=writes+1;initial(self,...)end
for i=1,100 do hooks[pin](123) end
eq(writes,0,"unchanged badge redrew its line")
line.SetColorTexture=initial
local total=#frames
for i=1,200 do hooks[pin](i%2==0 and 123 or 456) end
eq(#frames,total);id(floating,123)
for _,key in ipairs({"noPetAbilityID","disabled"}) do
    p[key]=true;hooks[pin](123);id(floating);p[key]=false
end
p.showIDs=false;hooks[pin](456);id(floating);p.showIDs=true
fighting=true;hooks[pin](456);id(floating);fighting=false
for _,key in ipairs({"protected","blocked"}) do
    a[key]=true;hooks[one](nil,123);id(a);a[key]=false
end
hooks[pin](123);id(floating,123);hooks[pin](500);id(floating)
hooks[pin](123);id(floating,123)
fighting=true;fire("PLAYER_REGEN_DISABLED");id(floating)
fighting=false;fire("PLAYER_REGEN_ENABLED")
hooks[pin](123);id(floating,123);fire("PLAYER_LEAVING_WORLD");id(floating)
hooks[pin](456);p.disabled=true;N.abort();id(floating);p.disabled=false
report="pet ability journal, paired tooltips, battle, pinned, late load, redaction, no resize or frame growth"
