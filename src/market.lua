-- One purchase, sale, use or reroll at a time. No future offers in the budget.
local market = {}
local function key(c) return c.config.center.key end
local function negative(c) return c.edition and c.edition.negative and 1 or 0 end
function market.fits(area,buy,sell)
    local space=area.config.card_limit-#area.cards+negative(buy)
    if sell then space=space+1-negative(sell) end
    return space>=1
end
function market.canRoll(cash,cost,reserve,price)
    return cash-cost>=reserve+price
end

function market.afterSale(g,old)
    local credit=-(g.bankrupt_at or 0)
    if key(old)=="j_credit_card" then credit=math.max(0,credit-(old.ability.extra or 20)) end
    return g.dollars+(old.sell_cost or 0)+credit
end

local growth = {j_green_joker=true,j_ride_the_bus=true,j_hologram=true,j_constellation=true,
    j_supernova=true,j_square=true,j_trousers=true,j_runner=true,j_castle=true}
local multiplier = {j_cavendish=true,j_card_sharp=true,j_blackboard=true,j_ramen=true,
    j_acrobat=true,j_drivers_license=true,j_baron=true,j_throwback=true}
local support = {j_blueprint=true,j_brainstorm=true,j_mime=true,j_sock_and_buskin=true,
    j_hack=true,j_hanging_chad=true,j_dusk=true}
local income = {j_golden=true,j_rocket=true,j_mail=true,j_trading=true,j_business=true}
local unsafe = {j_ceremonial=true,j_madness=true,j_egg=true}
local function profile(v)
    local p={owned={},level=0,played=-1,ante=v.GAME.round_resets.ante,
        kings=0,enhanced=0,faces=0,suits={},counts={}}
    -- Deck composition is counted only between blinds.
    if v.STATE==v.STATES.SHOP or v.STATE==v.STATES.BLIND_SELECT then
        for _,c in ipairs(v.playing_cards) do
            local rank,suit=c.base.id,c.base.suit
            if rank==13 then p.kings=p.kings+1 end
            if rank>=11 and rank<=13 then p.faces=p.faces+1 end
            if c.config.center.key~="c_base" then p.enhanced=p.enhanced+1 end
            p.suits[suit]=(p.suits[suit] or 0)+1
            p.counts[rank]=(p.counts[rank] or 0)+1
        end
    end
    for name,h in pairs(v.GAME.hands) do
        if h.played>p.played or (h.played==p.played and (h.level>p.level or
            (h.level==p.level and name<p.hand))) then
            p.played,p.level,p.hand=h.played,h.level,name
        end
    end
    for _,j in ipairs(v.jokers.cards) do
        if j.facing~="back" then p.owned[key(j)]=true end
    end
    p.boss=v.GAME.round_resets.blind_choices.Boss
    p.reserve=(v.GAME.used_vouchers.v_directors_cut and not v.GAME.round_resets.boss_rerolled) and 10 or 0
    return p
end

