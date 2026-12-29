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

local faces = {}
for label, rank in pairs(ranks) do
    for _, suit in ipairs({"C","D","H","S"}) do
        local info = {rank=rank, suit=suit, chips=points(rank)}
        faces[label..suit], faces["$"..label..suit] = info, info
    end
end

-- Count scoring chips as groups form, without constructing a second hand.
local function classify(cards, slots)
    local size = slots and #slots or #cards
    local counts, low, high, flush = {}, 15, 0, size == 5
    local total, repeated, copies, groups = 0, 0, 0, 0
    local suit
    for i = 1, size do
        local card = assert(faces[cards[slots and slots[i] or i]], "invalid card")
        local rank = card.rank
        local n = (counts[rank] or 0) + 1
        counts[rank] = n
        low, high = math.min(low, rank), math.max(high, rank)
        suit = suit or card.suit
        flush = flush and suit == card.suit
        total = total + card.chips
        if n == 1 then groups = groups + 1
        elseif n == 2 then repeated = repeated + 2 * card.chips
        else repeated = repeated + card.chips end
        copies = math.max(copies, n)
    end
    local straight = groups == 5 and (high - low == 4 or
        (counts[14] and counts[2] and counts[3] and counts[4] and counts[5]))
    if copies == 5 then return flush and "Flush Five" or "Five of a Kind", total end
    if size == 5 and copies == 3 and groups == 2 then
        return flush and "Flush House" or "Full House", total
    end
    if straight and flush then return "Straight Flush", total end
    if copies == 4 then return "Four of a Kind", repeated end
    if flush then return "Flush", total end
    if straight then return "Straight", total end
    if copies == 3 then return "Three of a Kind", repeated end
    if size - groups == 2 then return "Two Pair", repeated end
    if copies == 2 then return "Pair", repeated end
    return "High Card", points(high)
end

local function score(cards, slots)
    local name, extra = classify(cards, slots)
    local hand = base[name]
    return (hand[1] + extra) * hand[2], name
end

function rules.score(cards)
    assert(#cards >= 1 and #cards <= 5, "select 1 to 5 cards")
    return score(cards)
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

-- Search callbacks borrow read-only positions. Cache only normal hand sizes.
local selections = {}
function rules.scan(hand, visit)
    local n = #hand
    local function inspect(slots)
        visit(slots, score(hand, slots))
    end
    if n > 12 then
        for k = 1, 5 do rules.each(n, k, inspect) end
        return
    end
    local list = selections[n]
    if not list then
        list = {}
        for k = 1, math.min(n, 5) do
            rules.each(n, k, function(slots) list[#list+1] = slots end)
        end
        selections[n] = list
    end
    for _, slots in ipairs(list) do inspect(slots) end
end

function rules.plays(hand, visit)
    rules.scan(hand, function(slots, value, name)
        local owned = {}
        for i, slot in ipairs(slots) do owned[i] = slot end
        visit({kind="play", slots=owned, score=value, name=name})
    end)
end

-- Candidate exchanges from public cards only. Preserve slot order even
-- when an ace participates in both high and low straights.
function rules.draws(hand,visit)
    local suits,runs,groups={},{},{}
    for i,c in ipairs(hand) do
        local rank,suit
        if type(c)=="string" then
            if c~="?" then rank,suit=rankOf(c:gsub("^%$","")),c:sub(-1) end
        elseif c.facing~="back" and not c.debuff and c.ability.effect~="Stone Card" then
            rank,suit=c.base.id,c.base.suit:sub(1,1)
        end
        if rank then
            suits[suit]=suits[suit] or {}
            groups[rank]=groups[rank] or {}
            table.insert(suits[suit],i)
            table.insert(groups[rank],i)
            runs[rank]=runs[rank] or i
        end
    end
    local seen={}
    local function keep(ids,name)
        local saved,drop={},{}
        for _,i in ipairs(ids) do saved[i]=true end
        for i=1,#hand do if not saved[i] and #drop<5 then drop[#drop+1]=i end end
        local key=table.concat(drop,",")
        if #drop>0 and not seen[key] then
            seen[key]=true
            visit(drop,name)
        end
    end
    for _,s in ipairs({"C","D","H","S"}) do
        if suits[s] and #suits[s]==4 then keep(suits[s],"Flush") end
    end
    runs[1]=runs[14]
    local pairs,inside={},nil
    for high=14,5,-1 do
        local ids={}
        for n=high-4,high do if runs[n] then ids[#ids+1]=runs[n] end end
        if #ids==4 then
            if not runs[high] or not runs[high-4] then keep(ids,"Straight")
            else inside=inside or ids end
        end
    end
    for rank=14,2,-1 do
        local group=groups[rank]
        if group and #group==2 and #pairs<4 then
            pairs[#pairs+1]=group[1]
            pairs[#pairs+1]=group[2]
        end
    end
    if #pairs==4 then keep(pairs,"Full House") end
    if inside then keep(inside,"Straight") end
    for _,s in ipairs({"C","D","H","S"}) do
        if suits[s] and #suits[s]==3 then keep(suits[s],"Three suited") end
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
