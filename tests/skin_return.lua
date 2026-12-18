local errors,observations={},0
local function setup(win)
    win.owner=UIParent
    win.GetAnchorType=function(self)return self.where end
    win.SetAnchorType=function(self,to)self.where=to end
    win.NineSlice=CreateFrame("Frame",nil,win)
    win.NineSlice.TopEdge=CreateFrame("Texture",nil,win.NineSlice)
    win.NineSlice.TopEdge.GetVertexColor=function(self)
        if self.other then return .34,.4,.9,1 end
        return 1,1,1,1
    end
    win:Hide()
    return win
end
setup(t)
local win=setup(CreateFrame("GameTooltip","BuffFrameTooltip",UIParent))
local zone="none"
IsInInstance=function()return zone~="none",zone end
login()
local function audit(frame,label)
    observations=observations+1
    if frame.where~="ANCHOR_CURSOR" or frame.NineSlice:GetAlpha()~=0 then
        errors[#errors+1]=zone.." "..tostring(fighting).." "..label.." "..frame:GetName().." "..frame.where.." "..frame.NineSlice:GetAlpha()
    end
end
local function start(frame,a)
    frame.alpha=a
    frame.where="ANCHOR_NONE"
    if frame==t then
        surface("GetQuestByID",133)
        offer(133,{"임무",secret},5,"quest:133")
    else frame:Show() end
    step(1)
end
for _,area in ipairs({"none","party"}) do
    zone=area;fire("ZONE_CHANGED_NEW_AREA")
    for _,locked in ipairs({false,true}) do
        fighting=locked;fire(locked and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        for _,f in ipairs({t,win}) do
            start(f,.5);eq(f:GetAlpha(),.5);eq(f.NineSlice:GetAlpha(),1)
            f.alpha=1;step(2);audit(f,"fade")
            f:Hide();step(1)
            start(f,1)
            local n=#frames
            f.NineSlice.alpha=1;step(2);audit(f,"stock returned")
            eq(#frames,n)
            f.NineSlice.alpha=.6;step(4);eq(f.NineSlice:GetAlpha(),.6)
            f:Hide();step(1);eq(f.NineSlice:GetAlpha(),.6)
            f.NineSlice.alpha=1
            start(f,1)
            f.NineSlice.TopEdge.other=true;f.NineSlice.alpha=1;step(3)
            eq(f.NineSlice:GetAlpha(),1)
            f:Hide();step(1);f.NineSlice.TopEdge.other=nil
            f.protected=true;start(f,1)
            eq(f.where,"ANCHOR_NONE");eq(f.NineSlice:GetAlpha(),1)
            f:Hide();f.protected=false;step(1)
        end
    end
end
eq(A.metrics.errors,0)
report=observations.." late alpha and border resets, "..#errors.." mismatches"
expect(#errors==0,report.."\n"..table.concat(errors,"\n"))
