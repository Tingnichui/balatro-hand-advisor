local effects=core["src.effects"]
assert(effects.preview(G,{1,2}).lo==52)
local function check(slots,score)
    local r=effects.preview(G,slots)
    assert(r.lo==score and r.hi==score,r.lo.." expected "..score)
end
local hand=G.hand.cards
local pair=G.GAME.hands.Pair
pair.level,pair.chips,pair.mult=2,25,3
check({1,2},123)
pair.level,pair.chips,pair.mult=1,10,2
hand[1].edition={chips=50}
check({1,2},152)
hand[1].edition=nil
hand[1].seal="Red"
check({1,2},68)
hand[1].seal=nil
hand[8].ability.h_x_mult=1.5
check({1,2},78)
-- D08: steel king kept in 10/15 and 1/3 equiprobable outcomes.
local blind=G.GAME.blind
blind.name="The Hook"
local hook=effects.preview(G,{1,2})
assert(hook.cases==15 and hook.total==10*78+5*52)
G.hand.cards={hand[1],hand[2],hand[3],hand[4],hand[8]}
hook=effects.preview(G,{1,2})
assert(hook.cases==3 and hook.total==78+2*52)
assert(not blind.triggered and pair.played==0)
local green={config={center={key="j_green_joker",rarity=1}},facing="front",
    ability={mult=3,extra={hand_add=1,discard_sub=1}}}
hook=effects.preview(G,{1,2},{green})
assert(hook.lo==130 and hook.hi==156 and green.ability.mult==3,hook.lo.." "..hook.hi.." "..green.ability.mult)
G.hand.cards=hand
hand[8].ability.h_x_mult=0
-- D09: only the real game can mark a hand as used.
blind.name,blind.debuff,blind.hands="The Eye",{},{Pair=true}
check({1,2},0)
check({1},13)
assert(not blind.hands["High Card"])
blind.name,blind.only_hand="The Mouth","Pair"
check({1,2,4,5},0)
check({1,2},52)
blind.disabled=true
check({1,2,4,5},88)
local function joker(k,mult)
    return {config={center={key=k,rarity=1}},ability={mult=mult},facing="front"}
end
local j,bp=joker("j_joker",4),joker("j_blueprint",0)
G.jokers.cards={bp,j}
check({1,2},260)
check({1,2},260)
assert(G.jokers.cards[1]==bp and j.ability.mult==4 and pair.played==0)
assert(effects.preview(G,{1,2},{j,bp}).lo==156)
G.jokers.cards={}
local original=math.random
math.random=function() error("real RNG") end
hand[3].ability.effect="Stone Card"
hand[3].ability.bonus=50
check({1,2,3},152)
math.random=original

local market=core["src.market"]
local area={cards={1,2,3,4,5,6},config={card_limit=6}}
local neg={edition={negative=true}}
assert(not market.fits(area,j,neg) and market.fits(area,j,bp) and market.fits(area,neg))
assert(market.canRoll(18,5,0,8) and not market.canRoll(13,6,0,8))
assert(not market.canRoll(18,5,10,8))
local credit=joker("j_credit_card",0)
credit.ability.extra,credit.sell_cost=20,1
assert(market.afterSale({dollars=2,bankrupt_at=-20},credit)==3)
local g=G.GAME
g.round_resets={ante=2,blind_choices={Boss="bl_eye"},blind_tags={Big="tag_investment"}}
g.dollars,g.blind_on_deck=18,"Big"
assert(market.blind(G)=="blind" and g.dollars==18)
local sharp=joker("j_card_sharp",0)
sharp.cost,sharp.ability.set=6,"Joker"
credit.ability.set="Joker"
credit.can_sell_card=function() return true end
G.jokers={cards={credit},config={card_limit=1}}
G.shop_jokers={cards={sharp}}
g.dollars,g.bankrupt_at,g.current_round.reroll_cost=2,-20,5
assert(market.shop(G,0).kind=="leave")
g.dollars=10
assert(market.shop(G,0).kind=="sell")
-- A submitted blind cannot repeat while the game is acknowledging the request.
G.STATES={BLIND_SELECT=2,SELECTING_HAND=1,SHOP=5,ROUND_EVAL=6,MENU=7,GAME_OVER=8}
G.STATE,G.STATE_COMPLETE=2,true
G.hand={cards={},highlighted={}}
G.jokers={cards={}}
G.playing_cards={}
g.blind_on_deck="Small"
g.round_resets.blind_choices.Small="bl_small"
G.P_BLINDS={bl_small={}}
G.blind_select_opts={small={get_UIE_by_ID=function()
    return {config={button="select_blind",ref_table=G.P_BLINDS.bl_small}}
end}}
love.filesystem={append=function() return true end}
local calls=0
G.FUNCS.select_blind=function() calls=calls+1 end
local p=core["src.runtime"].install()
love.keypressed("f10")
for i=1,10 do love.update(0.2) end
assert(calls==1 and p.on and p.check)
love.update(13)
assert(calls==1 and not p.on and p.reason=="timeout blind")
love.keypressed("f10")
love.mousepressed(0,0,1)
love.update(1)
assert(not p.on and calls==1 and p.reason=="manual")
print("PASS: levels, editions, seals, Blueprint, D08-D12, stone RNG isolation")
