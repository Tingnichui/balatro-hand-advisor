-- Compare feasible baskets without assuming sale proceeds or future pack contents.
local voucher={v_overstock_norm=65,v_clearance_sale=78,v_hone=48,v_reroll_surplus=55,
 v_crystal_ball=44,v_telescope=80,v_grabber=92,v_wasteful=65,v_tarot_merchant=52,
 v_planet_merchant=54,v_seed_money=60,v_blank=15,v_magic_trick=21,v_hieroglyph=36,
 v_directors_cut=61,v_paint_brush=86,v_overstock_plus=76,v_liquidation=85,v_glow_up=57,
 v_reroll_glut=61,v_omen_globe=45,v_observatory=66,v_nacho_tong=96,v_recyclomancy=70,
 v_tarot_tycoon=58,v_planet_tycoon=60,v_money_tree=62,v_antimatter=99,v_illusion=35,
 v_petroglyph=37,v_retcon=68,v_palette=89}
local market={}
do
local M=market
-- 0.21 Preserve actual interest tiers unless the next blind needs investment.
function M.funds(g,urgency)
    local cap=g.modifiers.no_interest and 0 or (g.interest_cap or 25)
    local keep=math.min(cap,math.floor(math.max(0,g.dollars)/5)*5)
    return math.max(0,keep-(urgency==2 and keep or urgency==1 and 5 or 0)),cap
end
-- 0.22 Rank known goods and unopened packs separately.
function M.product(v,c,area,free,cap,pressure,p)
    local g,k,set=v.GAME,keyOf(c),c.ability.set
    if c.facing=="back" or c.getting_sliced then return 0,"hidden" end
    if area=="shop_vouchers" then
        if k=="v_hieroglyph" or k=="v_petroglyph" or k=="v_blank" then return 0,"tradeoff" end
        if k=="v_seed_money" or k=="v_money_tree" then
            if cap==0 or g.dollars-c.cost<cap+5 then return 0,"interest" end
        end
        local n=voucher[k] or 0
        if k=="v_overstock_norm" or k=="v_overstock_plus" then n=90 end
        if k=="v_wasteful" then n=76 end
        return n,"voucher"
    elseif area=="shop_booster" then
        local kind=c.config.center.kind
        if kind=="Buffoon" and free<=0 then return 0,"full" end
        local n=({Celestial=62,Arcana=52,Buffoon=80,Spectral=50,Standard=34})[kind] or 0
        if kind=="Standard" and not (p and p.owned.j_hologram) and (g.dollars<45 or pressure==2) then return 0,"dilution" end
        return n,kind or "unknown"
    elseif set=="Joker" then
        if not M.allowed(c) then return 0,"risk" end
        return M.value(v,c,p),"joker"
    elseif set=="Planet" or set=="Tarot" or set=="Spectral" then
        if #items(v.consumeables)>=((v.consumeables.config or {}).card_limit or 2)+slot(c) then return 0,"inventory" end
        local n,why=rankOffer(v,c,false)
        if set=="Planet" then
            local name=(c.config.center.config or {}).hand_type
            if p and not p.flexible and name==p.main then return 108,"main hand/build" end
            if name==common(v) and (not p or not p.flexible or (g.hands[name].played or 0)>=2) then
                return p and p.main~=name and 65 or 106,"main hand"
            end
            local h=g.hands[name]
            if not h or (h.played or 0)<2 or (h.played or 0)*3<(g.hands[common(v)].played or 0) then
                return 0,"off build"
            end
        end
        if M.simple(v,c) then return n,why end
        if M.targeted(k) and #items(v.consumeables)==0 then
            local suit=(c.config.center.config or {}).suit_conv
            local p=suit and profile(v)
            if not suit or (p and p.flush and p.suit==suit) then return n,why end
        end
    end
    return 0,"unsupported"
end
-- 0.23 Check sale legality before doing expensive paired simulations.
function M.allowed(c)
    local k,a=keyOf(c),c.ability
    return not (a.eternal or a.rental or a.perishable or c.debuff or c.facing=="back" or
        k=="j_dagger" or k=="j_ceremonial_dagger" or k=="j_madness" or k=="j_credit_card")
