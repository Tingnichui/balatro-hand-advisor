local rules = require("src.rules")
local game = require("src.game")
local rollout = require("src.rollout")

-- Draw plans are alternatives, not mutually exclusive. Never inspect a back.
local function draws(hand)
    local plans={}
    rules.draws(hand,function(slots,name) plans[table.concat(slots,",")]=name end)
    return plans
end
local plans=draws({"$AH","2H","3D","4H","2C","3H","?"})
assert(plans["3,5,7"]=="Flush")
assert(plans["5,6,7"]=="Straight")
assert(plans["1,4,7"]=="Full House")
local back=setmetatable({facing="back"},{__index=function() error("hidden field") end})
assert(draws({"8S","9D","JC","QD",back,"3H","5S"})["5,6,7"]=="Straight")
local promoted=assert(game.evaluate({hand={"8S","9D","JC","QD","2H","2D","6H","4C"},
    unknown={"10C","3S","5D","7D","AS","8D","4H"},deckCount=7,hands=2,
    discards=2,need=260},8)).decision
local keptRun=false
for _,m in ipairs(promoted.options) do
    if m.kind=="discard" and table.concat(m.slots,",")=="5,6,7,8" then keptRun=true end
end
assert(keptRun and not promoted.expanded)

local function run(view)
    return assert(game.evaluate(view, 12)).decision
end

local function option(result, kind, slots)
    for _, move in ipairs(result.options) do
        if move.kind == kind and table.concat(move.slots,",") == slots then return move end
    end
    error("missing " .. kind .. " " .. slots)
end

-- D05. Keep the gold king only when the blind permits it.
local gold = {hand={"8H","8C","$KD","5S","2D"}, unknown={}, deckCount=0,
    hands=2, discards=0, need=50, selected={true,true}}
local pair = run(gold).best
assert(pair.score == 52 and pair.cash == 3 and #pair.slots == 2)
gold.blind = "The Psychic"
local five = run(gold).best
assert(five.score == 52 and five.cash == 0 and #five.slots == 5 and game.selectedScore(gold) == 0)
gold.disabled = true
assert(game.selectedScore(gold) == 52)

-- D07. Two hidden eights and a visible eight. Discarding both dark cards
-- gives the same two faces back from the stock in every possible world.
local fish = {hand={"8H","?","?"}, unknown={"8S","8S","8C","8D"}, deckCount=2,
    hands=1, discards=1, need=160, blind="The Fish"}
local result = run(fish)
assert(option(result, "discard", "2,3").hits == 12)
assert(option(result, "discard", "2").hits == 12)
fish.discards = 0
result = run(fish)
for _, move in ipairs(result.options) do assert(move.kind == "play") end
assert(option(result,"play","1").hits == 0 and option(result,"play","1,2,3").hits == 12)
fish.hand = {"?","?","?"}
fish.deckCount = 1
assert(run(fish).best.hits == 12)

-- Five dark positions as in the reported Fish round. Synthetic stock only.
local mixed = {hand={"?","KS","?","8D","?","?","?","2D"}, blind="The Fish",
    unknown={"KH","KC","KD","8S","8C","8H","2H","3D","4S","6S","7C","9H","AS"},
    deckCount=8, hands=4, discards=2, need=2056}
local trial = assert(game.evaluate(mixed, 2)).decision
assert(trial.best and trial.best.cases == 2)
option(trial,"discard","1,3,5,6,7")
option(trial,"play","2")
option(trial,"play","1,2")

-- With no visible cards the continuation plays the first five positions.
-- A peek at the new cards would let it always find the two aces among six.
local dark = {hand={"2H","2C","2S","2D","2H","?"}, hands=2, discards=0, need=1620,
    unknown={"AH","AC","3H","4S","7C","9D"}, deckCount=5, blind="The Fish"}
local hiddenHits = option(run(dark),"play","1,2,3,4,5").hits
assert(hiddenHits > 0 and hiddenHits < 12)
dark.blind = "The House"
assert(option(run(dark),"play","1,2,3,4,5").hits == 12)

-- Mark: both the unseen discard and the current dark card must be faces.
local mark = {hand={"?","KH"}, unknown={"KC","KS","2D"}, deckCount=1, unresolved=1,
    hands=1, discards=0, need=60, blind="The Mark"}
assert(run(mark).best.hits == 12)
mark.unknown[2] = "3D"
assert(select(2, game.evaluate(mark)) == "invalid_pool")
mark.blind = "The Wheel"
mark.deckCount = 2
assert(select(2, game.evaluate(mark)) == "invalid_pool")

-- D13. Try the remaining first moves before reporting a sample miss.
-- The shortlist protects the nines. Splitting them completes the straight.
local rescue = run({hand={"2H","3C","5H","6S","9C","9D"}, unknown={"4H"},
    deckCount=1, hands=1, discards=2, need=200})
assert(rescue.expanded and rescue.best.kind == "discard" and rescue.best.hits == 12)
assert(#rescue.best.slots == 1 and rescue.best.slots[1] == 5)
local miss = {hand={"?","3D","4H","6D","7S","8C"}, unknown={"9D","JH","AD"},
    deckCount=2, hands=1, discards=1, need=9999, blind="The Wheel"}
local failed = run(miss)
assert(failed.expanded and #failed.options == 124)
assert(failed.inconclusive and not failed.no_win and failed.best.hits == 0)

-- D15/D16. Reverse both enumeration and pool order and change slice size.
local function signature(decision)
    local lines = {}
    for i, move in ipairs(decision.options) do
        lines[i] = table.concat({move.kind,table.concat(move.slots,","),move.hits,move.total,move.cash},"/")
    end
    return table.concat(lines,"|")
end
miss.need, miss.hands = 90, 2
local normal = signature(run(miss))
-- A time slice may expire before its work quota. The search must resume
-- without changing the sampled deals or the ranking of any candidate.
local timed=assert(rollout.start(miss,12))
local checks=0
local function expired() checks=checks+1 return checks>1 end
assert(select(2,timed.step(4096,expired))=="pending" and checks==2)
local result,state
repeat result,state=timed.step(4096) until state~="pending"
assert(signature(result.decision)==normal)
local original = rules.each
rules.each = function(n, k, visit)
    local list = {}
    original(n,k,function(slots) list[#list+1] = slots end)
    for i = #list,1,-1 do visit(list[i]) end
end
miss.unknown = {"AD","JH","9D"}
local job = assert(rollout.start(miss, 12))
local answer, reason
repeat answer, reason = job.step(17) until reason ~= "pending"
rules.each = original
assert(normal == signature(answer.decision))
assert(miss.hand[1] == "?" and miss.unknown[1] == "AD" and miss.hands == 2)
job = assert(rollout.start(miss))
assert(select(2,job.step(1)) == "pending")
job.cancel()
assert(select(2,job.step()) == "cancelled")
print("PASS: D05, D07, D13, D15/D16, hidden draws, Mark constraints and cancellation")
