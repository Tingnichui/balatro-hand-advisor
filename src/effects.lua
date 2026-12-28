-- Loaded in the simulator's private scope. No game RNG or real deck order.
local rules = require("src.rules")
local effects = {}
local function copy(t)
    local out = {}
    for k,v in pairs(t) do out[k] = v end
    return setmetatable(out, getmetatable(t))
end

-- The simulator already copies card abilities, editions and joker counters.
DV.SIM.manage_state = function() end

local function score(live, slots, row, pair)
    local use = {}
    for i, slot in ipairs(slots) do use[slot] = i end
    hookSlots = {pair[1], pair[2]}
    local state = copy(live.GAME)
    state.hands = DV.SIM.deep_copy(state.hands)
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
    return result.score, DV.SIM.env.scoring_name, result.dollars.min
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
