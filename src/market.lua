-- One purchase, sale, use or reroll at a time. No future offers in the budget.
local eval=require("src.evaluate")
local consume=require("src.consume")
local market = {held=consume.held}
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
    j_supernova=true,j_square=true,j_trousers=true,j_runner=true,j_castle=true,j_flash=true}
local multiplier = {j_cavendish=true,j_card_sharp=true,j_blackboard=true,j_ramen=true,
    j_acrobat=true,j_drivers_license=true,j_baron=true,j_throwback=true}
local support = {j_blueprint=true,j_brainstorm=true,j_mime=true,j_sock_and_buskin=true,
    j_hack=true,j_hanging_chad=true,j_dusk=true}
local income = {j_golden=true,j_rocket=true,j_mail=true,j_trading=true,j_business=true}
local unsafe = {j_ceremonial=true,j_madness=true,j_egg=true}
local profile=eval.profile
local function value(c,p)
    local k,a=key(c),c.ability
    if c.debuff or unsafe[k] or a.perishable and a.perish_tally==0 then return 0 end
    local bonus=c.edition and 3 or 0
    if a.set=="Planet" then return eval.planet(p,a.consumeable.hand_type) end
    if c.base and c.base.id and p.owned.j_baron and c.base.id==13 then bonus=bonus+5 end
    if a.set~="Joker" then
        if k=="c_black_hole" then return 12 end
        if p.owned.j_blackboard and (k=="c_moon" or k=="c_world") then return 8 end
        if k=="c_hermit" then return 6 end
        if (k=="c_justice" or k=="c_chariot") and p.beforeBoss and (eval.danger(p) or p.ante>=6) then
            return 9
        end
        if k=="c_temperance" then
            local payout=0
            for _,j in pairs(p.owned) do payout=payout+(j.sell_cost or 0) end
            return payout>=(c.cost or 0)+2 and 6 or 0
        end
        if k=="c_chariot" and (p.owned.j_mime or p.owned.j_baron) then return 9 end
        if k=="c_hanged_man" or k=="c_death" then return 4 end
        if c.seal=="Red" or c.seal=="Blue" then bonus=bonus+4 end
        return bonus+(a.set=="Enhanced" and 3 or 1)
    end
    if p.finish and income[k] and not c.edition then return 0 end
    if k=="j_business" and p.ante>1 then return 1 end
    if k=="j_flash" then bonus=bonus+math.min(12,(a.mult or 0)/2)+(p.ante<=4 and 7 or 0) end
    if (k=="j_diet_cola" or k=="j_obelisk") and not c.edition then return 0 end
    if p.ante==1 then
        -- First shops must provide points even before a growth joker matures.
        if (a.mult or 0)>=4 or (a.t_mult or 0)>=8 or k=="j_popcorn" or k=="j_ice_cream"
            or k=="j_misprint" or k=="j_fibonacci" or k=="j_smiley" or k=="j_gros_michel"
            or k=="j_half" or k=="j_odd_todd" then bonus=bonus+8 end
        if k=="j_ride_the_bus" or k=="j_ancient" then bonus=bonus-3 end
    end
    if k=="j_ride_the_bus" and (p.owned.j_photograph or p.owned.j_smiley) and (a.mult or 0)<6 then return 1 end
    if k=="j_ride_the_bus" or k=="j_green_joker" or k=="j_trousers" then
        bonus=bonus+(p.ante<=4 and 5 or 0)
    end
    if k=="j_constellation" or k=="j_hologram" then bonus=bonus+(p.ante<=5 and 5 or 0) end
    if k=="j_blackboard" or k=="j_card_sharp" or k=="j_ramen" then bonus=bonus+5 end
    if k=="j_throwback" and p.skips<2 then return 1 end
    if k=="j_vampire" and p.enhanced<4 and (a.x_mult or 1)<=1 then return 1 end
    if k=="j_baseball" and p.ante>4 then bonus=bonus-3 end
    if k=="j_baseball" or k=="j_cavendish" then bonus=bonus+7 end
    if k=="j_ancient" and p.level>=3 then bonus=bonus+4 end
    if k=="j_green_joker" or k=="j_blackboard" or k=="j_burglar" then bonus=bonus+6 end
    if k=="j_card_sharp" and p.played>4 then bonus=bonus+2 end
    -- The concealed row cannot be targeted for a sale under Amber Acorn.
    if k=="j_luchador" and p.finish and p.boss=="bl_final_acorn" then return bonus end
    if k=="j_luchador" and p.boss=="bl_final_vessel" then return 45 end
    if k=="j_luchador" and p.beforeBoss and eval.danger(p) then return 25 end
    if k=="j_abstract" and p.ante<4 then bonus=bonus+2 end
    if k=="j_cloud_9" or k=="j_rebate" then bonus=bonus+(p.ante<=4 and 4 or 0) end
    if k=="j_steel_joker" and (a.steel_tally or 0)<3 then return 1 end
    if k=="j_stone" and (a.stone_tally or 0)<2 then return 1 end
    if k=="j_credit_card" or k=="j_seance" or k=="j_delayed_grat" or k=="j_matador" then return 0 end
    if k=="j_lucky_cat" and p.ante>=4 and (a.x_mult or 1)<=1 then return 1 end
    if k=="j_blueprint" or k=="j_brainstorm" then return 22 end
    if k=="j_hanging_chad" or (k=="j_photograph" and p.level>=3) then bonus=bonus+5 end
    if k=="j_constellation" or k=="j_hologram" or k=="j_card_sharp" then bonus=bonus+5 end
    if k=="j_stencil" and not next(p.owned) then bonus=bonus+5 end
    if k=="j_abstract" or k=="j_half" or k=="j_misprint" or k=="j_gros_michel" then bonus=bonus+3 end
    if k=="j_scholar" or k=="j_walkie_talkie" or k=="j_smiley" then bonus=bonus+2 end
    if k=="j_blue_joker" or k=="j_banner" or k=="j_stuntman" then bonus=bonus+5 end
    if k=="j_ice_cream" or k=="j_popcorn" then bonus=bonus+(p.ante<4 and 4 or 0) end
    if k=="j_yorick" or k=="j_triboulet" or k=="j_caino" then bonus=bonus+8 end
    if k=="j_campfire" and (a.x_mult or 1)<=1 then return 1 end
    if k=="j_square" or k=="j_castle" then bonus=bonus+math.min(12,(a.extra.chips or 0)/13) end
    if k=="j_supernova" then bonus=bonus+math.min(10,p.played/3) end
    if k=="j_green_joker" or k=="j_trousers" or k=="j_ride_the_bus" then bonus=bonus+math.min(12,(a.mult or 0)/2) end
    if k=="j_golden" or k=="j_rocket" or k=="j_mail" then bonus=bonus+(p.ante<4 and 4 or 0) end
    if k=="j_riff_raff" and p.ante<=2 then bonus=bonus+5 end
    if (a.x_mult or 1)>1 then bonus=bonus+math.min(12,5*(a.x_mult-1)) end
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