end
function M.replaceable(v,c)
    if c.edition or slot(c)>0 or c.ability.eternal or c.pinned or c.facing=="back" or c.getting_sliced then return false end
    if c.ability.perishable and c.ability.perish_tally==0 and c.debuff then return true end
    local k=keyOf(c)
    if roles[k] or handRules[k] or c.debuff or c.ability.type==common(v) then return false end
    for _,j in ipairs(v.jokers.cards) do if roles[keyOf(j)]=="copy" then return false end end
    return (c.ability.type~=nil and c.ability.type~="") or k=="j_joker" or k=="j_popcorn" or k=="j_credit_card"
end
-- 0.24 Prefer repeatable multipliers and growth over generic bonuses.
function M.value(v,c,p)
    p=p or profile(v)
    local n=rankOffer(v,c,false)
    local k,a=keyOf(c),c.ability
    local rounds=math.max(0,((v.GAME.win_ante or 8)-(v.GAME.round_resets.ante or 1))*3)
    if p then
        local urgent=p.fragile or (p.early and p.boosts<2)
        if k=="j_misprint" then return urgent and 112 or 62 end
        if k=="j_faceless" or k=="j_reserved_parking" then return urgent and 22 or 45 end
        if k=="j_vagabond" then return v.GAME.dollars<=4 and 72 or 37 end
        if urgent and (k=="j_joker" or k=="j_half" or k=="j_popcorn" or k=="j_gros_michel"
            or k=="j_ice_cream" or k=="j_blue_joker" or k=="j_banner" or (a.mult or 0)>0) then n=n+50 end
        if k=="j_vampire" then
            local available=p.enhanced+2*p.fuel
            return available==0 and 18 or math.min(98,40+available*10)
        elseif k=="j_constellation" and not (v.GAME.used_vouchers or {}).v_telescope then n=n-16
        elseif k=="j_hologram" and not (p.owned.j_dna or p.owned.j_certificate) then n=n-18
        elseif k=="j_runner" and p.main~="Straight" then n=n-15
        elseif k=="j_trousers" and not p.flexible and p.main~="Two Pair" and p.main~="Full House" then n=n-16 end
        if p.owned.j_vampire and (k=="j_midas_mask" or k=="j_marble") then n=n+40 end
        if roles[k]=="money" and p.fragile then n=n-35 end
    end
    if k=="j_campfire" or k=="j_obelisk" then return 26 end
    if k=="j_egg" and #v.jokers.cards>=2 then return 15 end
    if roles[k]=="growth" then n=n+math.min(p and p.fragile and 4 or 21,rounds*2) end
    if roles[k]=="copy" and #v.jokers.cards>0 then n=n+28 end
    local x=tonumber(a.x_mult or a.Xmult) or 1
    if k=="j_ramen" then n=96
    elseif k=="j_card_sharp" and (v.GAME.round_resets.hands or 4)>1 then n=97
    elseif k=="j_blackboard" then n=76
    elseif x>1 then n=n+math.min(42,(x-1)*35) end
    if a.type and a.type~="" then
        if p and p.flexible then n=math.max(n,60)
        elseif p and a.type==p.main then n=n+16
        elseif a.type~=common(v) then n=n-18 end
    end
    if slot(c)>0 then n=n+20 end
    return n
end
-- 0.25 Use the last completed round as a baseline, not a win probability.
function M.track(v,score)
    local g=v.GAME
    if M.game~=g or M.round~=g.round then
        M.game,M.round,M.total,M.n=g,g.round,0,0
    end
    M.total,M.n=M.total+score,M.n+1
end
function M.risk(v)
    local g=v.GAME
    local r=g.round_resets
    local name=g.blind_on_deck
    for _,n in ipairs({"Small","Big","Boss"}) do
        if r.blind_states and (r.blind_states[n]=="Select" or r.blind_states[n]=="Upcoming") then name=n;break end
    end
    local b=v.P_BLINDS and r.blind_choices and v.P_BLINDS[r.blind_choices[name]]
    local target=0
    if b and _G.get_blind_amount then
        target=math.floor(_G.get_blind_amount(r.blind_ante or r.ante)*b.mult*((g.starting_params or {}).ante_scaling or 1))
    end
    local capacity=M.game==g and M.round==g.round and M.total/M.n*(r.hands or 4) or 0
    local pressure=capacity>0 and (capacity<target and 2 or capacity<target*1.25 and 1 or 0) or 0
    return pressure,target,math.floor(capacity),r.blind_choices and r.blind_choices[name]
