-- Compare feasible baskets without assuming sale proceeds or future pack contents.
local voucher={v_overstock_norm=65,v_clearance_sale=78,v_hone=48,v_reroll_surplus=55,
 v_crystal_ball=44,v_telescope=80,v_grabber=92,v_wasteful=65,v_tarot_merchant=52,
 v_planet_merchant=54,v_seed_money=60,v_blank=15,v_magic_trick=21,v_hieroglyph=36,
 v_directors_cut=61,v_paint_brush=86,v_overstock_plus=76,v_liquidation=85,v_glow_up=57,
 v_reroll_glut=61,v_omen_globe=45,v_observatory=66,v_nacho_tong=96,v_recyclomancy=70,
 v_tarot_tycoon=58,v_planet_tycoon=60,v_money_tree=62,v_antimatter=99,v_illusion=35,
 v_petroglyph=37,v_retcon=68,v_palette=89}
local packs={Celestial=56,Arcana=61,Standard=26,Buffoon=72,Spectral=45}
local function budget(live)
    local g=live.GAME
    local cash=g.dollars
    local keep=g.modifiers.no_interest and 0 or math.min(g.interest_cap or 25,math.max(0,math.floor(cash/5)*5))
    local free=math.max(0,(live.jokers.config.card_limit or 5)-#items(live.jokers))
    local space=math.max(0,(live.consumeables.config and live.consumeables.config.card_limit or 2)-#items(live.consumeables))
    local all={}
    local focus
    for _,group in ipairs({"shop_jokers","shop_vouchers","shop_booster"}) do
        for pos,c in ipairs(items(live[group])) do
            local set,k,cost=c.ability.set,keyOf(c),math.max(0,c.cost or 0)
            local cfg=c.config.center
            local pr,why,slots,cons=0,"",0,0
            if group=="shop_vouchers" then
                pr=voucher[k] or 40
                if k=="v_seed_money" or k=="v_money_tree" then
                    if g.modifiers.no_interest or cash<(g.interest_cap or 25) then pr=12 end
                    why=L("提高利息上限，需有足够存款","Higher cap needs savings")
                elseif k=="v_hieroglyph" or k=="v_petroglyph" then why=L("回退底注有次数代价","Ante reduction has a cost")
                elseif k=="v_blank" then why=L("当前无直接收益","No immediate benefit")
                else why=pr>=70 and L("优先考虑长期加成","Strong long-term value") or L("按当前流派选择","Build dependent") end
            elseif group=="shop_booster" then
                pr=packs[cfg.kind] or 40
                if cfg.kind=="Buffoon" and free==0 then pr=25 end
                pr=pr+((cfg.config or {}).choose or 1)*5-5
                why=L("卡包内容未知","Pack contents unknown")
            else
                pr,why=rankOffer(live,c,false)
                if set=="Joker" then slots=1-slot(c)
                elseif set=="Tarot" or set=="Planet" or set=="Spectral" then cons=1 end
            end
            local label=localized(c)
            if group=="shop_booster" then label=L("卡包 ","Pack ")..pos.." "..label end
            if hovering(live,c) then focus=label.." · "..why end
            local value=pr-30-cost*1.6
            if value>0 and cost<=cash then
                all[#all+1]={cost=cost,label=label,value=value,slots=slots,cons=cons}
            end
        end
    end
    local best={value=0,cost=0,buy={}}
    local chosen={}
    local function walk(start,cost,v,j,c)
        local loss=interest(g,cash)-interest(g,cash-cost)
        local net=v-12*loss
        if net>best.value or (net==best.value and cost<best.cost) then
            best={value=net,cost=cost,buy={unpack(chosen)}}
        end
        if #chosen>=3 then return end
        for i=start,#all do
            local t=all[i]
            if cost+t.cost<=cash and j+t.slots<=free and c+t.cons<=space then
                chosen[#chosen+1]=t
                walk(i+1,cost+t.cost,v+t.value,j+t.slots,c+t.cons)
                chosen[#chosen]=nil
            end
        end
    end
    walk(1,0,0,0,0)
    local left=cash-best.cost
    local lines={}
    local function add(t,a) lines[#lines+1]={text=t,accent=a} end
    if focus then add(focus,true) end
    if #best.buy==0 then add(L("建议暂存现金","Consider saving"),true) end
    for _,t in ipairs(best.buy) do add(t.label.."  $"..t.cost,true) end
    add(L("预计余额 $","Balance $")..left..L("   静态利息 $","  Interest $")..interest(g,left))
    local reroll=g.current_round.reroll_cost or 5
    if g.modifiers.no_interest then add(L("本局无存款利息","No interest this run"))
    else add(L("保住当前利息需 $","Maintain interest: $")..keep) end
    add(L("重掷 $","Reroll $")..reroll..(left-reroll>=keep and L(" · 有余钱再考虑"," · affordable") or L(" · 建议保留现金"," · save instead")))
    return {title=L("商店预算 · 参考清单","Shop · shortlist"),lines=lines,cost=best.cost,left=left}
end
local function economyTick(live)
    A.budget=nil
    if not A.visible or not live or not live.STATES or not live.STATES.SHOP or live.STATE~=live.STATES.SHOP or
       live.SETTINGS.paused or live.OVERLAY_MENU or not live.shop_jokers or A.shop or A.tip then return end
    A.budget=budget(live)
end
