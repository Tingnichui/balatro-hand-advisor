-- Loaded only by the isolated seed runner. Never pass a decision to the pilot.
local game = require("src.game")
local observer = game.new()
local pending, last
local function record(...)
    local fields = {...}
    for i, value in ipairs(fields) do fields[i] = tostring(value) end
    assert(love.filesystem.append("observer.tsv", table.concat(fields, "\t") .. "\n"))
end

local function observe()
    local view, revision = observer.read(G)
    if view and revision ~= last then
        last = revision
        local result, reason = game.evaluate(view)
        if not result then
            record("skip", reason)
        else
            record("preview", result.bestScore, result.skipped or result.scope)
            if result.decision then
                local best = result.decision.best
                record("decision", best.kind, table.concat(best.slots, ","), best.hits, best.cases)
            end
        end
    end
    return view
end

local audit = BHA_audit
BHA_audit = function(phase, actual)
    if phase == "start" then
        local view = observe()
        pending = view and game.selectedScore(view)
    elseif phase == "end" then
        if pending then record("score", pending, actual) end
        pending = nil
    end
    return audit(phase, actual)
end

return observe
