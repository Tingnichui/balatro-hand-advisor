-- Untimed checks on the effect path and market. Both builds see the same public inputs.
local same=...
local g=G.GAME
g.round_resets={ante=5,blind_choices={Boss="bl_eye"},blind_tags={}}
g.blind_on_deck="Big"
local function joker(key)
    return {config={center={key=key,rarity=1}},ability={set="Joker",mult=4},facing="front"}
end
local ramen=joker("j_ramen")
ramen.ability.type=""
g.blind.debuff={}
ramen.ability.x_mult,ramen.ability.extra=2,0.01
G.jokers={cards={ramen},config={card_limit=5}}
local hand=G.hand.cards
deal()
local pool=G.hand.cards
G.hand.cards=hand
local worlds={}
for i=1,8 do
    G.deck.cards[i]=pool[i]
    if i<=4 then
        local refill={}
        for j=1,8 do refill[j]=pool[(i+j-2)%8+1] end
        worlds[i]={refill=refill}
    end
end
local function plan(m)
    local called=false
    local move=assert(m["src.tactics"].choose(G,nil,nil,function()
        called=true
        return worlds
    end))
    assert(called,"expected refill search")
    assert(g.chips==0 and ramen.ability.x_mult==2 and g.hands.Pair.played==0)
    return move
end
for _,blind in ipairs({"Small Blind","The Eye","The Mouth","The Wall"}) do
    g.blind.name,g.blind.boss,g.blind.hands=blind,blind~="Small Blind",{}
    for _,turns in ipairs({2,3}) do
        g.current_round.hands_left,g.current_round.discards_left=turns,1
        g.blind.chips=5000
        local expected=plan(baseline)
        same(expected,plan(core))
        G.deck.cards[1],G.deck.cards[8]=G.deck.cards[8],G.deck.cards[1]
        same(expected,plan(core))
    end
end
-- Keep sampled worlds fixed and change only the real face-down card.
local masked={}
for i=1,8 do
    local cards={unpack(hand)}
    cards[1]=pool[i]
    masked[i]=setmetatable({hand={cards=cards}},{__index=G})
end
g.blind.name="The Fish"
local original=hand[1]
hand[1]={facing="back",base={id=2,suit="Clubs"}}
local move=assert(baseline["src.tactics"].choose(G,nil,masked))
same(move,core["src.tactics"].choose(G,nil,masked))
hand[1].base={id=14,suit="Spades"}
same(move,core["src.tactics"].choose(G,nil,masked))
hand[1]=original

G.STATES.SHOP,G.STATE=5,5
g.current_round.reroll_cost=5
local credit,sharp=joker("j_credit_card"),joker("j_card_sharp")
credit.ability.extra,credit.sell_cost,sharp.cost=20,1,6
credit.can_sell_card=function() return true end
G.shop_jokers={cards={sharp}}
local kinds={}
for _,ante in ipairs({5,8}) do
    g.round_resets.ante,g.blind_on_deck=ante,ante==8 and "Boss" or "Big"
    for _,limit in ipairs({1,5}) do
        G.jokers={cards={credit},config={card_limit=limit}}
        for _,cash in ipairs({2,10,25}) do
            g.dollars,g.bankrupt_at=cash,-20
            local expected=baseline["src.market"].shop(G,0)
            same(expected,core["src.market"].shop(G,0))
            kinds[expected.kind]=true
            assert(g.dollars==cash and G.jokers.cards[1]==credit)
        end
    end
end
assert(kinds.sell and kinds.buy and kinds.leave)
G.shop_jokers=nil
print("PASS: 8 refill decisions, hidden identity and deck order, 12 shop decisions")
