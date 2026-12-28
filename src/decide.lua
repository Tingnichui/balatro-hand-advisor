-- Exact endgames only. A draw is an unordered set of equally likely positions.
local rules = require("src.rules")
local decide = {}
local MAX_SCORES = 250000

local function choose(n, k)
    local count = 1
    for i = 1, math.min(k, n - k) do count = count * (n - i + 1) / i end
    return count
end

local function playCount(n)
    local count = 0
    for k = 1, math.min(n, 5) do count = count + choose(n, k) end
    return count
end

-- Bound work before enumeration. Never publish a partial result as exact.
local function work(state)
    local n, m = #state.hand, #state.deck
    local count = playCount(n)
    for k = 1, math.min(5, n) do
        if state.hands == 2 then
            count = count + choose(n, k) * playCount(n - k)
        elseif state.discards == 1 and m > 0 then
            local draw = math.min(k, m)
            count = count + choose(n, k) * choose(m, draw) * playCount(n - k + draw)
        end
    end
    return count
end

local fields = {hand=true, deck=true, hands=true, discards=true, need=true}
local function validate(s)
    if type(s) ~= "table" then return "invalid_state" end
    for key in pairs(s) do
        if not fields[key] then return "unsupported_field" end
    end
    if not rules.validCards(s.hand) or not rules.validCards(s.deck) then return "invalid_cards" end
    if #s.hand == 0 then return "empty_hand" end
    if type(s.need) ~= "number" or not (s.need > 0 and s.need < math.huge) then
        return "invalid_target"
    end
    if s.hands == 2 and #s.deck == 0 and s.discards == 0 then return end
    if s.hands ~= 1 or (s.discards ~= 0 and s.discards ~= 1) then return "unsupported_state" end
end

local function earlier(a, b)
    if #a.slots ~= #b.slots then return #a.slots < #b.slots end
    for i, slot in ipairs(a.slots) do
        if slot ~= b.slots[i] then return slot < b.slots[i] end
    end
    return false
end

local function betterPlay(a, b)
    if a.score ~= b.score then return a.score > b.score end
    return earlier(a, b)
end

local function bestPlay(hand, tick)
    local best
    rules.plays(hand, function(play)
        if tick then tick() end
        if not best or betterPlay(play, best) then best = play end
    end)
    return best
end

local function better(a, b)
    local left, right = a.hits * b.cases, b.hits * a.cases
    if left ~= right then return left > right end
    if a.kind ~= b.kind then return a.kind == "play" end
    if a.kind == "discard" then return earlier(a, b) end
    if a.hits == 0 and a.total ~= b.total then return a.total > b.total end
    if a.used ~= b.used then return a.used < b.used end
    return betterPlay(a, b)
end

local function discard(s, slots, tick)
    local kept = rules.remaining(s.hand, slots)
    local size, hits, cases = #kept, 0, 0
    rules.each(#s.deck, math.min(#slots, #s.deck), function(draw)
        -- Choose the final play only after the new cards are visible.
        for i, slot in ipairs(draw) do kept[size + i] = s.deck[slot] end
        if bestPlay(kept, tick).score >= s.need then hits = hits + 1 end
        cases = cases + 1
    end)
    return {kind = "discard", slots = slots, hits = hits, cases = cases}
end

local function extend(play, state, tick)
    local followup = bestPlay(rules.remaining(state.hand, play.slots), tick)
    if not followup then return end
    play.followup, play.used = followup, 2
    play.total = play.score + followup.score
    play.hits = play.total >= state.need and 1 or 0
end

function decide.solve(s, tick)
    local problem = validate(s)
    if problem then return nil, problem end
    local n = #s.hand
    if playCount(n) > MAX_SCORES then return nil, "search_limit" end

    local options, winners = {}, {}
    rules.plays(s.hand, function(play)
        if tick then tick() end
        play.total, play.used = play.score, 1
        play.hits, play.cases = play.score >= s.need and 1 or 0, 1
        options[#options + 1] = play
        if play.hits == 1 then winners[#winners + 1] = play end
    end)

    if #winners > 0 then
        -- No bonuses for waiting. Only report the fully evaluated direct wins.
        options = winners
    elseif work(s) > MAX_SCORES then
        return nil, "search_limit"
    elseif s.hands == 2 then
        for _, play in ipairs(options) do extend(play, s, tick) end
    elseif s.discards == 1 and #s.deck > 0 then
        for k = 1, math.min(5, n) do
            rules.each(n, k, function(slots)
                options[#options + 1] = discard(s, slots, tick)
            end)
        end
    end
    table.sort(options, better)
    return {
        best = options[1], alternative = options[2], options = options,
        evidence = "exact", direct = #winners > 0, no_win = options[1].hits == 0,
    }
end

return decide
