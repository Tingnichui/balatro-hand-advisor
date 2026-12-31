local effects=core["src.effects"]
assert(effects.preview(G,{1,2}).lo==52)
local function check(slots,score)
    local r=effects.preview(G,slots)
    assert(r.lo==score and r.hi==score,r.lo.." expected "..score)
end
local hand=G.hand.cards
local pair=G.GAME.hands.Pair
pair.level,pair.chips,pair.mult=2,25,3
check({1,2},123)
G.GAME.blind.name="The Arm"
pair.s_chips,pair.l_chips,pair.s_mult,pair.l_mult=10,15,2,1
check({1,2},52)
assert(pair.level==2 and pair.chips==25 and pair.mult==3 and pair.played==0)
G.GAME.blind.name=nil
pair.level,pair.chips,pair.mult=1,10,2
hand[1].edition={chips=50}
check({1,2},152)
hand[1].edition=nil
hand[1].seal="Red"
check({1,2},68)
hand[1].seal=nil
hand[8].ability.h_x_mult=1.5
check({1,2},78)
-- D08: steel king kept in 10/15 and 1/3 equiprobable outcomes.
local blind=G.GAME.blind
blind.name="The Hook"
local hook=effects.preview(G,{1,2})
assert(hook.cases==15 and hook.total==10*78+5*52)
G.hand.cards={hand[1],hand[2],hand[3],hand[4],hand[8]}
hook=effects.preview(G,{1,2})
assert(hook.cases==3 and hook.total==78+2*52)
assert(not blind.triggered and pair.played==0)
local green={config={center={key="j_green_joker",rarity=1}},facing="front",
    ability={mult=3,extra={hand_add=1,discard_sub=1}}}
hook=effects.preview(G,{1,2},{green})
assert(hook.lo==130 and hook.hi==156 and green.ability.mult==3,hook.lo.." "..hook.hi.." "..green.ability.mult)
G.hand.cards=hand
hand[8].ability.h_x_mult=0
-- D09: only the real game can mark a hand as used.
blind.name,blind.debuff,blind.hands="The Eye",{},{Pair=true}
check({1,2},0)
check({1},13)
assert(not blind.hands["High Card"])
blind.name,blind.only_hand="The Mouth","Pair"
check({1,2,4,5},0)
check({1,2},52)
blind.disabled=true
check({1,2,4,5},88)
local function joker(k,mult)
    return {config={center={key=k,rarity=1}},ability={mult=mult},facing="front"}
end
local j,bp=joker("j_joker",4),joker("j_blueprint",0)
local bus=joker("j_ride_the_bus",8)
bus.ability.extra=1
hand[8].debuff=true
assert(effects.preview(G,{8},{bus}).lo==50)
hand[8].debuff=false
assert(effects.preview(G,{8},{bus}).lo==15 and bus.ability.mult==8)
local disabled=joker("j_joker",4)
disabled.debuff,disabled.edition=true,{chips=50}
assert(effects.preview(G,{1,2},{disabled}).lo==52 and disabled.edition.chips==50)
G.jokers.cards={bp,j}
check({1,2},260)
check({1,2},260)
assert(G.jokers.cards[1]==bp and j.ability.mult==4 and pair.played==0)
assert(effects.preview(G,{1,2},{j,bp}).lo==156)
G.jokers.cards={}
local original=math.random
math.random=function() error("real RNG") end
hand[3].ability.effect="Stone Card"
hand[3].ability.bonus=50
check({1,2,3},152)
local even,odd=joker("j_even_steven",0),joker("j_odd_todd",0)
even.ability.extra,odd.ability.extra=4,31
assert(effects.preview(G,{1,2,3},{even}).lo==760)
assert(effects.preview(G,{1,2,3},{odd}).lo==152)
math.random=original

