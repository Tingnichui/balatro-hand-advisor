-- One public observation history per run. Never retain a draw order.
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

local function variant(card, name)
    return table.concat({card.config.center.key,card.seal or "",card.edition and card.edition.type or "",
        (card.ability or {}).perma_bonus or 0,name},"/")
end

local function attributes(t)
    if type(t)~="table" then return t end
    local out={}
    for k,v in pairs(t) do
        if type(v)~="function" then out[k]=attributes(v) end
    end
    return out
end

-- Between blinds the full deck composition is public. Never retain its order.
local function startBlind(live)
    local book = {pool={}, seen={}, variants={}, templates={}, size=#live.playing_cards, jokers={}, row={}}
    for _, card in ipairs(live.playing_cards) do
        local name = face(card)
        if not name or not supportedCard(card) then book.modified = true end
        if name and card.config and card.config.center then
            book.pool[name] = (book.pool[name] or 0) + 1
            local id = variant(card,name)
            book.variants[id] = (book.variants[id] or 0)+1
            -- Snapshot only public scoring attributes, never a live card or private ID.
            local function clone(t)
                if not t then return end
                local result={}
                for k,v in pairs(t) do if type(v)~="table" then result[k]=v end end
                return result
            end
            book.templates[id]={base=clone(card.base),ability=clone(card.ability),edition=clone(card.edition),
                seal=card.seal, facing="front", get_id=card.get_id,is_suit=card.is_suit,get_nominal=card.get_nominal}
        end
    end
    for _, card in ipairs(live.jokers.cards) do
        if card.facing == "front" then
            local center=card.config.center
            book.jokers[#book.jokers + 1] = center.key
            book.row[#book.row+1]={config={center={key=center.key,rarity=center.rarity}},
                ability=attributes(card.ability),edition=attributes(card.edition),facing="front"}
        end
    end
    table.sort(book.jokers)
    return book
end

local function reveal(book, card, name)
    -- Object references only deduplicate sightings, never rank cards or seed draws.
    if book.seen[card] then
        -- Transforming a visible card changes its score, not the unseen pool.
        if book.seen[card] ~= name then
            book.transformed=true
            book.seen[card]=name
        end
    elseif (book.pool[name] or 0) > 0 then
        book.pool[name] = book.pool[name] - 1
        book.seen[card] = name
        local id=variant(card,name)
        if (book.variants[id] or 0)>0 then book.variants[id]=book.variants[id]-1
        else book.changed=true end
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
    -- Invalidate a pending calculation when a visible effect changes in place.
    view.effects={}
    local function track(card)
        local a=card.ability or {}
        local center=card.config and card.config.center
        local extra=type(a.extra)=="table" and a.extra or {}
        view.effects[#view.effects+1]={key=center and center.key,seal=card.seal,
            edition=card.edition and card.edition.type,debuff=card.debuff,forced=a.forced_selection,
            mult=a.mult,xmult=a.x_mult,bonus=a.perma_bonus,chips=extra.chips,extraMult=extra.mult}
    end
    local blocked
    for i, card in ipairs(live.hand.cards) do
        view.selected[i] = not not card.highlighted
        if card.facing ~= "front" then
            view.hand[i] = "?"
            view.hidden = view.hidden + 1
        else
            track(card)
            local name = face(card)
            if not name or not supportedCard(card) then blocked = "modified_card" end
            view.hand[i] = name or "?"
            if book and name then reveal(book, card, name) end
        end
    end
    for i, card in ipairs(live.jokers.cards) do
        if card.facing=="front" then track(card) end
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
        if book.changed or book.transformed or book.size ~= #live.playing_cards or view.unresolved < 0 then
            blocked = "deck_changed"
        end
    else
        blocked = "missing_snapshot"
    end
    if blind.boss and not blind.disabled and not supported[blind.name] then blocked = "boss" end
    if #view.jokers > 0 then blocked = "jokers" end
    for _,card in ipairs(live.consumeables.cards) do
        if card.facing=="front" then track(card) end
        blocked="consumables"
    end
    if g.challenge or (g.selected_back and g.selected_back.name == "Plasma Deck") then
        blocked = "special_rules"
    end
    view.levels={}
    for name, h in pairs(g.hands) do
        view.levels[name]=h.level
        if h.level ~= 1 then blocked = "hand_level" end
    end
    for _, key in ipairs(view.jokers) do
        if key == "?" then blocked = "hidden_joker" end
    end
    view.blocked = blocked
    return view
end

-- The selection belongs to the live overlay, not the search key. Only skip it
-- at the snapshot root. Forced selections are tracked separately in effects.
local function equal(a, b, ignore)
    if type(a) ~= "table" then return a == b end
    if type(b) ~= "table" then return false end
    for k, v in pairs(a) do if k ~= ignore and not equal(v, b[k]) then return false end end
    for k in pairs(b) do if k ~= ignore and a[k] == nil then return false end end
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
            -- A blind can flip the joker row and create cards while the old
            -- selection screen is still visible. Keep the last public row.
            local visible=true
            for _,j in ipairs(live.jokers.cards) do
                if j.facing~="front" then visible=false end
            end
            if visible and (not book or book.size~=#live.playing_cards or #book.row~=#live.jokers.cards) then
                book=startBlind(live)
            end
        elseif ready and state == states.SELECTING_HAND and #live.hand.cards > 0 then
            view = snapshot(live, book)
        elseif state == states.MENU or state == states.GAME_OVER or state == states.SHOP
            or state == states.ROUND_EVAL then
            book = nil
        end
        if not equal(previous, view, "selected") then revision = revision + 1 end
        previous = view
        return view, revision
    end

    function observer.current(token)
        return previous ~= nil and token == revision
    end

    function observer.worlds(token, live, count)
        if not observer.current(token) or not book then return nil,"missing public deck" end
        local acorn=previous.blocked=="hidden_joker"
        local rowOnly=acorn and previous.hidden==0
        -- A played glass card was already removed from the unseen pool when
        -- revealed. A smaller deck does not invalidate that pool on its own.
        if not rowOnly and (book.changed or book.size<#live.playing_cards or previous.unresolved<0) then
            return nil,"missing public deck"
        end
        if acorn and (previous.blind~="Amber Acorn" or #book.row~=#previous.jokers) then
            return nil,"unknown jokers"
        end
        local pool={}
        for id,n in pairs(book.variants) do
            for _=1,n do pool[#pool+1]=id end
        end
        local allFaces=false
        for _,j in ipairs(previous.jokers) do if j=="j_pareidolia" then allFaces=true end end
        local draw,why=rollout.sampler({hand=previous.hand,unknown=pool,deckCount=previous.deckCount},
            not previous.disabled and previous.blind,function(id)
                local c=book.templates[id]
                return c.ability.effect~="Stone Card" and (allFaces or (c.base.id>=11 and c.base.id<=13))
            end)
        if rowOnly then draw=function() return {deck={}} end end
        if not draw then return nil,why end
        local worlds,seed={},27183
        for n=1,count do
            local deal,cards=draw(),{}
            for i,code in ipairs(previous.hand) do
                cards[i]=code=="?" and book.templates[deal.hand[i]] or live.hand.cards[i]
            end
            local world={hand={cards=cards},refill={}}
            for i=1,math.min(previous.deckCount,10,#deal.deck) do world.refill[i]=book.templates[deal.deck[i]] end
            if acorn then
                -- Permute the row observed before the blind, never the actual hidden row.
                local row={}
                for i,j in ipairs(book.row) do row[i]=j end
                for i=#row,2,-1 do
                    seed=seed*16807%2147483647
                    local j=1+math.floor(seed*i/2147483647)
                    row[i],row[j]=row[j],row[i]
                end
                world.jokers={cards=row,config=live.jokers.config}
            end
            worlds[n]=setmetatable(world,{__index=live})
        end
        return worlds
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
