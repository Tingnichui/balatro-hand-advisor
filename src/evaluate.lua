-- Public estimates used for both shopping and hand planning.
local eval={}
local function key(c) return c.config.center.key end
function eval.profile(v)
    local p={owned={},level=0,played=-1,ante=v.GAME.round_resets.ante,
        kings=0,enhanced=0,faces=0,steel=0,suits={},counts={}}
    -- Deck composition is counted only between blinds.
    if v.STATE==v.STATES.SHOP or v.STATE==v.STATES.BLIND_SELECT then
        for _,c in ipairs(v.playing_cards) do
            local rank,suit=c.base.id,c.base.suit
            if rank==13 then p.kings=p.kings+1 end
            if c.ability.effect=="Steel Card" then p.steel=p.steel+1 end
            if rank>=11 and rank<=13 then p.faces=p.faces+1 end
            if c.config.center.key~="c_base" then p.enhanced=p.enhanced+1 end
            p.suits[suit]=(p.suits[suit] or 0)+1
            p.counts[rank]=(p.counts[rank] or 0)+1
        end
    end
    for name,h in pairs(v.GAME.hands) do
        if h.played>p.played or (h.played==p.played and (h.level>p.level or
            (h.level==p.level and name<p.hand))) then
            p.played,p.level,p.hand=h.played,h.level,name
        end
    end
    for _,j in ipairs(v.jokers.cards) do
        if j.facing~="back" then p.owned[key(j)]=j end
    end
    p.boss=v.GAME.round_resets.blind_choices.Boss
    p.reserve=(v.GAME.used_vouchers.v_directors_cut and not v.GAME.round_resets.boss_rerolled) and 10 or 0

    p.hands=v.GAME.hands
    local resets=v.GAME.round_resets
    local states=resets.blind_states or {}
    local beforeBoss=states.Big=="Defeated" or states.Big=="Skipped" or v.GAME.blind_on_deck=="Boss"
    local boss=v.P_BLINDS and v.P_BLINDS[p.boss]
    local big=states.Small=="Defeated" or states.Small=="Skipped"
    local scale=beforeBoss and (boss and boss.mult or 2) or (big and 1.5 or 1)
    p.beforeBoss=beforeBoss
    p.inShop=v.STATE==v.STATES.SHOP
    p.finish=p.ante>=8 and beforeBoss
    p.target=get_blind_amount and get_blind_amount(p.ante)*scale or (v.GAME.blind and v.GAME.blind.chips or 0)
    p.normalTurns=resets.hands or 4
    p.turns=beforeBoss and p.boss=="bl_needle" and 1 or p.normalTurns
    p.cash=v.GAME.dollars
    p.skips=v.GAME.skips or 0
    p.deckSize=#(v.playing_cards or {})
    p.discards=v.GAME.round_resets.discards or 3
    p.tarots=v.GAME.consumeable_usage_total and v.GAME.consumeable_usage_total.tarot or 0
    p.row=v.jokers.cards
    p.nextTarget=get_blind_amount and get_blind_amount(math.min(8,p.ante+1)) or p.target
    p.route,p.backup,p.power,p.second=eval.route(p)
    return p
end

-- Estimate points from repeatable hands separately from high-ceiling hands.
local lines={
    {"High Card",10,1},{"Pair",17,0.95},{"Two Pair",31,0.67},
    {"Three of a Kind",23,0.44},{"Straight",39,0.36},{"Flush",36,0.53},
    {"Full House",36,0.24},{"Four of a Kind",31,0.10}
}
-- Compare the same candidate row across hands. Played counts are a weak
-- preference so a new joker or several levels can change the main hand.
local function addRoutes(p,upgrade,row,horizon,totals)
    local owned={}
    for _,j in ipairs(row) do
        if j.facing~="back" then owned[key(j)]=true end
    end
    for _,line in ipairs(lines) do
        local name,extra,chance=line[1],line[2],line[3]
        local h=p.hands[name]
        if h then
            if name=="Flush" then
                for _,n in pairs(p.suits) do chance=math.max(chance,math.min(1,n/28)) end
            elseif name=="Straight" and (owned.j_shortcut or owned.j_four_fingers) then chance=0.76
            elseif name=="Two Pair" and owned.j_trousers then chance=0.83 end
            chance=math.min(1,chance+math.min(0.15,h.played*0.015))
            local value=eval.roster(row,p,name,extra,upgrade,horizon,owned)*chance
            totals[name]=(totals[name] or 0)+value
        end
    end
