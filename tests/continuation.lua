-- Compare the production shortlist with fixed-order enumeration. All cards are
-- synthetic, visible and deterministic. Nothing in this file runs in the mod.
local effects,rules=core["src.effects"],core["src.rules"]
local finish=assert(core["src.future"].testFinish)
local g=G.GAME
g.round_resets={ante=3,blind_choices={Boss="bl_wall"},blind_tags={}}
g.blind_on_deck="Big"
g.blind.name,g.blind.chips="Big Blind",1800
g.current_round.hands_left,g.current_round.discards_left=2,0
local half={config={center={key="j_half",rarity=1}},facing="front",
    ability={type="",extra={mult=20,size=3}}}
G.jokers.cards={half}
local function card(c,rank,suit,bonus)
    c.base.id,c.base.nominal,c.base.suit=rank,rank==14 and 11 or math.min(rank,10),suit
    if bonus then c.ability.bonus,c.ability.effect=30,"Bonus Card" end
    return c
end

local expand=...
local function compare(v)
    local original,added=0,0
    local current=finish(v,function() original=original+1 end)
    local expanded=expand(v,function() added=added+1 end)
    assert(added>=original)
    local exact=0
    local hand=v.hand.cards
    for k=1,math.min(5,#hand) do
        rules.each(#hand,k,function(slots)
            local r=assert(effects.preview(v,slots))
            assert(r.lo==r.hi)
            exact=math.max(exact,r.score)
        end)
    end
    assert(current<=expanded and expanded<=exact)
    return current,expanded,exact,added-original
end

-- Only one card remains in the public pool. No real draw order is needed.
local refill=card(G.hand.cards[1],9,"Diamonds")
deal()
for i,rank in ipairs({12,11,5,7,9,13,13,12}) do
    card(G.hand.cards[i],rank,i<=5 and "Hearts" or i==6 and "Spades" or "Clubs",i==5)
end
G.deck.cards={true}
local sample={refill={refill}}
local function decide()
    return assert(core["src.tactics"].choose(G,nil,nil,function() return {sample,sample,sample,sample} end))
end
local chosen=decide()
core["src.future"].testSetFinish(expand)
local trial=decide()
core["src.future"].testSetFinish(finish)
local function after(slots)
    return effects.nextHand(G,{kind="play",slots=slots},sample.refill)
end
local nine,queens=after({5}),after({1,8})
local _,_,last=compare(nine)
local current,expanded,exact=compare(queens)
assert(nine.GAME.chips==924 and last==660 and queens.GAME.chips==660 and exact==1276)
assert(expanded==exact and g.chips==0 and g.current_round.hands_left==2)
local step=after(trial.slots)
local _,_,best=compare(step)
assert(trial.kind=="play" and step.GAME.chips+best>=g.blind.chips)
print("Continuation: first="..table.concat(chosen.slots,",").." -> "..table.concat(trial.slots,",").." Q pair follow-up="..current..
      " expanded="..expanded.." exhaustive="..exact)

-- Pair the same 64 hands with and without a single +30 chip card.
local suits={"Hearts","Spades","Diamonds","Clubs"}
G.deck.cards={}
g.current_round.hands_left=1
local function audit(bonus)
    local seed,misses,remaining,extra=37,0,0,0
    for n=1,64 do
        deal()
        local seen={}
        for i,c in ipairs(G.hand.cards) do
            local id
            repeat
                seed=seed*16807%2147483647
                id=seed%52
            until not seen[id]
            seen[id]=true
            card(c,2+id%13,suits[1+math.floor(id/13)],bonus and i==1+(n-1)%8)
        end
        local a,b,best,cost=compare(G)
        if a<best then misses=misses+1 end
        if b<best then remaining=remaining+1 end
        extra=extra+cost
    end
    assert(remaining==0)
    if not bonus then assert(extra==0 and misses==remaining) end
    print(("%s bonus=%s: below best %d/64 -> %d/64, extra previews %d"):format(
        G.jokers.cards[1].config.center.key,tostring(bonus),misses,remaining,extra))
end
for _,joker in ipairs({half,{config={center={key="j_joker",rarity=1}},ability={mult=4},facing="front"}}) do
    G.jokers.cards={joker}
    audit(false)
    audit(true)
end