local function value(c,p)
    local k,a=key(c),c.ability
    if c.debuff or unsafe[k] or a.perishable and a.perish_tally==0 then return 0 end
    local bonus=c.edition and 3 or 0
    if a.set=="Planet" then return a.consumeable.hand_type==p.hand and 8 or 1 end
    if c.base and c.base.id and p.owned.j_baron and c.base.id==13 then bonus=bonus+5 end
    if a.set~="Joker" then
        if k=="c_black_hole" then return 12 end
        if k=="c_hermit" or k=="c_temperance" then return 6 end
        if k=="c_chariot" and p.owned.j_mime then return 7 end
        if k=="c_hanged_man" or k=="c_death" then return 4 end
        if c.seal=="Red" or c.seal=="Blue" then bonus=bonus+4 end
        return bonus+(a.set=="Enhanced" and 3 or 1)
    end
    if k=="j_blueprint" or k=="j_brainstorm" then return 16 end
    if p.boss=="bl_plant" and (k=="j_baron" or k=="j_sock_and_buskin") then return 1 end
    if (k=="j_mime" and p.owned.j_baron) or (k=="j_baron" and p.owned.j_mime)
        or (k=="j_hanging_chad" and p.owned.j_photograph)
        or (k=="j_photograph" and p.owned.j_hanging_chad) then bonus=bonus+6 end
    local suited={j_greedy_joker="Diamonds",j_lusty_joker="Hearts",j_wrathful_joker="Spades",
        j_gluttenous_joker="Clubs",j_bloodstone="Hearts",j_arrowhead="Spades",j_onyx_agate="Clubs"}
    if (p.suits[suited[k]] or 0)>=17 then bonus=bonus+4 end
    if k=="j_fibonacci" then
        local count=0
        for _,id in ipairs({2,3,5,8,14}) do count=count+(p.counts[id] or 0) end
        if count>=20 then bonus=bonus+4 end
    end
    if k=="j_drivers_license" and p.enhanced<16 then return 2 end
    if k=="j_baron" and p.kings>=6 then bonus=bonus+4 end
    if k=="j_sock_and_buskin" and p.faces<8 then bonus=bonus-3 end
    if k=="j_trousers" and (p.hand=="Two Pair" or p.hand=="Full House") then bonus=bonus+4 end
    if k=="j_runner" and p.hand=="Straight" then bonus=bonus+4 end
    if k=="j_constellation" and p.level>3 then bonus=bonus+2 end
    if k=="j_abstract" or k=="j_mystic_summit" or k=="j_half" then bonus=bonus+3 end
    if k=="j_hologram" or k=="j_constellation" then bonus=bonus+math.min(8,4*((a.x_mult or 1)-1)) end
    local base=multiplier[k] and 9 or growth[k] and (p.ante<5 and 9 or 5)
        or support[k] and 7 or income[k] and (p.ante<5 and 6 or 2)
        or 3+(c.config.center.rarity or 1)
    return base+bonus+(a.x_mult and a.x_mult>1 and 3 or 0)-(a.rental and 3 or 0)
end

local targets={c_magician=2,c_empress=2,c_heirophant=2,c_lovers=1,c_chariot=1,
    c_devil=1,c_justice=1,c_strength=2,c_hanged_man=2,c_aura=1,c_talisman=1,
    c_deja_vu=1,c_trance=1,c_medium=1,c_death=2}
