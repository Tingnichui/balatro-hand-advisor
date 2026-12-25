local p=TEST.pilot
local time,log,calls=0,{},{}
love.timer.getTime=function()return time end
love.filesystem.getInfo=function()return nil end
love.filesystem.append=function(path,text)
    if path==p.path then log[#log+1]=text end
    return true
end
G.C={UI={BACKGROUND_INACTIVE={}},RED={},BLUE={},GREEN={},ORANGE={}}
G.GAME.bankrupt_at=0
G.GAME.won=false
G.GAME.chips=0
G.GAME.dollars=10
G.GAME.current_round.discards_left=3
G.GAME.current_round.hands_left=4
G.GAME.blind.chips=50
G.STATE_COMPLETE=true
G.STATES.BLIND_SELECT=101
G.STATES.ROUND_EVAL=102
G.STATES.BUFFOON_PACK=103
G.STATE=101
G.jokers.cards={}
G.jokers.config.card_limit=5
G.consumeables.cards={}
G.shop_jokers.cards={}
G.blind_select={}
G.GAME.blind_on_deck="Small"
G.GAME.round_resets.blind_choices={Small="small"}
G.P_BLINDS={small={}}
local function box(name,ref)
    return {get_UIE_by_ID=function()return {config={button=name,ref_table=ref}} end}
end
G.blind_select_opts={small=box("select_blind",G.P_BLINDS.small)}
G.shop=box("toggle_shop")
G.round_eval=box("other")
G.I={UIBOX={box("cash_out")}}
G.I.UIBOX[1].UIRoot={}
for _,k in ipairs({"select_blind","cash_out","toggle_shop","buy_from_shop","play_cards_from_highlighted",
    "discard_cards_from_highlighted","use_card","reroll_shop"}) do
    G.FUNCS[k]=function(e) calls[#calls+1]=k end
end
local function advance(n)
    for i=1,n do time=time+0.2;love.update(0.2) end
    love.draw()
    assert(not TEST.A.drawError,TEST.A.drawError)
end
local function expect(k,n)
    assert(#calls==n and calls[n]==k,tostring(p.message).." "..tostring(calls[#calls]).." "..#calls)
end
local function toggle()love.keypressed(TEST.UI.map.f10)end
advance(9)
assert(#calls==0)
toggle()
advance(19)
expect("select_blind",1)
deal()
local old=G.hand.cards
G.hand.cards={old[1],old[3]}
G.deck.cards={old[2],old[8]}
G.hand.highlighted={}
G.hand.config={type="hand",highlighted_limit=5,card_limit=2}
for _,c in ipairs(G.hand.cards) do c.highlight=function(self,b)self.highlighted=b end end
G.STATE=G.STATES.SELECTING_HAND
advance(32)
expect("discard_cards_from_highlighted",2)
assert(G.hand.highlighted[1]==old[3])
G.GAME.current_round.discards_left=2
G.hand:unhighlight_all()
old[2].highlight=old[1].highlight
G.hand.cards[2]=old[2]
G.deck.cards={}
advance(18)
expect("play_cards_from_highlighted",3)
assert(#G.hand.highlighted==2)
BHA_audit("start")
BHA_audit("end",52)
G.STATE=102
advance(12)
expect("cash_out",4)
G.STATE=G.STATES.SHOP
local c={config={center={key="j_joker"}},ability={set="Joker",mult=4},cost=3,area=G.shop_jokers}
G.shop_jokers.cards={c}
advance(12)
expect("buy_from_shop",5)
c.area=G.jokers
G.jokers.cards={c}
G.shop_jokers.cards={}
advance(12)
expect("toggle_shop",6)
assert(table.concat(log):find("score\tplay_cards_from_highlighted\tok"))
toggle()
G.STATE=101
advance(12)
assert(not p.on and #calls==6)
toggle()
advance(150)
expect("select_blind",7)
assert(not p.on and p.message:find("timeout"))
G.STATE=1
old[1].facing="back"
toggle()
advance(12)
assert(not p.on and p.message=="hidden")
print("PASS: F10, blind, discard, play, real score hook, settlement, shop, single dispatch, timeout, hidden cards")

old[1].facing="front"
G.STATE=G.STATES.SHOP
G.jokers.config.card_limit=1
G.GAME.dollars=28
local offer={area=G.shop_jokers,config={center={key="j_blueprint"}},ability={set="Joker"},cost=3}
G.shop_jokers.cards={offer}
c.edition={negative=true}
c.ability.perishable=true
c.ability.perish_tally=0
c.can_sell_card=function()return true end
c.debuff=true
toggle()
advance(12)
assert(not p.on and #calls==7,p.message)
c.edition=nil
G.FUNCS.sell_card=function()calls[#calls+1]="sell_card" end
toggle()
advance(12)
expect("sell_card",8)
G.jokers.cards={}
c.area=nil
advance(12)
expect("buy_from_shop",9)
toggle()
G.STATE=103
G.pack_cards={cards={offer}}
offer.area=G.pack_cards
offer.check_use=function()return false end
toggle()
advance(12)
expect("use_card",10)
love.mousepressed(0,0,1)
assert(not p.on)
G.STATE=G.STATES.SHOP
G.shop_jokers.cards={}
G.GAME.current_round.reroll_cost=3
toggle()
advance(12)
expect("reroll_shop",11)
advance(130)
assert(not p.on and #calls==11)
love.filesystem.append=function()return false end
toggle()
assert(not p.on and #calls==11)
print("PASS: protected negative, expired sale, buy, pack, manual stop, reroll, failed log")
