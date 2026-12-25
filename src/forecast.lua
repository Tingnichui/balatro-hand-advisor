-- Forecast workers never advance the game's random stream or use deck order.
local function rng(seed)
    return function(n) seed=(seed*16807)%2147483647;return 1+seed%n end
end
local function pool(cards)
    local t={unpack(cards)}
    table.sort(t,function(a,b) return a.sort_id<b.sort_id end)
    return t
end
local function draw(cards,k,rand)
    local p={unpack(cards)}
    local result={}
    for i=1,k do result[i]=table.remove(p,rand(#p)) end
    return result,p
end
local function scenario(live,hand,deck)
    local v=clone(live)
    v.hand=clone(live.hand)
    v.hand.cards={}
    for i,c in ipairs(hand) do
        local copy=clone(c)
        copy.T=clone(c.T)
        copy.T.x=i
        copy.highlighted=false
        if c.ability.effect=="Stone Card" and not c.vampired then
            local id=-1000-i
            copy.get_id=function()return id end
        end
        v.hand.cards[i]=copy
    end
    v.deck=clone(live.deck)
    v.deck.cards=deck
    v.GAME=clone(live.GAME)
    v.GAME.current_round=clone(live.GAME.current_round)
    return v
end
local function count(n,k)
    if k>n then return 0 end
    local r=1
    for i=1,k do r=r*(n-i+1)/i end
    return math.floor(r+0.5)
end
local function subsets(n)
    local r=0
    for i=1,5 do r=r+count(n,i) end
    return r
end
local function slice(job)
    local stop=love.timer.getTime()+0.0018
    for n=1,32 do
        local ok,val=coroutine.resume(job.co)
        if not ok then job.err=val;job.co=nil;return end
        if coroutine.status(job.co)=="dead" then job.result=val;job.co=nil;return end
        if love.timer.getTime()>=stop then break end
    end
end
local function bestPlay(v,row,options)
    local best
    for _,ids in ipairs(options) do
        local r,why=preview(v,ids,row)
        if why=="error" then error("unsupported scoring") end
        if r and (not best or better(r,best)) then best=r end
        coroutine.yield()
    end
    return best or {lo=0,hi=0,name="—"}
end
-- Keep strong base hands plus representatives of different categories.
local function options(v,full)
    local list,ranked,seen={},{},{}
    for ids in combos(#v.hand.cards) do
        if full then list[#list+1]=ids
        else
            local hand={}
            for _,i in ipairs(ids) do local c=v.hand.cards[i]
                if c.ability.effect=="Stone Card" and not c.vampired then
                    c=clone(c)
                    local id=-1000-i
                    c.get_id=function()return id end
                end
                hand[#hand+1]=c end
            local name,_,_,scoring=v.FUNCS.get_poker_hand_info(hand)
            local info=v.GAME.hands[name]
            local chips=info.chips
            for _,c in ipairs(scoring) do chips=chips+(c.base.nominal or 0)+(c.ability.bonus or 0) end
            ranked[#ranked+1]={ids=ids,name=name,value=chips*info.mult}
            if #ranked%8==0 then coroutine.yield() end
        end
    end
    table.sort(ranked,function(a,b) return a.value>b.value end)
    for i,r in ipairs(ranked) do
        if i<=6 or not seen[r.name] then list[#list+1]=r.ids;seen[r.name]=true end
    end
    return list
end
local function discardPlans(v,base,limit)
    local plans,seen={},{}
    local function keep(mark)
        local ids={}
        for i,c in ipairs(v.hand.cards) do
            if not mark[i] and not c.ability.forced_selection and #ids<limit then ids[#ids+1]=i end
        end
        local k=table.concat(ids,",")
        if #ids>0 and not seen[k] then plans[#plans+1]=ids;seen[k]=true end
    end
    local main={}
    for _,i in ipairs(base.ids) do main[i]=true end
    keep(main)
    local groups={}
    for i,c in ipairs(v.hand.cards) do
        for _,k in ipairs({c.base.suit,c.base.id}) do
            groups[k]=groups[k] or {}
            groups[k][i]=true
        end
    end
    for _,c in ipairs(v.hand.cards) do
        for _,k in ipairs({c.base.suit,c.base.id}) do
            local g=groups[k]
            local n=0
            for _ in pairs(g) do n=n+1 end
            if n>=(type(k)=="string" and 3 or 2) then keep(g) end
        end
    end
    for i,c in ipairs(v.hand.cards) do
        if not c.ability.forced_selection and not main[i] then
            local mark={}
            for j=1,#v.hand.cards do mark[j]=j~=i end
            keep(mark)
        end
    end
    keep({})
    return plans
end
local function discard(v,base,need)
    local deck=pool(v.deck.cards)
    local rescue=v.GAME.current_round.hands_left==1 and base.hi<need
    local plans=discardPlans(v,base,math.min(5,#deck))
    local best
    for _,ids in ipairs(plans) do
        local k=#ids
        local total=count(#deck,k)
        local exact=total*subsets(#v.hand.cards)<=1200
        local peak=0
        local hits,sum,worst,n,types=0,0,math.huge,0,{}
        local function trial(drawn,remaining)
            local hand={unpack(v.hand.cards)}
            for j,index in ipairs(ids) do hand[index]=drawn[j] end
            local sim=scenario(v,hand,remaining)
            local round=sim.GAME.current_round
            round.discards_left=round.discards_left-1
            round.discards_used=(round.discards_used or 0)+1
            local play=bestPlay(sim,nil,options(sim,exact))
            n=n+1
            peak=math.max(peak,play.hi)
            sum=sum+play.lo
            worst=math.min(worst,play.lo)
            if play.lo>=need then hits=hits+1 end
            types[play.name]=(types[play.name] or 0)+1
        end
        if exact then
            local chosen={}
            local function walk(start,depth)
                if depth>k then
                    local picked,left={},{}
                    for i,c in ipairs(deck) do
                        local t=chosen[i] and picked or left;t[#t+1]=c
                    end
                    trial(picked,left)
                    return
                end
                for i=start,#deck-k+depth do
                    chosen[i]=true;walk(i+1,depth+1);chosen[i]=nil
                end
            end
            walk(1,1)
        else
            local rand=rng(413)
            for i=1,24 do trial(draw(deck,k,rand)) end
        end
        local mode,m=nil,0
        for name,t in pairs(types) do if t>m then mode,m=name,t end end
        local r={ids=ids,rescue=rescue,peak=peak,rate=hits/n,mean=sum/n,worst=worst,name=mode,freq=m/n,n=n,exact=exact}
        if not best or r.rate>best.rate or (r.rate==best.rate and
            ((rescue and r.peak>best.peak) or ((not rescue or r.peak==best.peak) and (r.mean>best.mean or r.mean==best.mean and r.worst>best.worst)))) then best=r end
    end
    if best then
        best.keep={}
        local dropped={}
        for _,i in ipairs(best.ids) do dropped[i]=true end
        for i=1,#v.hand.cards do if not dropped[i] then best.keep[#best.keep+1]=i end end
        if rescue or best.rate>0 or best.mean>base.lo then return best end
    end
end
local function discardTick(live)
    if not A.active or A.pause or not A.key or A.next or not A.picks[1] or
       A.picks[1].lo>=A.need or (live.GAME.current_round.discards_left or 0)<1 or
       #live.deck.cards==0 or #live.hand.cards>12 then A.discard=nil;return end
    if not A.discard or A.discard.key~=A.key then
        local base,need=A.picks[1],A.need
        A.discard={key=A.key,co=coroutine.create(function()return discard(live,base,need)end)}
    end
    if A.discard.co and not S.job then slice(A.discard) end
end