local suits={c_star="Diamonds",c_sun="Hearts",c_moon="Clubs",c_world="Spades"}
local simple={c_judgement=true,c_emperor=true,c_high_priestess=true,c_hermit=true,c_temperance=true,c_wheel_of_fortune=true,c_black_hole=true}
local function use(v,c)
    local k=key(c)
    if c.ability.set=="Planet" or simple[k] then
        if c.ability.set=="Planet" and v.GAME.used_vouchers.v_observatory and
            c.area==v.consumeables and c.ability.consumeable.hand_type==profile(v).hand then return end
        if k=="c_hermit" and v.GAME.dollars<10 then return end
        if c:can_use_consumeable() then return {kind="use",card=c,reason=k} end
    elseif (targets[k] or suits[k]) and #v.hand.cards>0 then
        local ids={}
        for i,card in ipairs(v.hand.cards) do
            if card.facing=="back" or card.ability.forced_selection then return end
            if (suits[k] and card.base.suit~=suits[k]) or
                (not suits[k] and card.config.center.key=="c_base" and not card.edition and not card.seal) then
                ids[#ids+1]=i
            end
        end
        table.sort(ids,function(a,b)
            local x,y=v.hand.cards[a].base.id,v.hand.cards[b].base.id
            if x==y then return a<b end
            if k=="c_hanged_man" or k=="c_strength" then return x<y end
            return x>y
        end)
        if #ids==0 then return end
        if k=="c_death" then
            if #ids<2 or ids[#ids]>=ids[1] then return end
            ids={ids[#ids],ids[1]}
        end
        while #ids>(targets[k] or 3) do table.remove(ids) end
        return {kind="use",card=c,slots=ids,reason=k}
    end
end

function market.release(v)
    local blind=v.GAME.blind
    if blind.name~="Verdant Leaf" or blind.disabled then return end
    local p,weak,rank=profile(v),nil,math.huge
    for _,j in ipairs(v.jokers.cards) do
        if j.facing~="back" and not j.ability.eternal and j:can_sell_card() then
            local score=value(j,p)
            if score<rank then weak,rank=j,score end
        end
    end
    if weak and (rank<=5 or key(weak)=="j_luchador") then
        return {kind="release",card=weak,reason="disable Verdant Leaf"}
    end
end

function market.held(v)
    for _,c in ipairs(v.consumeables.cards) do
        if c.facing~="back" then
            local plan=use(v,c)
            if plan then return plan end
        end
    end
end

function market.pack(v)
    local p,best,top=profile(v),nil,0
    for _,c in ipairs(v.pack_cards.cards) do
        if c.facing~="back" then
            local plan
            if c.ability.set=="Joker" then
                if market.fits(v.jokers,c) then plan={kind="take",card=c} end
            elseif v.STATE==v.STATES.STANDARD_PACK then
                if c.edition or c.seal or c.ability.set=="Enhanced" then plan={kind="take",card=c} end
            else plan=use(v,c) end
            local rank=value(c,p)
            if plan and rank>top then best,top=plan,rank end
        end
    end
    return best or {kind="skip_pack"}
end

function market.shop(v,rolls)
    local g,p=v.GAME,profile(v)
    local cash=math.max(0,g.dollars)
    local reserve=math.min(math.max(0,cash),p.reserve)
    if #v.jokers.cards<2 then reserve=0 end
    local best,top=nil,0
    local function offer(plan,rank)
        local cost=plan.card.cost
        local function earnings(cash)
            if g.modifiers.no_interest then return 0 end
            return math.floor(math.max(0,math.min(cash,g.interest_cap or 25))/5)*(g.interest_amount or 1)
        end
        local interest=earnings(g.dollars)-earnings(g.dollars-cost)
        rank=rank-interest-cost/4
        local available=plan.victim and market.afterSale(g,plan.victim) or cash
        if cost<=available-reserve and rank>top then best,top=plan,rank end
    end
    for _,c in ipairs(v.shop_jokers.cards) do
        if c.facing~="back" then
            local rank=value(c,p)
            if c.ability.set=="Joker" and rank>0 then
                if market.fits(v.jokers,c) then offer({kind="buy",card=c},rank)
                else
                    for _,old in ipairs(v.jokers.cards) do
                        if old.facing~="back" and not old.ability.eternal and negative(old)==0
                            and old:can_sell_card() and market.fits(v.jokers,c,old)
                            and market.afterSale(g,old)>=c.cost+reserve and rank>value(old,p)+3 then
                            offer({kind="sell",card=c,victim=old},rank-value(old,p))
                        end
                    end
                end
            elseif ((c.ability.set=="Planet" and rank>=8) or (c.ability.set=="Tarot" and rank>=6))
                and market.fits(v.consumeables,c) then
                offer({kind="buy",card=c},rank)
            end
        end
    end
    for _,c in ipairs(v.shop_vouchers and v.shop_vouchers.cards or {}) do
        local wanted={v_grabber=true,v_nacho_tong=true,v_wasteful=true,v_recyclomancy=true,
            v_blank=false,v_antimatter=true,v_clearance_sale=true,v_liquidation=true,
            v_paint_brush=true,v_palette=true,v_directors_cut=true,v_reroll_surplus=true}
        if cash>=15 and wanted[key(c)] then offer({kind="voucher",card=c},6) end
    end
    for _,c in ipairs(v.shop_booster and v.shop_booster.cards or {}) do
        local kind=c.ability.name
        if kind:find("Buffoon") and #v.jokers.cards<v.jokers.config.card_limit then
            offer({kind="pack",card=c},6)
        elseif cash>=12 and (kind:find("Celestial") or kind:find("Arcana") or kind:find("Spectral")) then
            offer({kind="pack",card=c},3)
        end
    end
    if best then
        best.reason=key(best.card).."  $"..best.card.cost
        if best.victim then best.reason=key(best.victim).." -> "..best.reason end
        return best
    end
    if rolls<(p.ante>=4 and 4 or 2) and market.canRoll(g.dollars,g.current_round.reroll_cost,reserve,8) then
        return {kind="roll",reason="keep purchase budget"}
    end
    return {kind="leave",reason="save interest"}
end

function market.blind(v)
    local g,p=v.GAME,profile(v)
    local k=g.blind_on_deck
    if k=="Boss" and p.reserve==10 and g.dollars>=10 and
        ((p.boss=="bl_plant" and p.owned.j_baron) or (p.boss=="bl_eye" and p.level>=5)) then
        return "reroll_boss"
    end
    -- Only take a deferred reward with a developed hand and existing funds.
    if k=="Small" and g.round_resets.blind_tags[k]=="tag_investment"
        and p.level>=4 and #v.jokers.cards>=4 and g.dollars>=15 then return "skip" end
    return "blind"
end
return market
