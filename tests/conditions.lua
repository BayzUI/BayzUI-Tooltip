function cases.test_data_runtime_rapid_switch()
    login()
    local hits=0
    register("rapid",function(c) hits=hits+1;return {"rapid:"..c.id} end)
    for i=1,128 do item(i) end
    item(2589);eq(hits,0);step(1);eq(hits,1);has("rapid:2589")
    item(6948);stop();step(5);eq(hits,1)
end

function cases.test_data_runtime_name_limits()
    login()
    local asks=0
    C_TooltipInfo.GetHyperlink=function() asks=asks+1 end
    local ticket
    for i=1,1400 do offer(i,{"이름"..i},5);ticket=ticket or A.Current() end
    step(5);eq(asks,0);expect(not A.Publish(ticket,"objective","과거","퀘스트",true))
    has("이름1400",visible());lacks("과거");stop();expect(not N.active)
end

function cases.test_data_runtime_scoped_updates()
    login()
    local h=0
    BayzUI_Data={PeekVerifiedTooltip=function(_,_,k)
        if k=="source" then h=h+1;return {verified=true,label="획득처",value="상인"..h} end
    end}
    item(10);step(2);has("상인1")
    for i=1,50 do expect(not A.Invalidate("item",9,"source"));step(1) end
    eq(h,1);A.Invalidate("item",10,"craft");step(1);eq(h,1)
    expect(A.Invalidate("item",10,"source"));step(1);eq(h,2);has("상인2");lacks("상인1")
end

function cases.test_data_runtime_shift_and_caps()
    login()
    local calls=0
    register("shift",function(c) calls=calls+1;return {c.shift and "자세히" or "간단히"} end,nil,{contextVersion=function()return 4 end})
    item(1);step(1);has("간단히");change("shift",true);has("자세히");lacks("간단히")
    change("shift",false);has("간단히");eq(calls,2)
    for i=2,1000 do item(i);step(1) end
    local n=calls;item(999);step(1);eq(calls,n);item(1);step(1);eq(calls,n+1)
end

function cases.test_data_runtime_spell_before_refill()
    login()
    surface("GetMerchantItem",9)
    local r=item(2589,{"물약"})
    fire("SPELL_DATA_LOAD_RESULT",1234);stable(r,5);lacks("사용 효과")
    describe({"물약","사용 효과: 회복"});stable(r,1);has("회복",visible())
    stop();item(2589,{"물약"});step(30);lacks("회복",visible())
end

function cases.test_data_runtime_craft_off_fill()
    login()
    local calls=0
    register("recipe",function(c)
        calls=calls+1
        expect(A.Publish(c.ticket,"craft","제작비","7은",true))
    end)
    local r=item();eq(calls,0);lacks("제작비");stable(r,5);eq(calls,1);has("7은",visible())
    expect(not A.Publish(A.Current(),"craft","제작비","10은",false));has("7은")
end

function cases.test_tooltip_item_width_recovers_after_refill()
    login()
    surface("GetInventoryItem","player",9)
    local r=item();expect(N.card.width>180);t:SetWidth(12)
    local long=string.rep("원정대 ",38)
    push("source","장소",long);stable(r,4);readall(long)
end

function cases.test_tooltip_whole_addon_load()
    login()
    local cb=post[1];login();eq(post[1],cb)
    for i=1,7 do eq(type(post[i]),"function") end
    eq(D.api,1);eq(A.ShowDelay(),0)
    expect(A.db.general==BayzUI_TooltipDB.general)
    unit();offer(11,{"주문"},3);has("주문",visible());item()
    expect(BINDING_NAME_BAYZUIREADOPTIONS and BINDING_NAME_BAYZUIREADDETAIL)
end

function cases.test_tooltip_block_renderer()
    login()
    local n=0
    register("once",function() n=n+1;return {"결과"} end)
    local r=item();step(1);local points=N.card.points
    for i=1,10 do item();stable(r,1,.20) end
    eq(n,1);eq(points,N.card.points);expect(not N.card.mouse);has("결과");stop()
end

