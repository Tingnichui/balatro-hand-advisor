-- Generate combinations lazily. Equal ranks still correspond to distinct cards.
local function combos(n)
    return coroutine.wrap(function()
        local ids={}
        local function add(start)
            for i=start,n do
                ids[#ids+1]=i
                coroutine.yield({unpack(ids)})
                if #ids<5 then add(i+1) end
                ids[#ids]=nil
            end
        end
        add(1)
    end)
end
local function better(a,b)
    if a.lo~=b.lo then return a.lo>b.lo end
    if a.hi~=b.hi then return a.hi>b.hi end
    if #a.ids~=#b.ids then return #a.ids<#b.ids end
    return table.concat(a.ids,",")<table.concat(b.ids,",")
end
local function step(live)
    local stop=love.timer.getTime()+0.002
    for _=1,12 do
        local ids=A.next()
        if not ids then A.next=nil; break end
        A.done=A.done+1
        local r,why=preview(live,ids)
        if why=="error" then A.failed=true end
        if r then
            table.insert(A.picks,r)
            table.sort(A.picks,better)
            A.picks[4]=nil
        end
        if love.timer.getTime()>=stop then break end
    end
end

local function signature(live)
    local t={}
    local function put(x) t[#t+1]=tostring(x) end
    local function fields(x,depth)
        if type(x)~="table" or depth==0 then put(x);return end
        for k,v in pairs(x) do put(k);fields(v,depth-1) end
    end
    local g=live.GAME
    put(live.jokers.config and live.jokers.config.card_limit)
    put(g.blind);put(g.blind.name);put(g.blind.chips);put(g.blind.disabled);put(g.chips);put(g.dollars)
    fields(g.hands,2);fields(g.current_round,2);fields(g.probabilities,1)
    put(#live.playing_cards);put(#live.deck.cards)
    for _,area in ipairs({live.hand,live.jokers,live.consumeables}) do
        for _,c in ipairs(area.cards) do
            put(c);put(c.sell_cost);put(c.config and c.config.center and c.config.center.key);put(c.facing);put(c.debuff);put(c.seal);if c.base then put(c.base.id);put(c.base.suit) end
            fields(c.ability,2);fields(c.edition,1)
        end
    end
    return table.concat(t,"|")
end

local function update(live)
    A.active=false
    if not A.visible or not live or not live.STATES or live.STATE~=live.STATES.SELECTING_HAND
       or not live.hand or not live.GAME.blind or live.SETTINGS.paused
       or #live.hand.cards==0 then A.key=nil;return end
    local ids={}
    local hidden=false
    for i,c in ipairs(live.hand.cards) do
        if c.facing=="back" then hidden=true end
        if c.highlighted then ids[#ids+1]=i end
        if i>1 and c.T.x<live.hand.cards[i-1].T.x then A.key=nil;return end
    end
    for _,c in ipairs(live.jokers.cards) do
        if c.facing=="back" then hidden=true end
    end
    local key=signature(live)
    if key~=A.key then
        A.key=key
        A.page,A.picks,A.done,A.failed,A.selected=0,{},0,false,nil
        A.next,A.pause=nil,nil
        if hidden and A.protect then A.pause="hidden"
        elseif live.GAME.blind.name=="The Hook" and not live.GAME.blind.disabled then A.pause="hook"
        else A.next=combos(#live.hand.cards) end
    end
    local selected=table.concat(ids,",")
    if A.selected~=selected then
        A.selected,A.current,A.why=selected,nil,nil
        if #ids>0 and not A.pause then A.current,A.why=preview(live,ids) end
    end
    if A.next then step(live) end
    A.need=math.max(0,live.GAME.blind.chips-live.GAME.chips)
    A.active=true
end
