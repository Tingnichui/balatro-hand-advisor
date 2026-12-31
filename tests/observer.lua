-- No LOVE, MOD or game installation required. Run from the project root.
local game = require("src.game")
local states = {BLIND_SELECT=1, SELECTING_HAND=2, SHOP=3, ROUND_EVAL=4, MENU=5, GAME_OVER=6}
local function card(rank, suit)
    return {base={id=rank, suit=suit}, config={center={key="c_base"}}, facing="front", ability={}}
end

local function fixture()
    local all = {
        card(8,"Hearts"), card(8,"Clubs"), card(5,"Diamonds"), card(3,"Spades"),
        card(2,"Hearts"), card(8,"Diamonds"), card(13,"Spades"), card(12,"Clubs"), card(11,"Hearts"),
    }
    local live = {
        STATE=states.BLIND_SELECT, STATES=states, STATE_COMPLETE=true, SETTINGS={},
        GAME={blind={name="Small Blind", chips=160}, chips=0, dollars=4,
            current_round={hands_left=1, discards_left=1}, hands={Pair={level=1}}},
        playing_cards=all, hand={cards={}}, deck={cards={}}, jokers={cards={}}, consumeables={cards={}},
    }
    return live, all
end

local function deal(live, all)
    live.STATE = states.SELECTING_HAND
    live.hand.cards = {all[1],all[2],all[3],all[4],all[5]}
    live.deck.cards = {all[6],all[7],all[8],all[9]}
end

local function same(a, b)
    if type(a) ~= "table" then return a == b end
    if type(b) ~= "table" then return false end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

