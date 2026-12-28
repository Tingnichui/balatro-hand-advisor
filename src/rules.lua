-- Ordinary face-up cards, level-one hands, no modifiers. No game globals.
local rules = {}

local base = {
    ["High Card"] = {5, 1}, Pair = {10, 2}, ["Two Pair"] = {20, 2},
    ["Three of a Kind"] = {30, 3}, Straight = {30, 4}, Flush = {35, 4},
    ["Full House"] = {40, 4}, ["Four of a Kind"] = {60, 7},
    ["Straight Flush"] = {100, 8}, ["Five of a Kind"] = {120, 12},
    ["Flush House"] = {140, 14}, ["Flush Five"] = {160, 16},
}

local ranks = {J = 11, Q = 12, K = 13, A = 14}
for rank = 2, 10 do ranks[tostring(rank)] = rank end

local function rankOf(card)
    if type(card) ~= "string" or not card:match("[CDHS]$") then return nil end
    return ranks[card:sub(1, -2)]
end

local function points(rank)
    if rank == 14 then return 11 end
    return math.min(rank, 10)
end

-- Return the hand name and chips from scoring cards only.
local function classify(cards)
    local counts, low, high, flush = {}, 15, 0, #cards == 5
    for _, card in ipairs(cards) do
        -- A gold card has ordinary face value when played.
        local rank = assert(rankOf(card:sub(1,1) == "$" and card:sub(2) or card), "invalid card")
        counts[rank] = (counts[rank] or 0) + 1
        low, high = math.min(low, rank), math.max(high, rank)
        flush = flush and card:sub(-1) == cards[1]:sub(-1)
    end

    local total, repeated, copies, groups = 0, 0, 0, 0
    for rank, n in pairs(counts) do
        local chips = points(rank) * n
        total = total + chips
        if n > 1 then repeated = repeated + chips end
        copies = math.max(copies, n)
        groups = groups + 1
    end
    local straight = groups == 5 and (high - low == 4 or
        (counts[14] and counts[2] and counts[3] and counts[4] and counts[5]))
    if copies == 5 then return flush and "Flush Five" or "Five of a Kind", total end
    if #cards == 5 and copies == 3 and groups == 2 then
        return flush and "Flush House" or "Full House", total
    end
    if straight and flush then return "Straight Flush", total end
    if copies == 4 then return "Four of a Kind", repeated end
    if flush then return "Flush", total end
    if straight then return "Straight", total end
    if copies == 3 then return "Three of a Kind", repeated end
    if #cards - groups == 2 then return "Two Pair", repeated end
    if copies == 2 then return "Pair", repeated end
    return "High Card", points(high)
end

function rules.score(cards)
    assert(#cards >= 1 and #cards <= 5, "select 1 to 5 cards")
    local name, extra = classify(cards)
    local chips, mult = base[name][1], base[name][2]
    return (chips + extra) * mult, name
end

-- Enumerate positions, not distinct faces. Each callback owns its selection.
function rules.each(n, k, visit)
    local slots = {}
    local function choose(start, depth)
        if depth > k then
            local copy = {}
            for i = 1, k do copy[i] = slots[i] end
            return visit(copy)
        end
        for i = start, n - k + depth do
            slots[depth] = i
            choose(i + 1, depth + 1)
        end
    end
    choose(1, 1)
end

function rules.plays(hand, visit)
    for k = 1, math.min(#hand, 5) do
        rules.each(#hand, k, function(slots)
            local cards = {}
            for i, slot in ipairs(slots) do cards[i] = hand[slot] end
            local score, name = rules.score(cards)
            visit({kind = "play", slots = slots, score = score, name = name})
        end)
    end
end

function rules.remaining(hand, slots)
    local keep, nextSlot = {}, 1
    for i, card in ipairs(hand) do
        if i == slots[nextSlot] then nextSlot = nextSlot + 1
        else keep[#keep + 1] = card end
    end
    return keep
end

function rules.validCards(cards)
    if type(cards) ~= "table" then return false end
    local n, last = 0, 0
    for i, card in pairs(cards) do
        if type(i) ~= "number" or i < 1 or i % 1 ~= 0 or not rankOf(card) then return false end
        n, last = n + 1, math.max(last, i)
    end
    return n == last
end

return rules
