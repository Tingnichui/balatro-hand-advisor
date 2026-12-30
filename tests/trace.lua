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
print=original
print("PASS: optional public trace, masked cards and shop offers")