function cases.test_tooltip_block_name_line()
    login()
    item(4,{"장비","","BayzUI - Tooltip","BayzUI - Tooltip"," "})
    eq(#N.active.body,2);local _,n=visible():gsub("BayzUI %- Tooltip","");eq(n,1)
    stop();item(4,{"장비"});lacks("BayzUI - Tooltip",visible())
end

function cases.test_tooltip_min_width_insets()
    login()
    UIParent:SetWidth(325)
    t:SetWidth(380);item();inside(N.card)
    local row=N.card.summary[1]
    expect(row.left.x+row.left.width<row.right.x)
    expect(row.right.x+row.right.width<=N.card.width-8)
    eq(t.width,380)
end

function cases.test_tooltip_min_width_given_back_1204()
    login()
    t:SetWidth(38);item();push("source","위치",string.rep("장소",100));stop()
    eq(t:GetWidth(),38);offer(66,{"짧은 주문"},3);expect(N.card.on);stop();eq(t:GetWidth(),38)
end

function cases.test_tooltip_model_padding_once_1204()
    login()
    local r=unit()
    for i=1,3 do change("alt",true);stable(r,2);eq(N.active.figure,92);expect(N.card.model.on and not N.active.compare)
        change("alt",false);stable(r,1) end
end

function cases.test_tooltip_long_rows_next_line_1204()
    login()
    local r=item()
    local text=string.rep("하이잘 정상 · 지하굴 ",60)
    expect(not A.Publish(A.Current(),"source","출처",string.rep("가",900),true))
    push("source","출처",text);stable(r,4);readall(text)
end

function cases.test_tooltip_wraps_unbroken_text_and_columns()
    login()
    local a,b=string.rep("가",210),string.rep("B",180)
    local r=item(2,{"제목",a,"다음"})
    GameTooltipTextRight2.text=b;GameTooltipTextRight2:Show()
    fire("ITEM_DATA_LOAD_RESULT",2);stable(r,1)
    has(a);has(b);has("다음",visible());readall(b)
end

function cases.test_tooltip_comparison_wraps_at_its_native_width()
    login()
    local msg=string.rep("착용 정보 ",70)
    C_TooltipInfo.GetInventoryItem=function()return{lines={{leftText="착용"},{leftText=msg}}}end
    local r=equip();push("price","시세","7은");stable(r,3)
    has("7은");has(msg);expect(N.active.compare.rows[2].wrap);readall(msg)
end

function cases.test_tooltip_bag_and_equipped_comparison_share_stable_display()
    TooltipComparisonManager={tooltip=t,AnchorShoppingTooltips=function() end}
    GameTooltip_SuppressAutomaticCompareItem=function(frame) frame.suppressAutomaticCompareItem=true end
    Enum.TooltipComparisonMethod={Single=1}
    C_TooltipComparison={
        GetItemComparisonInfo=function()return {method=1} end,
        GetItemComparisonDelta=function(_,worn)return {"증감 "..worn.hyperlink} end
    }
    t.RefreshData=function()end
    login()
    A.db.item.showEquipCompare=false;A.SyncEquipCompare()
    surface("GetBagItem",0,1)
    local r=equip();local side=N.active.compare
    inside(side);expect(not side.mouse)
    change("shift",false);expect(not side.on);stable(r,4);stop()

    A.db.item.showEquipCompare=true;A.SyncEquipCompare()
    GetInventoryItemLink=function(_,id) if id==13 or id==14 then return "item:"..id end end
    C_TooltipInfo.GetInventoryItem=function(_,id)
        return {lines={{leftText="장신구 "..id},{leftText="장비 효과 "..id}}}
    end
    local function native(width,scale)
        local p=CreateFrame("GameTooltip")
        function p:GetEffectiveScale()return scale end
        function p:GetPoint(i)
            if i==2 then return unpack(self.second) end
            return unpack(self.anchor)
        end
        function p:GetNumPoints()return self.second and 2 or self.anchor and 1 or 0 end
        function p:ClearAllPoints()self.anchor=nil;self.second=nil end
        function p:SetPoint(...)
            if self.anchor and self.anchor[1]~=(...) then self.second={...} else self.anchor={...} end
            self.moves=(self.moves or 0)+1
        end
        p:SetPoint("LEFT",t,"RIGHT",77,66)
        p:SetPoint("TOP",t,"TOP",2,8)
        p:SetOwner(t);p:SetSize(width,240);p:Show()
        return p
    end
    location="INVTYPE_TRINKET";mx=1450;my=770
    surface("GetBagItem",0,2)
    r=item(44,{"새 장신구","비교"},"item:44")
    has("증감 item:13");has("증감 item:14")
    has("장신구 13");has("장비 효과 14");inside(N.active.compare)
    eq(t.suppressAutomaticCompareItem,true)
    t.suppressAutomaticCompareItem=false
    N.preCompare(t,{id=999});eq(t.suppressAutomaticCompareItem,false)
    N.preCompare(t,{id=44});eq(t.suppressAutomaticCompareItem,true)
    local p=native(225,1);ShoppingTooltip1=p
    stable(r,1);eq(p:GetAlpha(),0);eq(p.anchor[2],t)
    local q=native(360,.75);ShoppingTooltip2=q
    stable(r,1);eq(q:GetAlpha(),0);eq(q:GetNumPoints(),2)
    local first,second=N.active.compare,N.active.other
    expect(first and first.on and second and second.on)
    inside(first);inside(second)
    has("장신구 13",first.rows[1].text);has("장신구 14",second.rows[1].text)
    eq(first.x+first.width+7,N.card.x);eq(second.x+second.width+7,first.x)
    eq(first.y+first.height,N.card.y+N.card.height);eq(second.y+second.height,first.y+first.height)
    local x,y,xx,yy=first.x,first.y,second.x,second.y
    local moves=p.moves+q.moves

    for i=1,1400 do
        N.clearing=i%2==0
        p:ClearAllPoints();p:SetPoint("TOP",t,"TOP",0,i%2*320);p:SetPoint("RIGHT",t,"LEFT",77,66)
        p:SetAlpha(1);q:SetAlpha(1)
        callbacks.AnchorShoppingTooltips(TooltipComparisonManager)
        eq(p:GetAlpha(),0);eq(q:GetAlpha(),0)
        eq(p.anchor[2],t);eq(p:GetNumPoints(),2);eq(q:GetNumPoints(),2)
        eq(first.x,x);eq(first.y,y);eq(second.x,xx);eq(second.y,yy)
        expect(first.on and second.on and N.card.on)
        N.clearing=nil
    end
    eq(p.moves+q.moves,moves+2800)
    t:SetAlpha(1);callbacks.RefreshData(t);eq(t:GetAlpha(),0);eq(p.anchor[2],t)
    stable(r,45);eq(p.moves+q.moves,moves+2800)
    q:Hide();stable(r,1);eq(q:GetAlpha(),1);eq(q.anchor[4],77);eq(q:GetNumPoints(),2);eq(q.second[5],8)
    p:Hide();stable(r,1);eq(p:GetAlpha(),1);expect(N.active.compare.on)
    p:SetOwner({});p:Show();stable(r,1);expect(N.active.compare.on);eq(p:GetAlpha(),1)
    p:SetOwner(t);p.protected=true;stable(r,5);eq(p:GetAlpha(),1)
    p.protected=false;fighting=true;stable(r,8);eq(p:GetAlpha(),1)
    fighting=false;mx=22;my=722;step(2);eq(first.x,N.card.x+N.active.width+7);eq(p:GetAlpha(),0)
    stop();eq(p:GetAlpha(),1);expect(not first.on and not second.on);expect(not t.suppressAutomaticCompareItem)
    p:Hide();location="INVTYPE_FINGER"
    GetInventoryItemLink=function(_,id) if id==11 or id==12 then return "item:"..id end end
    item(46);has("장비 효과 11");has("장비 효과 12");stop()
    surface("GetInventoryItem","player",11)
    item(11);lacks("장비 효과 11");has("장비 효과 12");stop()
end

function cases.test_tooltip_providers()
    local n=0
    BayzUITooltipProviders={{id="early",kinds="item",rows=function()return {"먼저"} end}}
    login()
    register("error",function()n=n+1;error("fault")end)
    register("later",function()return {"나중"} end)
    item();step(1);has("먼저");has("나중")
    for i=1,10 do item(i);step(1) end
    eq(n,3);eq(A.metrics.providerErrors,3);has("나중")
    step(1,11);item(123);step(1);eq(n,4)
end

function cases.test_tooltip_dispatcher_gates()
    login()
    local other=CreateFrame("GameTooltip")
    post[1](other,{id=8});expect(not N.active);eq(other:GetAlpha(),1)
    local r=item(10);local ticket=A.Current()
    post[3](t,{type=3,id=24});stable(r,1);eq(A.Current(),ticket)
    local hidden={type=1,id=3}
    issecrettable=function(v)return v==hidden end
    post[1](t,hidden);expect(not N.active);eq(t:GetAlpha(),1)
end

function cases.test_tooltip_card_border_alpha()
    login()
    local r=item();t:SetAlpha(1);stable(r,1)
    for _,edge in ipairs(N.card.edges)do expect(edge.opacity>0 and edge.on)end
    t:SetAlpha(.65);step(1);eq(t:GetAlpha(),.65);expect(not N.card.on)
    t:SetAlpha(1);item();stop()
end

function cases.test_tooltip_placement_owners()
    login()
    for _,name in ipairs({"BayzUIUtility","BayzUIBagsSlot1","CharacterWristSlot"}) do
        t.owner=CreateFrame("Button",name,UIParent)
        local btn=t.owner;item();step(2);eq(t:GetOwner(),btn);inside(N.card)
        btn:Hide();step(1);expect(not N.active and not N.card.on);eq(t:GetAlpha(),1)
    end
end

function cases.test_tooltip_cursor_side_kept_1205()
    login()
    N.prefs.offsetX,N.prefs.offsetY=18,18
    mx=1270;my=260;item();local x=N.card.x
    expect(x+N.card.width<mx)
    for _,dx in ipairs({2,3,15,38}) do mx=1270-dx;step(1);eq(N.card.x,x-dx);expect(N.card.x+N.card.width<mx) end
end

function cases.test_tooltip_stationary_refill_preserves_visible_position()
    login()
    local r=item();t:SetSize(450,500);stable(r,2)
    local x,y=N.card.x,N.card.y;mx=612;my=454;step(1);eq(N.card.x,x+12);eq(N.card.y,y+4)
    UIParent.GetEffectiveScale=function()return .75 end
    N.prefs.offsetX=31;N.prefs.offsetY=12
    mx=300;my=300;step(1);eq(N.card.x,431);eq(N.card.y,412)
    local count=N.card.sizes;local shown=N.card.shows
    for frame=1,120 do
        mx=300+frame*.75;my=300+frame*.75;step(1)
        eq(N.card.x,431+frame);eq(N.card.y,412+frame)
        eq(N.card.sizes,count);eq(N.card.shows,shown)
    end
    stable(rect(),120)
    N.prefs.hideInCombat="item";fighting=true;fire("PLAYER_REGEN_DISABLED");step(1)
    expect(not N.card.on);eq(t:GetAlpha(),0)
    change("shift",true);step(1);live();change("shift",false);step(1);expect(not N.card.on)
    fighting=false;fire("PLAYER_REGEN_ENABLED");step(1);live()
    IsInInstance=function()return true,"party" end
    N.prefs.hideInInstance="spell";stop();offer(100,{"치유"},3);step(1);expect(not N.card.on)
    change("shift",true);step(1);live()
end

function cases.test_tooltip_world_unit_size_refresh_keeps_cursor_offset()
    login()
    mx=1360;my=810;t.owner=UIParent
    local anchors=0
    t.GetAnchorType=function()return "ANCHOR_NONE" end
    t.SetAnchorType=function(_,value)eq(value,"ANCHOR_CURSOR");anchors=anchors+1 end
    N.defaultCursor(t,t.owner);eq(anchors,1)
    fighting=true;N.defaultCursor(t,t.owner);fighting=false
    t.IsProtected=function()return true end;N.defaultCursor(t,t.owner);t.IsProtected=nil
    N.defaultCursor(t,{});t.GetAnchorType=function()return "ANCHOR_RIGHT" end
    N.defaultCursor(t,t.owner);eq(anchors,1)
    local r=unit();local x,y=N.card.x,N.card.y
    describe({"달빛","추가 설명","정보"});stable(r,3);mx=1322;step(1);eq(N.card.x,x-38);eq(N.card.y,y)
end

function cases.test_tooltip_combat_party_spell_pin_through_native_refill()
    login()
    fighting=true;t.owner=CreateFrame("Button","PartyMember1")
    offer(15,{"치유"},3);local r=rect();t.GetWidth=function() return secret end
    offer(15,{"치유","즉시 시전"},3);stable(r,4);has("즉시 시전");eq(t.owner.name,"PartyMember1")
end

function cases.test_tooltip_bag_comparison_stays_put_during_one_pixel_refills()
    t.SetBagItem=function()end
    login()
    location="INVTYPE_WRIST"
    surface("GetBagItem",0,2)
    offer(55,{"잠시만 기다리세요"},1)
    describe({"손목","힘 +12","착용 효과: 회복력 증가"})
    callbacks.SetBagItem(t,0,2)
    local current=rect();has("힘 +12",visible());has("회복력 증가",visible())
    t:Hide();offer(55,{"손목","힘 +12","착용 효과: 회복력 증가"},1)
    eq(t:GetAlpha(),0);stable(current,4);stop();surface(nil)
    mx=1380;my=840
    local r=equip();local p=N.active.compare;local x=p.x
    for i=1,10 do t:SetWidth(200+i%2);stable(r,1);eq(p.x,x) end
    expect(p.x+p.width<N.card.x);mx=mx-8;step(1);eq(p.x,x-8);inside(p)
    stop()
    local hovered=true
    local currentID=55
    local liveSlot=CreateFrame("Button","BayzUIBagsSlot74")
    liveSlot.IsMouseOver=function()return hovered end
    liveSlot:Show()
    C_Container={GetContainerItemInfo=function()return{itemID=currentID}end}
    t:SetOwner(liveSlot);surface("GetBagItem",0,2)
    offer(55,{"조회 중"},1);callbacks.SetBagItem(t,0,2)
    describe({"손목","힘 +12","착용 효과: 회복력 증가","사용 효과: 5초 동안 보호"})
    step(1);local g=rect();expect(N.active.parked and not t.on);has("5초 동안 보호",visible())
    local points=N.card.points;local hides=N.card.hides
    stable(g,120)
    eq(N.card.points,points);eq(N.card.hides,hides);expect(not t.on)
    hovered=false;step(1);expect(not N.active and not N.card.on and not N.pump.on)
    hovered=true;t:SetOwner(liveSlot);offer(55,{"손목","힘 +12","착용 효과: 회복력 증가"},1)
    callbacks.SetBagItem(t,0,2);step(1);expect(N.active.parked)
    currentID=99;fire("BAG_UPDATE_DELAYED");step(1);expect(not N.active and not N.card.on)
    C_Container.GetContainerItemInfo=function()return{itemID=99,itemName="아뮬렛",hyperlink="item:99"}end
    local ready=false
    C_TooltipInfo.GetBagItem=function(bag,slot)
        if not ready then return {id=12,lines={{leftText="잘못된 물건"},{leftText="오래된 효과"}}} end
        return {id=99,lines={{leftText="아뮬렛"},{leftText="귀속 아이템"},{leftText="목"},{leftText="화염 저항 +15"}}}
    end
    t:SetOwner(liveSlot);offer(99,{"조회 중","추가 정보","자료 제공"},1);callbacks.SetBagItem(t,0,2)
    step(1);expect(not N.active.parked and not N.active.plan)
    ready=true;fire("ITEM_DATA_LOAD_RESULT",99);step(6,.03)
    expect(N.active.parked);has("화염 저항",visible());has("자료 제공",visible());lacks("오래된 효과");lacks("조회 중")
    stable(rect(),120)
    hovered=false;step(1)
    liveSlot.UpdateTooltip=function()error("owner refresh must stay native")end
    hovered=true;t:SetOwner(liveSlot);offer(99,{"조회 중","추가 출처","모듈 이름"},1)
    N.active.link=nil;N.active.variant=nil;step(1)
    expect(not N.active.parked and not N.active.plan);eq(N.active.link,"item:99")
    t:Hide()
    offer(99,{"아뮬렛","귀속 아이템","목","화염 저항 +15"},1)

    describe({"아뮬렛","귀속 아이템","목","화염 저항 +15","판매 가격 5","장비 평가 +3.4"})
    step(1);expect(N.active.parked);has("장비 평가 +3.4",visible());has("화염 저항",visible())
    local px,py=N.card.x,N.card.y
    mx=mx+4;my=my-5;step(1);eq(N.card.x,px+4);eq(N.card.y,py-5)
    stable(rect(),120)
    hovered=false;step(1);hovered=true
    t:SetOwner(liveSlot);offer(99,{"아뮬렛","귀속 아이템","목","화염 저항 +15","평가 +2"},1)
    callbacks.SetBagItem(t,0,2)
    expect(N.active.claimed and N.active.measured and N.card.on,"ready slot must paint on the post-call")
    has("평가 +2",visible());stable(rect(),10)

    hovered=false;step(1);hovered=true
    local focused=true
    local liveLink="item:99:1"
    liveSlot.IsMouseMotionFocus=function()return focused end
    liveSlot.bzEntry={id=99,sources={{bag=0,slot=2}}}
    A.db.item.showEquipCompare=true;A.SyncEquipCompare()
    location="INVTYPE_TRINKET"
    GetInventoryItemLink=function(_,slot) if slot==13 or slot==14 then return "item:"..slot end end
    C_TooltipInfo.GetBagItem=nil
    C_TooltipInfo.GetInventoryItem=function(_,slot)return {lines={{leftText="장신구 "..slot},{leftText="효과 "..slot}}}end
    C_Container.GetContainerItemInfo=function()return {itemID=99,hyperlink=liveLink}end
    local function hold()
        focused=true
        t:SetOwner(liveSlot);offer(99,{"두 장신구","귀속","장신구","사용 효과: 회복"},1,liveLink)
        callbacks.SetBagItem(t,0,2);step(1)
        expect(N.active.parked and N.active.compare.on and N.active.other.on)
        return rect(),N.active.compare,N.active.other
    end
    local function closed()
        step(1);expect(not N.active and not N.card.on and not N.pump.on and not t.on)
    end
    local box,one,two=hold()
    local h1,h2=one.hides,two.hides
    stable(box,2100,1/60)

    local originalLink,originalInfo=GetInventoryItemLink,C_TooltipInfo.GetInventoryItem
    GetInventoryItemLink=function(_,slot)return "|cffff0000|Hitem:"..slot.."|h[]|h|r" end
    C_TooltipInfo.GetInventoryItem=function()return {lines={{leftText="[]"}}} end
    fire("GET_ITEM_INFO_RECEIVED",99);stable(box,8,1/60)
    has("효과 13");has("효과 14");lacks("[]")
    N.active.equipment=true;N.dirty=true;stable(box,2,1/60)
    has("효과 13");has("효과 14");lacks("[]")
    GetInventoryItemLink=function(_,slot)return slot==13 and "item:13:2" or "item:14" end
    N.active.equipment=true;N.dirty=true;stable(box,2,1/60)
    lacks("효과 13");has("효과 14")
    GetInventoryItemLink,C_TooltipInfo.GetInventoryItem=originalLink,originalInfo
    fire("PLAYER_EQUIPMENT_CHANGED",13);stable(box,4,1/60)
    has("효과 13");has("효과 14")
    liveLink="|cff0070dd|Hitem:99:1|h[다른 이름]|h|r";fire("BAG_UPDATE_DELAYED")
    stable(box,4,1/60)
    liveLink=nil;fire("BAG_UPDATE_DELAYED")
    stable(box,6,1/60);expect(N.active.linkRetry~=nil)
    liveLink="item:99:1";stable(box,8,1/60);expect(N.active.linkRetry==nil)
    eq(one.hides,h1);eq(two.hides,h2)
    t:FadeOut();stable(box,1)
    focused=false;stable(box,1)
    expect(one.on and two.on)
    focused=true;stable(box,5);eq(one.hides,h1);eq(two.hides,h2)
    focused=false;stable(box,1);closed();expect(not one.on and not two.on)
    hold();focused=false;mx=mx+1;closed()
    hold();focused=false;fighting=true;fire("PLAYER_REGEN_DISABLED");closed()
    fighting=false;fire("PLAYER_REGEN_ENABLED")
    hold();liveLink=nil;fire("BAG_UPDATE_DELAYED");step(30,1/60)
    closed();has("timeout",N.lastBag);liveLink="item:99:1"
    hold();liveLink="item:99:2";fire("BAG_UPDATE_DELAYED");closed();has("variant",N.lastBag)
    liveLink="item:99:2:Player-AB"
    hold()
    liveLink="|cnITEM_EPIC_COLOR:|Hitem:99:2:Player-AB|h[장신구]|h|r"
    fire("BAG_UPDATE_DELAYED");step(1);expect(N.active and N.active.parked)
    liveLink="item:99:2:Player-CD";fire("BAG_UPDATE_DELAYED");closed();has("variant",N.lastBag)
    liveLink="item:99:1"
    hold();focused=false;liveLink="item:99:2";fire("BAG_UPDATE_DELAYED");closed()
    hold();focused=false;step(1);focused=true;liveSlot.bzEntry.sources[1].slot=3;closed()
    liveSlot.bzEntry.sources[1].slot=2
    hold();focused=false;t:SetOwner(CreateFrame("Frame"));t:Show();step(1)
    expect(not N.active and not N.card.on and t.on and t:GetAlpha()==1);t:Hide()
    hold();focused=false;liveSlot:Hide();closed()
end

function cases.test_tooltip_same_stack_slot_keeps_width_during_variant_refresh()
    login()
    surface("GetBagItem",0,2);local r=item(5);local key=A.Current()
    item(5,{"재료","수량","긴 설명"},"item:5:1:0");stable(r,1);eq(A.Current(),key)
    item(5,{"새 물건"},"item:5:2:0");expect(A.Current()~=key);lacks("긴 설명")
end

function cases.test_tooltip_bag_slot_pin_through_native_refill()
    login()
    surface("GetBagItem",1,9);local r=item()
    t:SetPoint("TOPLEFT",UIParent,"TOPLEFT",64,-48);t:SetSize(130,400)
    stable(r,5);eq(t.x,64);eq(t.y,-48)
end

function cases.test_tooltip_records_native_width_before_first_provider()
    login()
    local ready=false
    register("source",function()if ready then return {"보강된 설명"} end return A.Provider.PENDING end)
    local r=item();stable(r,2);lacks("보강된");ready=true;stable(r,15);has("보강된 설명")
end

function cases.test_tooltip_visible_bag_footprint_survives_stock_updates()
    login()
    surface("GetBagItem",0,1)
    local r=item(7,{"가방","효과","재사용 1분"});item(7,{"가방","효과"});stable(r,3)
    has("재사용 1분",visible());eq(t.lines,2)
end

function cases.test_tooltip_bag_and_utility_items_finish_layout_before_display()
    login()
    for _,g in ipairs({"GetBagItem","GetItemByID"}) do
        surface(g,0,1);local r=item(19,{"임무 물건"});has("임무 물건",visible());expect(N.card.width>200)
        describe({"임무 물건","사용 효과: 신호"});stable(r,1);has("신호",visible());stop()
    end
    location="INVTYPE_NON_EQUIP_IGNORE";stock=18
    item(3827,{"상급 마나 물약","사용 효과: 마나 회복"})
    lacks("착용 비교",N.card.hint.text);lacks("아이템 레벨");has("가방 18",visible())
    change("shift",true);expect(not N.active.compare)
    stop();location="INVTYPE_WRIST";C_Item.IsEquippableItem=function()return false end
    item(3);lacks("착용 비교",N.card.hint.text)
    stop();change("shift",false);location=nil
    UnitName=function(u)if u=="player" then return "시험 캐릭터" end end
    C_Item.GetItemCount=function()return 18 end
    local count="시험 캐릭터   |cffe6f0f5가방 18|r"
    register("counts",function()return {{text=count}} end)
    local r=item(3827,{"상급 마나 물약","사용 효과: 마나 회복",count});stable(r,2)
    local _,a=visible():gsub("가방 18","");eq(a,1)
    local _,b=full():gsub("가방 18","");eq(b,1)
    C_Item.GetItemCount=function()return 19 end;fire("BAG_UPDATE_DELAYED");stable(r,1);has("가방 19",visible())
    stop()
    UnitName=function(u)if u=="player" then return "시험","캐릭터" end end
    local person="|cffffffff시험 캐릭터|r   |cffe6f0f5가방 19|r"
    r=item(3827,{"마나 물약",person,"시험 캐릭터   전투 중"});stable(r,2)
    local _,c=visible():gsub("가방 19","");eq(c,1)
    stop()
    r=item(3827,{"마나 물약","시험 타인   가방 19"});stable(r,2)
    local _,d=visible():gsub("가방 19","");eq(d,2)
end

function cases.test_tooltip_bag_trade_note_wraps_on_first_and_late_fill()
    login()
    local note=string.rep("파티원과 교환 가능 ",7)
    for _,late in ipairs({true,false})do
        local r=item(25,late and {"반지"} or {"반지",note})
        if late then describe({"반지",note}) end
        stable(r,2);has(note);readall(note)
        local _,n=full():gsub(note,"");eq(n,1);stop()
    end
end

function cases.test_tooltip_waits_briefly_for_background_rows_before_first_display()
    login()
    local n=0;register("pending",function() n=n+1;return A.Provider.PENDING end)
    local r=item();eq(n,0);stable(r,175);expect(n>1 and n<=16);local h=n;stable(r,30);eq(n,h)
end

function cases.test_tooltip_tall_comparison_does_not_lift_main()
    login()
    local r=equip();inside(N.active.compare)
    local p=N.active.compare;p:SetHeight(620);N.positionCompare(N.active)
    inside(p);stable(r,2)
end

function cases.test_tooltip_item_reopened_keeps_first_width()
    login()
    local r=item(17);local ticket=A.Current();t:Hide()
    item(17,{"리넨 17","긴 내용","추가"});stable(r,1);eq(A.Current(),ticket);has("추가")
    item(18);expect(ticket~=A.Current());lacks("추가")
end

function cases.test_tooltip_cold_chat_link_same_owner_waits_once()
    login()
    local c=ChatFrame1
    c:dispatch("OnHyperlinkEnter","item:23");live();eq(N.active.id,23);local key=A.Current()
    c:dispatch("OnHyperlinkEnter","item:24");step(1);eq(N.active.id,24)
    expect(not A.Publish(key,"action","늦은","응답"));has("링크 24",visible())
    c:dispatch("OnHyperlinkLeave");step(1);expect(not N.card.on and not N.active)
    local count=77
    C_CurrencyInfo={GetCurrencyInfo=function()return {quantity=count,maxQuantity=90,iconFileID=777}end}
    c:dispatch("OnHyperlinkEnter","currency:4");local g=rect();eq(N.card.icon.texture,777);has("77 / 90",visible())
    count=80;fire("CURRENCY_DISPLAY_UPDATE",4);stable(g,1);has("80 / 90",visible());has("10",visible())
    GetAchievementInfo=function(id)return id,"업적",5,true,1,2,26,nil,nil,343,"칭호" end
    c:dispatch("OnHyperlinkEnter","achievement:121");step(1);has("달성",visible());has("칭호");eq(N.card.icon.texture,343)
    C_MountJournal={GetMountInfoByID=function()return "탈것",123,567,false,false,0,false,false,nil,false,true end}
    c:dispatch("OnHyperlinkEnter","mount:9");step(1);has("보유",visible());has("불가",visible());eq(N.card.icon.texture,567)
    c:dispatch("OnHyperlinkLeave");step(1);expect(not N.card.on)
    c:dispatch("OnHyperlinkEnter","player:45");step(1);expect(not N.active)
end

function cases.test_tooltip_split_layout_is_reused_at_the_same_width()
    login()
    local r=item(2,{"제목",string.rep("한글",38)})
    local plan,skin=N.active.plan,N.card.pool[2]
    expect(skin.left.wrap)
    for i=1,10 do item(2,{"제목","변경 "..i});stable(r,1);eq(plan,N.active.plan);eq(skin,N.card.pool[2]) end
    has("변경 10",visible())
end

function cases.test_tooltip_pending_item_and_stable_refills()
    login()
    surface("GetBagItem",0,4)
    local r=item(9,{RETRIEVING_ITEM_INFO});has(RETRIEVING_ITEM_INFO,visible())

    t:Hide();item(9,{"새 이름","효과"});step(1)
    local settled=rect()
    expect(settled~=r,"draft kept");stable(settled,3)
    has("새 이름",visible());has("효과",visible());lacks("원문",visible())
    item(9,{"새 이름","효과","늦은 줄"});stable(settled,3)
    t.owner={};step(1);expect(not N.active and not N.card.on);eq(t:GetAlpha(),1)
end

function cases.test_tooltip_ready_layout_uses_hover_delay_concurrently()
    login()
    A.db.general.hoverDelay=2
    for i=1,2 do local before=GetTime();item(22);has("리넨 22",visible());eq(GetTime(),before);stop() end
    eq(A.ShowDelay(),0);eq(A.db.general.hoverDelay,2)
end

function cases.test_tooltip_queued_provider_uses_newest_native_fill()
    login()
    local link,n=nil,0
    register("newest",function(c)link=c.link;n=n+1;return {link} end)
    item(2);item(2,{"착용"},"item:2:19");eq(n,0);step(1)
    eq(link,"item:2:19");eq(n,1);has(link)
end

function cases.test_tooltip_item_row_holds_through_temporary_empty_answers()
    login()
    local value="첫 값"
    register("late",function()return value and {value} end)
    local r=item();step(1);has("첫 값")
    value=nil;fire("BAG_UPDATE_DELAYED");stable(r,1);has("첫 값")
    value="두 번째";stable(r,12);has("두 번째");lacks("첫 값")
    value=nil;fire("BAG_UPDATE_DELAYED");stable(r,28);lacks("두 번째")
end

function cases.test_tooltip_visibility_gates()
    login()
    local r=item();t:FadeOut()
    expect(not t.on and not N.card.on);eq(t:GetAlpha(),1)
    step(5);expect(not N.active)
    item(7);t.owner={};t:FadeOut();step(1);expect(t.on and not N.card.on);eq(t:GetAlpha(),1)
end

function cases.test_tooltip_mouse_free_and_waiting()
    login()
    t.data={id=17,type=1};t.link="item:17";describe({});post[1](t,t.data);t:Show()
    expect(A.IsTooltipWaiting(t));expect(not t.mouse)
    describe({"준비"});step(1);expect(not A.IsTooltipWaiting(t));expect(not live().mouse)
    stop();expect(not N.card.mouse)
end

function cases.test_tooltip_settings_migration()
    BayzUI_TooltipDB.general.SavedVariablesPerCharacter=true
    BayzUI_TooltipPerCharDB={readerV1={position="bad",x="nan"},item={showAuctionPrice=false}}
    login()
    eq(N.prefs,BayzUI_TooltipPerCharDB.readerV1);eq(N.prefs.position,"cursor");eq(N.prefs.x,nil)
    eq(BayzUI_TooltipDB.general.scale,1.8);eq(A.db.item.showAuctionPrice,false)
    N.prefs.position="fixed";N.load();eq(N.prefs.position,"fixed");item();inside(N.card)
end

function cases.test_tooltip_dev_provider()
    login()
    eq(D.api,1);local r=item()
    local s=D.Snapshot();eq(s.ticket,A.Current());eq(s.shown,true)
    eq(s.width,N.card.width);s.width=0;expect(D.Snapshot().width>0)
    local rows=D.Block(t);rows[1].text="수정";lacks("수정");stable(r,3)
    stop();expect(not D.Snapshot().shown and D.Snapshot().ticket==nil)
end

function cases.test_tooltip_contracts()
    login()
    for _,k in ipairs({"FollowCursor","SyncEquipCompare","BeginAuctionHousePriceScan","RegisterProvider","Publish","Current","ShowDelay","GetPlayerTalentTreeName"}) do eq(type(A[k]),"function",k) end
    eq(type(A.db.item.showSourceInfo),"boolean");eq(type(A.db.item.showAuctionPrice),"boolean")
    listing(8,130);expect(A:CountCachedAuctionPrices()>=2)
    A.db.item.showEquipCompare=true;A.SyncEquipCompare();location="INVTYPE_WRIST";item()
    expect(N.active.compare and N.active.compare.on)
end

function cases.test_tooltip_locales_and_options()
    login()
    eq(SLASH_BAYZUIREADOUT3,"/툴팁");eq(SLASH_BAYZUIREADOUT2,"/bztip")
    local cmd=SlashCmdList.BAYZUIREADOUT
    cmd("en");cmd("");has("Tooltip",BayzUIReadoutPreferences.header.text);cmd("ko")
    has("툴팁",BayzUIReadoutPreferences.header.text);cmd("");cmd("auto");expect(N.ko)
    cmd("stats");expect(BayzUIFullReadout.on);BayzUIFullReadout:Hide()
    A.Options();local win=BayzUIReadoutPreferences
    local last=win.actions[#win.actions]
    expect(-last.y+last.height<=win.height-36,"option overlap")
    expect(win.brand and win.dismiss and win.headings[2].text.text)
    expect(win.actions[1].x+win.actions[1].width<win.actions[6].x,"column separation")
    local initialHeight=win.height
    local first=win.actions
    win.tabs[2].run()
    eq(win.tab,2);eq(#win.actions,13)
    eq(win.height,initialHeight);expect(win.tabs[2].selected.on and not win.tabs[1].selected.on)
    win.actions[1].run();eq(N.prefs.hideGuild,true);has("끔",win.actions[1].value.text)
    win.actions[1].run();eq(N.prefs.hideGuild,false)
    win.actions[10].run();eq(N.prefs.ownAuras,true);has("켬",win.actions[10].value.text)
    cmd("en");has("My effects",win.actions[10].label.text)
    win.tabs[3].run();win.actions[1].run();eq(N.prefs.hideIcon,true)
    win:dispatch("OnGamePadButtonDown","PADRSHOULDER");eq(win.tab,4)
    cmd("offset -4 144");eq(N.prefs.offsetX,0);eq(N.prefs.offsetY,60)
    win:dispatch("OnGamePadButtonDown","PADDRIGHT");eq(N.prefs.offsetX,1)
    win.actions[1]:dispatch("OnClick","RightButton");eq(N.prefs.offsetX,0)
    win.actions[2]:dispatch("OnMouseWheel",-1);eq(N.prefs.offsetY,59)
    win.actions[1].plus:dispatch("OnClick","LeftButton");eq(N.prefs.offsetX,1)
    win.actions[1].minus:dispatch("OnClick","LeftButton");eq(N.prefs.offsetX,0)
    win.actions[2].minus:dispatch("OnClick","LeftButton");eq(N.prefs.offsetY,58)
    win.actions[2].plus:dispatch("OnClick","LeftButton");eq(N.prefs.offsetY,59)
    for _,v in ipairs({"unit","item","spell","all","worldUnit","frameUnit","actionBar","worldTip","frameTip","expBar",false}) do
        win.actions[3].run();eq(N.prefs.hideInCombat,v)
    end
    win.actions[4].run();eq(N.prefs.hideInInstance,"unit")
    win.actions[6].run();eq(N.prefs.offsetX,0);eq(N.prefs.offsetY,0)
    cmd("static");eq(N.prefs.position,"fixed");cmd("cursor");eq(N.prefs.position,"cursor")
    local p=N.prefs
    local data={price=231}
    p.friendName="untouched";p.history=data
    local account=N.account
    local palette=N.look.skin
    cmd("offset 12 23")
    win.actions[8].run()
    local saved=p.displayProfilesV1[1]
    eq(saved.offsetX,12);eq(saved.offsetY,23);eq(saved.hideIcon,true)
    eq(saved.history,nil);eq(saved.friendName,nil);eq(saved.displayProfilesV1,nil)
    cmd("offset 32 31");win.actions[8].run()
    eq(p.displayProfilesV1[1],saved,"no overwrite without confirmation")
    win.actions[10].run()
    local copied=p.displayProfilesV1[2]
    expect(copied~=saved);eq(copied.offsetX,12);eq(copied.hideInInstance,"unit")
    win.actions[7].run();eq(win.slot,2)
    win.actions[9].run();eq(p.offsetX,12);eq(p.offsetY,23)
    win.actions[11].run();eq(p.offsetX,12,"no reset without confirmation")
    win.actions[11].run();eq(p.offsetX,0);eq(p.hideIcon,false);eq(p.hideInInstance,false)
    eq(p.history,data);eq(p.friendName,"untouched");eq(N.look.skin,palette);eq(N.account,account)
    eq(p.displayProfilesV1[1],saved);eq(p.displayProfilesV1[2],copied)
    win.actions[7].run();eq(win.slot,3)
    win.actions[9].run();eq(p.offsetX,0)
    win.actions[7].run();win.actions[9].run();eq(p.hideIcon,true);eq(p.offsetX,12)
    for tab=5,9 do
        win:dispatch("OnGamePadButtonDown","PADRSHOULDER")
        eq(win.tab,tab);expect(win.tabs[tab].selected.on)
    end
    win:dispatch("OnGamePadButtonDown","PADRSHOULDER");eq(win.actions,first)
    win.actions[#win.actions].run();expect(not win.on)
end

function cases.test_tooltip_player_race_name_setting()
    login()
    UnitRace=function()return "인간","Human" end;UnitClass=function()return "흑마법사","WARLOCK" end
    local function fill()offer(4,{"이름","레벨 60 인간 흑마법사","인간"},2);step(1)end
    fill();has("인간");has("Race_Human",visible());lacks("인간",visible());A.Options();BayzUIReadoutPreferences.actions[7].run();eq(A.db.unit.player.showRaceName,false)
    fill();lacks("인간");has("흑마법사");has("60");lacks("Race_Human",visible());has("Class_WARLOCK",visible())
    A.db.unit.player.showRaceName=true;fill();has("인간");eq(t.lines,3)
    A.db.unit.player.showRaceName=false
    offer(4,{"이름","레벨 60 인간 (플레이어)","흑마법사"},2);step(1)
    lacks("인간",visible());lacks("흑마법사",visible());has("Class_WARLOCK",visible())
end

function cases.test_tooltip_combat_and_secret()
    login()
    fighting=true
    unit();t.data.guid=secret;post[2](t,t.data);eq(t:GetAlpha(),1);expect(not N.active)
    offer(25,{"주문",secret},3);expect(not N.active);eq(t:GetAlpha(),1)
    t.protected=true;offer(6,{"보호"},1);expect(not N.active);eq(t:GetAlpha(),1)
end

function cases.test_tooltip_native_second_anchor_does_not_stretch_world_1212()
    login()
    t.owner=UIParent;local r=unit()
    t:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",0,0);t:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",0,0)
    stable(r,4);eq(t.points,2);inside(N.card)
end

function cases.test_tooltip_tall_card_slides_only_when_needed_1212()
    login()
    N.prefs.offsetX,N.prefs.offsetY=18,18
    mx=1460;my=445;local a={"긴 원문"}
    for i=1,66 do a[#a+1]="긴 행 "..i end
    item(3,a);inside(N.card);expect(N.card.x+N.card.width<mx)
    my=510;step(1);inside(N.card);readall("긴 행 66")
end

function cases.test_tooltip_header_rule_and_portrait_1212()
    login()
    local parent=getmetatable(t).__index
    local create=parent.CreateTexture
    parent.CreateTexture=function(self,name,layer,...)
        local result=create(self,name,layer,...)
        result.layer=layer
        return result
    end
    item();local p=N.card.pool[1].left
    eq(N.card.icon.layer,"OVERLAY");eq(N.card.socket.layer,"BORDER")
    eq(N.card.icon.texture,132000)
    surface("GetInventoryItem","player",13)
    GetInventoryItemTexture=function(token,slot) if token=="player" and slot==13 then return 445566 end end
    item(231);eq(N.card.icon.texture,445566)
    expect(N.card.icon.on and p.x>N.card.icon.x+N.card.icon.width)
    local block=N.card.groupLabels[3]
    expect(block.font.on and block.bar.on and block.bar.width<N.card.width)
    eq(block.font.text,"보유");expect(N.card.signature.on);has("ID: 231",N.card.hint.text)
    local old=p.x;unit();expect(not N.card.icon.on);expect(p.x>old and p.x>=N.active.figure)
    expect(not block.bar.on and not block.font.on and N.card.model.x<p.x)
    stop();surface()
    for _,name in ipairs({"BayzUIBuffDispelCellG1UnitButton1","BayzUICleanseSlotCellTarget"}) do
        local owner=CreateFrame("Button",name)
        owner:Show();owner.IsProtected=function()return true end
        t:SetOwner(owner);describe({"대상","버프 상태","  • 가시 (빠짐)"," ● 표범"});t:Show()
        local g=rect()
        eq(N.active.kind,"spellcell");has("가시 (빠짐)",visible());lacks("•");lacks("●")
        eq(GameTooltipTextLeft3.text,"  • 가시 (빠짐)")
        for i=1,20 do
            t:dispatch("OnTooltipCleared");describe({"대상","버프 상태","  • 가시 (유지)"," ○ 표범"})
            callbacks.Show(t);stable(g,1);has("가시 (유지)",visible());lacks("○");lacks("빠짐")
        end
        stop()
    end
    local other=CreateFrame("Button","OtherControlCell")
    other:Show();t:SetOwner(other);describe({"외부 창"," • 유지"});t:Show();callbacks.Show(t)
    eq(N.active.kind,"text");eq(t:GetAlpha(),0);has("외부 창",visible());has("유지",visible())
    eq(GameTooltipTextLeft2.text," • 유지");stop()
end

function cases.test_tooltip_first_layout_obeys_actual_right_edge_1212()
    login()
    UIParent:SetWidth(284);mx=275;my=400
    offer(1,{"제목","공격력"});GameTooltipTextRight2.text="+100";GameTooltipTextRight2:Show()
    fire("GET_ITEM_INFO_RECEIVED",1);step(1)
    inside(N.card);has("+100",visible());expect(N.card.summary[1].right.x+N.card.summary[1].right.width<N.card.width)
    stop()
    t.data={type=1,id=16,hyperlink="item:16"};t.link=t.data.hyperlink
    describe({"장신구","사용 효과: 정신력 증가"," "})
    GameTooltipTextRight3:Show();GameTooltipTextRight3.text="BayzUI - Professions"
    post[1](t,t.data);t:Show();local r=rect()
    local footer=N.card.pool[3].right;expect(footer.width>N.card.width*.8)
    has("BayzUI - Professions",visible());expect(N.card.pool[2].left.height>=34)
    GameTooltipTextLeft2.text="사용 효과: 정신력 증가 (6분 후 재사용 가능)"
    fire("SPELL_DATA_LOAD_RESULT",12);stable(r,1);has("6분 후 재사용 가능",visible())
end

function cases.test_tooltip_file_rules()
    login()
    for _,k in ipairs({"SetScale","SetPadding","SetMinimumWidth","RefreshData","AddLine","AddDoubleLine"})do
        t[k]=function()error("native mutation "..k)end
    end
    local r=item();push("source","획득처","안내");stable(r,3);stop()
end

function cases.test_tooltip_provider_strikes_in_a_row_1212()
    login()
    local elapsed=0;local order={}
    debugprofilestop=function()return elapsed end
    for i=1,5 do register("slice"..i,function()elapsed=elapsed+1.1;order[#order+1]=i;return {"업무"..i}end) end
    fighting=true;local r=item();eq(#order,0)
    for i=1,5 do stable(r,1);eq(#order,i);eq(order[i],i) end
    has("업무5");stop();fighting=false;item(20);step(1);eq(#order,8);step(1);eq(#order,10)
end

function cases.test_tooltip_rows_settle_while_hidden_1212()
    login()
    local ready=false
    register("list",function() if ready then return {"첫 줄","두 번째","세 번째"}end return A.Provider.PENDING end)
    local r=item();stable(r,1);ready=true;stable(r,15);has("첫 줄");has("두 번째");readall("세 번째")
end

function cases.test_tooltip_variant_refill_keeps_row_set_1212()
    login()
    surface("GetBagItem",0,9)
    local r=item(2589);push("source","장소","확인함");local id=A.Current()
    item(2589,{"리넨 2589","설명"},"item:2589:0:0:0");stable(r,2);eq(id,A.Current());has("확인함")
    item(2589,{"다른 마법부여"},"item:2589:7:0:0");step(1);expect(A.Current()~=id);lacks("확인함")
end

function cases.test_tooltip_waits_for_item_use_spell_1212()
    login()
    local requests=0
    C_Item.GetItemSpell=function()return "회복",123 end
    C_Spell.IsSpellDataCached=function()return false end
    C_Spell.RequestLoadSpellData=function(id)eq(id,123);requests=requests+1 end
    local r=item();eq(requests,0);stable(r,6);eq(requests,1)
    describe({"리넨 2589","설명","사용 효과: 회복"});fire("SPELL_DATA_LOAD_RESULT",123);stable(r,3)
    eq(requests,1);has("사용 효과: 회복",visible())
end

function cases.test_tooltip_groups_blanks_and_footer_1212()
    login()
    local r=item(91,{"야수","","   ","BayzUI - Tooltip","BayzUI - Tooltip"})
    push("source","획득처","몬스터");stable(r,3)
    eq(#N.active.body,2);has("몬스터",visible());eq(N.card.summary[1].left.text,"획득처")
    expect(not A.Publish(A.Current(),"price","시세",""));stable(r,1)
end

function cases.test_tooltip_label_value_columns_1212()
    login()
    item();push("gear","특성","회복");local v=string.rep("획득 ",75);push("source","긴 획득처",v)
    local a,b=N.card.summary[1],N.card.summary[2];eq(a.right.x,b.right.x);eq(a.right.width,b.right.width)
    expect(a.left.x+a.left.width<a.right.x);readall(v)
end

function cases.test_tooltip_duplicate_drop_on_visible_source()
    login()
    fact("source","획득처","몬스터 14.7%","n10439")
    register("drops",function()return {{text="드롭",right="같은 개체",sourceKey="n10439"},
    {text="드롭",right="동명 사물",sourceKey="o10439"},{text="상점",right="별도 상인"}} end)
    item(18723);step(1);has("14.7%");has("별도 상인");has("동명 사물");lacks("같은 개체")
    A.db.item.showSourceInfo=false;fire("BAG_UPDATE_DELAYED");step(1);lacks("14.7%");has("같은 개체")
end

function cases.test_tooltip_items_values_never_back_to_loading()
    login()
    local r=item(89,{"확정 제목","아이템 레벨 31"})
    push("source","획득처","완료");local key=A.Current()
    item(89,{RETRIEVING_ITEM_INFO});stable(r,3);has("확정 제목");lacks(RETRIEVING_ITEM_INFO)
    expect(not A.Publish(key,"source","획득처",RETRIEVING_ITEM_INFO,false));has("완료")
end

function cases.test_tooltip_items_row_formats()
    login()
    location="INVTYPE_WRIST";listing(80,1200);item(80)
    push("source","○ 장소","● 하이잘");push("gear","방어","29.0  +8.0")
    local b=live();eq(b.summary[1].left.text,"방어");eq(b.summary[2].right.text,"하이잘")
    for _,v in ipairs({"가방","은행","판매","시세","아이템 레벨","하이잘"}) do has(v) end
    lacks("○");lacks("●")
    N.prefs.hideSource=true;N.prefs.hideOwned=true;N.prefs.hidePrices=true
    N.prefs.hideStack=true;N.prefs.hideItemLevel=true;N.prefs.showIDs=true
    fire("BAG_UPDATE_DELAYED");step(1)
    for _,v in ipairs({"가방","은행","판매","시세","아이템 레벨","하이잘","겹침 한도"}) do lacks(v) end
    has("방어",visible());has("ID",visible())
end

function cases.test_tooltip_items_late_data_fills_in_place()
    login()
    cold=true;local r=item(71,{"처음 보는 장비"})
    cold=false;location="INVTYPE_WRIST";fire("ITEM_DATA_LOAD_RESULT",71);stable(r,2)
    has("아이템 레벨");push("price","시세","34은");stable(r,2);has("34은",visible())
    stock=12;fire("BAG_UPDATE_DELAYED");stable(r,2);has("가방 12")
end

function cases.test_tooltip_items_retrieving_no_flip()
    login()
    local r=item(12,{"정상","사용 효과: 힘","29초"})
    for i=1,4 do item(12,{RETRIEVING_ITEM_INFO});stable(r,1);has("사용 효과: 힘",visible());has("29초")end
    item(13,{RETRIEVING_ITEM_INFO});step(1);lacks("사용 효과: 힘")
end

function cases.test_tooltip_equipped_prewarm_and_anonymous_set_refill()
    login()
    surface("GetInventoryItem","player",9)
    local n=0;GetInventoryItemLink=function()n=n+1 end
    item(7,setlines("6/8","전투력"));step(2);stop()
    local a=setlines("0/0");a[2]="내구도 18";item(7,a);step(1)
    has("부위 8");has("전투력");has("내구도 18");lacks("내구도 50");eq(n,0)
end

function cases.test_tooltip_first_equipped_set_fill()
    login()
    surface("GetInventoryItem","player",9)
    local r=item(3,setlines("0/0"));item(3,setlines("6/8","공격력"))
    stable(r,1);has("6/8");has("부위 8");readall("공격력");eq(t.lines,12)
end

function cases.test_tooltip_preserves_equipped_set_during_incomplete_refresh()
    login()
    surface("GetInventoryItem","player",9)
    local r=item(45,setlines("6/8","전투력 +40"));local short=setlines("0/0");short[2]="내구도 19"
    item(45,short);stable(r,1);has("전투력 +40");has("내구도 19");eq(t.lines,3)
    fire("PLAYER_EQUIPMENT_CHANGED",9);item(45,short);stable(r,1);lacks("전투력 +40")
    item(45,setlines("0/8","새 효과"));stable(r,1);has("새 효과");has("0/8")
end

function cases.test_tooltip_bag_sets_keep_complete_native_rows()
    login()
    surface("GetBagItem",0,2);item(40,setlines("6/8","세트 A"))
    surface("GetBagItem",0,3);item(40,setlines("0/0"));step(1);lacks("세트 A")
    surface("GetBagItem",0,2);item(40,setlines("0/0"));step(1);has("세트 A");has("부위 8")
    step(1,65);stop();item(40,setlines("0/0"));lacks("세트 A")
end

function cases.test_tooltip_gear_row_retains_complete_hyperlink_set()
    login()
    item(40,setlines("4/8","A 보너스"),"item:40:11")
    item(40,setlines("0/0"),"item:40:11");step(1);has("A 보너스")
    item(40,setlines("0/0"),"item:40:12");step(1);lacks("A 보너스")
    item(40,setlines("5/8","B 보너스"),"item:40:12");step(1);has("B 보너스");lacks("A 보너스")
    location="INVTYPE_WRIST";EXPANSION_NAME0="기본 게임"
    C_Item.GetItemInfo=function(link)return "장비",link,3,42,1,"","",1,location,12345,40,1,1,1,0,42 end
    C_Item.GetItemGem=function(link,slot)
        if slot==2 and link=="item:40:12:0:4" then return "비취","item:512" end
    end
    local r=item(40,{"장비"},"item:40:12:0:4")
    change("alt",true);stable(r,2)
    local all=archived()
    for _,v in ipairs({"마법부여 ID","비취","ID 512","기본 게임","세트 ID","아이콘 ID"}) do has(v,all) end
    lacks("마법부여 ID",visible());lacks("아이콘 ID",visible())
    item(40,{"장비"},"item:40:13");step(1);lacks("비취");lacks("ID 512",archived())
    change("alt",false)
end

function cases.test_tooltip_items_auction_row_stable()
    login()
    C_Item.GetItemInfo=function(key)if not cold then return "장비",key,2,30,1,"","",1,"INVTYPE_CHEST",1,5,4,1,key=="item:1" and 1 or 2 end end
    N.account.auctionLastScan=GetServerTime()
    listing(1,520);local r=item(1);lacks("시세");cold=true;fire("BAG_UPDATE_DELAYED");stable(r,1);lacks("시세")
    cold=false;local r2=item(2);has("최근 조회에 없음");listing(2,4321);fire("BAG_UPDATE_DELAYED");stable(r2,1);has("43은 21동")
end

function cases.test_tooltip_items_row_set_fixed_and_shift()
    login()
    listing(87,4300);local r=item(87);local p=N.card.summary[2]
    for i=1,10 do item(87);stable(r,1,.2);has("43은");eq(p,N.card.summary[2])end
    change("shift",true);stable(r,1);has("43은");change("shift",false);stable(r,1)
end

function cases.test_tooltip_items_static_rules()
    login()
    local r=item();local old=t.owner
    for _,key in ipairs({"Show","Hide","SetOwner","SetHyperlink","SetItemByID","RefreshData"}) do
        t[key]=function()error("unexpected native write")end
    end
    LoadAddOn=function()error("unexpected load")end
    for i=1,10 do push("source","장소","지역 "..i);stable(r,1)end
    eq(t.owner,old);eq(t.lines,2);has("지역 10")
end

function cases.test_tooltip_items_indexes_in_background()
    login()
    local calls=0;local function build()calls=calls+1 end
    BayzUI_Data={Load=build,Ensure=build,BuildIndex=build}
    C_AddOns={LoadAddOn=build};BayzUI_Share={DefineLookup=build,Lookup=build}
    item(780);step(20);offer(89,{"퀘스트"},5);step(3);eq(calls,0);has("퀘스트",visible())
    C_QuestLog={
        GetQuestDifficultyLevel=function()return 61 end,GetSuggestedGroupSize=function()return 5 end,
        GetQuestTagInfo=function()return {tagName="정예"} end,GetTimeAllowed=function()return 200,45 end,
        GetNextWaypointText=function()return "다음 마을" end,
    }
    C_QuestLine={GetQuestLineInfo=function()return {questLineID=90,questLineName="숲의 소식"}end}
    fire("QUEST_LOG_UPDATE");step(1);change("alt",true);step(1)
    for _,v in ipairs({"퀘스트 레벨","정예","권장 인원","2:35","다음 마을","숲의 소식"}) do has(v) end
    change("alt",false)
    C_Spell.GetSpellSubtext=function()return "3 등급" end
    C_Spell.GetSpellCharges=function()return {currentCharges=1,maxCharges=2} end
    offer(90,{"회복"},3);step(1);has("3 등급");has("1 / 2")
    C_Spell.GetSpellSubtext=function()return secret end;fire("SPELL_UPDATE_USABLE");step(1);lacks("3 등급")
    local view={kind="totem",getter="GetTotem",arg1=1,external={},body={{"토템",""}}}
    GetTotemInfo=function()return true,"토템",1,10,345,1,978 end
    GetTotemTimeLeft=function()return 8 end
    N.summarize(view);eq(view.icon,345);eq(view.top[2],"8초");eq(view.id,nil)
    view.kind="petaction";view.getter="GetPetAction"
    GetPetActionInfo=function()return "도발",1234,false,nil,true,false,456 end
    N.summarize(view);eq(view.icon,1234);eq(view.top[2],"끔")
    GetDifficultyInfo=function(id)if id==7 then return "영웅" end end
    view={kind="instancelock",getter="GetHyperlink",arg1="instancelock:Player-001:99:7:0",external={},body={{"귀속",""}}}
    N.summarize(view);eq(view.top[2],"영웅");eq(view.id,nil)
    view.arg1="instancelock:Player-001:99:x:0";N.summarize(view);eq(view.used,0)
    eq(calls,0)
end

function cases.test_tooltip_items_one_share_lookup_per_fill()
    login()
    local hits=0
    BayzUI_Data={PeekVerifiedTooltip=function(_,_,k,_,expanded)
        if k=="source" then hits=hits+1;return {label="장소",value=expanded and "모든 지역" or "대표 지역",verified=true}end
    end}
    local r=item();for i=1,12 do item();stable(r,1,.2)end
    eq(hits,1);has("대표 지역");change("shift",true);eq(hits,2);has("모든 지역")
    A.Invalidate("item",2589,"source");step(1);eq(hits,3)
end

function cases.test_tooltip_items_covers_and_adapters()
    login()
    location="INVTYPE_FINGER"
    local best={spec="회복",score=80,delta=6,rank=1,verified=true,rankingComplete=false}
    BayzUI_BestGear={PeekTooltipComparison=function(link)if link=="item:70:1" then return best end end}
    item(70,{"반지"},"item:70:1");has("80.0  +6.0");lacks("#1")
    best.rankingComplete=true;fire("PLAYER_EQUIPMENT_CHANGED",11);step(1);has("#1")
    best.verified=false;fire("PLAYER_EQUIPMENT_CHANGED",11);step(1);lacks("80.0")
    expect(not A.Publish(A.Current(),"craft","제작","구판",false));lacks("구판")
end

function cases.test_tooltip_items_devcheck_reads_block()
    login()
    local r=item(3);local top=D.Block(t)[1]
    eq(top.text,N.card.summary[1].left.text);eq(top.right,N.card.summary[1].right.text)
    local f=CreateFrame("GameTooltip","BayzUIDevCheckTip");f.owner=owner;f.data={id=64,type=1};f:Hide()
    local report=D.Block(f);expect(report[#report].tag);expect(not f.on);eq(N.active.id,3);stable(r,2)
end

function cases.test_tooltip_items_spell_quest_aura_rows()
    login()
    fact("craft","제작","재료 2개");offer(2,{"제작 주문"},3);has("재료 2개")
    C_QuestLog={GetQuestObjectives=function()return{{finished=false,text="사과 3/8"}}end}
    offer(8,{"수확"},5);has("사과 3/8");lacks("재료 2개")
    C_UnitAuras={GetAuraDataByIndex=function()return{spellId=12,applications=5}end}
    surface("GetUnitBuff","player",2);offer(12,{"강화"},4);has("중첩");lacks("3/8")
end

function cases.test_tooltip_items_gather_rows()
    login()
    fact("gather","채집","약초채집 75")
    offer(502,{"약초"},6);has("약초채집 75",visible())
    offer(502,{"약초"},7);has("약초채집 75",visible())
    BayzUI_Data=nil;offer(503,{"다른 채집물"},6);lacks("약초채집 75");expect(N.active.kind=="object")
end

function cases.test_tooltip_items_stack_from_tooltip()
    login()
    C_Container={GetContainerItemInfo=function()return{stackCount=14,itemID=9951}end}
    listing(9951,10);stock=9;surface("GetBagItem",0,3);item(9951);has("10동 / 1은 40동")
    surface("GetItemByID",9951);t.owner={bzEntry={id=9951,count=6}};item(9951);has("10동 / 60동")
    surface("GetHyperlink","item:9951");t.owner=ChatFrame1;item(9951);has("10동 / 90동")
end

function cases.test_tooltip_providers_cold_budget()
    login()
    local calls=0
    debugprofilestop=function()return calls*4 end
    for i=1,12 do register("cold"..i,function()calls=calls+1;return {"결과 "..i} end) end
    local r=item();eq(calls,0);stable(r,3);eq(calls,3);stop();step(5);eq(calls,3)
    item(16);step(13);eq(calls,15);has("결과 12")
end

function cases.test_tooltip_compare_retrieving_refills_1204()
    login()
    A.db.item.showEquipCompare=false;A.SyncEquipCompare()
    local ready=false;local hits=0
    C_TooltipInfo.GetInventoryItem=function()hits=hits+1;return {lines=ready and {{leftText="착용"},{leftText="방어도 207"}} or {{leftText=RETRIEVING_ITEM_INFO}}}end
    local r=equip();lacks("방어도 207")
    ready=true;stable(r,12);has("방어도 207");local h=hits;stable(r,26);eq(hits,h)
    change("shift",false);expect(not N.active.compare)
    stop();ready=false
    C_TooltipInfo.GetHyperlink=function(link)
        if link=="item:9000" then return {id=9000,lines={{leftText="착용"},{leftText="방어도 207"}}} end
    end
    r=equip();has("방어도 207")
    local side=N.active.compare
    local height=side.height
    expect(height<434,"cold link reserved a full column")
    ready=true;stable(r,12);eq(side.height,height)
    ready=false;C_TooltipInfo.GetHyperlink=function()return {id=888,lines={{leftText="틀림"},{leftText="과거"}}}end
    local v={place="INVTYPE_WRIST",bagView=true,started=GetTime(),id=100,external={}}
    expect(N.inventory(v)==nil and v.compareRetry)
    v.started=GetTime()-1;local rows=N.inventory(v)
    expect(rows and rows[1].pending and rows[1][1]~="틀림")
end

function cases.test_tooltip_units_card()
    login()
    GetGuildInfo=function()return "탐험단" end;UnitClass=function()return "사제","PRIEST" end
    local r=unit("이름");change("alt",true);stable(r,2);has("탐험단");readall("사제");eq(t.lines,2)
    eq(N.card.model.modelUnit,"mouseover");expect(not N.active.compare and not N.card.mouse)
change("alt",false);stop()
    local queried
    UnitRace=function()return "인간","Human" end
    UnitFactionGroup=function()return "Horde","호드" end
    GetGuildInfo=function()return "탐험단","길드원" end
    UnitIsUnit=function(u,v)return u=="player" and v=="mouseover" end
    C_ClassTalents={GetActiveConfigID=function()return 217 end}
    local investment=31
    C_Traits={
        GetConfigInfo=function(k)queried=k;return {treeIDs={85}} end,
        GetGroupDisplayInfoByTreeID=function(tree)
            eq(tree,85)
            return {{groupID=102,orderIndex=2,displayName="신성",icon=234},
                {groupID=101,orderIndex=1,displayName="수양",icon=123},
                {groupID=103,orderIndex=3,displayName="암흑",icon=345}}
        end,
        GetGroupCurrencyInfo=function(k,keys)
            return {{traitNodeGroupID=101,currencyInfos={{spent=20}}},
                    {traitNodeGroupID=102,currencyInfos={{spent=investment}}}}
        end,
    }
    r=unit("시험자")
    eq(queried,217)
    local header=N.card.pool[1].right.text
    for _,key in ipairs({"Class_PRIEST","Race_Human","FactionHorde","Lv.42"}) do has(key,header) end
    for _,key in ipairs({"사제","인간","호드"}) do lacks(key,visible()) end
    for _,key in ipairs({"탐험단","길드원","|T234","신성","20 / 31 / 0","아이템 레벨  50.0"}) do has(key,visible()) end
    investment=12;fire("PLAYER_TALENT_UPDATE");stable(r,2);has("수양",visible());lacks("신성",visible())
    stop();queried=nil
    UnitIsUnit=function()return false end
    inspectSetup();r=unit("원격 사제")
    stable(r,4);eq(requests,0)
    stable(r,15);eq(requests,1);eq(queried,nil)
    fire("INSPECT_READY","Player-000");stable(r,1);eq(queried,nil)
    fire("INSPECT_READY",UnitGUID("mouseover"));stable(r,1)
    eq(queried,-1);has("수양",visible());has("20 / 12 / 0",visible());has("아이템 레벨  71.0",visible())
    stop()
    N.prefs.partyInspect=true
    GetGuildInfo=function()return "탐험단","길드원",4,"다른서버" end
    local assigned="HEALER"
    UnitGroupRolesAssigned=function()return assigned end
    UnitIsUnit=function(a,b)return a=="player" and b=="mouseovertarget" or a=="party1target" and b=="mouseover" end
    UnitName=function(u)if u=="party1" then return "정찰병" elseif u=="mouseovertarget" then return "해오름" end return "수호자" end
    GetNumGroupMembers=function()return 2 end
    C_Map={GetBestMapForUnit=function()return 3 end,GetMapInfo=function()return {name="산맥"}end,
        GetPlayerMapPosition=function()return {x=.125,y=.455} end}
    r=unit("수호자");stable(r,2)
    local function roleLabel(icon,name)
        local row=N.card.summary[1]
        if icon then has(icon,row.left.text) end
        eq((row.left.text:gsub("|T.-|t ","")),name)
        eq(row.right.text,"나  해오름")
    end
    roleLabel("RoleHealer","치유")
    for _,case in ipairs({{"TANK","RoleTank","방어"},{"DAMAGER","RoleDamager","공격"},
        {"NONE",false,"대상"},{"HEALER","RoleHealer","치유"}}) do
        assigned=case[1];fire("GROUP_ROSTER_UPDATE");stable(r,1);roleLabel(case[2],case[3])
    end
    change("alt",true);stable(r,1);readall("산맥  12.5, 45.5");has("다른서버");has("정찰병",visible())
    eq(N.active.inspectAt,nil);eq(requests,1)
    N.prefs.hideGuild=true;N.prefs.hideTargetedBy=true
    health();stable(r,1);lacks("탐험단",visible());lacks("정찰병")
    change("alt",false);stop()
    guid="Pet-123";UnitIsUnit=function(a,b)return a=="partypet1" and b=="mouseover" end
    UnitCreatureFamily=function()return "늑대" end
    r=unit("소환수");stable(r,1);has("정찰병",visible());has("늑대")
end

function cases.test_tooltip_units_live_rows_grow_once()
    login()
    GetUnitSpeed=function()return 7 end;UnitDetailedThreatSituation=function()return false,1,85 end
    local r=unit();has("100%");has("85%");has("파수꾼")
    cast="불덩이";fire("UNIT_SPELLCAST_START","mouseover");stable(r,1);has("불덩이",visible())
    cast=nil;fire("UNIT_SPELLCAST_STOP","mouseover");stable(r,1);lacks("불덩이")
stop()
    local power,stacks,scans=73,3,0
    MANA="마나"
    UnitPowerType=function()return 0,"MANA" end
    UnitPower=function()return power end
    UnitPowerMax=function()return 120 end
    UnitIsAFK=function()return true end
    GetRaidTargetIndex=function()return 5 end
    UnitCastingInfo=function()return "연쇄 치유",nil,123,GetTime()*1000-500,GetTime()*1000+1500 end
    C_UnitAuras={GetAuraDataByIndex=function(u,i,filter)
        scans=scans+1
        if i~=1 then return end
        if filter=="HARMFUL" then return {name="추위",applications=stacks,icon=321,dispelName="Magic"} end
        if power>0 then return {name="온기",icon=322,sourceUnit="player",expirationTime=GetTime()+15} end
    end}
    r=unit("성직자");local v=N.card.live;local first=scans
    stable(r,20);eq(scans,first);eq(first,4)
    has("73 / 120",v.amount.text);has("마나",v.amount.text);has("자리 비움",v.status.text);has("Icon_5",v.status.text)
    has("|T321:17:17|t3",v.effects.text);has("|T322:",v.effects.text);expect(v.cast.on)
    expect(math.abs(N.active.castProgress-.25)<.0001)
    change("alt",true);stable(r,2);has("추위",visible());has("온기",visible());eq(scans,first)
    readall("Magic");first=scans
    power=0;stacks=4;fire("UNIT_POWER_UPDATE","mouseover");stable(r,1)
    eq(scans,first);expect(not v.power.on);has("0 / 120",v.amount.text)
    fire("UNIT_AURA","mouseover");stable(r,1);eq(scans,first+3)
    has("|T321:17:17|t4",v.effects.text);lacks("|T322:",v.effects.text);lacks("온기")
    UnitCastingInfo=function()end;fire("UNIT_SPELLCAST_STOP","mouseover");stable(r,1);expect(not v.cast.on)
    local region=getmetatable(t).__index
    region.SetStatusBarTexture=function()end;region.SetStatusBarColor=function()end
    region.SetMinMaxValues=function()end
    region.SetValue=function(self,val)self.forwarded=rawequal(val,secret)end
    region.SetFormattedText=function(self,fmt,title,val,cap)self.forwarded=rawequal(val,secret) and cap==120 end
    power=secret;fire("UNIT_POWER_UPDATE","mouseover");stable(r,1)
    expect(v.gauge.on and v.gauge.forwarded and v.passthrough.on and v.passthrough.forwarded)
    eq(N.active.resource,nil);eq(N.active.ratio,nil);expect(not v.amount.on)
    UnitPowerMax=function()return 0 end
    fire("UNIT_POWER_UPDATE","mouseover");stable(r,1)
    expect(not v.gauge.on and not v.passthrough.on and not v.track.on)
    UnitPowerMax=function()return 120 end
    power=68;fire("UNIT_POWER_UPDATE","mouseover");stable(r,1)
    expect(not v.gauge.on and not v.passthrough.on);has("68 / 120",v.amount.text)
    N.prefs.hideHealth=true;N.prefs.hidePower=true;N.prefs.hideStatus=true
    N.prefs.hideCast=true;N.prefs.showSpeed=true;N.prefs.ownAuras=true
    UnitCastingInfo=function()return "숨긴 시전" end
    C_MountJournal={GetMountFromSpell=function(spell)if spell==8100 then return 42 end end,
        GetMountInfoByID=function()return "흰마",8100,333 end}
    C_UnitAuras.GetAuraDataByIndex=function(_,index,filter)
        if index>1 then return end
        if filter=="HELPFUL" then return {name="질주",icon=345,spellId=8100,sourceUnit="player"} end
        return {name="화상",icon=123,sourceUnit="enemy"}
    end
    fire("UNIT_AURA","mouseover");stable(r,1)
    has("흰마",visible());lacks("질주",visible());readall("질주");has("100%",visible());lacks("화상");lacks("숨긴 시전")
    N.prefs.hideCast=false;N.prefs.hideCaster=true
    health();stable(r,1);has("숨긴 시전",visible());has("100%",visible());lacks("이동 100%",N.card.hint.text)
    N.prefs.hideCast=true;health();stable(r,1)
    expect(not v.power.on and not v.gauge.on and not v.status.on and not v.cast.on)
    expect(not N.card.meter.on);lacks("생명력")
    N.prefs.hideBuffs=true;N.prefs.ownAuras=false;health();stable(r,1)
    lacks("질주");lacks("흰마");has("화상")
    N.prefs.hideDebuffs=true;health();stable(r,1);lacks("화상");expect(not v.effects.on)
    change("alt",false);stop();surface();item(403)
    for _,part in pairs(v) do expect(not part.on,"unit residue") end
    stop();N.prefs.hideBuffs=false;N.card.noTimers=nil
    local ticks=0
    region.SetCooldown=function(self,start,duration)self.start=start;self.length=duration;ticks=ticks+1 end
    C_UnitAuras.GetAuraDataByIndex=function(_,i,filter)
        if i==1 and filter=="HELPFUL" then return {name="온기",icon=345,applications=4,duration=30,expirationTime=GetTime()+20} end
    end
    r=unit();local timer=N.card.timers[1]
    eq(timer.sweep.length,30);expect(timer.sweep.on and timer.texture.on);eq(timer.count.text,"4")
    stable(r,20);eq(ticks,1)
    fire("UNIT_AURA","mouseover");stable(r,1);eq(N.card.timers[1],timer);eq(ticks,2)
    stop();surface();item(402);expect(not timer.sweep.on and not timer.texture.on and not timer.count.on)
    stop();N.prefs.hidePower=false;guid="Creature-0-1-2-3-777-1"
    UnitPowerMax=function()return secret end
    UnitCanAttack=function()return false end
    r=unit("마을 주민");stable(r,1)
    expect(not v.gauge.on and not v.passthrough.on and not v.track.on)
    UnitCanAttack=function()return true end
    fire("UNIT_POWER_UPDATE","mouseover");stable(r,1);expect(v.gauge.on and v.passthrough.on)
end

function cases.test_tooltip_units_grow_once_framework()
    login()
    local r=unit()
    for i=1,10 do push("action","시전","기술 "..i);stable(r,1);has("기술 "..i,visible())
        expect(A.Publish(A.Current(),"action",nil,nil));stable(r,1);lacks("기술 ") end
end

function cases.test_tooltip_units_grown_rows_dev()
    login()
    local r=unit();local before=D.Snapshot()
    cast="신속한 치유";health();local now=D.Snapshot()
    eq(before.ticket,now.ticket);eq(now.width,N.card.width);eq(now.height,before.height);stable(r,1)
    guid="Player-22";unit();expect(D.Snapshot().ticket~=before.ticket)
end

function cases.test_tooltip_units_one_name_line_player()
    login()
    offer(5,{"이름","BayzUI - Tooltip","BayzUI - Tooltip"},2)
    local _,n=full():gsub("BayzUI %- Tooltip","");eq(n,1)
    for _,row in ipairs(D.Block(t)) do expect(row.text~="BayzUI - Tooltip")end
end

function cases.test_tooltip_units_inspect_keeps_width()
    login()
    inspectSetup();local r=unit();change("alt",true)
    eq(requests,0);stable(r,20);eq(requests,1);fire("INSPECT_READY",UnitGUID("mouseover"));stable(r,1)
    has("회복");has("71.0");readall("14 / 37")
end

function cases.test_tooltip_units_follow_placed_with_new_size()
    login()
    local r=unit();change("alt",true);stable(r,1)
    local x,y=N.card.x,N.card.y;mx=637;my=428;health();eq(N.card.x,x+37);eq(N.card.y,y-22)
    inside(N.card);expect(not N.active.compare and not N.card.mouse)
end

function cases.test_tooltip_units_skinning_cheap()
    login()
    local calls=0
    GetSkillLineInfo=function()calls=calls+1 end;GetNumSkillLines=function()calls=calls+1 end
    offer(7,{"야수","무두질 300 필요"},2);step(50);eq(calls,0);has("무두질 300 필요",visible())
end

function cases.test_tooltip_gone_when_mouse_leaves()
    login()
    equip();local p=N.active.compare;t:FadeOut();expect(not p.on and not N.card.on)
    unit();change("alt",true);expect(not N.active.compare);local model=N.card.model;t:Hide();step(1)
    expect(not model.on and not p.on and not N.card.on);eq(t:GetAlpha(),1)
    step(30);expect(not N.pump.on)
end

function cases.test_tooltip_model_follows_tooltip_1204()
    login()
    SetPortraitTexture=function(texture,u)texture:SetTexture(u)end
    local r=unit();expect(N.card.model.on and N.card.model.modelUnit=="mouseover");change("alt",true);local m=N.card.model;expect(m.on and not N.active.compare)
    expect(N.card.portrait.on);m:dispatch("OnModelLoaded");expect(not N.card.portrait.on)
    fighting=true;fire("PLAYER_REGEN_DISABLED");stable(r,1);expect(not m.on and not m.modelUnit)
    m:dispatch("OnModelLoaded");expect(N.card.portrait.on)
    fighting=false;fire("PLAYER_REGEN_ENABLED");stable(r,1);expect(m.on)
    t.owner={};step(1);expect(not m.on and not N.card.on)
end

function cases.test_tooltip_units_inspect_queue()
    login()
    inspectSetup();unit();change("alt",true);change("alt",false);change("alt",true);eq(requests,0);step(16);eq(requests,1)
    fire("INSPECT_READY","Player-other");step(1);lacks("71.0")
    local old=UnitGUID("mouseover");guid="Player-909";unit();fire("INSPECT_READY",old);step(1);lacks("71.0")
    fighting=true;step(1,4);change("alt",false);change("alt",true);eq(requests,1)
end

function cases.test_tooltip_units_talent_guesses()
    login()
    GetNumTalentTabs=function()return 3 end
    GetTalentTabInfo=function(i)return "트리"..i,2,0 end
    for _,class in ipairs({"DRUID","MAGE","ROGUE","SHAMAN","HUNTER","WARRIOR","PALADIN","WARLOCK","PRIEST"})do
        UnitClass=function()return class,class end
        eq(A.GetPlayerTalentTreeName(),nil)
    end
    GetTalentTabInfo=function(i)return "트리"..i,2,i*7 end
    eq(A.GetPlayerTalentTreeName(),"트리3")
end

function cases.test_tooltip_units_aura_caster()
    login()
    local count=2
    C_UnitAuras={GetAuraDataByAuraInstanceID=function(u,id)if id==42 then return {spellId=9,sourceUnit="mouseover",applications=count}end end}
    surface("GetUnitAuraByAuraInstanceID","player",42)
    offer(9,{"상태"},4);local r=rect();has("달빛 별");has("중첩")
    count=4;fire("UNIT_AURA","player");stable(r,1);has("4",visible())
    A.db.unit.showAuraCaster=false;count=secret;fire("UNIT_AURA","player");stable(r,1);lacks("달빛 별");lacks("중첩")
    guid="Player-992";step(1);expect(not N.active)
end

function cases.test_tooltip_units_health_bar()
    login()
    local r=unit();hp=180;health();eq(N.active.vital,.3);expect(N.card.meter.on)
    local paints=A.metrics.paints
    for i=1,600 do fire("UNIT_HEALTH","party3") end
    stable(r,1);eq(A.metrics.paints,paints)
    hp=secret;health();expect(not N.card.meter.on);lacks("생명력");stable(r,1)
end

function cases.test_tooltip_units_npc_rows()
    login()
    guid="Creature-0-1-2-3-3240-77";local r=unit("상인");eq(N.active.id,3240)
    fact("npc","전리품","확인된 물건");A.Invalidate("unit",3240,"npc");stable(r,1);has("확인된 물건")
    BayzUI_Data=nil;guid="Creature-0-1-2-3-8801-77";unit("다른 상인");eq(N.active.id,8801);lacks("확인된 물건")
end

function cases.test_tooltip_units_mouse_and_place()
    login()
    t.owner=CreateFrame("Button","Party2",UIParent);unit();change("alt",true)
    expect(not N.card.mouse and not N.active.compare and not N.card.model.mouse)
    t.owner:Hide();step(1);expect(not N.active and not N.card.on and not N.pump.on)
end

function cases.test_tooltip_units_contracts()
    login()
    inspectSetup();eq(A.GetPlayerTalentTreeName(),"회복");unit()
    SlashCmdList.BAYZUIREADOUT("stats");has("첫 표시",table.concat(BayzUIFullReadout.pages))
    BayzUIFullReadout:Hide();A.Options();expect(BayzUIReadoutPreferences.pad)
    fighting=true;fire("PLAYER_REGEN_DISABLED");expect(not BayzUIReadoutPreferences.pad)
    expect(D.Snapshot().errors==0)
end

function cases.test_tooltip_size_steady_after_show()
    login()
    local r=unit()
    for i=1,30 do
        N.look.skin=i%2==0 and "compact" or "contrast"
        fighting=not fighting;fire(fighting and "PLAYER_REGEN_DISABLED" or "PLAYER_REGEN_ENABLED")
        unit();stable(r,1)
    end
    eq(N.active.opts.skin,"base");stop();unit();eq(N.active.opts.skin,"compact")
end

function cases.test_tooltip_name_line_once_everywhere()
    login()
    for k=1,7 do
        offer(12,{"원문","BayzUI - Tooltip","BayzUI - Tooltip"},k)
        local _,n=visible():gsub("BayzUI %- Tooltip","");eq(n,1);stop()
    end
end

function cases.test_tooltip_units_name_line()
    login()
    offer(7,{"이름","다른 애드온 정보","BayzUI - Tooltip","마지막"},2)
    eq(N.active.body[2][1],"다른 애드온 정보");eq(N.active.body[4][1],"마지막")
    eq(t.lines,4);stop();unit();lacks("BayzUI - Tooltip",visible())
end

function cases.test_tooltip_unit_waits_for_background_rows_1212()
    login()
    local ready=false
    register("npc",function()if ready then return {"늦은 전리품"} end return A.Provider.PENDING end,"unit")
    local r=unit();local key=A.Current();stable(r,3);ready=true;stable(r,12);has("늦은 전리품")
    guid="Player-03";unit("새 대상");expect(not A.Publish(key,"extra","잘못된 대상","도착"));lacks("잘못된 대상")
end

function cases.test_window_skin_copies()
    login()

    N.prefs.offsetX,N.prefs.offsetY=18,18
    local r=item()
    local edge=N.card.edges[1]
    eq(edge.r,163/255);eq(edge.g,224/255);eq(edge.b,97/255)
    A.Options();local win=BayzUIReadoutPreferences
    eq(win.edges[1].g,edge.g)
    local path="Interface\\AddOns\\BayzUI-Tooltip\\Libs\\BayzUISkin\\Media\\"
    for _,box in ipairs({win,N.card}) do
        expect(box.grid==nil,"solid navy, no grid")
        eq(box.corners[1].fill.texture,path.."cut10-tl")
        eq(box.corners[2].fill.texture,path.."cut10-br")
        eq(box.stripes.texture,path.."stripes")
        eq(box.outline[1]:GetHeight(),3)
        expect(box.under.on and box.tail.on)
    end
    eq(win.headings[1].bg.texture,path.."ribbon")
    eq(win.tabs[1].plate.stripes.texture,path.."stripes")
    eq(win.actions[1].track.texture,path.."box")
    local tab,panel=win.tabs[1].plate,win.background
    win.actions[2].run()
    expect(win.tabs[1].plate==tab and win.background==panel and not win.grid,"reused skin layers");eq(N.look.skin,"compact");stable(r,1);eq(N.active.opts.skin,"base")
    stop();item(20);eq(N.active.opts.skin,"compact");eq(N.card.edges[1].g,224/255)
    stop();ITEM_QUALITY_COLORS={[3]={r=.1,g=.4,b=.9}};item(30)
    eq(N.card.edges[1].b,.9);eq(win.edges[1].g,224/255)
end
