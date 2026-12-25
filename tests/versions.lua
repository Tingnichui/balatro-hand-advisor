local a=TEST.A
local function frame(n)
 for i=1,n or 1 do love.update(0.02) end
 love.draw()
 assert(not a.drawError and not a.tipError,a.drawError or a.tipError)
end
local function item(k,set,cfg,cost)
 return {ability={set=set},config={center={key=k,config=cfg or {},name=k}},cost=cost or 3,states={hover={}}}
end
G.STATES.PLANET_PACK=9;G.STATE=9
G.jokers.cards={};G.jokers.config.card_limit=5
G.GAME.pack_choices=1
G.GAME.hands.Pair.played=15
G.GAME.hands.Pair.l_chips=15;G.GAME.hands.Pair.l_mult=1
G.pack_cards={cards={item("c_mars","Planet",{hand_type="Four of a Kind"}),item("c_mercury","Planet",{hand_type="Pair"})}}
frame()
assert(a.tip.target==G.pack_cards.cards[2] and a.tip.lines[1].text:find("55"))
G.STATES.TAROT_PACK=10;G.STATE=10
G.pack_cards.cards={item("c_hermit","Tarot"),item("c_tower","Tarot")}
G.GAME.dollars=24
frame()
assert(a.tip.lines[1].text:find("20"))
G.STATES.SPECTRAL_PACK=11;G.STATE=11
G.pack_cards.cards={item("c_hex","Spectral"),item("c_black_hole","Spectral")}
frame()
assert(a.tip.target==G.pack_cards.cards[2])
print("PASS 0.10: pack position, planet base delta, money cap, spectral caution")

G.STATE=10
G.pack_cards.cards={item("c_death","Tarot",{max_highlighted=2})}
G.hand.cards[1].seal="Blue"
frame()
assert(a.tip.lines[2].text:find("#2") and a.tip.lines[2].text:find("#1"))
G.pack_cards.cards[1]=item("c_hanged_man","Tarot",{max_highlighted=2})
frame()
assert(a.tip.lines[2].text:find("2") and not a.tip.lines[2].text:find("1"))
G.hand.cards[1].seal=nil
assert(TEST.profile(G).main=="Pair")
love.keypressed("f3")
TEST.UI.tab="strategy"
frame()
love.keypressed("f3")
print("PASS 0.11: copy direction, safe trim, archetype and strategy screen")

G.STATE=3
G.consumeables.config={card_limit=2}
G.shop_jokers={cards={}}
G.shop_vouchers={cards={item("v_grabber","Voucher",{},10)}}
G.shop_booster={cards={item("p_standard_normal_1","Booster",{},4)}}
G.shop_booster.cards[1].config.center.kind="Standard"
G.GAME.dollars=35
frame()
assert(a.budget and a.budget.cost==10 and a.budget.left==25)
G.GAME.dollars=5
G.GAME.modifiers.no_interest=true
frame()
assert(a.budget.left==5 and G.GAME.dollars==5)
G.GAME.modifiers.no_interest=false
print("PASS 0.12: budget cap, voucher, interest-free deck, no imaginary sales")

G.STATE=1
G.hand.config.highlighted_limit=5
for _,c in ipairs(G.hand.cards) do c.ability.forced_selection=nil;c.highlighted=false end
G.hand.highlighted={}
G.GAME.current_round.hands_left=2
G.GAME.current_round.discards_left=0
G.GAME.blind.chips=18
G.GAME.chips=0
G.GAME.blind.name="Small Blind"
G.jokers.cards={}
G.deck.cards={}
frame(40)
assert(a.route and a.route.result,a.route and a.route.err)
assert(a.route.result.hit==16 and #a.route.result.steps==2 and #a.route.result.ids==1)
assert(G.GAME.current_round.hands_left==2 and #G.hand.cards==2)
G.GAME.blind.chips=10000
frame(40)
assert(a.route.result.hit==0)
G.GAME.blind.name="The Mouth";G.GAME.blind.chips=999
frame(20)
assert(a.route.unsupported and not a.route.result)
print("PASS 0.13: winning two plays, impossible target, dynamic Boss guard")
