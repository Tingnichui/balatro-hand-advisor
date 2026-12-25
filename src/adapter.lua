-- G and DV are private upvalues shared only by this bundle and its simulator.
local A = {visible=true, protect=true, picks={}, page=0}
-- Vanilla stores Negative as a boolean, not as a numeric slot count.
local function slot(c)
    local e=c and c.edition
    if not e then return 0 end
    if e.negative or e.type=="negative" then return 1 end
    return tonumber(e.card_limit) or 0
end
local function clone(t)
    local out={}
    for k,v in pairs(t) do out[k]=v end
    return setmetatable(out,getmetatable(t))
end

-- All simulator writes already land in private copies. Avoid copying them twice.
DV.SIM.manage_state=function() end
local function score(live, ids, row, ordered)
    local game=live.GAME
    local blind=game.blind
    if not blind.disabled and blind.name=="The Hook" then return nil,"hook" end
    G=clone(live)
    if row then
        G.jokers=clone(live.jokers)
        G.jokers.cards=row
        if live.jokers.config then
            G.jokers.config=clone(live.jokers.config)
            local limit=G.jokers.config.card_limit or 5
            for _,j in ipairs(live.jokers.cards) do limit=limit-slot(j) end
            for _,j in ipairs(row) do limit=limit+slot(j) end
            G.jokers.config.card_limit=limit
        end
    end
    G.GAME=clone(game)
    G.hand=clone(live.hand)
    G.GAME.blind=clone(blind)
    G.GAME.hands=DV.SIM.deep_copy(game.hands)
    G.GAME.pseudorandom=clone(game.pseudorandom)
    G.GAME.current_round=clone(game.current_round)
    G.hand.highlighted={}
    G.hand.cards={}
    local use={}
    for _,i in ipairs(ids) do use[i]=true end
    for i,card in ipairs(live.hand.cards) do
        if card.ability.forced_selection and not use[i] then return nil,"forced" end
        local c=clone(card)
        -- Vanilla calls math.random for stone IDs. Use a distinct negative ID instead.
        if card.ability.effect=="Stone Card" and not card.vampired then
            local id=-1000-i
            c.get_id=function() return id end
        end
        c.highlighted=use[i] or false
        G.hand.cards[i]=c
        if use[i] then table.insert(G.hand.highlighted,c) end
    end
    if ordered then
        for position,i in ipairs(ids) do
            local c=G.hand.cards[i]
            c.T=clone(c.T)
            c.T.x=position
            G.hand.highlighted[position]=c
        end
    end
    local result=DV.SIM.run()
    if result.score.max<=0 then return nil,"blocked" end
    return {ids=ids, name=DV.SIM.env.scoring_name, lo=result.score.min,
            hi=result.score.max, cash=result.dollars}
end

local function preview(live, ids, row, ordered)
    local ok,r,why=pcall(score,live,ids,row,ordered)
    G=nil
    if not ok then
        if A.lastError~=r then print("[Hand Advisor]",r) end
        A.lastError=r
        return nil,"error"
    end
    return r,why
end
