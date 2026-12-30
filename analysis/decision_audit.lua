-- Synthetic public hands only. Run via tests/core.py --audit, never in game.
local trial,mode=...
local effects,rules,future=core["src.effects"],core["src.rules"],core["src.future"]
local original=future.testFinish
local g=G.GAME
g.round_resets={ante=5,blind_choices={Boss="bl_wall"},blind_tags={}}
g.blind_on_deck="Big"
g.blind.name="Big Blind"
g.current_round.hands_left,g.current_round.discards_left=2,0
local suits={"Hearts","Spades","Diamonds","Clubs"}
local function joker(key,ability)
    return {config={center={key=key,rarity=1}},facing="front",ability=ability}
end
local rows={
    {joker("j_half",{type="",extra={mult=20,size=3}})},
    {joker("j_joker",{mult=4})},
    {joker("j_even_steven",{extra=4}),joker("j_odd_todd",{extra=31})},
    {joker("j_abstract",{mult=0,extra=3}),joker("j_joker",{mult=4})},
}
local function random(seed)
    return function(n)
        seed=seed*16807%2147483647
        return 1+math.floor(seed*n/2147483647)
    end
end
local function shuffle(cards,rand)
    for i=#cards,2,-1 do
        local j=rand(i)
        cards[i],cards[j]=cards[j],cards[i]
    end
