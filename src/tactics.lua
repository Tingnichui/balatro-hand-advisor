local rules = require("src.rules")
local effects = require("src.effects")
local future=require("src.future")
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
    if a.lo>=need and a.growth and b.growth and a.growth~=b.growth then return a.growth>b.growth end
    if a.score~=b.score then return a.score>b.score end
    if a.hi~=b.hi then return a.hi>b.hi end
    if a.cash~=b.cash then return a.cash>b.cash end
    if a.refresh and b.refresh and a.refresh~=b.refresh then return a.refresh>b.refresh end
    return #a.slots<#b.slots
end

local function exchange(cards, best)
    local keep,slots,forced = {},{},{}
    if best.lo>0 and #best.slots==5 and best.name~="High Card" and best.name~="Pair" then
        return
    end
    if best.score>0 and best.name~="High Card" and #best.slots<5 then
        for _,i in ipairs(best.slots) do keep[i]=true end
    end
    local suits,ranks,longest={},{},0
    for i,c in ipairs(cards) do
        local s,r=c.base.suit,c.base.id
        suits[s]=(suits[s] or 0)+1
        ranks[r]=(ranks[r] or 0)+1
        longest=math.max(longest,suits[s])
        if c.ability.forced_selection then forced[#forced+1]=i else slots[#slots+1]=i end
    end
    local function value(i)
        local c=cards[i]
        if c.debuff then return -100 end
        local s,r=c.base.suit,c.base.id
        if longest==4 and suits[s]==4 then return 100+r end
        return r+suits[s]*2+(ranks[r]-1)*13+(keep[i] and 25 or 0)
            +(c.edition and 12 or 0)+(c.ability.effect=="Steel Card" and 10 or 0)
    end
    table.sort(slots,function(a,b)
        if value(a)==value(b) then return a<b end
        return value(a)<value(b)
    end)
    local count=math.min(5,math.max(1,#cards-math.max(longest, best.name=="High Card" and 3 or #best.slots)))
    while #slots>math.max(0,count-#forced) do table.remove(slots) end
    for _,i in ipairs(forced) do slots[#slots+1]=i end
    table.sort(slots)
    if #slots>0 then return {kind="discard",slots=slots,reason="improve hand",alternative=best} end
end

local function openingDraw(cards,discards)
    local draw
    rules.draws(cards,function(slots,name)
        if not draw and (name~="Three suited" or discards>=2) then
            draw={kind="discard",slots=slots,reason="draw for hand"}
        end
    end)
    return draw
end

-- Re-evaluate every step after the game confirms it. Never assume a future draw.
function tactics.choose(live, tick, worlds, sample)
    local cards, row, state = live.hand.cards,live.jokers.cards,live.GAME
    local round, need = state.current_round,state.blind.chips-state.chips
    local blind=not state.blind.disabled and state.blind.name
    local serpent=blind=="The Serpent"
    -- Turtle Bean can temporarily add five cards outside The Serpent, too.
    if #cards>16 or need<=0 or round.hands_left<1 then return nil,"outside search" end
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
    local best,second,byName=nil,nil,{}
    local cycle=not worlds and round.discards_left==0 and round.hands_left>1
        and not state.blind.boss and #live.deck.cards>=5
    local grow,avoidFace,farm
    local growth={}
    local protectDrops,summit=false,false
    for _,joker in ipairs(row) do
        -- Heart rotates after a play. Discards spent while Banner is off still cost future chips.
        if blind=="Crimson Heart" and joker.facing=="front" and joker.debuff and #row>1
            and joker.config.center.key=="j_banner" and round.hands_left>1 then
            protectDrops=true
        end
        if joker.facing~="back" and not joker.debuff then
            local k=joker.config.center.key
            if k=="j_banner" or k=="j_green_joker" then protectDrops=true end
            if k=="j_mystic_summit" then summit=true end
            if not worlds and state.round_resets.ante<8 then
                if k=="j_trousers" then growth["Two Pair"],growth["Full House"]=2,2 end
                if k=="j_supernova" then growth.Pair=1 end
                if k=="j_runner" then growth.Straight=2 end
                if k=="j_square" then growth.four=1 end
            end
        end
    end
    if not worlds and not state.blind.boss and round.hands_left>=3 and (state.round_resets.ante or 8)<7 then
        for _,j in ipairs(row) do
            local k=j.config.center.key
            if k=="j_green_joker" or k=="j_supernova" then grow=true end
            if k=="j_ride_the_bus" then grow,avoidFace=true,true end
        end
    end
    -- The Serpent refills three even after a single card. Bound hand growth.
    local minimum=serpent and math.min(3,math.max(1,#cards+3-12)) or 1
    for k=minimum,math.min(#cards,5) do
        rules.each(#cards,k,function(slots)
            for i in pairs(forced) do
                local found=false
                for _,slot in ipairs(slots) do if slot==i then found=true end end
                if not found then return end
            end
            local r = evaluate(slots)
            if r.lo>=need and r.name then
                r.growth=(growth[r.name] or 0)+(#slots==4 and growth.four or 0)
            end
            -- With no discards, use spare play slots to refresh low cards for free.
            if cycle and r.score*round.hands_left<need then
                r.refresh=0
                for _,i in ipairs(slots) do
                    local c=cards[i]
                    r.refresh=r.refresh+15-c.base.id-(c.seal and 16 or 0)-(c.edition and 16 or 0)
                end
            end
            if grow and #slots==1 and r.lo>0 and r.hi<need and
                (not avoidFace or cards[slots[1]].base.id<11 or cards[slots[1]].base.id==14)
                and (not farm or r.hi<farm.hi) then farm=r end
            if r.name and improves(r,byName[r.name],need) then byName[r.name]=r end
            if improves(r,best,need) then second,best=best,r
            elseif improves(r,second,need) then second=r end
        end)
    end
    if not best then return nil,"no legal move" end
    if worlds then
        if best.hits<#worlds and best.score*round.hands_left<need and round.discards_left>0
            and (not protectDrops or best.score==0 or round.hands_left==1)
            and #live.deck.cards>0 and not next(forced) then
            if #hidden==0 then return exchange(cards,best) or best end
            while #hidden>5 do table.remove(hidden) end
            return {kind="discard",slots=hidden,reason="reveal replacements",alternative=best}
        end
        best.alternative=second
        return best
    end
    if farm and best.lo>=need and not next(forced) then
        local remaining={}
        for _,id in ipairs(best.slots) do
            if id~=farm.slots[1] then remaining[#remaining+1]=id>farm.slots[1] and id-1 or id end
        end
        if #remaining==#best.slots then
            local follow=effects.nextHand(live,farm,{})
            local insurance=effects.preview(follow,remaining,nil,tick)
            if insurance and insurance.lo+farm.lo>=need then
                farm.reason="build growth"
                farm.alternative=best
                return farm
            end
        end
    end
    if best.lo<need and round.hands_left>1 and blind~="The Eye" then
        for _,j in ipairs(row) do
            if j.config.center.key=="j_card_sharp" and not j.debuff then
                for _,name in ipairs({"Pair","High Card"}) do
                    local line=byName[name]
                    if line and state.hands[name].played_this_round==0 and line.score>best.score*0.62
                        and line.score*(1+2.5*(round.hands_left-1))>=need and line~=best then
                        second,best=best,line
                        break
                    end
                end
            end
        end
    end
    local lock
    if blind=="The Mouth" and not state.blind.only_hand and best.lo<need then
        -- First play fixes the only scoring hand. Discount hard-to-repeat lines.
        local projected=0
        for _,name in ipairs({"Pair","High Card","Two Pair"}) do
            local candidate=byName[name]
            local repeatRate=name=="High Card" and 1 or name=="Pair" and 0.9 or 0.6
            local total=candidate and candidate.lo*(1+(round.hands_left-1)*repeatRate) or 0
            if total>=need and total>projected then
                projected,lock=total,candidate
            end
        end
        if lock and lock~=best then second,best=best,lock end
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
                if not list[i].pinned and not list[j].pinned and improves(r,winning,need) then
                    winning=r
                    action={kind="order",area=area,slots={i,j},score=r.score,reason="improve order"}
                end
            end
        end
        if action then return action end
    end
    if lock then
        lock.alternative,lock.reason=second,"repeatable hand"
        return lock
    end
    -- Activate Mystic Summit without breaking the scoring hand.
    if summit and not next(forced) and best.hi<need
        and round.discards_left>0 and #live.deck.cards>=round.discards_left and blind~="The Hook" then
        local keep={}
        for _,i in ipairs(best.slots) do keep[i]=true end
        local spare={}
        for i,c in ipairs(cards) do
            if not keep[i] and not c.seal and not c.edition and c.ability.effect~="Steel Card"
                and c.ability.effect~="Gold Card" then spare[#spare+1]=i end
        end
        local count=serpent and 3 or 1
        local activate=not protectDrops
        if protectDrops and #spare>=count and best.score*round.hands_left<need
            and #live.deck.cards>count*round.discards_left then
            -- Price Summit against Banner and Green Joker on the same visible hand.
            -- No refill bonus. Reconsider after each actual discard.
            local spent=count*round.discards_left
            local probe=effects.afterDiscards(live,round.discards_left,spent)
            probe.deck={cards={}}
            for i=1,#live.deck.cards-spent do probe.deck.cards[i]=true end
            setmetatable(probe,{__index=live})
            activate=effects.preview(probe,best.slots,nil,tick).lo>best.hi
        end
        if activate and #spare>=count then
            table.sort(spare,function(a,b)
                if cards[a].base.id==cards[b].base.id then return a<b end
                return cards[a].base.id<cards[b].base.id
            end)
            while #spare>count do table.remove(spare) end
            table.sort(spare)
            return {kind="discard",slots=spare,reason="Mystic Summit",alternative=best}
        end
    end
    if state.round_resets.ante<=2 and best.hi<need and round.discards_left>0 and not next(forced)
        and #live.deck.cards>0 and not protectDrops and best.score<math.min(200,need/round.hands_left)
        and blind~="The Mouth" and blind~="The Eye" then
        local draw=openingDraw(cards,round.discards_left)
        if draw then draw.alternative=best return draw end
    end
    if not next(forced) and not protectDrops and round.discards_left>=round.hands_left
        and best.score*round.hands_left<need*0.72 and #live.deck.cards>0 and best.name~="Straight"
        and best.name~="Flush" then
        local drop=exchange(cards,best)
        if drop then return drop end
    end
    if sample and not next(forced) and best.lo<need and best.score*round.hands_left<need*1.35
        and (not state.blind.boss or not blind or blind=="The Mouth" or blind=="The Eye"
            or blind=="The Water" or blind=="The Manacle"
            or blind=="The Wall" or blind=="Violet Vessel" or blind=="The Needle")
        and #live.deck.cards>0 and not state.modifiers.flipped_cards then
        local refills=sample()
        if refills then
            local different
            for name,candidate in pairs(byName) do
                if name~=best.name and candidate.score>0 and (not different or candidate.score>different.score
                    or (candidate.score==different.score and name<different.name)) then different=candidate end
            end
            local move=future.choose(live,best,different,exchange(cards,best),refills,tick,byName)
            if move~=best then move.reason=move.reason or "two hands" return move end
            if best.score>0 and (best.hi>=need or round.hands_left>1) then best.reason="two hands" best.alternative=second return best end
        end
    end
    if round.hands_left==1 and best.hi<need and round.discards_left>0 and #live.deck.cards>0
        and not next(forced) then
        local keep,drop={},{}
        for _,i in ipairs(best.slots) do keep[i]=true end
        for i=1,#cards do if not keep[i] and #drop<5 then drop[#drop+1]=i end end
        if #drop>0 then return {kind="discard",slots=drop,reason="last hand redraw",alternative=best} end
    end
    if best.lo<need and round.discards_left>0 and #live.deck.cards>0
        and (not protectDrops or best.score==0 or round.hands_left==1)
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
