-- Read-only bridge. Only this module sees game objects. One observer per run.
local rules = require("src.rules")
local rollout = require("src.rollout")
local supported = {
    ["The Fish"]=true, ["The House"]=true, ["The Wheel"]=true,
    ["The Mark"]=true, ["The Psychic"]=true,
}
local game = {}

local suits = {Clubs="C", Diamonds="D", Hearts="H", Spades="S"}
local ranks = {[11]="J", [12]="Q", [13]="K", [14]="A"}
for n = 2, 10 do ranks[n] = tostring(n) end

local function face(card)
    local base = card.base or {}
    local rank, suit = ranks[base.id], suits[base.suit]
    local center = card.config and card.config.center
    if rank and suit then return (center and center.key == "m_gold" and "$" or "") .. rank .. suit end
end

local function supportedCard(card)
    local a = card.ability or {}
    local center = card.config and card.config.center
    return center and (center.key == "c_base" or center.key == "m_gold") and not card.edition and not card.seal
        and (a.perma_bonus or 0) == 0 and not a.forced_selection and not card.debuff
end

-- Between blinds the full deck composition is public. Never retain its order.
local function startBlind(live)
    local book = {pool={}, seen={}, size=#live.playing_cards, jokers={}}
    for _, card in ipairs(live.playing_cards) do
        local name = face(card)
        if not name or not supportedCard(card) then book.modified = true end
        if name then book.pool[name] = (book.pool[name] or 0) + 1 end
    end
    for _, card in ipairs(live.jokers.cards) do
        if card.facing == "front" then
            book.jokers[#book.jokers + 1] = card.config.center.key
        end
    end
    table.sort(book.jokers)
    return book
end

local function reveal(book, card, name)
    -- Object references only deduplicate sightings, never rank cards or seed draws.
    if book.seen[card] then
        if book.seen[card] ~= name then book.changed = true end
    elseif (book.pool[name] or 0) > 0 then
        book.pool[name] = book.pool[name] - 1
        book.seen[card] = name
    else
        book.changed = true
    end
end

local function snapshot(live, book)
    local g, round = live.GAME, live.GAME.current_round
    local blind = g.blind
    local view = {
        hand={}, selected={}, jokers={}, knownJokers={}, unknown={},
        hands=round.hands_left, discards=round.discards_left,
        need=math.max(0, blind.chips - g.chips), dollars=g.dollars,
        blind=blind.name, disabled=not not blind.disabled,
        deckCount=#live.deck.cards, hidden=0,
    }
    local blocked
    for i, card in ipairs(live.hand.cards) do
        view.selected[i] = not not card.highlighted
        if card.facing ~= "front" then
            view.hand[i] = "?"
            view.hidden = view.hidden + 1
        else
            local name = face(card)
            if not name or not supportedCard(card) then blocked = "modified_card" end
            view.hand[i] = name or "?"
            if book and name then reveal(book, card, name) end
        end
    end
    for i, card in ipairs(live.jokers.cards) do
        view.jokers[i] = card.facing == "front" and card.config.center.key or "?"
    end
    if book then
        for i, key in ipairs(book.jokers) do view.knownJokers[i] = key end
        for name, n in pairs(book.pool) do
            for _ = 1, n do view.unknown[#view.unknown + 1] = name end
        end
        table.sort(view.unknown)
        -- Never subtract the real identities of unseen discards.
        view.unresolved = #view.unknown - view.deckCount - view.hidden
        if book.modified then blocked = "modified_deck" end
        if book.changed or book.size ~= #live.playing_cards or view.unresolved < 0 then
            blocked = "deck_changed"
        end
    else
        blocked = "missing_snapshot"
    end
    if blind.boss and not blind.disabled and not supported[blind.name] then blocked = "boss" end
    if #view.jokers > 0 then blocked = "jokers" end
    if #live.consumeables.cards > 0 then blocked = "consumables" end
    if g.challenge or (g.selected_back and g.selected_back.name == "Plasma Deck") then
        blocked = "special_rules"
    end
    for _, h in pairs(g.hands) do
        if h.level ~= 1 then blocked = "hand_level" end
    end
    for _, key in ipairs(view.jokers) do
        if key == "?" then blocked = "hidden_joker" end
    end
    view.blocked = blocked
    return view
end

local function equal(a, b)
    if type(a) ~= "table" then return a == b end
    if type(b) ~= "table" then return false end
    for k, v in pairs(a) do if not equal(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

function game.new()
    local book, previous
    local revision = 0
    local observer = {}

    function observer.read(live)
        local state, states = live.STATE, live.STATES
        local ctrl = live.CONTROLLER or {}
        local ready = live.STATE_COMPLETE and not live.SETTINGS.paused
            and not live.OVERLAY_MENU and not ctrl.locked
            and not (ctrl.dragging and ctrl.dragging.target)
        local view
        if ready and state == states.BLIND_SELECT and #live.hand.cards == 0 then
            book = startBlind(live)
        elseif ready and state == states.SELECTING_HAND and #live.hand.cards > 0 then
            view = snapshot(live, book)
        elseif state == states.MENU or state == states.GAME_OVER or state == states.SHOP
            or state == states.ROUND_EVAL then
            book = nil
        end
        if not equal(previous, view) then revision = revision + 1 end
        previous = view
        return view, revision
    end

    function observer.current(token)
        return previous ~= nil and token == revision
    end

    function observer.start(token, samples)
        if not observer.current(token) then return nil, "cancelled" end
        return rollout.start(previous, samples, function() return observer.current(token) end)
    end

    return observer
end

-- Synchronous entry point for offline tests.
function game.evaluate(view, samples)
    local job, reason = rollout.start(view, samples)
    if not job then return nil, reason end
    local result
    repeat result, reason = job.step(8192) until reason ~= "pending"
    return result, reason
end

function game.selectedScore(view)
    if view.blocked then return nil, view.blocked end
    local cards = {}
    for i, selected in ipairs(view.selected) do
        if selected and view.hand[i] == "?" then return nil, "hidden_card" end
        if selected then cards[#cards + 1] = view.hand[i] end
    end
    if view.blind == "The Psychic" and not view.disabled and #cards > 0 and #cards < 5 then return 0 end
    if #cards >= 1 and #cards <= 5 then return rules.score(cards) end
end

return game