local market=core["src.market"]
local area={cards={1,2,3,4,5,6},config={card_limit=6}}
local neg={edition={negative=true}}
assert(not market.fits(area,j,neg) and market.fits(area,j,bp) and market.fits(area,neg))
assert(market.canRoll(18,5,0,8) and not market.canRoll(13,6,0,8))
assert(not market.canRoll(18,5,10,8))
local credit=joker("j_credit_card",0)
credit.ability.extra,credit.sell_cost=20,1
assert(market.afterSale({dollars=2,bankrupt_at=-20},credit)==3)
local g=G.GAME
g.round_resets={ante=2,blind_choices={Boss="bl_eye"},blind_tags={Big="tag_investment"}}
g.dollars,g.blind_on_deck=18,"Big"
assert(market.blind(G)=="blind" and g.dollars==18)
-- Growth and the Mouth lock belong to the simulated line only.
blind.disabled,blind.only_hand=false,nil
G.jokers.cards={green}
G.deck.cards={hand[5],hand[6]}
g.current_round.discards_left=2
local next=effects.nextHand(G,{kind="play",slots={1,2}},{hand[5],hand[6]})
assert(next.GAME.blind.only_hand=="Pair" and not blind.only_hand)
assert(next.GAME.current_round.hands_left==3 and g.current_round.hands_left==4)
assert(next.jokers.cards[1].ability.mult==4 and green.ability.mult==3)
assert(next.GAME.hands.Pair.played==1 and pair.played==0)
assert(next.GAME.hands.Flush~=g.hands.Flush)
assert(#next.deck.cards==0 and #G.deck.cards==2 and #next.hand.cards==8)
next=effects.nextHand(G,{kind="discard",slots={1}},{hand[5]})
assert(next.jokers.cards[1].ability.mult==2 and green.ability.mult==3)
assert(next.GAME.current_round.discards_left==1 and g.current_round.discards_left==2)
local ramen=joker("j_ramen",0)
ramen.ability.x_mult,ramen.ability.extra,ramen.ability.type=2,0.01,""
G.jokers.cards={ramen}
local after=effects.nextHand(G,{kind="discard",slots={1,2}},{hand[5],hand[6]})
assert(math.abs(after.jokers.cards[1].ability.x_mult-1.98)<1e-8 and ramen.ability.x_mult==2)
G.jokers.cards={}
blind.disabled=true
local evaluation=core["src.evaluate"]
-- A three-play line must consume each sampled card at most once.
do
    local advance,deck=effects.nextHand,G.deck.cards
    local draws={hand[1],hand[2],hand[3],hand[4],hand[5],hand[6],hand[7],hand[8]}
    G.deck.cards=draws
    g.current_round.hands_left,g.current_round.discards_left,blind.chips=3,0,100000
    local tails=0
    effects.nextHand=function(v,move,draw)
        if v~=G then
            tails=tails+1
            assert(#draw==#v.deck.cards and draw[1]==draws[#draws-#draw+1])
        end
        return advance(v,move,draw)
    end
    local first=effects.preview(G,{1,2})
    local second=effects.preview(G,{8})
    assert(core["src.future"].choose(G,first,second,nil,{{refill=draws}}))
    assert(tails==2 and g.chips==0 and pair.played==0)
    effects.nextHand,G.deck.cards=advance,deck
    g.current_round.hands_left,g.current_round.discards_left,blind.chips=4,2,300
end
local summit,burglar=joker("j_mystic_summit",0),joker("j_burglar",0)
summit.ability.extra={mult=15,d_remaining=0}
assert(evaluation.synergy({burglar,summit})>evaluation.synergy({burglar,joker("j_banner",0)}))
G.jokers.cards={summit}
blind.chips=10000
local tactics=core["src.tactics"]
do
    -- Use the same public book with different hidden cards and draw order.
    local function fish(reverse, drops)
        local v=setmetatable({STATE=2,STATES={BLIND_SELECT=2,SELECTING_HAND=1},
            STATE_COMPLETE=true,hand={cards={}},playing_cards=hand,jokers={cards={j}},
            deck={cards={}}},{__index=G})
        for _,c in ipairs(hand) do c.config={center={key="c_base"}} c.facing="front" end
        local observer=core["src.game"].new()
        observer.read(v)
        local a,b,c,d=hand[5],hand[6],hand[7],hand[8]
        if reverse then a,b,c,d=d,c,b,a end
        v.STATE=1
        v.hand.cards={hand[1],hand[2],hand[3],hand[4],a,b}
        v.deck.cards={c,d}
        a.facing,b.facing="back","back"
        g.current_round.discards_left=drops
        local view,token=observer.read(v)
        assert(view.hidden==2)
        local worlds=assert(observer.worlds(token,v,8))
        local move=assert(tactics.choose(v,nil,worlds))
        a.facing,b.facing="front","front"
        return move.kind..table.concat(move.slots,",")..tostring(move.score)
    end
    blind.name,blind.disabled="The Fish",false
    for _,drops in ipairs({0,2}) do assert(fish(false,drops)==fish(true,drops)) end
    blind.name,blind.disabled="The Mouth",true
end
local redraw=tactics.choose(G)
assert(redraw.kind=="discard" and #redraw.slots==1 and redraw.reason=="Mystic Summit")
for _,i in ipairs(redraw.alternative.slots) do assert(i~=redraw.slots[1]) end
blind.name,blind.disabled="The Serpent",false
local serpent=tactics.choose(G)
assert(serpent.kind=="discard" and #serpent.slots==3)
for _,i in ipairs(serpent.alternative.slots) do
    for _,slot in ipairs(serpent.slots) do assert(i~=slot) end
end
do
    local deck=G.deck.cards
    G.deck.cards={true,true,true,true,true,true,true,true}
    local banner=joker("j_banner",0)
    banner.ability.extra=25
    G.jokers.cards={summit,banner,green,ramen}
    local probe=effects.afterDiscards(G,2,6)
    assert(probe.GAME.current_round.discards_left==0 and g.current_round.discards_left==2)
    assert(probe.jokers.cards[3].ability.mult==1 and green.ability.mult==3)
    assert(math.abs(probe.jokers.cards[4].ability.x_mult-1.94)<1e-8 and ramen.ability.x_mult==2)
    local move=tactics.choose(G)
    assert(move.reason=="Mystic Summit" and #move.slots==3)
    banner.ability.extra=500
    blind.chips=1000000
    assert(tactics.choose(G).kind=="play")
    blind.name="Crimson Heart"
    banner.debuff=true
    G.jokers.cards={banner,ramen}
    local original=G.hand.cards
    G.hand.cards={hand[1],hand[2],hand[3],hand[4],hand[8]}
    assert(tactics.choose(G).kind=="play")
    g.current_round.hands_left=1
    assert(tactics.choose(G).kind=="discard")
    g.current_round.hands_left=4
    G.jokers.cards={banner}
    assert(tactics.choose(G).kind=="discard")
    G.hand.cards=original
    G.jokers.cards,G.deck.cards={summit},deck
end
blind.name,blind.disabled="The Mouth",true
blind.chips=1
assert(tactics.choose(G).kind=="play")
blind.chips=300
G.jokers.cards={}
local consume=core["src.consume"]
for _,c in ipairs(hand) do c.config={center={key="c_base"}} end
hand[8].seal="Red"
hand[8].ability.effect="Steel Card"
hand[8].config.center.key="m_steel"
local function tarot(k)
    return {config={center={key=k}},ability={set="Tarot"},can_use_consumeable=function() return true end}
end
local profile=evaluation.profile(G)
do
    local board=setmetatable({owned={j_blackboard=true}},{__index=profile})
    assert(not consume.plan(G,tarot("c_sun"),board,true))
    local moon=assert(consume.plan(G,tarot("c_moon"),board,true))
    assert(#moon.slots==3)
    for _,i in ipairs(moon.slots) do
        local suit=hand[i].base.suit
        assert(suit=="Hearts" or suit=="Diamonds")
    end
end
local death=assert(consume.plan(G,tarot("c_death"),profile,true))
assert(death.slots[2]==8 and death.slots[1]~=8)
local drop=assert(consume.plan(G,tarot("c_hanged_man"),profile,true))
for _,i in ipairs(drop.slots) do assert(i~=8) end
hand[8].facing="back"
assert(not consume.plan(G,tarot("c_death"),profile,true))
hand[8].facing="front"
local hermit=tarot("c_hermit")
G.consumeables={cards={hermit},config={card_limit=2}}
g.dollars=9
assert(not market.held(G))
g.dollars=20
assert(market.held(G).card==hermit)
G.consumeables.cards={}
local photo,chad=joker("j_photograph",0),joker("j_hanging_chad",0)
assert(evaluation.synergy({photo,chad})>evaluation.synergy({photo,j}))
assert(evaluation.cash(g,25)==30 and evaluation.cash(g,24)==28)
pair.l_chips,pair.l_mult=15,1
pair.played=10
local p=evaluation.profile(G)
assert(not evaluation.reroll({boss="bl_final_leaf",owned={},enhanced=2}))
assert(evaluation.reroll({boss="bl_final_leaf",owned={j_photograph=true},enhanced=2}))
assert(evaluation.reroll({boss="bl_final_acorn",owned={j_blueprint=true}}))
assert(not evaluation.reroll({boss="bl_final_vessel",owned={j_luchador=true}}))
do
    -- The row being priced can change the route, without changing the live row.
    local half=joker("j_half",0)
    local build=evaluation.forecast(p,{half})
    assert(build.route=="Pair" and build.backup~=build.route and p.route~="Pair")
    local scaling=evaluation.forecast(p,{green})
    local fading=evaluation.forecast(p,{joker("j_popcorn",20)})
    assert(scaling.later>scaling.now and fading.later<fading.now)
    local final=setmetatable({ante=8},{__index=p})
    local last=evaluation.forecast(final,{green})
    assert(last.now==last.later)
    local vessel=setmetatable({finish=true,beforeBoss=true,boss="bl_final_vessel",target=300000},{__index=final})
    local luchador,abstract=joker("j_luchador",0),joker("j_abstract",0)
    luchador.edition={chips=50}
    local row={abstract,luchador,green}
    local released=evaluation.forecast(vessel,row)
    assert(released.target==100000 and released.now==evaluation.forecast(vessel,{abstract,green}).now)
    assert(#row==3 and row[2]==luchador and vessel.target==300000)
    luchador.ability.eternal=true
    assert(evaluation.forecast(vessel,row).target==300000)
    assert(evaluation.reroll({boss="bl_final_acorn",owned={j_blueprint=true,j_luchador=true}}))
    -- Photograph doubles during card scoring, before ordinary joker mult.
    local function power(row) return evaluation.roster(row,p,"Pair",17) end
    local banner=joker("j_banner",0)
    assert(power({banner,summit})==math.max(power({banner}),power({summit})))
    assert(power({summit,banner,j})==math.max(power({banner,j}),power({summit,j})))
    assert(power({banner,summit,burglar})==power({summit,burglar}))
    local water=setmetatable({beforeBoss=true,boss="bl_water"},{__index=p})
    assert(evaluation.roster({banner,summit},water)==evaluation.roster({summit},water))
    local baseball=joker("j_baseball",0)
    baseball.config.center.rarity=3
    local uncommon=joker("j_cloud_9",0)
    uncommon.config.center.rarity=2
    assert(power({baseball})==power({}))
    assert(power({baseball,uncommon})==1.5*power({uncommon}))
    local mime,baron=joker("j_mime",0),joker("j_baron",0)
    local kings=setmetatable({kings=6},{__index=p})
    assert(evaluation.forecast(kings,{mime,baron}).now>evaluation.forecast(kings,{baron}).now)
    assert(evaluation.forecast(p,{photo,chad}).now>evaluation.forecast(p,{photo}).now)
    assert(math.abs((power({photo,j})-power({photo}))-(power({j})-power({})))<0.001)
    local hidden=setmetatable({facing="back"},{__index=function() error("private joker") end})
    assert(power({hidden})==power({}))
    local heart=setmetatable({inShop=true,beforeBoss=true,boss="bl_final_heart"},{__index=final})
    local function estimate(profile,row) return evaluation.forecast(profile,row).now end
    assert(estimate(heart,{j})==estimate(heart,{}))
    local copies={j,j}
    assert(estimate(heart,copies)==estimate(final,{j}))
    assert(copies[1]==j and copies[2]==j)
    assert(estimate(heart,{abstract,abstract})==estimate(final,{abstract,hidden}))
    assert(estimate(heart,{photo,chad})<estimate(final,{photo,chad}))
    local outside=setmetatable({inShop=false},{__index=heart})
    assert(estimate(outside,{j})==estimate(final,{j}))
    local main,backup,x,y=evaluation.route(heart,nil,{j,j})
    local a,b,u,v=evaluation.route(final,nil,{j})
    assert(main==a and backup==b and x==u and y==v)
end
local sly,wily=joker("j_sly",0),joker("j_wily",0)
sly.ability.type,sly.ability.t_chips="Pair",50
wily.ability.type,wily.ability.t_chips="Three of a Kind",100
assert(evaluation.roster({sly},p)>evaluation.roster({wily},p))
do
    local needle=setmetatable({beforeBoss=true,boss="bl_needle",turns=1},{__index=p})
    local acrobat=joker("j_acrobat",0)
    assert(evaluation.danger(needle))
    assert(evaluation.roster({acrobat},needle)==3*evaluation.roster({},needle))
    assert(evaluation.roster({joker("j_card_sharp",0)},needle)==evaluation.roster({},needle))
    local luchador=joker("j_luchador",0)
    luchador.can_sell_card=function() return true end
    local old=G.jokers.cards
    G.jokers.cards={luchador}
    blind.name,blind.boss,blind.disabled="The Mouth",true,false
    assert(market.release(G).card==luchador)
    luchador.debuff=true
    assert(not market.release(G))
    luchador.debuff=false
    assert(market.release(G).card==luchador)
    blind.boss,blind.disabled=nil,true
    G.jokers.cards=old
end
assert(evaluation.planet(p,"Pair")>evaluation.planet(p,"Straight"))
local sharp=joker("j_card_sharp",0)
sharp.cost,sharp.ability.set=6,"Joker"
credit.ability.set="Joker"
credit.can_sell_card=function() return true end
G.jokers={cards={credit},config={card_limit=1}}
G.shop_jokers={cards={sharp}}
g.dollars,g.bankrupt_at,g.current_round.reroll_cost=2,-20,5
assert(market.shop(G,0).kind=="leave")
g.dollars=10
assert(market.shop(G,0).kind=="sell")
G.jokers={cards={},config={card_limit=5}}
local temperance=tarot("c_temperance")
temperance.cost=3
G.shop_jokers.cards={temperance}
local buffoon={config={center={key="p_buffoon_normal_1"}},cost=4,ability={name="Buffoon Pack"}}
G.shop_booster={cards={buffoon}}
g.dollars,g.bankrupt_at=8,0
assert(market.shop(G,0).card==buffoon)
G.shop_booster.cards={}
assert(market.shop(G,0).kind=="leave")
do
    local resets=g.round_resets
    g.round_resets={ante=8,blind_states={Big="Defeated"},blind_choices={Boss="bl_final_acorn"}}
    local luchador=joker("j_luchador",0)
    luchador.ability.set,luchador.cost="Joker",5
    G.shop_jokers.cards={luchador}
    g.dollars=5
    assert(market.shop(G,0).kind=="leave")
    g.round_resets.blind_choices.Boss="bl_final_vessel"
    assert(market.shop(G,0).card==luchador)
    local essential=joker("j_joker",100)
    essential.can_sell_card=function() return true end
    essential.sell_cost,essential.ability.set=2,"Joker"
    G.jokers={cards={essential},config={card_limit=1}}
    assert(market.shop(G,0).kind=="leave")
    G.jokers={cards={},config={card_limit=5}}
    g.round_resets,g.dollars,G.shop_jokers.cards=resets,8,{}
end
-- A submitted blind cannot repeat while the game is acknowledging the request.
G.STATES={BLIND_SELECT=2,SELECTING_HAND=1,SHOP=5,ROUND_EVAL=6,MENU=7,GAME_OVER=8}
G.STATE,G.STATE_COMPLETE=2,true
G.hand={cards={},highlighted={}}
G.jokers={cards={}}
G.playing_cards={}
g.blind_on_deck="Small"
g.round_resets.blind_choices.Small="bl_small"
G.P_BLINDS={bl_small={}}
G.blind_select_opts={small={get_UIE_by_ID=function()
    return {config={button="select_blind",ref_table=G.P_BLINDS.bl_small}}
end}}
love.filesystem={append=function() return true end}
local calls=0
G.FUNCS.select_blind=function() calls=calls+1 end
local p=core["src.runtime"].install()
love.keypressed("f10")
for i=1,10 do love.update(0.2) end
assert(calls==1 and p.on and p.check)
love.update(13)
assert(calls==1 and not p.on and p.reason=="timeout blind")
love.keypressed("f10")
love.mousepressed(0,0,1)
love.update(1)
assert(not p.on and calls==1 and p.reason=="manual")
g.won=true
G.STATE=G.STATES.GAME_OVER
love.keypressed("f10")
love.update(0.1)
assert(not p.on and p.reason=="ended")
G.STATE=G.STATES.ROUND_EVAL
love.keypressed("f10")
love.update(0.1)
assert(not p.on and p.reason=="won")
print("PASS: effects, D08-D12, growth, targets, economy, timeout and takeover")
