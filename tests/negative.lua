-- Regression: vanilla Negative has no numeric edition.card_limit.
local function joker(k,m,neg)
    return {config={center={key=k,name=k}},ability={set="Joker",mult=m or 0},
        edition=neg and {negative=true,type="negative"} or nil,sell_cost=3,states={hover={is=false}}}
end
local function sample()
    for i=1,45 do love.update(0.02) end
    love.draw()
    local a=TEST.A
    assert(not a.drawError and not a.forecastError,a.drawError or a.forecastError)
    assert(a.shop and a.shop.result,a.shop and a.shop.err)
    return a.shop.result
end
if TEST.UI.menu then love.keypressed("f3") end
TEST.A.visible=true
G.SETTINGS.paused=false
G.shop_booster=nil
G.shop_vouchers=nil
G.STATE=G.STATES.SHOP
G.GAME.round_resets={hands=5,discards=3}
G.GAME.dollars=21
G.GAME.hands.Pair.played_this_round=7
G.hand.config.card_limit=2
G.hand.cards={}
G.playing_cards={}
for i=1,4 do
    G.playing_cards[i]={ability={set="Default",bonus=0,mult=0,x_mult=1,p_dollars=0,h_mult=0,h_x_mult=0},
        base={id=8,nominal=8,suit=({"Hearts","Clubs","Diamonds","Spades"})[i]},sort_id=i,
        T={x=i},get_id=Card.get_id,is_suit=Card.is_suit,get_nominal=function()return 8 end}
end
local row={}
for i=1,7 do row[i]=joker("j_joker",4) end
local sharp=joker("j_card_sharp",0,true)
sharp.ability.extra={Xmult=3}
row[5]=sharp
G.jokers.cards=row
G.jokers.config.card_limit=7
local buy=joker("j_joker",18)
buy.cost=6
buy.states.hover.is=true
G.shop_jokers={cards={buy}}
local r=sample()
assert(r.sold and r.sold~=5 and r.protected and r.finalLimit==7 and r.finalUsed==7)
assert(r.before==676+1612 and r.secondBefore==1612 and r.two)
assert(G.GAME.hands.Pair.played_this_round==7 and G.jokers.cards[5]==sharp)
print("PASS: 7/7 protected #5, first=676 second=1612")
row[6].edition={negative=true}
for i,j in ipairs(row) do j.ability.eternal=i~=5 and i~=6 end
assert(sample().blocked)
buy.edition={negative=true}
r=sample()
assert(not r.sold and r.finalUsed==8 and r.finalLimit==8)
buy.edition=nil
assert(sample().blocked)
row[7].ability.eternal=false
r=sample()
assert(r.sold==7 and r.finalLimit==7)
G.jokers.config.card_limit=8
r=sample()
assert(not r.sold and r.finalUsed==8 and r.finalLimit==8)
print("PASS: two Negatives, eternal lock, incoming Negative 7/7 -> 8/8, capacity cache")
G.jokers.cards={sharp}
G.jokers.config.card_limit=2
r=sample()
assert(r.before==208 and r.secondBefore==156)
G.GAME.round_resets.hands=1
buy.cost=5
r=sample()
assert(not r.two and r.before==52)
G.GAME.round_resets.hands=5
G.jokers.cards={}
buy=sharp
buy.cost=6;buy.states.hover.is=true
G.shop_jokers.cards={buy}
r=sample()
assert(r.before==104 and r.after==208 and r.secondAfter==156 and r.finalLimit==3)
assert(TEST.slot({edition={negative=true,card_limit=1}})==1)
assert(TEST.slot({edition={type="negative"}})==1)
assert(TEST.slot({edition={foil=true}})==0)
print("PASS: Card Sharp 52 + 156, 1-play exception, buying Card Sharp, edition encodings")