end
local modifiers={
    function(c) c.ability.bonus,c.ability.effect=30,"Bonus Card" end,
    function(c) c.ability.mult,c.ability.effect=4,"Mult Card" end,
    function(c) c.ability.h_x_mult,c.ability.effect=1.5,"Steel Card" end,
    function(c) c.seal="Red" end,
    function(c) c.edition={chips=50} end,
    function(c) c.ability.perma_bonus=24 end,
}
local function setup(rand,n,rewards)
    local cards={}
    for i=1,52 do
        if i%8==1 then deal() end
        local c=G.hand.cards[1+(i-1)%8]
        local r=2+(i-1)%13
        c.base.id,c.base.nominal,c.base.suit=r,r==14 and 11 or math.min(r,10),suits[math.ceil(i/13)]
        cards[i]=c
    end
    shuffle(cards,rand)
    -- Two modified cards in hand and six in the unseen pool.
    for _,i in ipairs({1,2,9,10,11,12,13,14}) do modifiers[rand(#modifiers)](cards[i]) end
    if rewards then
        cards[3].ability.effect,cards[3].ability.h_dollars="Gold Card",3
        cards[4].seal="Blue"
    end
    local hand={unpack(cards,1,8)}
    shuffle(hand,rand)
    G.hand.cards=hand
    G.jokers.cards=rows[(n-1)%#rows+1]
    local pool={unpack(cards,9)}
    G.deck.cards={}
    for i=1,#pool do G.deck.cards[i]=true end
    return pool
end
local function strongest(v,need)
    local best=0
    for k=1,5 do
        rules.each(#v.hand.cards,k,function(slots)
            if need and best>=need then return end
            local r=effects.preview(v,slots)
            assert(r.lo==r.hi)
            best=math.max(best,r.score)
        end)
    end
    return best
end
local function refill(pool,rand)
    local cards={unpack(pool)}
    shuffle(cards,rand)
    return {unpack(cards,1,5)}
end
local function plan(fn,worlds,refresh)
    local modules=refresh=="protect" and protectedCore or refresh and refreshCore or core
    local search=modules["src.future"]
    if fn==trial then search.testSetFinish(trial) end
    local choice=assert(modules["src.tactics"].choose(G,nil,nil,function() return worlds end))
    search.testSetFinish(search.testFinish)
    assert(choice.kind=="play" and g.chips==0 and g.current_round.hands_left==2)
    return choice
end
local function clears(move,draw)
    local v=effects.nextHand(G,move,draw)
    return v.GAME.chips+strongest(v,g.blind.chips-v.GAME.chips)>=g.blind.chips
end
-- Compare a king alone with a king plus two low kickers. The five unknown
-- cards are an unordered public pool. Enumerate every possible refill set.
local function example()
    local function make(ranks,colors)
        deal()
        local cards={}
        for i,r in ipairs(ranks) do
            local c=G.hand.cards[i]
            c.base.id,c.base.nominal,c.base.suit=r,math.min(10,r),suits[colors[i]]
            cards[i]=c
        end
        return cards
    end
    local pool=make({5,9,8,7,4},{3,3,1,2,1})
    G.hand.cards=make({13,9,8,7,4,3,2},{2,1,4,3,2,4,3})
    G.deck.cards={true,true,true,true,true}
    G.jokers.cards=rows[1]
    g.blind.chips=620
    local worlds={}
    for i=1,4 do
        local draw={}
        for j=1,5 do draw[j]=pool[1+(i+j-2)%5] end
        worlds[i]={refill=draw}
    end
    local function check(refresh,slots,hits,cases,income)
        local move=plan(original,worlds,refresh)
        assert(move.score==315 and table.concat(move.slots,",")==slots)
        local n,ok=0,0
        rules.each(#pool,#move.slots,function(ids)
            local draw={}
            for i,id in ipairs(ids) do draw[i]=pool[id] end
            n=n+1
            if clears(move,draw) then ok=ok+1 end
            if income then
                local v=effects.nextHand(G,move,draw)
                local last=assert(core["src.tactics"].choose(v))
                assert(last.kind=="play" and v.GAME.chips+last.lo>=g.blind.chips)
                assert(last.cash==income)
            end
        end)
        assert(n==cases and ok==hits)
    end
    check(false,"1",4,5)
    check(true,"1,6,7",10,10)
    if mode=="resources" then
        local two=G.hand.cards[7]
        two.ability.effect,two.ability.h_dollars="Gold Card",3
        check(true,"1,6,7",10,10,0)
        check("protect","1,5,6",10,10,3)
        print("PASS: same 10/10 clears, held gold income $0 -> $3")
    end
    print("PASS: equal first scores, exhaustive refills 4/5 -> 10/10")
end
example()
-- After each shared refill, use the normal final-hand policy. Count blue
-- seals left in hand, not planets (capacity and generation are not modeled).
local function settle(move,draw)
    local v=effects.nextHand(G,move,draw)
    local last=assert(core["src.tactics"].choose(v))
    assert(last.kind=="play" and last.lo==last.hi)
    if last.lo+v.GAME.chips<g.blind.chips then return false end
    local gold,blue=0,0
    for _,c in ipairs(rules.remaining(v.hand.cards,last.slots)) do
        if not c.debuff then
            gold=gold+(c.ability.h_dollars or 0)
            if c.seal=="Blue" then blue=blue+1 end
        end
    end
    return true,gold,blue
end
local function resources(seed,count,rewards)
    local rand,check=random(seed),random(seed+100003)
    local changed,plus,minus,both,gold,blue=0,0,0,0,0,0
    local better,worse=0,0
    local oldTime,newTime=0,0
    for n=1,count do
        local pool=setup(rand,n,rewards)
        g.blind.chips=math.ceil(strongest(G)*(1.5+rand(7)/10))
        local worlds={}
        for i=1,4 do worlds[i]={refill=refill(pool,rand)} end
        local old,new
        for j=1,2 do
            local start=os.clock()
            if (n+j)%2==0 then
                old=plan(original,worlds,true)
                oldTime=oldTime+(os.clock()-start)
            else
                new=plan(original,worlds,"protect")
                newTime=newTime+(os.clock()-start)
            end
        end
        local different=table.concat(old.slots,",")~=table.concat(new.slots,",")
        if different then changed=changed+1 end
        local delta=0
        for i=1,16 do
            local draw=refill(pool,check)
            if different then
                local a,x,y=settle(old,draw)
                local b,u,v=settle(new,draw)
                if a and b then
                    both,gold,blue=both+1,gold+u-x,blue+v-y
                elseif a then minus=minus+1 delta=delta-1
                elseif b then plus=plus+1 delta=delta+1 end
            end
        end
        if delta>0 then better=better+1 elseif delta<0 then worse=worse+1 end
    end
    print(("seed=%d n=%d rewards=%s changed=%d better=%d worse=%d flips=+%d/-%d shared clears=%d gold=%+d blue=%+d mean=%.2f->%.2fms"):format(
        seed,count,tostring(rewards),changed,better,worse,plus,minus,both,gold,blue,1000*oldTime/count,1000*newTime/count))
end
if mode=="resources" then
    resources(49271,128,true)
    resources(81043,128,true)
    resources(15131,192,false)
    resources(23767,192,false)
    resources(95369,128,true)
    resources(120011,128,true)
    return
end
local function audit(seed,count)
    local rand,check,more=random(seed),random(seed+100003),random(seed+414)
    local misses,remaining,oldCalls,newCalls=0,0,0,0
    local variants={{original,4},{trial,4},{original,4,true},{trial,4,true}}
    if mode=="samples" then variants={{original,4},{trial,4},{original,16},{trial,16}} end
    if mode=="validation" then variants={{original,4},{original,4,true},{trial,4,true}} end
    for _,m in ipairs(variants) do
        m.changed,m.better,m.worse,m.plus,m.minus,m.ms,m.squares=0,0,0,0,0,0,0
    end
    for n=1,count do
        local pool=setup(rand,n)
        local exact=strongest(G)
        local a=original(G,function() oldCalls=oldCalls+1 end)
        local b=trial(G,function() newCalls=newCalls+1 end)
        assert(a<=b and b<=exact)
        if a<exact then misses=misses+1 end
        if b<exact then remaining=remaining+1 end
        -- Targets depend on visible cards only. All four policies share a prefix.
        g.blind.chips=math.ceil(exact*(1.5+rand(7)/10))
        local samples={[4]={},[16]={}}
        for i=1,16 do
            local world={refill=refill(pool,i<=4 and rand or more)}
            if i<=4 then samples[4][i]=world end
            samples[16][i]=world
        end
        local actions,different={},false
        for j=1,#variants do
            local m=variants[n%2==1 and j or #variants+1-j]
            local start=os.clock()
            local move=plan(m[1],samples[m[2]],m[3])
            m.ms=m.ms+(os.clock()-start)*1000
            m.id=table.concat(move.slots,",")
            actions[m.id]=move
            m.delta=0
        end
        local baseline=variants[1].id
        for _,m in ipairs(variants) do
            if m.id~=baseline then different=true m.changed=m.changed+1 end
        end
        for i=1,16 do
            local draw=refill(pool,check)
            -- Identical first actions always have identical continuations.
            if different then
                local results={}
                for id,move in pairs(actions) do results[id]=clears(move,draw) end
                for _,m in ipairs(variants) do
                    if results[m.id]~=results[baseline] then
                        if results[m.id] then m.plus=m.plus+1 m.delta=m.delta+1
                        else m.minus=m.minus+1 m.delta=m.delta-1 end
                    end
                end
            end
        end
        for _,m in ipairs(variants) do
            if m.delta>0 then m.better=m.better+1 elseif m.delta<0 then m.worse=m.worse+1 end
            m.squares=m.squares+m.delta^2
        end
    end
    print(("seed=%d n=%d misses=%d->%d previews=%d->%d"):format(seed,count,misses,remaining,oldCalls,newCalls))
    for _,m in ipairs(variants) do
        local diff=m.plus-m.minus
        -- The independent unit is the hand, not each of its sixteen draws.
        local se=math.sqrt((m.squares-diff^2/count)/(count-1)/count)/16
        print(("%s%s samples=%d changed=%d better=%d worse=%d flips=+%d/-%d mean=%.2fms gain=%+.2fpp SE=%.2fpp"):format(
            m[1]==trial and "expanded" or "original",m[3] and "+refresh" or "",m[2],m.changed,m.better,
            m.worse,m.plus,m.minus,m.ms/count,100*diff/count/16,100*se))
    end
end
if mode=="validation" then
    audit(15131,192)
    audit(23767,192)
else
    audit(3109,128)
    audit(7919,128)
end
