local m,plan=TEST.market,TEST.budget
local v,g=G,G.GAME
local function card(k,set,price,cfg)
    return {config={center={key=k,config=cfg or {}}},ability={set=set},cost=price}
end
g.round=17
g.round_resets={ante=6,blind_ante=6,hands=4,blind_states={Small="Defeated",Big="Defeated",Boss="Upcoming"},blind_choices={Boss="boss"}}
g.blind_on_deck="Big"
v.P_BLINDS={boss={mult=2}}
get_blind_amount=function(n) assert(n==6);return 20000 end
g.dollars=108
g.interest_cap=50
assert(m.funds(g,0)==50)
g.interest_cap=25
assert(m.funds(g,0)==25)
g.modifiers.no_interest=true
assert(m.funds(g,0)==0)
g.modifiers.no_interest=false
for _,n in ipairs({8729,8557,8127,7869}) do m.track(v,n) end
local risk,goal,power=m.risk(v)
assert(risk==2 and goal==40000 and power==33282)
v.jokers.cards={}
v.jokers.config.card_limit=5
for i=1,5 do
    local j=card("j_jolly","Joker",3)
    j.ability.type="Pair"
    v.jokers.cards[i]=j
end
local weak=card("j_droll","Joker",7)
weak.ability.type="Flush"
v.jokers.cards[5]=weak
v.shop_vouchers={cards={}}
v.shop_booster={cards={}}
v.shop_jokers={cards={}}
g.hands.Pair.played=27
g.current_round.reroll_cost=5
local p=plan(v)
assert(p.kind=="roll" and p.left==103 and p.keep==0)
m.rolls=1
g.current_round.reroll_cost=6
assert(plan(v).kind=="roll")
m.rolls=10
assert(plan(v).kind=="save")
m.rolls=0
local ramen=card("j_ramen","Joker",6)
v.shop_jokers.cards={ramen}
assert(plan(v).kind=="swap")
weak.edition={negative=true}
assert(plan(v).kind~="swap" and not m.replaceable(v,weak))
weak.edition=nil
weak.ability.eternal=true
assert(not m.replaceable(v,weak))
weak.ability.eternal=nil
g.dollars=76
v.shop_jokers.cards={card("c_mercury","Planet",3,{hand_type="Pair"})}
p=plan(v)
local mercury=v.shop_jokers.cards[1]
v.shop_jokers.cards={card("c_neptune","Planet",3,{hand_type="Straight Flush"})}
g.hands["Straight Flush"].played=0
assert(plan(v).kind~="buy")
v.shop_jokers.cards={mercury}
assert(p.kind=="buy" and p.left==73 and p.trace[1]:find("main hand"))
v.shop_jokers.cards={}
g.dollars=46
v.shop_vouchers.cards={card("v_overstock_norm","Voucher",10)}
assert(plan(v).kind=="voucher" and plan(v).left==36)
v.shop_vouchers.cards={}
g.round=10
g.dollars=55
v.jokers.cards[5]=nil
for _,k in ipairs({"Standard","Arcana","Celestial","Buffoon","Spectral"}) do
    local c=card("p_test","Booster",4)
    c.config.center.kind=k
    v.shop_booster.cards={c}
    assert(plan(v).kind=="pack",k)
end
deal()
v.playing_cards=v.hand.cards
local seal=card("c_trance","Spectral",4,{max_highlighted=1})
local ids=m.targets(v,seal)
assert(ids and #ids==1)
v.hand.cards[1].facing="back"
assert(not m.targets(v,seal))
v.hand.cards[1].facing="front"
assert(not m.targets(v,card("c_hanged_man","Tarot",3)))
v.jokers.cards={}
local old=v.hand.cards
v.hand.cards={old[1],old[2]}
v.deck.cards={old[3],old[4]}
g.current_round.hands_left=1
g.current_round.discards_left=2
local co=coroutine.create(function()return TEST.discard(v,{ids={1,2},lo=52,hi=52},16049)end)
local ok,result
repeat ok,result=coroutine.resume(co);assert(ok,result) until coroutine.status(co)=="dead"
assert(result and result.rescue and result.mean<=52)
print("PASS 0.29: funds, 33,282 vs 40,000, rerolls, protected swaps, Mercury, Overstock, all packs, seal, rescue")

local enhanced={ability={bonus=30,perma_bonus=8}}
TEST.sim.set_ability(enhanced,{name="Default Base",config={}})
assert(enhanced.ability.bonus==0 and enhanced.ability.perma_bonus==8)
print("PASS: Vampire removes bonus chips, keeps permanent chips")
