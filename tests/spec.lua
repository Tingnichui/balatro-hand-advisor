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
