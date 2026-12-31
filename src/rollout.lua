-- Search public snapshots only. A sampled deal is shared by every first move.
local rules = require("src.rules")
local decide = require("src.decide")
local rollout = {}

local function gold(card) return card:sub(1, 1) == "$" end
local function face(card) return card:match("[JQK][CDHS]$") ~= nil end

local function shuffle(cards, random)
    for i = #cards, 2, -1 do
        local j = random(i)
        cards[i], cards[j] = cards[j], cards[i]
    end
end

function rollout.sampler(view, blind, isFace)
    isFace = isFace or face
    local pool, faces, dark = {}, {}, 0
    for _, card in ipairs(view.hand) do
        if card == "?" then dark = dark + 1 end
    end
    local unseen = #view.unknown - view.deckCount
    if unseen < dark or (view.unresolved and unseen ~= dark + view.unresolved) then
        return nil, "invalid_pool"
    end
    for _, card in ipairs(view.unknown) do
        local list = blind == "The Mark" and isFace(card) and faces or pool
        list[#list+1] = card
    end
    if blind == "The Mark" and #faces < unseen then return nil, "invalid_pool" end
    table.sort(pool)
    table.sort(faces)
    local seed = 27183
    local function random(n)
        seed = seed * 16807 % 2147483647
        return 1 + math.floor(seed * n / 2147483647)
    end
    return function()
        local cards, wheel = {}, {}
        for i, card in ipairs(pool) do cards[i] = card end
        if blind == "The Mark" then
            shuffle(faces, random)
            for i = unseen + 1, #faces do cards[#cards+1] = faces[i] end
        end
        shuffle(cards, random)
        local hand, pos = {}, 0
        for i, card in ipairs(view.hand) do
            if card == "?" then
                pos = pos + 1
                card = blind == "The Mark" and faces[pos] or cards[view.deckCount + pos]
            end
            hand[i] = card
        end
        if blind == "The Wheel" then
            for i = 1, view.deckCount do wheel[i] = random(7) == 1 end
        end
        return {hand=hand, deck=cards, wheel=wheel}
    end
end

local function earlier(a, b)
    if a.kind ~= b.kind then return a.kind == "play" end
    if #a.slots ~= #b.slots then return #a.slots < #b.slots end
    for i, slot in ipairs(a.slots) do
        if slot ~= b.slots[i] then return slot < b.slots[i] end
    end
    return false
end

local function strongest(a, b)
    if a.score ~= b.score then return a.score > b.score end
    if a.cash ~= b.cash then return a.cash > b.cash end
    return earlier(a, b)
end

-- Hidden positions carry no face information. Score only fully visible plays.
local function visibleBest(hand, blind, tick, winners, need)
    local cards, positions, cash = {}, {}, 0
    for i, card in ipairs(hand) do
        if card ~= "?" then
            cards[#cards+1], positions[#positions+1] = card, i
            if gold(card) then cash = cash + 3 end
        end
    end
    local best
    rules.scan(cards, function(slots, score, name)
        tick()
        if blind == "The Psychic" and #slots < 5 then return end
        if best and score < best.score and (not winners or score < need) then return end
        local move = {kind="play", slots={}, name=name, score=score, cash=cash}
        for i, slot in ipairs(slots) do
            if gold(cards[slot]) then move.cash = move.cash - 3 end
            move.slots[i] = positions[slot]
        end
        if not best or strongest(move, best) then best = move end
        if winners and move.score >= need then
            move.hits, move.cases = 1, 1
            winners[#winners+1] = move
        end
    end)
    return best
end

-- Keep the strongest visible group and exchange spare cards, dark ones first.
local function follow(hand, best, need, hands, discards, stock)
    if best and best.score>=need then return best end
    if discards>0 and stock>0 and (not best or best.score<120) then
        local choice
        rules.draws(hand,function(slots,name)
            if not choice and (name~="Three suited" or discards>=2 and (not best or best.score<70)) then
                choice={kind="discard",slots=slots}
            end
        end)
        if choice then return choice end
    end
    if best and best.score * hands >= need then return best end
    if best and (discards == 0 or stock == 0) then
        if hands == 1 and #best.slots < 5 then
            local slots = {}
            for _, i in ipairs(best.slots) do slots[#slots+1] = i end
            for i, card in ipairs(hand) do
                if card == "?" and #slots < 5 then slots[#slots+1] = i end
            end
            table.sort(slots)
            return {kind="play", slots=slots}
        end
        return best
    end
    local keep, spare = {}, {}
    if best then for _, i in ipairs(best.slots) do keep[i] = true end end
    for _, dark in ipairs({true, false}) do
        for i, card in ipairs(hand) do
            if not keep[i] and (card == "?") == dark and #spare < 5 then
                spare[#spare+1] = i
            end
        end
    end
    if #spare == 0 then return best end
    table.sort(spare)
    if discards > 0 and stock > 0 then return {kind="discard", slots=spare} end
    return {kind="play", slots=spare}
end

local function simulate(view, blind, deal, move, lookup, tick)
    local hand, public = deal.hand, view.hand
    local total, hands, discards, drawn = 0, view.hands, view.discards, 0
    while move do
        tick()
        local play = move.kind == "play"
        if play then
            local cards = {}
            for i, slot in ipairs(move.slots) do cards[i] = hand[slot] end
            if blind ~= "The Psychic" or #cards == 5 then total = total + rules.score(cards) end
            hands = hands - 1
        else
            discards = discards - 1
        end
        hand = rules.remaining(hand, move.slots)
        if total >= view.need then
            local cash = hands
            for _, card in ipairs(hand) do if gold(card) then cash = cash + 3 end end
            return total, cash
        end
        if hands == 0 then break end
        public = rules.remaining(public, move.slots)
        for _ = 1, math.min(#move.slots, view.deckCount - drawn) do
            drawn = drawn + 1
            local card = deal.deck[drawn]
            local hidden = (blind == "The Fish" and play) or deal.wheel[drawn]
                or (blind == "The Mark" and face(card))
            hand[#hand+1], public[#public+1] = card, hidden and "?" or card
        end
        if #hand == 0 then break end
        move = follow(public, lookup(public), view.need-total, hands, discards, view.deckCount-drawn)
    end
    return total, 0
end

local function better(a, b)
    if a.hits ~= b.hits then return a.hits > b.hits end
    if a.cash ~= b.cash then return a.cash > b.cash end
    if a.total ~= b.total then return a.total > b.total end
    return earlier(a, b)
end

-- For large hands keep representatives of every exchange size and dark count.
-- If none wins, retry with all first moves on exactly the same deals.
local function candidates(view, blind, samples, tick)
    local options, groups, shortlist, extra = {}, {}, {}, {}
    local function add(kind, slots, dark, priority)
        local move = {kind=kind, slots=slots, hits=0, cases=samples, total=0, cash=0}
        options[#options+1] = move
        if #view.hand <= 5 then return end
        local key = kind .. #slots .. ":" .. dark
        local old = groups[key]
        if not old or priority > old.priority or (priority == old.priority and earlier(move, old.move)) then
            groups[key] = {move=move, priority=priority}
            if old then extra[#extra+1] = old.move end
        else
            extra[#extra+1] = move
        end
    end
    local ranks, suits = {}, {}
    for _, card in ipairs(view.hand) do
        local rank, suit = card:gsub("^%$", ""):sub(1,-2), card:sub(-1)
        ranks[rank], suits[suit] = (ranks[rank] or 0)+1, (suits[suit] or 0)+1
    end
    for k = 1, math.min(5, #view.hand) do
        rules.each(#view.hand, k, function(slots)
            tick()
            local cards, cost = {}, 0
            for _, i in ipairs(slots) do
                local card = view.hand[i]
                if card ~= "?" then
                    cards[#cards+1] = card
                    local rank = card:gsub("^%$", ""):sub(1,-2)
                    local count = suits[card:sub(-1)]
                    cost = cost + ranks[rank]*10 + count + (count>=4 and 18 or 0) + (gold(card) and 5 or 0)
                end
            end
            local dark = k - #cards
            if blind ~= "The Psychic" or k == 5 then
                local score = #cards > 0 and rules.score(cards) or 0
                add("play", slots, dark, score*1000-cost)
            end
            if view.discards > 0 and view.deckCount > 0 then add("discard", slots, dark, -cost) end
        end)
    end
    -- Promote complete draw plans without changing the exhaustive fallback.
    if #view.hand>=7 and view.deckCount>0 then
        local promote={}
        rules.draws(view.hand,function(slots,name)
            if name~="Three suited" or view.discards>=2 then promote[table.concat(slots,",")]=true end
        end)
        local rest={}
        for _,move in ipairs(extra) do
            -- With few discards left, score the spare cards while holding the draw.
            local playable=move.kind=="play" and view.hands>1 and view.discards<=1
            if (move.kind=="discard" or playable) and promote[table.concat(move.slots,",")] then
                shortlist[#shortlist+1]=move
            else rest[#rest+1]=move end
        end
        extra=rest
    end
    for _, group in pairs(groups) do shortlist[#shortlist+1] = group.move end
    return #shortlist > 0 and shortlist or options, extra
end

local function search(view, samples, tick)
    local blind = not view.disabled and view.blind
    local draw, reason = rollout.sampler(view, blind)
    if not draw then return nil, reason end
    local winners = {}
    local best = visibleBest(view.hand, blind, tick, winners, view.need)
    local score = best and best.score or 0
    if #winners > 0 then
        table.sort(winners, function(a,b)
            if a.cash ~= b.cash then return a.cash > b.cash end
            return strongest(a,b)
        end)
        return {scope="direct", bestScore=score, decision={evidence="exact", direct=true,
            best=winners[1], alternative=winners[2], options=winners, no_win=false}}
    end
    if blind ~= "The Psychic" and blind ~= "The Mark" and blind ~= "The Wheel"
        and #view.unknown == view.deckCount then
        local exact = decide.solve({hand=view.hand, deck=view.unknown, hands=view.hands,
            discards=view.discards, need=view.need}, tick)
        if exact then return {scope="endgame", bestScore=score, decision=exact} end
    end

    local options, extra = candidates(view, blind, samples, tick)
    if #options == 0 then return nil, "no_scoring_action" end
    local deals = {}
    for i = 1, samples do
        tick()
        deals[i] = draw()
    end
    local function evaluate(moves, deal)
        local cache = {}
        local function lookup(hand)
            local key = table.concat(hand, ",")
            if cache[key] == nil then cache[key] = visibleBest(hand, blind, tick) or false end
            return cache[key]
        end
        for _, move in ipairs(moves) do
            local total, cash = simulate(view, blind, deal, move, lookup, tick)
            if total >= view.need then move.hits = move.hits + 1 end
            move.total, move.cash = move.total + total, move.cash + cash
        end
    end
    for _, deal in ipairs(deals) do evaluate(options, deal) end
    table.sort(options, better)
    local expanded = #extra > 0 and options[1].hits == 0
    local count = #options + #extra
    if expanded then
        for _, deal in ipairs(deals) do evaluate(extra, deal) end
        for _, move in ipairs(extra) do options[#options+1] = move end
        table.sort(options, better)
    end
    return {scope="sampled", bestScore=score, decision={
        evidence="sampled", direct=false, expanded=expanded, candidateCount=count,
        best=options[1], alternative=options[2], options=options, inconclusive=options[1].hits == 0}}
end

function rollout.start(view, samples, current)
    if view.blocked then return nil, view.blocked end
    if view.need <= 0 or view.hands < 1 then return nil, "finished" end
    if #view.hand > 12 then return nil, "large_hand" end
    samples = samples or 16
    assert(samples > 0 and samples % 1 == 0)
    local remaining, expired
    local function tick()
        -- Amortize clock reads across cheap scoring checkpoints.
        if remaining == 0 or (expired and remaining % 64 == 0 and expired()) then
            coroutine.yield()
        end
        remaining = remaining - 1
    end
    local thread = coroutine.create(function() return search(view, samples, tick) end)
    local job = {}
    function job.cancel() thread = nil end
    function job.step(quota, timeUp)
        if not thread or (current and not current()) then
            job.cancel()
            return nil, "cancelled"
        end
        remaining, expired = quota or 512, timeUp
        assert(remaining > 0 and remaining % 1 == 0)
        local ok, result, reason = coroutine.resume(thread)
        if not ok then error(result) end
        if coroutine.status(thread) ~= "dead" then return nil, "pending" end
        job.cancel()
        return result, reason
    end
    return job
end

return rollout
