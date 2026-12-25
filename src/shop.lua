local function interest(game,cash)
    if game.modifiers.no_interest then return 0 end
    return (game.interest_amount or 1)*math.min(math.floor(math.max(0,cash)/5),(game.interest_cap or 25)/5)
end
-- Deal the same refill sequence to each alternative. Keep hand counts local to
-- this path, including the first hand already played in the simulated round.
local function followUp(v,row,first,refill)
    if not first.ids then return 0 end
    local used,kept={},{}
    for _,i in ipairs(first.ids) do used[i]=true end
    for i,c in ipairs(v.hand.cards) do if not used[i] then kept[#kept+1]=c end end
    local deck={unpack(v.deck.cards)}
    for i=1,math.min(#first.ids,#refill) do
        local c=refill[i]
        kept[#kept+1]=c
        for j,d in ipairs(deck) do if d==c then table.remove(deck,j);break end end
    end
    if #kept==0 then return 0 end
    local nextHand=scenario(v,kept,deck)
    local g=nextHand.GAME
    g.hands=DV.SIM.deep_copy(v.GAME.hands)
    local played=g.hands[first.name]
    played.played_this_round=1
    played.played=played.played+1
    g.current_round.hands_left=g.current_round.hands_left-1
    g.current_round.hands_played=1
    g.hands_played=(g.hands_played or 0)+1
    g.chips=first.lo
    g.dollars=g.dollars+first.cash.min
    for _,c in ipairs(nextHand.hand.cards) do
        c.debuff=false
        c.ability=clone(c.ability)
        c.ability.forced_selection=nil
    end
    return bestPlay(nextHand,row,options(nextHand,#kept<=5)).lo
end
local function shopEstimate(live,offer,eligible)
    local game=live.GAME
    local cost=offer.cost or 0
    local choices={{row=live.jokers.cards,cash=game.dollars,sum=0}}
    local unsupported=handRules[keyOf(offer)]
    local used=#live.jokers.cards
    local limit=live.jokers.config.card_limit or 5
    local protected=false
    for _,joker in ipairs(live.jokers.cards) do if slot(joker)>0 then protected=true end end
    local function add(i)
        local row={unpack(live.jokers.cards)}
        local old=i and row[i]
        if old and ((eligible and not eligible(live,old)) or slot(old)>0 or old.ability.eternal or handRules[keyOf(old)]) then return end
        local cap=limit+slot(offer)
        local cash=game.dollars-cost
        if old then
            cap=cap-slot(old)
            cash=cash+(old.sell_cost or 0)
            table.remove(row,i)
        end
        if #row>=cap then return end
        if cash<0 then return end
        row[#row+1]=offer
        choices[#choices+1]={row=row,cash=cash,sold=i,sum=0,victim=old,
            used=used,limit=limit,finalUsed=#row,finalLimit=cap,protected=protected,
            lost=interest(game,game.dollars)-interest(game,cash)}
    end
    add()
    if #choices==1 then for i=1,#live.jokers.cards do add(i) end end
    if #choices==1 then return {blocked=true,protected=protected} end
    if unsupported then return {unsupported=true} end
    local cards=pool(live.playing_cards)
    local size=math.min(#cards,live.hand.config.card_limit or 8)
    if size==0 or size>12 then return {unsupported=true} end
    local rand=rng(314159)
    local two=(game.round_resets.hands or 1)>1 and #cards>size
    local most={}
    for i=1,8 do
        local hand,deck=draw(cards,size,rand)
        local refill=two and draw(deck,math.min(5,#deck),rand) or {}
        local v=scenario(live,hand,deck)
        v.GAME.blind={disabled=true,name=""}
        local cr=v.GAME.current_round
        cr.hands_left=game.round_resets.hands
        cr.discards_left=game.round_resets.discards
        cr.discards_used,cr.hands_played=0,0
        v.GAME.hands=DV.SIM.deep_copy(game.hands)
        for _,info in pairs(v.GAME.hands) do info.played_this_round=0 end
        for _,c in ipairs(v.hand.cards) do
            c.debuff=false
            c.ability=clone(c.ability)
            c.ability.forced_selection=nil
        end
        local ids=options(v,size<=5)
        for j,choice in ipairs(choices) do
            v.GAME.dollars=choice.cash
            local best=bestPlay(v,choice.row,ids)
            local second=two and followUp(v,choice.row,best,refill) or 0
            choice.sum=choice.sum+best.lo+second
            choice.second=(choice.second or 0)+second
            if j==1 then most[best.name]=(most[best.name] or 0)+1 end
        end
    end
    local result=choices[2]
    for i=3,#choices do
        local c=choices[i]
        if c.sum>result.sum or (c.sum==result.sum and c.cash>result.cash) then result=c end
    end
    local n=0
    for name,freq in pairs(most) do if freq>n then result.name=name;n=freq end end
    result.two=two
    result.secondBefore=math.floor((choices[1].second or 0)/8)
    result.secondAfter=math.floor((result.second or 0)/8)
    result.before=math.floor(choices[1].sum/8)
    result.after=math.floor(result.sum/8)
    return result
end
local function shopTick(live)
    if not A.visible or not live or not live.STATES or not live.STATES.SHOP or live.STATE~=live.STATES.SHOP
        or live.SETTINGS.paused or not live.shop_jokers then A.shop=nil;return end
    local offer
    for _,c in ipairs(live.shop_jokers.cards) do
        if c.ability.set=="Joker" and ((c.states and c.states.hover and c.states.hover.is) or
            (live.CONTROLLER and live.CONTROLLER.hovering and live.CONTROLLER.hovering.target==c)) then
            offer=c;break
        end
    end
    local now=love.timer.getTime()
    if not offer and A.shop and (UI.drag and UI.drag.name=="shop" or now<(A.shop.untilTime or 0)) then
        for _,c in ipairs(live.shop_jokers.cards) do if c==A.shop.offer then offer=c end end
    elseif offer and love.mouse then
        UI.shopGrace=now+1.5
    end
    if not offer then A.shop=nil;return end
    local key=signature(live)..tostring(live.GAME.round_resets.hands)..":"..tostring(live.hand.config.card_limit)..":"..tostring(offer)..":"..tostring(offer.cost)..":"..slot(offer)
    if not A.shop or A.shop.key~=key then
        A.shop={key=key,cost=offer.cost or 0,co=coroutine.create(function()return shopEstimate(live,offer)end)}
    end
    A.shop.offer,A.shop.untilTime=offer,UI.shopGrace
    if A.shop.co then slice(A.shop) end
end