function market.release(v)
    local blind=v.GAME.blind
    if not blind.boss or blind.disabled then return end
    local p,weak,rank=profile(v),nil,math.huge
    if (eval.danger(p) or blind.name=="The Mouth" or blind.name=="The Eye" or p.ante>=7)
        and p.owned.j_luchador and not p.owned.j_luchador.debuff and p.owned.j_luchador:can_sell_card() then
        return {kind="release",card=p.owned.j_luchador,reason="disable boss"}
    end
    if blind.name~="Verdant Leaf" then return end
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

function market.pack(v)
    local p,best,top=profile(v),nil,0
    for _,c in ipairs(v.pack_cards.cards) do
        if c.facing~="back" then
            local plan
            if c.ability.set=="Joker" then
                if market.fits(v.jokers,c) then plan={kind="take",card=c} end
            elseif v.STATE==v.STATES.STANDARD_PACK then
                if p.owned.j_hologram or eval.card(c,p)>=4 then plan={kind="take",card=c} end
            else plan=consume.plan(v,c,p,true) end
            local rank=plan and (plan.value or value(c,p)) or 0
            if plan and (v.GAME.pack_choices or 1)>1 then
                for _,other in ipairs(v.pack_cards.cards) do
                    if other~=c and other.facing~="back" and other.ability.set=="Joker" and c.ability.set=="Joker"
                        and v.jokers.config.card_limit-#v.jokers.cards+negative(c)+negative(other)>=2 then
                        rank=math.max(rank,value(c,p)+0.5*value(other,p)+eval.synergy({c,other}))
                    end
                end
            end
            if plan and rank>top then best,top=plan,rank end
        end
    end
    if p.owned.j_red_card and v.GAME.pack_choices==1 and not p.owned.j_hologram
        and not p.owned.j_constellation and top<7 then return {kind="skip_pack"} end
    return best or {kind="skip_pack"}
