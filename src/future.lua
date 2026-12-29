-- Compare a few legal first steps on identical, publicly sampled refills.
local rules=require("src.rules")
local effects=require("src.effects")
local eval=require("src.evaluate")
local future={}

local function draws(cards,add)
    local suits,byRank={},{}
    for i,c in ipairs(cards) do
        local s,r=c.base.suit,c.base.id
        suits[s]=suits[s] or {}
        suits[s][#suits[s]+1]=i
        byRank[r]=byRank[r] or i
    end
    local function keep(ids)
        local preserve,drop={},{}
        for _,i in ipairs(ids) do preserve[i]=true end
        for i=1,#cards do if not preserve[i] and #drop<5 then drop[#drop+1]=i end end
        if #drop>0 then add({kind="discard",slots=drop,reason="draw for hand"}) end
    end
    for _,s in ipairs({"Hearts","Clubs","Diamonds","Spades"}) do
        if suits[s] and #suits[s]==4 then keep(suits[s]) end
    end
    byRank[1]=byRank[14]
    for high=14,5,-1 do
        local ids={}
        for n=high-4,high do if byRank[n] then ids[#ids+1]=byRank[n] end end
        if #ids==4 then keep(ids) break end
    end
end

-- Cheap shape screening before evaluating the real joker effects.
local function finish(v,tick)
    local plain,top={},{}
    for i,c in ipairs(v.hand.cards) do
        local r=c.base.id
        if not r then return 0 end
        plain[i]=(({[11]="J",[12]="Q",[13]="K",[14]="A"})[r] or r)..c.base.suit:sub(1,1)
    end
    rules.plays(plain,function(move)
        local prev=top[move.name]
        if not prev or move.score>prev.score then top[move.name]=move end
    end)
    local score=0
    for _,m in pairs(top) do
        local result=effects.preview(v,m.slots,nil,tick)
        score=math.max(score,result.score)
    end
    return score
end

function future.choose(v,play,alternative,discard,worlds,tick,byName)
    local g=v.GAME
    local need,hands=g.blind.chips-g.chips,g.current_round.hands_left
    local profile=eval.profile(v)
    local options,seen={},{}
    local function add(m)
        if not m then return end
        local id=m.kind..table.concat(m.slots,",")
        if not seen[id] then options[#options+1]=m seen[id]=true end
    end
    add(play)
    if hands>1 and alternative and alternative.name~=play.name then add(alternative) end
    if hands>1 and byName then
        local focus=byName[profile.route]
        if focus and focus.score>0 then add(focus) end
    end
    if g.current_round.discards_left>0 and #v.deck.cards>0 then
        add(discard)
        if play.name=="High Card" or play.name=="Pair" then
            local low={}
            for i=math.max(1,#v.hand.cards-4),#v.hand.cards do low[#low+1]=i end
            add({kind="discard",slots=low,reason="draw for hand"})
        end
        draws(v.hand.cards,add)
    end
    if #options==1 then return play end
    local best,utility=play,-math.huge
    for _,move in ipairs(options) do
        local sum=0
        for _,w in ipairs(worlds) do
            local next=effects.nextHand(v,move,w.refill)
            local now=next.GAME.chips-g.chips
            local nextScore=now<need and next.GAME.current_round.hands_left>0 and finish(next,tick) or 0
            local total=now+nextScore
            local extra=math.max(0,next.GAME.current_round.hands_left-1)
            local repeatable=math.min(nextScore,play.score,profile.power)
            if g.blind.name=="The Eye" and not g.blind.disabled then
                repeatable=math.min(repeatable,profile.second)
            end
            local estimate=total+extra*repeatable*0.75
            sum=sum+math.min(1,estimate/need)+(total>=need and 1 or 0)
        end
        local value=sum/#worlds
        if move.kind=="discard" then
            value=value-(profile.owned.j_green_joker and 0.19 or 0.035)
            if profile.owned.j_ramen and hands>1 then value=value-0.02*#move.slots end
            if g.current_round.discards_left>=hands and play.score*hands<need then value=value+0.12 end
        elseif move~=play and move.score<play.score*0.65 then
            value=value-0.20
        end
        if value>utility then best,utility=move,value end
    end
    if best~=play then best.alternative=play end
    return best
end
return future