local live, all = fixture()
local observer = game.new()
assert(not observer.read(live))
deal(live, all)
local view, token = observer.read(live)
assert(view.unresolved == 0 and #view.unknown == 4)
local answer = assert(game.evaluate(view))
local best = answer.decision.best
assert(best.kind == "discard" and best.hits == 3 and best.cases == 4)
assert(answer.bestScore == 52 and not game.selectedScore(view))

-- D06: permuting real draws, changing private IDs or the seed cannot affect a result.
live.deck.cards = {all[8],all[9],all[6],all[7]}
live.GAME.pseudorandom = {seed="unused"}
for i, c in ipairs(all) do c.sort_id = 100-i end
local again, sameToken = observer.read(live)
assert(same(view, again) and sameToken == token and same(answer, game.evaluate(again)))

-- A click updates the selected score without invalidating an in-flight job.
local pending=assert(observer.start(token))
assert(select(2,pending.step(1))=="pending")
all[1].highlighted, all[2].highlighted = true, true
local selected, selection = observer.read(live)
assert(game.selectedScore(selected) == 52 and selection==token)
assert(not view.selected[1] and observer.current(selection))
local resumed,status
repeat resumed,status=pending.step(17) until status~="pending"
assert(same(resumed,answer))
all[1].highlighted=false
assert(select(2,observer.read(live))==token)
-- D14: physical reordering still invalidates the plan.
live.hand.cards[1],live.hand.cards[2] = all[2],all[1]
local moved, position = observer.read(live)
assert(not observer.current(selection) and view.hand[1] == "8H" and moved.hand[1] == "8C")
live.CONTROLLER = {locked=true}
assert(not observer.read(live) and not observer.current(position))
live.CONTROLLER.locked = false
local _, fresh = observer.read(live)
assert(fresh ~= position)

-- Full opening turns can prove an immediate win, never an unsupported future line.
live.GAME.current_round = {hands_left=4, discards_left=3}
live.GAME.blind.chips = 50
local one = game.evaluate(observer.read(live))
assert(one.scope == "direct" and one.decision.best.score == 52)
live.GAME.blind.chips = 400
local preview = game.evaluate(observer.read(live))
assert(preview.bestScore == 52 and preview.decision.evidence == "sampled")
local job = assert(observer.start(select(2, observer.read(live))))
assert(select(2, job.step(1)) == "pending")
live.GAME.chips = 1
observer.read(live)
assert(select(2, job.step()) == "cancelled")

-- An unseen discard remains in the unknown pool. Access to private fields fails the test.
local function hidden()
    return setmetatable({facing="back", highlighted=false}, {
        __index=function(_, key) error("read hidden field: "..key) end,
    })
end
local function masked(reverse)
    local g, row = fixture()
    local o = game.new()
    g.jokers.cards = {
        {facing="front", config={center={key="j_mime"}}},
        {facing="front", config={center={key="j_baron"}}},
    }
    o.read(g)
    deal(g,row)
    local a,b = hidden(),hidden()
    g.jokers.cards = reverse and {b,a} or {a,b}
    g.hand.cards[1] = row[reverse and 6 or 1]
    g.hand.cards[1].facing = "back"
    g.deck.cards = {hidden(),hidden(),hidden(),hidden()}
    local first = o.read(g)
    assert(first.hand[1] == "?" and first.hidden == 1 and first.unresolved == 0)
    assert(first.jokers[1] == "?" and first.knownJokers[1] == "j_baron")
    g.hand.cards[1] = row[7]
    table.remove(g.deck.cards)
    local second = o.read(g)
    assert(#second.unknown == 4 and second.deckCount == 3 and second.unresolved == 1)
    assert(not game.evaluate(second))
    return {first,second}
end
assert(same(masked(false), masked(true)))

-- A visible glass card breaks before The Fish deals a face-down replacement.
do
    local fish,cards=fixture()
    local o=game.new()
    cards[1].config.center.key="m_glass"
    o.read(fish)
    deal(fish,cards)
    fish.GAME.blind={name="The Fish",boss=true,chips=4000}
    o.read(fish)
    cards[2].base.suit="Spades"
    o.read(fish)
    table.remove(cards,1)
    table.remove(fish.deck.cards)
    fish.hand.cards[1]=hidden()
    local view,token=o.read(fish)
    assert(view.hidden==1 and view.unresolved==0)
    assert(#assert(o.worlds(token,fish,8))==8)
    cards[#cards+1]=hidden()
    cards[#cards+1]=hidden()
    local _,changed=o.read(fish)
    assert(not o.worlds(changed,fish,8))
end

local g, row = fixture()
local read = game.new().read
read(g)
deal(g,row)
g.hand.cards[3] = hidden()
local maskedView = read(g)
assert(game.evaluate(maskedView).scope == "sampled")
maskedView.selected[3] = true
assert(select(2, game.selectedScore(maskedView)) == "hidden_card")
g.hand.cards[3] = row[3]
assert(read(g).unresolved == 0)
assert(game.new().read(g).blocked == "missing_snapshot")
g.GAME.selected_back = {name="Plasma Deck"}
assert(read(g).blocked == "special_rules")
g.GAME.selected_back = nil
g.GAME.blind.boss = true
assert(read(g).blocked == "boss")
g.GAME.blind.disabled = true
g.GAME.hands.Pair.level = 2
assert(read(g).blocked == "hand_level")
g.GAME.hands.Pair.level = 1
row[1].seal = "Red"
assert(read(g).blocked == "modified_card")
row[1].seal = nil
row[1].base.id = 10
assert(read(g).blocked == "deck_changed")
g.STATE = states.ROUND_EVAL
read(g)
g.STATE = states.SELECTING_HAND
assert(read(g).blocked == "missing_snapshot")
g.STATE, g.hand.cards = states.BLIND_SELECT, {}
read(g)
deal(g,row)
assert(not read(g).blocked)

-- D16: snapshots and decisions have no mutable references into the game.
local test, full = fixture()
local other, copy = fixture()
local obs = game.new()
obs.read(test)
deal(test, full)
deal(other, copy)
local v = obs.read(test)
local result = game.evaluate(v)
result.decision.best.slots[1] = 99
v.hand[1], v.unknown[1] = "?", "?"
assert(same(test, other))
-- Amber Acorn: only the public pre-blind set can affect the guessed row.
local acorn,faces=fixture()
local amber=game.new()
acorn.jokers.cards={{facing="front",config={center={key="j_mime"}},ability={name="Mime"}},
    {facing="front",config={center={key="j_baron"}},ability={name="Baron"}}}
amber.read(acorn)
deal(acorn,faces)
acorn.GAME.blind.name="Amber Acorn"
acorn.GAME.blind.boss=true
acorn.jokers.cards={hidden(),hidden()}
local maskedRow,rev=amber.read(acorn)
assert(maskedRow.blocked=="hidden_joker")
local worlds=assert(amber.worlds(rev,acorn,8))
local orders={}
for i,world in ipairs(worlds) do
    local row=world.jokers.cards
    assert(row[1].ability.name~=row[2].ability.name)
    orders[row[1].ability.name]=true
end
assert(orders.Mime and orders.Baron)
acorn.hand.cards[1].ability.perma_bonus=20
amber.read(acorn)
assert(not amber.current(rev))
print("PASS: public snapshots, D06, D14, D16, blind reset, hidden discards and unsupported rules")