end

function market.shop(v,rolls)
    local g,p=v.GAME,profile(v)
    local cash=math.max(0,g.dollars)
    local reserve=math.min(math.max(0,cash),p.reserve)
    if #v.jokers.cards<2 or not eval.reroll(p) then reserve=0 end
    local best,top=nil,0
    local base=eval.forecast(p,v.jokers.cards)
    local projected=base.now
    local behind=base.later<p.nextTarget*1.15
    -- A single lucky flush can make an empty row look safe for four hands.
    local empty=#v.jokers.cards==0
    local danger=empty or projected<p.target*1.1 or p.ante>=8
        or (p.beforeBoss and (eval.danger(p) or p.boss=="bl_pillar" and #v.jokers.cards<2))
    local bank=0
    if not danger and p.ante<7 then
        bank=projected>=p.target*1.6 and not behind and 25 or 15
        if p.beforeBoss and p.ante>=2 then bank=math.min(bank,p.ante<4 and 15 or 10) end
    end
    local function offer(plan,rank)
        local cost=plan.card.cost
        local before=plan.victim and g.dollars+plan.victim.sell_cost or g.dollars
        local interest=p.finish and 0 or eval.cash(g,before)-eval.cash(g,before-cost)-cost
        rank=rank-interest-cost/4
        if before-cost<bank and key(plan.card)~="c_hermit" and key(plan.card)~="c_temperance" then
            rank=rank-(plan.kind=="pack" and 9 or 6)
        end
        if plan.kind=="pack" and #v.jokers.cards>=4 and before-cost<16 and not danger then rank=rank-3 end
        local available=plan.victim and market.afterSale(g,plan.victim) or cash
        if cost<=available-reserve and rank>top then best,top=plan,rank end
    end
    local function upgrade(c,victim)
        local k=key(c)
        if danger and p.ante<=3 and not c.edition and
            (k=="j_8_ball" or k=="j_hallucination" or k=="j_to_the_moon"
            or k=="j_bull" and cash-c.cost<12) then return 0 end
        local row={}
        for _,j in ipairs(v.jokers.cards) do if j~=victim then row[#row+1]=j end end
        row[#row+1]=c
        local delta=value(c,p)+eval.synergy(row)-eval.synergy(v.jokers.cards)
        if victim then delta=delta-value(victim,p) end
        local candidate=eval.forecast(p,row)
        local ratio=candidate.now/base.now
        if candidate.target~=base.target then
            ratio=ratio*base.target/candidate.target
            if k=="j_luchador" and ratio<=1 then return -100 end
        end
        local weight=danger and 0.15 or (behind and 0.6 or 0.4)
        local gain=p.finish and math.log(ratio) or
            (1-weight)*math.log(ratio)+weight*math.log(candidate.later/base.later)
        if p.finish and k~="j_luchador" then
            -- No later shop to realize the value of income or growth.
            delta=delta*0.35+gain*40
        else
            delta=delta+gain*((danger or p.ante>=4) and 24 or 12)
        end
        if victim and ratio<0.9 and candidate.now<candidate.target*1.2
            and k~="j_blueprint" and k~="j_brainstorm" and k~="j_luchador" then return -100 end
        local left=(victim and market.afterSale(g,victim) or cash)-c.cost-reserve
        local combo=0
        for _,next in ipairs(v.shop_jokers.cards) do
            if next~=c and next.facing~="back" and next.ability.set=="Joker" and next.cost<=left
                and #row<v.jokers.config.card_limit+negative(c)+negative(next) and value(next,p)>0 then
                row[#row+1]=next
                local potential=eval.synergy(row)
                row[#row]=nil
                combo=math.max(combo,potential-eval.synergy(row))
            end
        end
        return delta+combo
    end
    for _,c in ipairs(v.shop_jokers.cards) do
        if c.facing~="back" then
            local rank=value(c,p)
            if c.ability.set=="Joker" and rank>0 then
                if market.fits(v.jokers,c) then offer({kind="buy",card=c},upgrade(c))
                else
                    for _,old in ipairs(v.jokers.cards) do
                        if old.facing~="back" and not old.ability.eternal and negative(old)==0
                            and old:can_sell_card() and market.fits(v.jokers,c,old)
                            and market.afterSale(g,old)>=c.cost+reserve then
                            local gain=upgrade(c,old)
                            if gain>2 then offer({kind="sell",card=c,victim=old},gain) end
                        end
                    end
                end
            elseif ((c.ability.set=="Planet" and rank>=4) or (c.ability.set=="Tarot" and rank>=6))
                and market.fits(v.consumeables,c) then
                offer({kind="buy",card=c},rank)
            end
        end
    end
    for _,c in ipairs(v.shop_vouchers and v.shop_vouchers.cards or {}) do
        local wanted={v_grabber=true,v_nacho_tong=true,v_wasteful=true,v_recyclomancy=true,
            v_blank=false,v_antimatter=true,v_clearance_sale=true,v_liquidation=true,
            v_paint_brush=true,v_palette=true,v_directors_cut=true,v_reroll_surplus=true}
        if (key(c)=="v_grabber" or key(c)=="v_nacho_tong") and p.turns>1 and cash>=15 then
            offer({kind="voucher",card=c},15)
        elseif key(c)=="v_directors_cut" and eval.reroll(p) and cash>=20 then
            offer({kind="voucher",card=c},18)
        elseif not p.finish and cash>=15 and (not danger or cash>=25) and (wanted[key(c)] or key(c)=="v_telescope" or key(c)=="v_observatory") then offer({kind="voucher",card=c},6) end
    end
    for _,c in ipairs(v.shop_booster and v.shop_booster.cards or {}) do
        local kind=c.ability.name
        if kind:find("Buffoon") and #v.jokers.cards<v.jokers.config.card_limit then
            offer({kind="pack",card=c},empty and 14 or danger and 11 or 6)
        elseif kind:find("Standard") and (p.owned.j_hologram or p.owned.j_red_card) then
            offer({kind="pack",card=c},p.owned.j_hologram and 13 or 8)
        elseif kind:find("Celestial") and (danger or cash>=8 or p.owned.j_constellation) then
            offer({kind="pack",card=c},p.owned.j_constellation and 13 or 5)
        elseif cash>=12 and (kind:find("Arcana") or kind:find("Spectral")) then
            offer({kind="pack",card=c},4)
        end
    end
    if best then
        best.reason=key(best.card).."  $"..best.card.cost
        if best.victim then best.reason=key(best.victim).." -> "..best.reason end
        return best
    end
    local required=p.finish and (p.owned.j_flash and 0 or 3) or (danger or p.ante>=7) and 5 or 8
    if g.dollars-g.current_round.reroll_cost>=bank and market.canRoll(g.dollars,g.current_round.reroll_cost,reserve,required)
        and (p.finish and g.current_round.reroll_cost>0 or rolls<math.max(2,math.ceil((g.dollars-reserve)/5))) then
        return {kind="roll",reason="keep purchase budget"}
    end
    return {kind="leave",reason="save interest"}
end

function market.blind(v)
    local g,p=v.GAME,profile(v)
    local k=g.blind_on_deck
    if k=="Boss" and p.reserve==10 and g.dollars>=10 and eval.reroll(p) then
        return "reroll_boss"
    end
    -- Only take a deferred reward with a developed hand and existing funds.
    local tag=g.round_resets.blind_tags[k]
    if k=="Small" and p.ante==1 and tag=="tag_investment" then return "skip" end
    if k=="Small" and tag=="tag_orbital" and p.ante>2 and p.level>=4 and g.dollars>=20 then
        local target=g.orbital_choices and g.orbital_choices[p.ante]
        if target and target[k]==p.hand then return "skip" end
    end
    if k=="Small" and tag=="tag_investment"
        and p.level>=4 and #v.jokers.cards>=4 and g.dollars>=15 then return "skip" end
    return "blind"
end
return market
