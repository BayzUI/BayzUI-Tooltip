-- 긴 설명이 나중에 도착하거나 정보 칸보다 길어도 한 줄로 잘리지 않고 여러 줄로 나와야 한다.
local met=getmetatable(t).__index
function met:IsTruncated()
    if not self.on then return false end
    return not self.wrap and self:GetStringWidth()>self:GetWidth() or self:GetStringHeight()>self:GetHeight()+1
end
UIParent:SetSize(1950,1060);mx,my=640,375
login()
local long="Restores 120 health every second for 12 seconds and lowers all damage taken by 15 percent."
local function whole(needle,label)
    local c=live()
    for _,list in ipairs({c.pool,c.summary,c.moreFields or {}}) do
        for _,r in ipairs(list) do
            for _,side in ipairs({r.left,r.right}) do
                if side.on and (side.text or ""):find(needle,1,true) then
                    expect(not side:IsTruncated(),label.." cut: "..side:GetWidth().."x"..side:GetHeight())
                    return side
                end
            end
        end
    end
    expect(false,label.." missing")
end
local function finish() t:Hide();step(2) end
for _,k in ipairs({{"aura",4,"GetUnitAura"},{"object",6,"GetWorldCursor"},{"quest",5,"GetHyperlink"}}) do
    -- 처음에는 짧은 줄, 같은 줄이 긴 설명으로 바뀜
    surface(k[3],k[1]=="aura" and "player" or nil,1);offer(77,{"Renewal","..."},k[2]);step(2)
    offer(77,{"Renewal",long},k[2]);step(2)
    whole("Restores 120",k[1].." replaced line");finish()
    -- 처음에는 제목만, 설명 줄이 나중에 붙음
    surface(k[3],k[1]=="aura" and "player" or nil,1);offer(78,{"Renewal"},k[2]);step(2)
    offer(78,{"Renewal",long},k[2]);step(2)
    whole("Restores 120",k[1].." added line");finish()
end
-- 제목을 띄운 뒤 다른 애드온이 설명을 덧붙이는 일반 툴팁
t:dispatch("OnTooltipCleared");t.data,t.link=nil,nil;surface()
describe({"Button"});t:Show();callbacks.Show(t);step(2)
describe({"Button",long});N.changed=true;callbacks.Show(t);step(2)
whole("Restores 120","plain added line");finish()
-- 아이템 정보 칸의 긴 획득처 (처음부터 / 나중에)
for id,late in pairs({[501]=false,[502]=true}) do
    location=""
    if not late then N.sources[id]="Quartermaster Hollowmane, Barrow Deeps reputation vendor" end
    surface("GetItemByID",id);offer(id,{"Token","Bind on pickup"},1);step(2)
    N.sources[id]="Quartermaster Hollowmane, Barrow Deeps reputation vendor"
    N.dirty=true;step(3)
    whole("Quartermaster","item source "..id);finish()
end
eq(A.metrics.errors,0)
