-- From the repository root: lua tests/decision.lua
local rules = require("src.rules")
local decide = require("src.decide")

local function cards(text)
    local out = {}
    for card in text:gmatch("%S+") do out[#out + 1] = card end
    return out
end

local function score(text, expectedName, expectedScore)
    local value, name = rules.score(cards(text))
    assert(value == expectedScore and name == expectedName, text .. ": " .. name .. " " .. value)
end

score("2H 5D 8S KC AH", "High Card", 16)
score("8H 8C KD 5S 2D", "Pair", 52)
score("2H 2D 8C 8S AH", "Two Pair", 80)
score("8H 8D 8C KS", "Three of a Kind", 162)
score("AH 2S 3D 4C 5H", "Straight", 220)
score("QH KS AD 2D 3S", "High Card", 16)
score("8H 9H 10H QH KH", "Flush", 328)

-- A caller may change a returned selection without corrupting later scans.
local sample = cards("8H 8C KD")
rules.plays(sample, function(move) move.slots[1] = 3 end)
local count = 0
rules.plays(sample, function(move)
    count = count + 1
    if count == 1 then assert(move.slots[1] == 1) end
    if count == 4 then assert(move.score == 52 and move.name == "Pair") end
end)
assert(count == 7)
score("AH AH 4D 4S 4C", "Full House", 296)
score("4S 4H 4D 4C AH", "Four of a Kind", 532)
score("10H JH QH KH AH", "Straight Flush", 1208)
score("8S 8D 8C 8H 8S", "Five of a Kind", 1920)
score("8S 8S 8S 3S 3S", "Flush House", 2380)
score("KH KH KH KH KH", "Flush Five", 3360)
score("4H 4H 4H 4H AH", "Four of a Kind", 532)

local function state(hand, deck, hands, discards, need)
    return {hand=cards(hand), deck=cards(deck), hands=hands, discards=discards, need=need}
end

local function slots(move)
    return table.concat(move.slots, ",")
end

local function find(result, kind, positions)
    for _, move in ipairs(result.options) do
        if move.kind == kind and slots(move) == positions then return move end
    end
    error("missing " .. positions)
end

-- D01: the highest-scoring immediate play strands two eights.
local two = state("8H 9H 10H QH KH 8C 8D JS", "", 2, 0, 400)
local r = assert(decide.solve(two))
assert(#r.options == 218 and not r.no_win)
local seen = {}
for _, move in ipairs(r.options) do
    assert(not seen[slots(move)])
    seen[slots(move)] = true
end
assert(slots(r.best) == "2,3,4,5,8" and r.best.score == 316 and r.best.total == 478)
assert(r.best.followup.score == 162 and slots(r.best.followup) == "1,2,3")
assert(slots(r.alternative) == "1,6,7" and r.alternative.total == 478)
assert(find(r, "play", "1,2,3,4,5").total == 380)

-- D02: same cards, lower target. Stop at the winning hand.
two.need = 320
local direct = assert(decide.solve(two))
assert(direct.direct and slots(direct.best) == "1,2,3,4,5")
assert(direct.best.used == 1 and direct.best.total == 328 and not direct.best.followup)
two.need = 400

-- D03: each discard has its own denominator. Five discards draw only four cards.
local last = state("8H 8C 5D 3S 2H", "8D KS QC JH", 1, 1, 160)
local d = assert(decide.solve(last))
assert(#d.options == 62 and d.best.kind == "discard" and slots(d.best) == "3,4,5")
local function odds(result, positions, hits, cases)
    local move = find(result, "discard", positions)
    assert(move.hits == hits and move.cases == cases)
end
odds(d, "5", 1, 4)
odds(d, "4,5", 3, 6)
odds(d, "3,4,5", 3, 4)
odds(d, "1,2,3,4,5", 0, 1)
odds(assert(decide.solve(state("8H 8C 2H", "8D 8D KS", 1, 1, 160))), "3", 2, 3)

-- D04: no reason to spend a discard when the pair wins.
last.need = 50
local win = assert(decide.solve(last))
assert(win.direct and win.best.kind == "play" and slots(win.best) == "1,2")
last.need = 160

-- D15/D16: reverse enumeration and draw order, compare all results and inputs.
local function equal(a, b)
    if type(a) ~= "table" then return a == b end
    if type(b) ~= "table" then return false end
    for k, v in pairs(a) do if not equal(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
local each = rules.each
rules.each = function(n, k, visit)
    local list = {}
    each(n, k, function(option) list[#list+1] = option end)
    for i = #list, 1, -1 do visit(list[i]) end
end
assert(equal(r, decide.solve(two)))
assert(equal(d, decide.solve(last)))
rules.each = each
assert(equal(d, decide.solve(state("8H 8C 5D 3S 2H", "JH QC KS 8D", 1, 1, 160))))
assert(equal(two, state("8H 9H 10H QH KH 8C 8D JS", "", 2, 0, 400)))
assert(equal(last, state("8H 8C 5D 3S 2H", "8D KS QC JH", 1, 1, 160)))

local lost = assert(decide.solve(state("AS", "", 2, 0, 17)))
assert(lost.no_win and lost.best.total == 16 and not lost.best.followup)
local function rejected(s, expected)
    local result, reason = decide.solve(s)
    assert(not result and reason == expected, tostring(reason))
end
rejected(state("8H ?", "", 1, 0, 10), "invalid_cards")
rejected(state("8H 9D", "AS", 2, 0, 10), "unsupported_state")
rejected(state("8H 9D", "", 3, 0, 10), "unsupported_state")
local modified = state("8H", "", 1, 0, 20)
modified.jokers = {"Blueprint"}
rejected(modified, "unsupported_field")
rejected(state("2H 3S 5D 7C 9H JC KD AS", "2S 3S 4S 5S 6S 7S 8S 9S 10S JS QS KS AS", 1, 1, 9000), "search_limit")
print("PASS: 12 hand types, D01-D04, offline D15/D16, short deck, duplicate cards, bounds")
