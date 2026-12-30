-- Loaded in the simulator's private scope. No game RNG or real deck order.
local rules = require("src.rules")
local effects = {}
local function copy(t)
    local out = {}
    for k,v in pairs(t) do out[k] = v end
    return setmetatable(out, getmetatable(t))
end

-- The simulator already copies card abilities, editions and joker counters.
-- Most are flat. Delegate nested, cyclic and metatable data to the simulator.
local deepCopy = DV.SIM.deep_copy
DV.SIM.deep_copy = function(value)
    if type(value) ~= "table" then return value end
    if getmetatable(value) then return deepCopy(value) end
    local out = {}
    for k,v in pairs(value) do
        if type(k) == "table" or type(v) == "table" then return deepCopy(value) end
        out[k] = v
    end
    return out
end

-- After init only the scoring hand changes (play counters, Arm, Space Joker).
DV.SIM.manage_state = function(mode)
    if mode == "SAVE" then
        local hands, name = G.GAME.hands, DV.SIM.env.scoring_name
        hands[name] = DV.SIM.deep_copy(hands[name])
    end
end
-- Card:is_face() excludes debuffed faces for Ride the Bus and Photograph.
local face=DV.SIM.is_face
DV.SIM.is_face=function(card)
    return not card.debuff and face(card)
end
-- Stone has no rank. Its simulator placeholder can otherwise pass as even.
local parity=DV.SIM.check_rank_parity
DV.SIM.check_rank_parity=function(card,even)
    return card.ability.effect~="Stone Card" and parity(card,even)
end

local function score(live, slots, row, pair, advance)
    local use = {}
    for i, slot in ipairs(slots) do use[slot] = i end
    hookSlots = {pair[1], pair[2]}
    local state = copy(live.GAME)
    state.hands = copy(state.hands)
    state.current_round = copy(state.current_round)
    state.pseudorandom = {}
    state.blind = copy(state.blind)
    if state.blind.hands then state.blind.hands = copy(state.blind.hands) end
    local hand = {cards={}, highlighted={}}
    for i,card in ipairs(live.hand.cards) do
        local c = copy(card)
        c.highlighted = use[i] ~= nil
        c.sort_id,c.unique_val = i,i
        c.T = {x=use[i] or i}
        if c.ability.effect == "Stone Card" and not c.vampired then
            c.get_id = function() return -100-i end
        end
        hand.cards[#hand.cards+1] = c
        if use[i] then hand.highlighted[use[i]] = c end
    end
    -- Hook triggers a single discard event, even when two cards leave.
    local jokers = {cards={},config=live.jokers.config}
    for i,j in ipairs(row) do
        if j.debuff and j.edition then
            j=copy(j)
            j.edition=nil
        end
        if #pair>0 and j.config.center.key=="j_green_joker" and not j.debuff then
            j=copy(j)
            j.ability=copy(j.ability)
            j.ability.mult=math.max(0,j.ability.mult-j.ability.extra.discard_sub)
        end
        jokers.cards[i]=j
    end
    G = {GAME=state, hand=hand, play={}, jokers=jokers, FUNCS=live.FUNCS,
        consumeables=live.consumeables, deck={cards={}}, playing_cards={},
        P_CENTERS=live.P_CENTERS, P_CARDS=live.P_CARDS}
    for i=1,#live.deck.cards do G.deck.cards[i]=true end
    for i=1,#live.playing_cards do G.playing_cards[i]=true end
    local result = DV.SIM.run()
    if advance then
        state.hands = DV.SIM.deep_copy(state.hands)
        local name=DV.SIM.env.scoring_name
        state.current_round.hands_left=state.current_round.hands_left-1
        state.current_round.hands_played=(state.current_round.hands_played or 0)+1
        state.chips=state.chips+result.score.min
        state.dollars=state.dollars+result.dollars.min
        if not state.blind.disabled then
            if state.blind.name=="The Eye" then state.blind.hands[name]=true end
            if state.blind.name=="The Mouth" then state.blind.only_hand=state.blind.only_hand or name end
        end
        for i,j in ipairs(DV.SIM.env.jokers) do
            local next=copy(row[i])
            next.ability=j.ability
            jokers.cards[i]=next
        end
        return {GAME=state,jokers=jokers}
    end
    return result.score, DV.SIM.env.scoring_name, result.dollars.min
end

-- Change discard counters and joker costs without assuming any replacement cards.
function effects.afterDiscards(live,times,count)
    local state={GAME=copy(live.GAME),jokers={cards={},config=live.jokers.config}}
    local r=copy(live.GAME.current_round)
    r.discards_left=r.discards_left-times
    r.discards_used=(r.discards_used or 0)+times
    state.GAME.current_round=r
    for i,j in ipairs(live.jokers.cards) do
        local next=copy(j)
        next.ability=copy(j.ability)
        if j.config.center.key=="j_green_joker" and not j.debuff then
            next.ability.mult=math.max(0,j.ability.mult-times*j.ability.extra.discard_sub)
        elseif j.config.center.key=="j_ramen" and not j.debuff then
            next.ability.x_mult=math.max(1,j.ability.x_mult-count*j.ability.extra)
        end
        state.jokers.cards[i]=next
    end
    return state
end

-- Only for fully visible, ordinary refills. Never expose unobserved draws to a choice.
function effects.nextHand(live,move,draw)
    local state
    if move.kind=="play" then
        local ok,r=pcall(score,live,move.slots,live.jokers.cards,{},true)
        G=nil
        if not ok then error(r) end
        state=r
    else
        state=effects.afterDiscards(live,1,#move.slots)
    end
    local cards=rules.remaining(live.hand.cards,move.slots)
    local n=math.min(#move.slots,#draw)
    for i=1,n do cards[#cards+1]=draw[i] end
    state.hand={cards=cards}
    state.deck={cards={}}
    for i=1,#live.deck.cards-n do state.deck.cards[i]=true end
    return setmetatable(state,{__index=live})
end

-- Hook discards before scoring. Enumerate pairs without replacement.
function effects.preview(live, slots, row, tick)
    row = row or live.jokers.cards
    local blind = live.GAME.blind
    local hook = not blind.disabled and blind.name == "The Hook"
    local kept = {}
    for i,c in ipairs(live.hand.cards) do
        if c.facing == "back" then return nil, "hidden" end
        kept[i] = i
    end
    for _,j in ipairs(row) do if j.facing == "back" then return nil, "hidden_joker" end end
    for _,i in ipairs(slots) do kept[i] = false end
    local left = {}
    for i,v in ipairs(kept) do if v then left[#left+1] = i end end
    local r = {slots=slots, kind="play", lo=math.huge, hi=0, total=0, cases=0, cash=0}
    rules.each(#left, hook and math.min(2,#left) or 0, function(pair)
        local removed = {}
        for i,k in ipairs(pair) do removed[i] = left[k] end
        local ok,points,name,cash = pcall(score,live,slots,row,pair)
        G = nil
        if not ok then error(points) end
        r.name = name
        r.lo, r.hi = math.min(r.lo,points.min), math.max(r.hi,points.max)
        r.total, r.cases = r.total + points.min, r.cases + 1
        r.cash = r.cash + cash
        for _,i in ipairs(left) do
            local card = live.hand.cards[i]
            if i ~= removed[1] and i ~= removed[2] and not card.debuff then
                r.cash = r.cash + (card.ability.h_dollars or 0)
            end
        end
        if tick then tick() end
    end)
    r.score, r.cash = r.total/r.cases, r.cash/r.cases
    return r
end

return effects
