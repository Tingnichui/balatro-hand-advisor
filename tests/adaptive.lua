local g,m=G.GAME,TEST.market
local function run(fn)
    local co=coroutine.create(fn)
    local ok,r
    repeat ok,r=coroutine.resume(co);assert(ok,r) until coroutine.status(co)=="dead"
    return r
end
local function joker(k,t)
    return {config={center={key="j_"..k}},ability={set="Joker",type=t},cost=4}
end
deal()
G.playing_cards=G.hand.cards
G.jokers.cards={}
G.consumeables.cards={}
g.round_resets={hands=4,discards=4,ante=1,blind_ante=1,blind_states={Boss="Upcoming"},blind_choices={Boss="bl_manacle"}}
g.current_round={hands_left=3,discards_left=1,discards_used=3,hands_played=1}
g.dollars=12
G.P_BLINDS={bl_manacle={mult=2}}
get_blind_amount=function()return 300 end
for _,h in pairs(g.hands) do h.played=0;h.level=1;h.played_this_round=0 end
g.hands.Flush.played=2
assert(TEST.profile(G).flexible)
G.jokers.cards={joker("jolly","Pair"),joker("sly","Pair")}
assert(TEST.profile(G).main=="Pair" and not TEST.profile(G).flexible)
G.jokers.cards={joker("droll","Flush"),joker("smeared")}
assert(TEST.profile(G).main=="Flush")
G.jokers.cards={}
local vamp=joker("vampire")
local start=m.value(G,vamp)
G.playing_cards[1].ability.set="Enhanced"
assert(m.value(G,vamp)>start)
G.playing_cards[1].ability.set="Default"
G.jokers.cards={vamp}
G.shop_jokers.cards={joker("misprint"),joker("faceless")}
G.shop_vouchers.cards={}
G.shop_booster.cards={}
assert(TEST.budget(G).card==G.shop_jokers.cards[1])
G.jokers.cards={}
G.hand.config.card_limit=8
local r=run(function()return TEST.project(G,"bl_manacle",600)end)
assert(r.size==7 and r.n==12 and g.current_round.hands_left==3 and #G.hand.cards==8)
local pack=G.hand.cards
deal()
local row=G.hand.cards
for i,n in ipairs({14,12,11,11,11,6,3}) do
    row[i].base={suit=({"Clubs","Clubs","Spades","Clubs","Diamonds","Clubs","Hearts"})[i],id=n,nominal=n==14 and 11 or math.min(n,10)}
end
row[8]=nil
G.deck.cards=pack
g.chips=296
g.blind.chips=600
g.blind.name="The Manacle"
local triple=assert(TEST.calc(G,{3,4,5}))
assert(triple.lo==180)
TEST.A.discard=nil
local function compare()return TEST.paths(G,{triple},304)end
local path=run(compare)
assert(path.trace:find("P3,4,5=") and path.trace:find("D1,2,6,7=") and path.trace:find("D3,5,7="),path.trace)
assert(run(compare).trace==path.trace)
assert(#G.deck.cards==8 and g.chips==296 and g.current_round.discards_left==1)
print("PASS 0.37: flexible builds, pivots, survival, Vampire, 7-card Manacle, paired JJJ paths, isolation")