end
end

-- 0.27 Only automate non-destructive modifications with explicit targets.
function market.targeted(k)
    return ({c_magician=true,c_empress=true,c_heirophant=true,c_chariot=true,c_devil=true,
       c_deja_vu=true,c_trance=true,c_medium=true,c_talisman=true,c_aura=true,c_cryptid=true,
       c_strength=true,c_sun=true,c_world=true,c_star=true,c_moon=true})[k]
end
function market.simple(v,c)
    if c.debuff or c.facing=="back" then return false end
    local k=keyOf(c)
    return c.ability.set=="Planet" or k=="c_black_hole" or k=="c_temperance" or
        (k=="c_hermit" and v.GAME.dollars>=10) or
        ((k=="c_judgement" or k=="c_soul") and #v.jokers.cards<v.jokers.config.card_limit)
end
function market.targets(v,c)
    if not market.targeted(keyOf(c)) or c.debuff or c.facing=="back" then return end
    for _,h in ipairs(items(v.hand)) do if h.facing=="back" or h.ability.forced_selection then return end end
    local p=profile(v)
    if not p then return end
    local suit=(c.config.center.config or {}).suit_conv
    if suit and (not p.flush or p.suit~=suit) then return end
    local _,ids=conversion(v,c,p)
    if ids and #ids>0 then return ids end
end
-- 0.28 Both the panel and executor consume the same next action.
local function budget(v)
    local g=v.GAME
    local free=v.jokers.config.card_limit-#v.jokers.cards
    local danger,target,power,k=market.risk(v)
    local p=profile(v)
    local trial=market.job and market.job.result
    if trial then
        danger=trial.hit<trial.n*0.65 and 2 or trial.hit<trial.n*0.9 and 1 or 0
    end
    if p and p.fragile and target>0 then danger=math.max(danger,k=="bl_manacle" and 2 or 1) end
    if p and p.owned.j_chicot then k="disabled" end
    local keep,cap=market.funds(g,danger)
    local plan={kind="save",cost=0,value=0,why=L("保留资金","Save"),trace={},target=target,power=power,keep=keep}
    market.rolls=market.rolls or 0
    market.skipped=market.skipped or setmetatable({},{__mode="k"})
    local sale=false
    if free==0 then
        for _,j in ipairs(v.jokers.cards) do if market.replaceable(v,j) then sale=true end end
    end
    for _,area in ipairs({"shop_jokers","shop_vouchers","shop_booster"}) do
        for _,c in ipairs(items(v[area])) do
            local n,why=market.product(v,c,area,free,cap,danger,p)
            if n>0 and p then
                local key=keyOf(c)
                local cfg=c.config.center.config or {}
                local kind=c.config.center.kind
                if c.ability.set=="Planet" and cfg.hand_type==p.main and not p.flexible then n=108 end
                if kind=="Celestial" and p.flexible then n=n-16 end
                if kind=="Buffoon" and p.fragile then n=n+12 end
                if p.owned.j_vampire and (kind=="Arcana" or cfg.mod_conv) then n=n+36;why="vampire fuel" end
                if p.owned.j_constellation and (kind=="Celestial" or c.ability.set=="Planet") then n=n+24 end
                if p.owned.j_hologram and kind=="Standard" then n=n+28 end
                if k=="bl_manacle" and (key=="v_paint_brush" or key=="j_juggler") then n=n+35 end
                if k=="bl_water" and (key=="v_wasteful" or key=="j_faceless") then n=0;why="no discards" end
                if k=="bl_plant" and (key=="j_photograph" or key=="j_sock_and_buskin") then n=0;why="faces disabled" end
                if suits[k] and (cfg.suit_conv==suits[k] or type(c.ability.extra)=="table" and c.ability.extra.suit==suits[k]) then n=0;why="suit disabled" end
            end
            local cost=c.cost or 0
            local after=g.dollars-cost
            local lost=interest(g,g.dollars)-interest(g,after)
            local kind=area=="shop_vouchers" and "voucher" or area=="shop_booster" and "pack" or "buy"
            local joker=c.ability.set=="Joker"
            if joker and free+slot(c)<=0 then
                if market.skipped[c] then n,why=0,"swap rejected"
                elseif sale and n>=70 and free==0 then kind="swap"
                else
                    if n>=90 and after>=0 then plan.review=true end
                    n,why=0,"protected/full"
                end
            end
            local gain=n-cost*1.5-lost*(danger==2 and 1 or 8)
            local early=#v.jokers.cards<2 and (joker or c.config.center.kind=="Buffoon")
            if n<=0 or after<0 then gain=0;why=after<0 and "cash" or why
            elseif after<keep and not early and n<90 then gain=0;why="reserve"
            elseif gain<(early and 24 or danger==2 and 20 or 26) then gain=0;why="low"
            end
            plan.trace[#plan.trace+1]=keyOf(c).."="..gain.."/"..why.."/$"..after.."/interest-"..lost
            if gain>plan.value then
                plan.card,plan.cost,plan.kind,plan.value=c,cost,kind,gain
                plan.why=(kind=="swap" and L("试算替换 ","Check swap ") or "")..localized(c).." $"..cost
            end
        end
    end
    local price=g.current_round.reroll_cost
    local buffer=8
    if market.shop~=v.shop or market.shopRound~=g.round then
        market.shop,market.shopRound,market.rolls=v.shop,g.round,0
    end
    local rolls=math.max(g.current_round.rerolls_used or 0,market.rolls or 0)
    local remaining=math.max(0,g.dollars-keep)
    local limit=danger==2 and 10 or danger==1 and 6 or 4
    local canRoll=price and (free>0 or sale or (not plan.review and remaining>=price+8)) and rolls<limit and
        (price==0 or remaining>=price+buffer or (#v.jokers.cards==0 and price<=remaining and g.dollars-price>=8))
    if plan.kind=="save" and canRoll then
        plan.kind,plan.cost,plan.why="roll",price,L("重掷 $","Reroll $")..price
    end
    plan.trace[#plan.trace+1]="roll="..tostring(price).."/"..rolls.."/"..limit.."/"..tostring(canRoll)..";keep="..keep..";risk="..danger..";power="..power..";goal="..target
    if plan.kind=="save" and plan.review then plan.why=L("满槽，请评估替换","Review replacement") end
    plan.left=g.dollars-plan.cost
    plan.title=L("商店 · 下一步","Shop · next")
    plan.lines={{text=plan.why,accent=true},{text=L("预计余额 $","Balance $")..plan.left..L("  利息 $","  Interest $")..interest(g,plan.left)},
      {text=L("利息本金上限 $","Interest cap $")..cap..L("  预留 $","  Keep $")..keep}}
    if p then
        table.insert(plan.lines,{text=(p.flexible and L("观察期 · ","Flexible · ") or L("主攻 ","Focus "))..handWord(p.main)..(p.fragile and L(" · 缺直接得分"," · Need points") or "")})
        table.insert(plan.trace,"focus="..p.main.."/flex="..tostring(p.flexible).."/boosts="..p.boosts.."/enhanced="..p.enhanced)
    end
    if trial then
        local msg=L("下关保守达标 ","Next blind ")..trial.hit.."/"..trial.n..L(" · 手牌 "," · size ")..trial.size
        table.insert(plan.lines,{text=msg,accent=danger>0})
        table.insert(plan.trace,msg)
    elseif target>0 then table.insert(plan.lines,{text=L("上轮推算 ","Prior pace ")..power..L("  目标 ","  Goal ")..target,accent=danger>0}) end
    return plan
end
local function economyTick(v)
    A.budget=nil
    if A.visible and v and v.STATES and v.STATES.SHOP and v.STATE==v.STATES.SHOP and not v.SETTINGS.paused
        and not v.OVERLAY_MENU and v.shop_jokers and not A.shop and not A.tip then A.budget=budget(v) end
end

packPolicy=function(v,c,n,why)
    if c.ability.set=="Joker" then
        if n<=0 or not market.allowed(c) then return 0,L("受保护限制","Restricted") end
        return math.max(35,market.value(v,c)),why
    end
    if v.STATE==v.STATES.STANDARD_PACK then return n>=60 and n or 0,why end
    if market.simple(v,c) then
        if c.ability.set=="Planet" then
            local p=profile(v)
            if p and not p.flexible and (c.config.center.config or {}).hand_type==p.main then return 108,why end
            return math.max(n,35),why
        end
        return n,why
    end
    if market.targets(v,c) then return n,why end
    return 0,why
end
