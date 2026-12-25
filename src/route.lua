-- Fixed-policy rollout for the current blind, never a prediction of the whole run.
local dynamic={["The Hook"]=true,["The Mouth"]=true,["The Eye"]=true,["The Arm"]=true,
 ["The Serpent"]=true,["Cerulean Bell"]=true,["Crimson Heart"]=true,["The Fish"]=true,
 ["The Wheel"]=true,["The Mark"]=true,["Amber Acorn"]=true}
local function playPath(live,first,deck,limit,need)
    local game=live.GAME
    local cr=game.current_round
    local hand=live.hand.cards
    local total,steps=0,{}
    local counts=DV.SIM.deep_copy(game.hands)
    local cash=game.dollars
    local move=first
    for step=1,limit do
        if not move or not move.ids then break end
        total=total+move.lo
        steps[step]=move.lo
        if total>=need or step==limit then break end
        local played,kept={},{}
        for _,i in ipairs(move.ids) do played[i]=true end
        for i,c in ipairs(hand) do if not played[i] then kept[#kept+1]=c end end
        for _=1,math.min(#move.ids,#deck) do kept[#kept+1]=table.remove(deck) end
        if #kept==0 then break end
        local h=counts[move.name]
        h.played=h.played+1
        h.played_this_round=h.played_this_round+1
        cash=cash+move.cash.min
        local v=scenario(live,kept,deck)
        hand=v.hand.cards
        v.GAME.hands=counts
        v.GAME.dollars=cash
        v.GAME.chips=game.chips+total
        v.GAME.hands_played=(game.hands_played or 0)+step
        v.GAME.current_round.hands_left=cr.hands_left-step
        v.GAME.current_round.hands_played=(cr.hands_played or 0)+step
        move=bestPlay(v,nil,options(v,#hand<=5))
    end
    return total,steps
end
local function runPaths(live,picks,need)
    local source=pool(live.deck.cards)
    local n=16
    local limit=math.min(8,live.GAME.current_round.hands_left)
    local rand=rng(7919)
    local paths={}
    for i,move in ipairs(picks) do
        paths[i]={ids=move.ids,hit=0,n=n,limit=limit,sum=0,steps={},uses={}}
    end
    for sample=1,n do
        local deck=draw(source,math.min(#source,5*(limit-1)),rand)
        for i,move in ipairs(picks) do
            local score,steps=playPath(live,move,{unpack(deck)},limit,need)
            local p=paths[i]
            p.sum=p.sum+score
            if score>=need then p.hit=p.hit+1 end
            for j,v in ipairs(steps) do
                p.steps[j]=(p.steps[j] or 0)+v
                p.uses[j]=(p.uses[j] or 0)+1
            end
            coroutine.yield()
        end
    end
    local top=paths[1]
    for _,p in ipairs(paths) do
        if p.hit>top.hit or (p.hit==top.hit and p.sum>top.sum) then top=p end
    end
    for i,x in ipairs(top.steps) do top.steps[i]=math.floor(x/top.uses[i]) end
    return top
end
local function routeTick(live)
    if not A.active or not A.key or A.pause or A.next or not A.picks[1] or A.failed
        or A.picks[1].lo>=A.need or (live.GAME.current_round.hands_left or 0)<2
        or #live.hand.cards>12 or #live.deck.cards>300 then A.route=nil;return end
    if not A.route or A.route.key~=A.key or A.route.need~=A.need then
        local picks,need=A.picks,A.need
        local blind=live.GAME.blind
        A.route={key=A.key,need=need}
        if not blind.disabled and dynamic[blind.name] then A.route.unsupported=true;return end
        A.route.co=coroutine.create(function()return runPaths(live,picks,need)end)
    end
    if A.route.co and not S.job and not (A.discard and A.discard.co) then slice(A.route) end
end
