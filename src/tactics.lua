local rules = require("src.rules")
local effects = require("src.effects")
local tactics = {}

local function swap(list, a, b)
    local next = {}
    for i,c in ipairs(list) do next[i]=c end
    next[a],next[b] = list[b],list[a]
    return next
end

local function improves(a,b,need)
    if not b then return true end
    if a.hits and a.hits~=b.hits then return a.hits>b.hits end
    if (a.lo>=need) ~= (b.lo>=need) then return a.lo>=need end
    if a.lo>=need and a.cash~=b.cash then return a.cash>b.cash end
    if a.score~=b.score then return a.score>b.score end
    if a.hi~=b.hi then return a.hi>b.hi end
    if a.cash~=b.cash then return a.cash>b.cash end
    return #a.slots<#b.slots
end

local function exchange(cards, best)
    local keep,slots = {},{}
    if best.lo>0 and #best.slots==5 and best.name~="High Card" and best.name~="Pair" then
        return
    end
    if best.score>0 and best.name~="High Card" and #best.slots<5 then
        for _,i in ipairs(best.slots) do keep[i]=true end
    end
    local suits, longest = {}, 0
    for _,c in ipairs(cards) do
        local suit = c.base.suit
        suits[suit]=(suits[suit] or 0)+1
        longest=math.max(longest,suits[suit])
    end
    for i,c in ipairs(cards) do
        if longest==4 and suits[c.base.suit]==4 then keep[i]=true end
        if not keep[i] and not c.ability.forced_selection and #slots<5 then
            slots[#slots+1]=i
        end
    end
    if #slots>0 then return {kind="discard",slots=slots,reason="improve hand",alternative=best} end
end

-- Re-evaluate every step after the game confirms it. Never assume a future draw.
function tactics.choose(live, tick, worlds)
    local cards, row, state = live.hand.cards,live.jokers.cards,live.GAME
    local round, need = state.current_round,state.blind.chips-state.chips
    if #cards>12 or need<=0 or round.hands_left<1 then return nil,"outside search" end
    for _,j in ipairs(row) do if not worlds and j.facing=="back" then return nil,"hidden jokers" end end
    local forced, hidden = {}, {}
    for i,c in ipairs(cards) do
        if c.facing=="back" then hidden[#hidden+1]=i
        elseif c.ability.forced_selection then forced[i]=true end
    end
    if #hidden>0 and not worlds then return nil,"unknown deck composition" end
    local function evaluate(slots)
        if not worlds then return assert(effects.preview(live,slots,row,tick)) end
        local result={kind="play",slots=slots,hits=0,cases=#worlds,score=0,cash=0,
            lo=math.huge,hi=0,reason="sampled effects"}
        for _,world in ipairs(worlds) do
            local r=assert(effects.preview(world,slots,world.jokers.cards,tick))
            result.lo,result.hi=math.min(result.lo,r.lo),math.max(result.hi,r.hi)
            result.score,result.cash=result.score+r.score/#worlds,result.cash+r.cash/#worlds
            if r.lo>=need then result.hits=result.hits+1 end
        end
        return result
    end
    local best, second
    for k=1,math.min(#cards,5) do
        rules.each(#cards,k,function(slots)
            for i in pairs(forced) do
                local found=false
                for _,slot in ipairs(slots) do if slot==i then found=true end end
                if not found then return end
            end
            local r = evaluate(slots)
            if improves(r,best,need) then second,best=best,r
            elseif improves(r,second,need) then second=r end
        end)
    end
    if not best then return nil,"no legal move" end
    if worlds then
        if best.hits<#worlds and best.score*round.hands_left<need and round.discards_left>0
            and #live.deck.cards>0 and not next(forced) then
            if #hidden==0 then return exchange(cards,best) or best end
            while #hidden>5 do table.remove(hidden) end
            return {kind="discard",slots=hidden,reason="reveal replacements",alternative=best}
        end
        best.alternative=second
        return best
    end
    -- Ordering only matters if the score or retained income actually improves.
    for _,area in ipairs({"jokers","hand"}) do
        local list = area=="hand" and cards or row
        local winning, action = best
        for i=1,#list-1 do
            for j=i+1,#list do
                local probe,order = live,row
                local slots = best.slots
                if area=="jokers" then order=swap(row,i,j)
                else
                    probe=setmetatable({hand={cards=swap(cards,i,j)}},{__index=live})
                    slots={}
                    for n,s in ipairs(best.slots) do slots[n]=s==i and j or s==j and i or s end
                    table.sort(slots)
                end
                local r = assert(effects.preview(probe,slots,order,tick))
                if improves(r,winning,need) then
                    winning=r
                    action={kind="order",area=area,slots={i,j},score=r.score,reason="improve order"}
                end
            end
        end
        if action then return action end
    end
    if best.lo<need and round.discards_left>0 and #live.deck.cards>0
        and (best.score*round.hands_left<need or best.score==0) then
        local discard=exchange(cards,best)
        if discard then return discard end
    end
    if best.hi==0 and #live.deck.cards>0 and round.hands_left>1 and not next(forced) then
        local cycle=exchange(cards,best)
        if cycle then
            cycle.kind,cycle.reason="play","cycle blocked cards"
            return cycle
        end
    end
    best.alternative=second
    best.reason=best.lo>=need and "clear now" or "best visible score"
    return best
end
return tactics
