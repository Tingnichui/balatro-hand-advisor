local rules=require("src.rules")
local eval=require("src.evaluate")
local consume={}
local targets={c_magician=2,c_empress=2,c_heirophant=2,c_lovers=1,c_chariot=1,c_tower=1,
    c_devil=1,c_justice=1,c_strength=2,c_hanged_man=2,c_aura=1,c_talisman=1,
    c_deja_vu=1,c_trance=1,c_medium=1,c_death=2,c_cryptid=1}
local suits={c_star="Diamonds",c_sun="Hearts",c_moon="Clubs",c_world="Spades"}
local seals={c_deja_vu=true,c_trance=true,c_talisman=true,c_medium=true}
local gain={c_judgement=7,c_emperor=5,c_high_priestess=5,c_wheel_of_fortune=3,c_black_hole=14,
    c_fool=4,c_soul=15,c_ectoplasm=6,c_hex=10,c_ankh=10,c_wraith=7,c_immolate=8,
    c_sigil=4,c_ouija=4,c_grim=4,c_familiar=4,c_incantation=4}

local function immediate(v,c,p,pack)
    local k,g=c.config.center.key,v.GAME
    if c.ability.set=="Planet" then
        local name=c.ability.consumeable.hand_type
        if not pack and g.used_vouchers.v_observatory and p.hand==name then return 0 end
        return 1+eval.planet(p,name)
    end
    if k=="c_hermit" then
        if not pack and g.dollars<18 and #v.consumeables.cards<v.consumeables.config.card_limit then return 0 end
        return math.min(20,math.max(0,g.dollars))*0.65
    end
    if k=="c_temperance" then
        local sum=0
        for _,j in ipairs(v.jokers.cards) do
            if j.facing=="back" then return 0 end
            sum=sum+(j.sell_cost or 0)
        end
        return math.min(50,sum)*0.65
    end
    local count=#v.jokers.cards
    if k=="c_ankh" or k=="c_hex" then
        if count~=1 or v.jokers.cards[1].facing=="back" then return 0 end
    elseif k=="c_wraith" and g.dollars>4 then return 0
    elseif k=="c_ectoplasm" and (count<v.jokers.config.card_limit or v.hand.config.card_limit<8) then return 0
    elseif k=="c_sigil" or k=="c_ouija" then
        if p.hand~=(k=="c_sigil" and "Flush" or "Four of a Kind") then return 0 end
    elseif k=="c_immolate" or k=="c_grim" or k=="c_familiar" or k=="c_incantation" then
        if not pack or (k~="c_immolate" and not p.owned.j_hologram) then return 0 end
        for _,card in ipairs(v.hand.cards) do
            if card.facing=="back" or eval.card(card,p)>4 then return 0 end
        end
    end
    return gain[k] or 0
end

local function benefit(k,c,p,counts)
    local rank,worth=c.base.id,eval.card(c,p)
    if suits[k] then
        if c.base.suit==suits[k] then return 0 end
        if p.owned.j_blackboard then
            if k=="c_sun" or k=="c_star" then return 0 end
            if c.base.suit=="Hearts" or c.base.suit=="Diamonds" then return 5+rank/15 end
        end
        return (counts[suits[k]] or 0)-1+(p.hand=="Flush" and 1 or 0)+rank/15
    end
    if k=="c_hanged_man" then
        local red=c.base.suit=="Hearts" or c.base.suit=="Diamonds"
        return 2.2-worth-(counts[rank]>1 and 2 or 0)+(red and p.owned.j_blackboard and 3 or 0)
    end
    if k=="c_cryptid" then return worth*2+(p.owned.j_hologram and 5 or -5) end
    if k=="c_strength" then
        local nextRank=rank==14 and 2 or rank+1
        return (counts[nextRank] or 0)*2-counts[rank]+(nextRank==13 and p.owned.j_baron and 6 or 0)
    end
    if seals[k] then
        if c.seal then return 0 end
        return worth+(k=="c_trance" and 6 or 2)+(k=="c_deja_vu" and c.ability.effect=="Steel Card" and 6 or 0)
    end
    if k=="c_aura" then return c.edition and 0 or worth+4 end
    if c.config.center.key~="c_base" then return 0 end
    if k=="c_tower" then return p.owned.j_stone and 5-worth or 0 end
    if k=="c_chariot" or k=="c_devil" then
        return 4+14/rank+(rank==13 and p.owned.j_baron and 8 or 0)
            +(k=="c_chariot" and c.seal=="Red" and 10 or 0)
    end
    if k=="c_justice" and worth>5 then return 0 end
    if k=="c_justice" and rank>=11 and rank<=13 and p.owned.j_photograph then return worth+6 end
    return 1+worth+counts[rank]
end

function consume.plan(v,c,p,pack)
    if c.facing=="back" then return end
    local k=c.config.center.key
    local limit=targets[k] or (suits[k] and 3)
    if not limit then
        local value=immediate(v,c,p,pack)
        if value>0 and c:can_use_consumeable() then return {kind="use",card=c,reason=k,value=value} end
        return
    end
    local cards,counts=v.hand.cards,{}
    if #cards==0 or #cards>12 then return end
    for _,card in ipairs(cards) do
        if card.facing=="back" or card.ability.forced_selection then return end
        for _,attr in ipairs({card.base.id,card.base.suit}) do counts[attr]=(counts[attr] or 0)+1 end
    end
    local best
    for n=k=="c_death" and 2 or 1,math.min(limit,#cards) do
        rules.each(#cards,n,function(ids)
            local value=0
            if k=="c_death" then
                local left,right=cards[ids[1]],cards[ids[2]]
                if left.T.x>right.T.x then left,right=right,left end
                value=eval.card(right,p)-eval.card(left,p)+counts[right.base.id]-counts[left.base.id]
            else
                for _,i in ipairs(ids) do
                    local gain=benefit(k,cards[i],p,counts)
                    if gain<=0 then return end
                    value=value+gain
                end
                if suits[k] and (counts[suits[k]] or 0)+n>=5 then value=value+6 end
            end
            if value>0 and (not best or value>best.value) then
                best={kind="use",card=c,slots=ids,reason=k,value=value}
            end
        end)
    end
    return best
end

function consume.held(v)
    if #v.consumeables.cards==0 then return end
    local p,best=eval.profile(v)
    for _,c in ipairs(v.consumeables.cards) do
        local a=consume.plan(v,c,p,false)
        if a and (not best or a.value>best.value) then best=a end
    end
    return best
end
return consume