end

function eval.route(p,upgrade,row,horizon)
    row=row or p.row
    local totals,count={},1
    if p.inShop and p.beforeBoss and p.boss=="bl_final_heart" and #row>0 then
        -- Both routes lose the same joker. A disabled joker still occupies its slot.
        local probe,disabled={},{facing="back"}
        for i,j in ipairs(row) do probe[i]=j end
        count=#row
        for i,j in ipairs(row) do
            probe[i]=disabled
            addRoutes(p,upgrade,probe,horizon,totals)
            probe[i]=j
        end
    else
        addRoutes(p,upgrade,row,horizon,totals)
    end
    local best,backup,score,second=nil,nil,-1,-1
    for _,line in ipairs(lines) do
        local name=line[1]
        if totals[name] then
            local value=totals[name]/count
            if value>score then
                backup,second,best,score=best,score,name,value
            elseif value>second then backup,second=name,value end
        end
    end
    return best,backup,score,second
end

function eval.forecast(p,row)
    -- Selling Luchador reduces Violet Vessel from x6 to x2. Price the row
    -- left after the sale, including its smaller Abstract/Stencil count.
    local target=p.target
    if p.finish and p.boss=="bl_final_vessel" then
        for i,j in ipairs(row) do
            if j.facing~="back" and key(j)=="j_luchador" and not j.ability.eternal then
                local retained={}
                for n,c in ipairs(row) do if n~=i then retained[#retained+1]=c end end
                row=retained
                target=target/3
                break
            end
        end
    end
    local route,backup,now,second=eval.route(p,nil,row)
    if p.beforeBoss and p.boss=="bl_eye" then now=(now+second)/2 end
    local later=now*p.turns
    if p.ante<8 then
        local nextBlind=setmetatable({beforeBoss=false,turns=p.normalTurns},{__index=p})
        local _,_,power=eval.route(nextBlind,nil,row,p.beforeBoss and 3 or 6)
        later=power*p.normalTurns
    end
    return {route=route,backup=backup,now=now*p.turns,later=later,target=target}
end

function eval.planet(p,name)
    local a,b=p.power,p.second
    local _,_,x,y=eval.route(p,name)
    local gain=(x-a+0.4*(y-b))/math.max(1,a)
    local focus=p.hand==name and 5 or 0
    if name=="Pair" then focus=focus+7 end
    if name=="Two Pair" then focus=focus+3 end
    if name=="High Card" and p.owned.j_green_joker then focus=focus+5 end
    if p.ante<=3 and name~=p.hand and name~=p.route then gain=gain*0.35 end
    if p.route==name then focus=focus+4 end
    return math.min(10,12*gain)+focus+(p.owned.j_constellation and 6 or 0)
end

function eval.card(c,p)
    local id=c.base.id
    local value=id/6
    if c.edition then value=value+4 end
    if c.seal then value=value+(c.seal=="Blue" and 7 or 4) end
    if c.ability.set=="Enhanced" then value=value+3 end
    if id==13 and p.owned.j_baron then value=value+7 end
    if p.owned.j_blackboard and (c.base.suit=="Spades" or c.base.suit=="Clubs") then value=value+2 end
    if c.ability.effect=="Steel Card" and c.seal=="Red" then value=value+5 end
    if c.ability.effect=="Steel Card" and p.owned.j_mime then value=value+5 end
    if p.owned.j_ride_the_bus and id>=11 and id<=13 then value=value-3 end
    if p.owned.j_fibonacci and (id==2 or id==3 or id==5 or id==8 or id==14) then value=value+4 end
    return value
end

function eval.cash(g,dollars)
    if g.modifiers.no_interest then return dollars end
    return dollars+math.floor(math.max(0,math.min(dollars,g.interest_cap or 25))/5)*(g.interest_amount or 1)
end
local function pair(p,a,b)
    return p[a] and p[b]
end

-- Joint bonuses vanish as soon as either component is sold.
function eval.synergy(row)
    local owned,add,mult,x={},0,0,0
    for _,c in ipairs(row) do
        if c.facing~="back" then
            owned[key(c)]=true
            local a=c.ability
            if (a.mult or 0)>0 or (a.t_mult or 0)>0 then mult=1 end
            if (a.t_chips or 0)>0 or (a.bonus or 0)>0 then add=1 end
            if (a.x_mult or 1)>1 then x=1 end
        end
    end
    local bonus=add*mult+mult*x
    if pair(owned,"j_blueprint","j_brainstorm") then bonus=bonus+3 end
    if pair(owned,"j_photograph","j_hanging_chad") then bonus=bonus+16 end
    if pair(owned,"j_photograph","j_sock_and_buskin") then bonus=bonus+7 end
    if pair(owned,"j_hanging_chad","j_ancient") then bonus=bonus+6 end
    if pair(owned,"j_flash","j_chaos") then bonus=bonus+5 end
    if pair(owned,"j_mime","j_baron") then bonus=bonus+7 end
    if pair(owned,"j_constellation","j_astronomer") then bonus=bonus+4 end
    if pair(owned,"j_hologram","j_marble") then bonus=bonus+6 end
    if pair(owned,"j_burglar","j_green_joker") then bonus=bonus+8 end
    if pair(owned,"j_burglar","j_mystic_summit") then bonus=bonus+6 end
    if pair(owned,"j_burglar","j_banner") then bonus=bonus-12 end
    if pair(owned,"j_ride_the_bus","j_pareidolia") then bonus=bonus-12 end
    return bonus
end

-- Estimate repeatable scoring across the row. Multiplication values a missing
-- source of chips or additive mult more than a third copy of an existing one.
local frequency={Pair=0.87,["Two Pair"]=0.45,["Three of a Kind"]=0.26,
    Straight=0.21,Flush=0.32,["Four of a Kind"]=0.04}
function eval.roster(row,p,name,extra,upgrade,horizon,owned)
    local h=p.hands[name or p.hand] or {}
    local chips,mult,x=(h.chips or 10)+(extra or 24),h.mult or 2,1
    if upgrade and name==upgrade then
        chips,mult=chips+(h.l_chips or 0),mult+(h.l_mult or 0)
    end
    horizon=horizon or 0
    local short=name=="Pair" or name=="High Card" or name=="Three of a Kind"
    owned=owned or {}
    local repeats=owned.j_mime and 2 or 1
    local cardMult,added=1.5^((p.steel or 0)*repeats/7),0
    local boss=p.beforeBoss and p.boss
    local uncommons,burglar=0,false
    local banner,summit=0,0
    for _,j in ipairs(row) do
        if j.facing~="back" and j.config.center.rarity==2 then uncommons=uncommons+1 end
        if j.facing~="back" and key(j)=="j_burglar" then burglar=true end
    end
    for _,j in ipairs(row) do
        local k,a="",{}
        if j.facing~="back" then k,a=key(j),j.ability end
        local plus,base,factor=0,0,math.max(1,a.x_mult or 1)
        if k=="j_banner" then
            if not burglar and boss~="bl_water" then banner=banner+25*p.discards end
        elseif k=="j_burglar" then factor=1+3/math.max(p.turns,1)
        elseif k=="j_stencil" then factor=math.max(1,6-#row)
        elseif k=="j_raised_fist" then plus=9
        elseif k=="j_walkie_talkie" then plus,base=4,10
        elseif k=="j_blue_joker" then base=math.max(0,p.deckSize-13)*2
        elseif k=="j_stuntman" then base=250
        elseif k=="j_bull" then base=math.max(0,p.cash-5)*2
        elseif k=="j_ice_cream" then base=math.max(0,a.extra.chips-5*(1+horizon))
        elseif k=="j_square" or k=="j_runner" or k=="j_castle" or k=="j_wee" then
            base=a.extra.chips+(k=="j_square" and 4 or 2)*(1+horizon)
        elseif k=="j_arrowhead" or k=="j_scary_face" or k=="j_odd_todd" then base=45
        elseif k=="j_stone" then base=(a.stone_tally or 0)*25
        elseif k=="j_abstract" then plus=3*#row
        elseif k=="j_half" then plus=short and 20 or 0
        elseif k=="j_misprint" then plus=10
        elseif k=="j_mystic_summit" then summit=summit+15
        elseif k=="j_gros_michel" then plus=15
        elseif k=="j_supernova" then plus=(h.played or 0)+1+horizon
        elseif k=="j_smiley" or k=="j_even_steven" or k=="j_fibonacci" then plus=8
        elseif k=="j_fortune_teller" then plus=p.tarots
        elseif k=="j_swashbuckler" then plus=10
        elseif k=="j_popcorn" then plus=math.max(0,(a.mult or 0)-4*math.floor(horizon/3))
        elseif k=="j_blackboard" then
            local black=(p.suits.Spades or 0)+(p.suits.Clubs or 0)
            factor=2+math.min(0.8,math.max(0,black-p.deckSize/2)*0.08)
        elseif k=="j_card_sharp" then
            factor=(p.beforeBoss and (p.boss=="bl_eye" or p.turns==1 and not burglar)) and 1 or 2
        elseif k=="j_acrobat" then factor=p.turns==1 and not burglar and 3 or 1.45
        elseif k=="j_photograph" then
            if boss~="bl_plant" then
                local triggers=1+(owned.j_hanging_chad and 2 or 0)+(owned.j_sock_and_buskin and 1 or 0)
                cardMult=cardMult*(1+0.65*(2^triggers-1))
            end
        elseif k=="j_ancient" then
            cardMult=cardMult*(short and 1.6 or 2.2)*(owned.j_hanging_chad and 1.5 or 1)
        elseif k=="j_cavendish" then factor=3
        elseif k=="j_throwback" then factor=1+0.25*p.skips
        elseif k=="j_drunkard" then factor=1.05
        elseif k=="j_ride_the_bus" or k=="j_green_joker" then plus=(a.mult or 0)+1+horizon
        elseif k=="j_trousers" then plus=(a.mult or 0)+(name=="Two Pair" and 2 or 0)+horizon*0.8
        elseif k=="j_hologram" then factor=factor+horizon*0.09
        elseif k=="j_constellation" then factor=factor+horizon*0.06
        elseif k=="j_flash" then plus=(a.mult or 0)+horizon
        elseif k=="j_baseball" then factor=1.5^uncommons
        elseif k=="j_baron" then cardMult=cardMult*(boss=="bl_plant" and 1 or 1.5^(repeats*p.kings/6))
        elseif k=="j_drivers_license" then factor=p.enhanced>=16 and 3 or 1
        else
            local rate=frequency[a.type] or 0.5
            if name then
                rate=(a.type==name or a.type=="Pair" and (name=="Two Pair" or name=="Three of a Kind"
                    or name=="Full House" or name=="Four of a Kind")) and 1 or 0
            elseif a.type==p.hand then rate=math.min(1,rate*1.5) end
            plus=(a.mult or 0)+(a.t_mult or 0)*rate
            base=(a.t_chips or 0)*rate
        end
        local e=j.facing~="back" and j.edition or {}
        chips=chips+base+(e.chips or 0)
        added=added+plus+(e.mult or 0)
        x=x*factor*(e.x_mult or 1)
    end
    -- Banner needs unused discards. Mystic Summit needs none left.
    local total=mult*cardMult+added
    return math.max(1,math.max((chips+banner)*total,chips*(total+summit))*x)
end

function eval.danger(p)
    return p.boss=="bl_final_vessel" or p.boss=="bl_final_leaf"
        or (p.boss=="bl_final_acorn" and (p.owned.j_blackboard or p.owned.j_card_sharp or p.owned.j_baseball))
        or (p.boss=="bl_plant" and (p.owned.j_baron or p.owned.j_photograph or p.owned.j_sock_and_buskin))
        or (p.boss=="bl_eye" and (p.owned.j_card_sharp or p.level>=5))
        or (p.boss=="bl_needle" and not p.owned.j_burglar)
        or (p.boss=="bl_mouth" and p.hand~="Pair" and p.hand~="High Card")
        or (p.boss=="bl_arm" and p.level>=4)
        or (p.boss=="bl_mark" and (p.owned.j_photograph or p.owned.j_smiley))
        or (p.boss=="bl_water" and (p.hand=="Straight" or p.owned.j_banner))
        or p.boss=="bl_wall"
end

-- Rerolling a manageable finisher can replace it with Violet Vessel.
-- Only spend the reserve on Leaf/Acorn when the build depends on their effects.
function eval.reroll(p)
    local row=p.owned
    if row.j_luchador and p.boss~="bl_final_acorn" then return false end
    if p.boss=="bl_final_leaf" then
        return row.j_photograph or row.j_ancient or row.j_baron or p.enhanced>=10
    end
    if p.boss=="bl_final_acorn" then
        return row.j_blueprint or row.j_brainstorm or row.j_baseball and row.j_card_sharp
    end
    return eval.danger(p)
end
return eval
