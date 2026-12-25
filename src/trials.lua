-- Paired trials. Only the top of a sampled pile is dealt to a hypothetical hand.
local function rollout(v,pile,limit,need,action,discards)
    local sim=scenario(v,v.hand.cards,pile)
    local g=sim.GAME
    g.hands=DV.SIM.deep_copy(g.hands)
    local cr=g.current_round
    local sum,used,steps=0,0,{}
    local function refill(ids)
        local gone,keep={},{}
        for _,i in ipairs(ids) do gone[i]=true end
        for i,c in ipairs(sim.hand.cards) do if not gone[i] then keep[#keep+1]=c end end
        for i=1,math.min(#pile,#ids) do keep[#keep+1]=table.remove(pile) end
        sim.hand.cards=keep
    end
    while used<limit and #sim.hand.cards>0 do
        local move=action or bestPlay(sim,nil,options(sim,#sim.hand.cards<=5))
        local drop=move.drop
        if not move.ids then break end
        if not action and discards>0 and #pile>0 and move.lo*math.max(1,limit-used)<need-sum then
            local ids=discardPlans(sim,move,math.min(5,#pile))[1]
            if ids then drop=true;move={ids=ids} end
        end
        action=nil
        if drop then
            if discards<=0 then break end
            discards=discards-1
            cr.discards_left=cr.discards_left-1
            cr.discards_used=(cr.discards_used or 0)+1
        else
            used=used+1
            sum=sum+move.lo
            steps[used]=move.lo
            if sum>=need or used==limit then break end
            local h=g.hands[move.name]
            h.played=(h.played or 0)+1
            h.played_this_round=(h.played_this_round or 0)+1
            g.dollars=g.dollars+move.cash.min
            g.chips=g.chips+move.lo
            g.hands_played=(g.hands_played or 0)+1
            cr.hands_left=cr.hands_left-1
            cr.hands_played=(cr.hands_played or 0)+1
        end
        refill(move.ids)
    end
    return sum,steps,used
end

local function project(v,k,goal)
    local r=v.GAME.round_resets
    local faces=false
    for _,j in ipairs(items(v.jokers)) do
        if keyOf(j)=="j_chicot" and not j.debuff then k="disabled" end
        if keyOf(j)=="j_pareidolia" then faces=true end
    end
    local size=math.min(#v.playing_cards,v.hand.config.card_limit or 8)-(k=="bl_manacle" and 1 or 0)
    if size<1 or size>12 then return end
    local hands=k=="bl_needle" and 1 or math.min(8,r.hands or 4)
    local drops=k=="bl_water" and 0 or r.discards or 0
    local deck=pool(v.playing_cards)
    for i,c in ipairs(deck) do
        local copy=clone(c)
        copy.ability=clone(c.ability)
        copy.ability.forced_selection=nil
        copy.debuff=not not affected(c,k,faces)
        deck[i]=copy
    end
    local random=rng(5281)
    local hit,total,n=0,0,12
    for trial=1,n do
        local hand,remaining=draw(deck,size,random)
        local pile=draw(remaining,#remaining,random)
        local sim=scenario(v,hand,pile)
        local g=sim.GAME
        g.blind={name="",disabled=true,chips=goal}
        g.hands=DV.SIM.deep_copy(g.hands)
        for _,h in pairs(g.hands) do h.played_this_round=0 end
        g.chips=0
        local cr=g.current_round
        cr.hands_left,cr.discards_left,cr.hands_played,cr.discards_used=hands,drops,0,0
        local score=rollout(sim,pile,hands,goal,nil,math.min(2,drops))
        if score>=goal then hit=hit+1 end
        total=total+score
        coroutine.yield()
    end
    return {hit=hit,n=n,mean=math.floor(total/n),size=size}
end
function market.watch(v)
    if not v or not v.STATES or v.STATE~=v.STATES.SHOP or not v.shop or not v.shop_jokers or
        not A.visible or v.SETTINGS.paused or not v.playing_cards or #v.playing_cards<8 then
        market.job=nil;return
    end
    local _,goal,_,k=market.risk(v)
    if goal<=0 then market.job=nil;return end
    local fingerprint={}
    for _,c in ipairs(v.playing_cards) do
        fingerprint[#fingerprint+1]=tostring(c.sort_id)..tostring(c.base.id)..tostring(c.base.suit)..
            tostring(c.ability.effect)..tostring(c.seal)..tostring(c.edition)..tostring(c.ability.perma_bonus)
    end
    local key=signature(v)..tostring(k)..":"..goal..":"..v.hand.config.card_limit..
        ":"..tostring(v.GAME.round_resets.hands)..":"..tostring(v.GAME.round_resets.discards)..table.concat(fingerprint,";")
    if not market.job or market.job.key~=key then
        market.job={key=key,co=coroutine.create(function()return project(v,k,goal)end)}
    end
    if market.job.co then slice(market.job) end
end
local function runPaths(live,picks,need)
    local source=pool(live.deck.cards)
    local cr=live.GAME.current_round
    local drops=math.min(2,cr.discards_left or 0)
    local limit=math.min(8,cr.hands_left)
    local n=#source==0 and 16 or 10
    local rand=rng(7919)
    local paths,seen={},{}
    local function add(move,i)
        local key=(move.drop and "d" or "p")..table.concat(move.ids,",")
        if seen[key] then return end
        seen[key]=true
        paths[#paths+1]={move=move,index=i,drop=move.drop,ids=move.ids,hit=0,n=n,limit=limit,sum=0,
            steps={},uses={},worst=math.huge,cost=0}
    end
    for i,move in ipairs(picks) do add(move,i) end
    if drops>0 and #source>0 then
        local d=A.discard and A.discard.result
        if d then add({ids=d.ids,drop=true}) end
        local plans=discardPlans(live,picks[1],math.min(5,#source))
        for i=1,math.min(3,#plans) do add({ids=plans[i],drop=true}) end
    end
    for sample=1,n do
        local deck=draw(source,#source,rand)
        for _,p in ipairs(paths) do
            local score,steps,used=rollout(live,{unpack(deck)},limit,need,p.move,drops)
            p.sum=p.sum+score
            p.worst=math.min(p.worst,score)
            p.cost=p.cost+used
            if score>=need then p.hit=p.hit+1 end
            for j,x in ipairs(steps) do
                p.steps[j]=(p.steps[j] or 0)+x
                p.uses[j]=(p.uses[j] or 0)+1
            end
            coroutine.yield()
        end
    end
    local top=paths[1]
    local trace={}
    for _,p in ipairs(paths) do
        p.value=p.hit*1000+math.min(1,p.worst/need)*80-p.cost
        if p.hit==0 then p.value=p.value+math.min(1,p.sum/(need*n))*100 end
        if p.value>top.value then top=p end
        trace[#trace+1]=(p.drop and "D" or "P")..table.concat(p.ids,",").."="..p.hit.."/"..n..",low="..p.worst
    end
    top.trace=table.concat(trace,";")
    for i,x in ipairs(top.steps) do top.steps[i]=math.floor(x/top.uses[i]) end
    return top
end
