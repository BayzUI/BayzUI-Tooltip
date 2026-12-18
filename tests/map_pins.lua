local title="BayzUI - Dungeon Guide"
local click="클릭: 동선 창 열기 · Shift+클릭: 입구 안내"
local map=CreateFrame("Frame","WorldMapFrame",UIParent)
local pin=CreateFrame("Frame",nil,CreateFrame("Frame",nil,map))
pin.tag=CreateFrame("Frame",nil,pin)
pin.label=pin.tag:CreateFontString()
pin.level=pin.tag:CreateFontString()
pin.pinTemplate="BayzUIRouteGuideWorldPinTemplate"
function pin:GetPinTemplate() return self.pinTemplate end
function pin:GetMap() return map end
local function dungeon(key,name,levels,id,x,y)
    return {key=key,name={ko=name},levels=levels,entrance={map=id,x=x,y=y}}
end
local caves=dungeon("wc","통곡의 동굴","15-24",1413,45.99,36.27)
local mines=dungeon("dm","죽음의 폐광","17-26",1436,42.5,71.7)
local east=dungeon("dmeast","혈투의 전장 동쪽","54-60",1444,64.83,30.24)
local west=dungeon("dmwest","혈투의 전장 서쪽","56-60",1444,60.32,30.17)
local north=dungeon("dmnorth","혈투의 전장 북쪽","56-60",1444,62.48,24.48)

local shared={map=1444,x=60.32,y=30.17,note={ko="공용 입구"}}
local cases={
    {entries={caves},entrances={caves.entrance},rows={1,"불모의 땅  46.0, 36.3"}},
    {entries={mines},entrances={mines.entrance},rows={1,"서부 몰락지대  42.5, 71.7"}},
    {entries={east,west,north},entrances={east.entrance,west.entrance,north.entrance},
        rows={1,"페랄라스  64.8, 30.2",2,"페랄라스  60.3, 30.2",3,"페랄라스  62.5, 24.5"}},
    {entries={east,west,north},entrances={east.entrance,shared,shared},
        rows={1,"페랄라스  64.8, 30.2",2,3,"페랄라스  60.3, 30.2","공용 입구"}},
}
local area
function IsInInstance() return area,area and "party" or "none" end
function t:SetOwner(owner,anchor) self.owner,self.anchor=owner,anchor end
function t:GetAnchorType() return self.anchor end
local function shown()
    t:Show()
    if callbacks.Show then callbacks.Show(t) end
end
function t:SetText(text)
    self:dispatch("OnTooltipCleared")
    self.data,self.info,self.link=nil,nil,nil
    describe({text})
    shown()
    if callbacks.SetText then callbacks.SetText(self,text) end
end
function t:AddLine(text,...)
    self.lines=self.lines+1
    local line=_G["GameTooltipTextLeft"..self.lines]
    line:SetText(text);line:Show()
    _G["GameTooltipTextRight"..self.lines]:Hide()
    if callbacks.AddLine then callbacks.AddLine(self,text,...) end
end
function pin:OnMouseEnter()
    t:SetOwner(self,"ANCHOR_RIGHT")
    t:SetText(title,1,.82,0)
    for _,row in ipairs(self.rows) do
        local entry=self.entries[row]
        if entry then
            t:AddLine(entry.name.ko.."  |cffffffff"..entry.levels.."|r",1,.82,0,true)
        else t:AddLine(row,.8,.8,.8,true) end
    end
    t:AddLine(click,.5,.8,1,true)
    shown()
end
function GameTooltip_Hide() t:Hide() end
function pin:OnMouseLeave() GameTooltip_Hide() end
pin.tag:SetScript("OnEnter",function() pin:OnMouseEnter() end)
pin.tag:SetScript("OnLeave",function() pin:OnMouseLeave() end)
BayzUIRouteGuideWorldPinMixin={OnMouseEnter=pin.OnMouseEnter,OnMouseLeave=pin.OnMouseLeave}
login()
local function inspect(group)
    local text=visible()
    for _,entry in ipairs(group.entries) do
        has(entry.name.ko,text);has(entry.levels,text)
    end
    for _,row in ipairs(group.rows) do
        if type(row)=="string" then
            local at,after=text:find(row,1,true)
            expect(at,"missing "..row)
            expect(not text:find(row,after+1,true),"repeated entrance "..row)
        end
    end
    if group==cases[4] then lacks("62.5, 24.5",text) else lacks("공용 입구",text) end
    for _,d in ipairs({caves,mines,east}) do
        if d~=group.entries[1] then lacks(d.name.ko,text) end
    end
    has(click,text);lacks("Alt",text)
    expect(not (N.active.compare and N.active.compare.on),"map opened duplicate details")
    expect(not (BayzUIFullReadout and BayzUIFullReadout.on),"full readout opened")
end
local function hover(group)
    pin.entries,pin.entrances,pin.rows=group.entries,group.entrances,group.rows
    local before=N.card
    local beforeWasVisible=before and before.on
    local sizes=before and before.sizes or 0
    local shows=before and before.shows or 0

    local hides=before and (before.hides or 0) or 1
    pin.tag:dispatch("OnEnter")
    has(title,visible());inspect(group)
    local first=rect()
    step(1)
    eq(rect(),first,"initial layout changed after Show")
    inspect(group)
    local card=live()
    eq(t:GetOwner(),pin)
    expect(card.sizes-sizes<=1,"title was sized separately")
    eq(card.shows-shows,beforeWasVisible and 0 or 1,"unexpected repeat Show")
    eq(card.hides or 0,hides,"flashed during fill")
    eq(card.x,mx);eq(card.y,my);inside(card)
    local r=rect()
    shown();stable(r,6)
    change("alt",true);eq(rect(),r);inspect(group)
    change("alt",false);eq(rect(),r);inspect(group)
    mx,my=mx+9,my-4;step(1)
    eq(card.x,mx);eq(card.y,my)
    local points=card.points
    stable(rect(),12);eq(card.points,points)
end
local function leave()
    pin.tag:dispatch("OnLeave");step(1)
    expect(not t.on and not N.active and not N.card.on and not N.pump.on,"map hover leaked")
    eq(t:GetAlpha(),1)
end
for _,insideMap in ipairs({false,true}) do
    area=insideMap;fire("ZONE_CHANGED_NEW_AREA")
    for _,combat in ipairs({false,true}) do
        fighting=combat;fire(combat and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        mx,my=478,360
        hover(cases[1]);hover(cases[2]);hover(cases[3]);hover(cases[1]);leave()
        hover(cases[3]);hover(cases[4]);leave()
    end
end
eq(A.metrics.errors,0)
report="map pins, title-only auto Show, pooled owner, separate and shared entrances, field/instance x combat, Alt and cursor"
