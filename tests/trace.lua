-- An unknown card must be printable without reading anything beyond its facing.
local hidden=setmetatable({facing="back"},{__index=function() error("hidden field read") end})
local v={STATES={SELECTING_HAND=1,SHOP=2},STATE=1,jokers={cards={hidden}},
    GAME={blind={name="test",chips=300},round_resets={ante=1},dollars=7,
        current_round={hands_left=3,discards_left=2,reroll_cost=5}},
    hand={cards={hidden,{facing="front",base={value="King",suit="Clubs"},config={center={key="c_base"}}}}}}
local output,original={},print
print=function(...) output[#output+1]=table.concat({...},"\t") end
BHA_trace(v,1,{kind="play",alternative={kind="discard"}},"play",function(a) return a.kind end)
assert(output[1]=="PUBLIC\t1\thand\t3\t2\t?,King/Clubs/c_base/-/-/on\tdiscard")
assert(output[2]:sub(-1)=="?")
v.STATE=2
v.shop_jokers={cards={hidden,{facing="front",cost=4,config={center={key="j_joker"}}}}}
BHA_trace(v,2,{kind="leave"},"leave")
assert(output[4]=="PUBLIC\t2\tshop\t5\t?,j_joker@4\t\t")
v.GAME.round_resets.blind_choices={Boss="bl_eye"}
v.GAME.blind_on_deck="Big"
v.GAME.hands=G.GAME.hands
v.GAME.used_vouchers={}
v.GAME.dollars=0
v.jokers={cards={},config={card_limit=5}}
v.shop_jokers.cards={}
v.playing_cards={}
local action=_CORE["src.market"].shop(v,0)
assert(action.kind=="leave" and #output==5)
BHA_trace(v,3,action,"leave")
assert(output[7]:match("^PUBLIC\t3\tforecast\t1\t300\t"))
EVIDENCE=false
BHA_trace(v,4,{kind="leave"},"leave")
assert(#output==9 and output[9]:match("^ACTION"))
EVIDENCE=true
local g=v.GAME
for _,pair in ipairs({{2,4},{3,4},{4,4},{5,7},{6,7}}) do
    v.STATE=3
    g.round_resets.blind_states={Big="Defeated"}
    g.current_round.hands_played,g.current_round.hands_left=pair[1],pair[2]-pair[1]
    BHA_trace(v,5,{kind="cash"},"cash")
    v.STATE,g.current_round.hands_left=2,4
    BHA_trace(v,6,{kind="leave"},"leave")
    assert(output[#output-2]==table.concat({"PUBLIC",6,"big",1,pair[1],pair[2],tostring(pair[1]*4>=pair[2]*3)},"\t"))
    local n=#output
    BHA_trace(v,7,{kind="roll"},"roll")
    assert(#output==n+2)
end
for _,states in ipairs({{Big="Skipped"},{Big="Defeated",Boss="Defeated"},{Big="Defeated"}}) do
    v.STATE,g.round_resets.blind_states=3,states
    BHA_trace(v,8,{kind="cash"},"cash")
    if not states.Boss and states.Big=="Defeated" then g.round_resets.ante=2 end
    local n=#output
    v.STATE=2
    BHA_trace(v,9,{kind="leave"},"leave")
    assert(#output==n+2)
end
g.round_resets.ante=8
g.round_resets.blind_choices.Boss="bl_final_heart"
g.round_resets.blind_states={Big="Defeated"}
g.dollars=5
g.modifiers={}
local function joker(key,price)
    return {facing="front",config={center={key=key,rarity=1}},ability={set="Joker",mult=4},
        cost=price,sell_cost=2,can_sell_card=function() return true end}
end
local held,offer=joker("j_joker",2),joker("j_half",4)
v.jokers={cards={held},config={card_limit=1}}
v.shop_jokers.cards={hidden,offer}
local pick=_CORE["src.market"].shop(v,0)
local start=#output
BHA_trace(v,10,pick,"shop")
assert(output[start+1]:match("^PUBLIC\t10\troster\t1\t0\t300\tj_joker/2/"))
assert(output[start+2]:match("^PUBLIC\t10\tswap\t%-\t0\t5\tkeep"))
assert(output[start+3]:match("^PUBLIC\t10\tswap\t2/j_half\t1\t3\t"))
assert(output[start+4]:match("^PUBLIC\t10\tshop"))
assert(v.jokers.cards[1]==held and g.dollars==5 and offer.cost==4)
g.round_resets.blind_choices.Boss="bl_final_vessel"
LATE_SHOPS=true
local late=_CORE["src.market"].shop(v,0)
start=#output
BHA_trace(v,10,late,"shop")
assert(output[start+2]:match("^PUBLIC\t10\ttrade\t%-\t0\t5\tkeep"))
assert(output[start+3]:match("^PUBLIC\t10\ttrade\t2/j_half\t1\t3\t"))
LATE_SHOPS=false
local plain=_CORE["src.market"].shop(v,0)
assert(late.kind==plain.kind and late.card==plain.card and late.victim==plain.victim)
start=#output
BHA_trace(v,10,plain,"shop")
assert(output[start+1]:match("^PUBLIC\t10\tshop"))
v.STATE=1
g.blind.name="Crimson Heart"
held.debuff=true
v.jokers.cards={hidden,held}
start=#output
BHA_trace(v,11,{kind="play"},"play")
assert(output[start+1]=="PUBLIC\t11\tdisabled\t2/j_joker")
print=original
print("PASS: optional public trace, masked cards and shop offers")
