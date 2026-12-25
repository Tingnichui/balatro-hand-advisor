local a=TEST.A
local count,seen=0,{}
for ids in TEST.combos(8) do
    local k=table.concat(ids,",")
    assert(not seen[k] and #ids<=5)
    seen[k]=true
    count=count+1
end
assert(count==218)
local function expect(ids,v,hi)
    local r,why=TEST.calc(G,ids)
    assert(r,why)
    assert(r.lo==v and r.hi==(hi or v),r.name.." "..r.lo.." "..r.hi.." vs "..v)
    return r
end
local cards=G.hand.cards
expect({1},13)
expect({1,2},52)
expect({1,2,3},52)
expect({1,2,4,5},88)
expect({4,5,6},126)
expect({1,2,4,5,6},272)
expect({8},15)
G.jokers.cards={{config={center={key="j_joker"}},ability={mult=4},base={}}}
expect({1,2},156)
G.jokers.cards={}
cards[1].seal="Gold"
assert(expect({1,2},52).cash.min==3)
cards[1].seal="Red"
expect({1,2},68)
cards[1].seal=nil
cards[1].debuff=true
expect({1,2},36)
cards[1].debuff=nil
cards[1].edition={chips=50}
expect({1,2},152)
cards[1].edition=nil
cards[3].ability.h_x_mult=1.5
expect({1,2},78)
cards[3].ability.h_x_mult=0
cards[1].ability.mult=20
cards[1].ability.effect="Lucky Card"
expect({1,2},52,572)
cards[1].ability.mult=0
cards[1].ability.effect=nil
local b=G.GAME.blind
b.name="The Flint"
expect({1,2},21)
b.name="The Tooth"
assert(expect({1,2},52).cash.min==-2 and not b.triggered)
b.name="The Hook"
assert(select(2,TEST.calc(G,{1}))=="hook")
b.name=nil
b.debuff={h_size_ge=5}
assert(not TEST.calc(G,{1,2}))
b.debuff={hand="Pair"}
assert(not TEST.calc(G,{1,2}))
b.debuff=nil
cards[8].base.suit="Hearts"
expect({1,3,4,7,8},256)
cards[8].base.suit="Spades"
cards[8].ability.effect="Stone Card"
cards[8].ability.bonus=50
local rng=math.random
math.random=function()error("live RNG used")end
expect({1,2,8},152)
math.random=rng
cards[8].ability.effect=nil
cards[8].ability.bonus=0
cards[1].ability.forced_selection=true
assert(not TEST.calc(G,{2}))
cards[1].ability.forced_selection=nil
cards[1].highlighted=true
for i=1,300 do love.update(0.01) end
assert(a.active and not a.failed and a.done==218 and #a.picks==3)
assert(a.picks[1].lo==272 and a.current.lo==13)
assert(G.GAME.hands.Pair.played==0 and cards[1].highlighted and not cards[2].highlighted)
love.keypressed("f7")
love.draw()
assert(not a.drawError and a.page==1)
cards[2].facing="back"
love.update(0)
assert(a.pause=="hidden" and not a.current and not a.next)
love.keypressed("f8")
love.update(0)
assert(a.current.lo==13)
love.keypressed("f6")
love.update(0)
assert(not a.active)
love.keypressed("f6")
cards[2].facing="front"
cards[2].highlighted=true
G.jokers.cards={{config={center={key="j_joker"}},ability={mult=4}}}
love.update(0)
assert(a.current.lo==156 and a.done<=12)
G.jokers.cards[1].ability.mult=10
love.update(0)
assert(a.current.lo==312 and a.done<=12)
assert(G.GAME.hands.Pair.played==0 and G.GAME.dollars==5)
print("PASS: local hand evaluation, score ranges, state isolation, 218 combinations, controls")
local s=TEST.S
local clock=0
love.timer.getTime=function() return clock end
local stored
love.filesystem={write=function(_,value) stored=value;return true end}
local function tick(n)
    for i=1,n do clock=clock+0.05;love.update(0.05) end
    assert(not s.err and not a.updateError,s.err or a.updateError)
end
local function joker(key,ab)
    return {config={center={key=key}},ability=ab or {},T={x=0,w=1,h=1},
        states={drag={is=false}},shadow_parrallax={x=0}}
end
local mul=joker("j_duo",{x_mult=2,type="Pair"})
local plus=joker("j_joker",{mult=4})
G.TIMERS={REAL=0}
G.HIGHLIGHT_H=1
G.STATE_COMPLETE=true
G.jokers={align_cards=CardArea.align_cards,config={type="joker",temp_limit=7},
    T={x=0,y=0,w=10,h=2},card_w=1,children={},cards={mul,plus}}
local row=G.jokers.cards
local function swap() row[1],row[2]=row[2],row[1] end
tick(5)
assert(a.current.lo==208 and row[1]==mul)
tick(6)
assert(row[1]==plus and a.current.lo==312 and s.gain[1]==208 and s.gain[2]==312)
assert(row[1].rank==1 and row[2].rank==2)
swap()
tick(12)
assert(row[1]==mul and s.status=="manual")
cards[2].highlighted=false
tick(12)
assert(row[1]==mul and s.status=="same")
love.keypressed("f9")
assert(stored=="off" and not s.on)
cards[2].highlighted=true
tick(15)
assert(row[1]==mul)
love.keypressed("f9")
assert(stored=="on" and s.on)
for i=3,7 do row[i]=joker("j_credit_card") end
tick(12)
assert(s.job and row[1]==mul)
cards[2].highlighted=false
tick(1)
assert(not s.job and row[1]==mul)
cards[2].highlighted=true
tick(90)
assert(row[1]==plus and row[2]==mul and a.current.lo==312)
swap()
cards[1].highlighted=false
cards[2].highlighted=false
tick(1)
cards[1].highlighted=true
tick(1)
cards[1].highlighted=false
tick(110)
assert(row[1]==plus and a.picks[1].lo==1088)
row[8]=joker("j_credit_card")
row[1],row[2]=mul,plus
tick(50)
assert(row[1]==plus and row[2]==mul)
row[1],row[2]=mul,plus
row[1].states.drag.is=true
tick(1)
row[1].states.drag.is=false
tick(30)
assert(row[1]==mul and s.status=="manual")
G.STATE=2
tick(20)
assert(row[1]==mul and not s.job)
G.STATE=1
row[1].pinned=true
tick(20)
assert(row[1]==mul and not s.job)
row[1].pinned=false
tick(12)
love.keypressed("f9")
tick(20)
assert(not s.on and not s.job)
print("PASS: actual CardArea alignment, manual override, F9, debounce, cancellation, 7/8 jokers")
-- A copy effect should move from +4 to x2 when the resulting score is higher.
local copy=joker("j_blueprint")
G.jokers.cards={copy,plus,mul}
cards[1].highlighted=true
cards[2].highlighted=true
love.keypressed("f9")
tick(20)
assert(a.current.lo==624 and G.jokers.cards[1]==plus and G.jokers.cards[2]==copy)
local income=joker("j_credit_card")
G.jokers.cards={copy,income,mul,plus}
tick(20)
for i,c in ipairs(G.jokers.cards) do
    if c==copy then assert(G.jokers.cards[i+1]==income) end
end
assert(not s.err)
print("PASS: Blueprint scoring and protected copy target")

G.play.cards={}
tick(24)
assert(a.current)
BHA_audit("start")
BHA_audit("end",a.current.lo)
assert(a.audit and not a.audit.miss)
local auditLog=""
love.filesystem.getInfo=function()end
love.filesystem.append=function(_,v) auditLog=v end
BHA_audit("start")
BHA_audit("end",123456)
assert(a.audit.miss and auditLog:find("123456"))
a.audit=nil
print("PASS: submission/settlement audit and mismatch logging")

tick(10)
assert(a.impacts and #a.impacts==4 and a.impacts[1].role=="copy")
assert(a.impacts[2].role=="money")
G.jokers.cards={plus,mul}
tick(15)
assert(a.impacts[2].loss==50 and a.impacts[1].after==104)
assert(#G.jokers.cards==2 and a.current.lo==312)
print("PASS: remove-one impacts without changing the actual row")

local spare=cards[8]
G.hand.cards={cards[1],cards[3]}
G.jokers.cards={}
G.deck.cards={cards[2],spare}
G.GAME.current_round.discards_left=1
G.GAME.blind.chips=50
cards[2].highlighted=false
tick(40)
assert(a.discard and a.discard.result,a.discard and a.discard.err)
local rec=a.discard.result
assert(rec.exact and rec.rate==0.5 and rec.ids[1]==2 and #rec.ids==1)
assert(G.deck.cards[1]==cards[2] and G.GAME.current_round.discards_left==1)
G.GAME.current_round.discards_left=0
tick(1)
assert(not a.discard)
print("PASS: exact discard 1/2, deck and discard count unchanged")

G.STATES.SHOP=3
G.STATE=3
G.GAME.dollars=26
G.GAME.round_resets={hands=4,discards=3}
G.hand.config={card_limit=2}
G.playing_cards={cards[1],cards[2]}
plus.ability.set="Joker"
plus.states.hover={is=true}
plus.cost=6
G.shop_jokers={cards={plus}}
tick(10)
assert(a.shop and a.shop.result,a.shop and a.shop.err)
local buy=a.shop.result
assert(buy.before==52 and buy.after==156 and buy.cash==20 and buy.lost==1)
G.jokers.config.card_limit=1
G.jokers.cards={income}
income.sell_cost=2
tick(10)
assert(a.shop.result.sold==1 and a.shop.result.cash==22)
income.ability.eternal=true
tick(10)
assert(a.shop.result.blocked and G.GAME.dollars==26 and G.jokers.cards[1]==income)
plus.states.hover.is=false
tick(1)
assert(not a.shop)
print("PASS: matched shop samples, purchase, interest, replacement, eternal lock")

G.STATE=1
G.jokers.cards={mul,plus}
cards[1].highlighted=false
cards[2].highlighted=false
G.hand.cards={cards[1],cards[2]}
G.deck.cards={}
if s.on then love.keypressed("f9") end
tick(10)
assert(a.joint.result,a.joint.err)
local joint=a.joint.result
assert(joint.full and joint.changed and joint.lo==312 and joint.order[1]==2)
assert(G.jokers.cards[1]==mul and not cards[1].highlighted)
G.jokers.cards={}
cards[1].ability.x_mult=2
cards[2].ability.mult=4
cards[1].highlighted=true
cards[2].highlighted=true
tick(10)
assert(a.joint.result.ids[1]==2 and a.joint.result.lo==312 and a.current.lo==208)
assert(cards[1].T.x==1 and cards[2].T.x==2)
cards[1].ability.x_mult=1
cards[2].ability.mult=0
print("PASS: independent joker and scoring card permutations, live order preserved")

G.STATES.BLIND_SELECT=4
G.STATE=4
G.GAME.hands.Pair.played=10
G.GAME.round_resets.blind_choices={Boss="bl_head"}
G.jokers.cards={}
tick(12)
assert(a.boss and a.boss.count==1 and a.boss.main=="Pair")
assert(a.boss.result and a.boss.result<0,a.boss.err)
G.GAME.round_resets.blind_choices.Boss="bl_needle"
tick(1)
assert(a.boss.id=="bl_needle" and not a.boss.count)
G.jokers.cards={joker("j_chicot")}
tick(1)
assert(a.boss.disabled)
G.STATE=2
tick(1)
assert(not a.boss)
print("PASS: Boss refresh, exposure, paired simulation, Chicot, scene exit")

-- Full-size fixture: 8 held, 44 unknown, 7 jokers. Do not consume live RNG.
G.jokers.cards={plus,mul}
plus.states.hover.is=false
for i=3,7 do G.jokers.cards[i]=joker("j_credit_card") end
G.jokers.config.card_limit=7
G.hand.cards=cards
G.hand.config.card_limit=8
G.playing_cards={unpack(cards)}
G.deck.cards={}
local used={}
for _,c in ipairs(cards) do used[c.base.suit..c.base.id]=true end
for pos=1,52 do
    local n=2+(pos-1)%13
    local suit=({"Hearts","Clubs","Diamonds","Spades"})[math.ceil(pos/13)]
    if not used[suit..n] then
    local i=#G.deck.cards+1
    local c={ability=cards[4].ability,base={id=n,nominal=n==14 and 11 or math.min(10,n),
        suit=suit},T={x=0},
        get_id=Card.get_id,is_suit=Card.is_suit,get_nominal=cards[1].get_nominal,sort_id=100+i}
    G.playing_cards[#G.playing_cards+1]=c
    G.deck.cards[i]=c
    end
end
G.STATE=1
G.GAME.current_round.discards_left=3
G.GAME.blind.chips=100000
for i,c in ipairs(cards) do c.highlighted=false end
local oldRandom=math.random
math.random=function()error("live RNG used by forecast")end
tick(650)
assert(not a.forecastError,a.forecastError)
assert(a.discard and not a.discard.co and not a.discard.err,a.discard and a.discard.err)
assert(a.joint and a.joint.result and not a.joint.result.full,a.joint and a.joint.err)
assert(#G.deck.cards==44 and G.deck.cards[1].sort_id==101)
G.STATE=3
local offer=joker("j_joker",{set="Joker",mult=12})
offer.states.hover={is=true}
offer.cost=5
G.shop_jokers.cards={offer}
tick(350)
assert(not a.discard and not a.joint)
assert(a.shop and a.shop.result and a.shop.result.after>a.shop.result.before,a.shop and a.shop.err)
math.random=oldRandom
print("PASS: 8/44/7 scenario, Monte Carlo, approximate joint search, shop transition")
