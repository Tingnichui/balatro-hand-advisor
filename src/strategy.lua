local planets={Pair={"水星","Mercury"},Flush={"木星","Jupiter"},Straight={"土星","Saturn"},
 ["High Card"]={"冥王星","Pluto"},["Two Pair"]={"天王星","Uranus"},["Three of a Kind"]={"金星","Venus"},
 ["Full House"]={"地球","Earth"},["Four of a Kind"]={"火星","Mars"},["Straight Flush"]={"海王星","Neptune"},
 ["Five of a Kind"]={"X 星","Planet X"},["Flush Five"]={"阋神星","Eris"},["Flush House"]={"谷神星","Ceres"}}
local suitNames={Hearts="红桃",Diamonds="方片",Clubs="梅花",Spades="黑桃"}
local function profile(live)
    local g=live.GAME
    if not g or not g.hands or not live.playing_cards or #live.playing_cards==0 then return end
    local p={suits={},ranks={},hands={},n=#live.playing_cards,links={},enhanced=0,
        boosts=0,owned={},fuel=0,early=((g.round_resets or {}).ante or 1)<=2}
    local support={j_half={"Pair","High Card","Three of a Kind"},j_trousers={"Two Pair","Full House"},
        j_shortcut={"Straight"},j_runner={"Straight"},j_four_fingers={"Flush","Straight"},
        j_smeared={"Flush"},j_baron={"High Card","Pair"},j_blackboard={"High Card","Pair"}}
    local function add(t,k,v) if k then t[k]=(t[k] or 0)+v end end
    for _,c in ipairs(live.playing_cards) do
        if c.ability.set=="Enhanced" then p.enhanced=p.enhanced+1 end
        if c.ability.effect~="Stone Card" then
            add(p.suits,c.base.suit,1);add(p.ranks,c.base.id,1)
        end
    end
    local suitBias={}
    for _,j in ipairs(items(live.jokers)) do
        local ab=j.ability
        local k=keyOf(j)
        p.owned[k]=true
        if not j.debuff then
            add(p.links,ab.type,1)
            for _,name in ipairs(support[k] or {}) do add(p.links,name,1) end
            if (ab.mult or 0)>0 or (ab.t_mult or 0)>0 or (ab.t_chips or 0)>0 or (ab.x_mult or 1)>1 or
                k=="j_blue_joker" or k=="j_misprint" or k=="j_half" or k=="j_banner" or k=="j_fibonacci"
                or k=="j_popcorn" or k=="j_ice_cream" or k=="j_gros_michel" or k=="j_joker"
                or (j.edition and not j.edition.negative) then p.boosts=p.boosts+1 end
        end
        if type(ab.extra)=="table" then add(suitBias,ab.extra.suit,1) end
    end
    for _,suit in ipairs({"Hearts","Spades","Clubs","Diamonds"}) do
        local v=(p.suits[suit] or 0)+5*(suitBias[suit] or 0)
        if v>(p.weight or -1) then p.suit,p.weight=suit,v end
    end
    for _,c in ipairs(items(live.consumeables)) do
        if (c.config.center.config or {}).mod_conv then p.fuel=p.fuel+1 end
    end
    local distinct,dupes=0,0
    for i=2,14 do
        local n=p.ranks[i] or 0
        if n>0 then distinct=distinct+1 end
        if n>=2 then dupes=dupes+n end
        if n>=(p.max or 0) then p.rank,p.max=i,n end
    end
    local density=p.max/p.n
    local base={Pair=5*dupes/p.n,["High Card"]=2,["Two Pair"]=3*dupes/p.n,
        ["Three of a Kind"]=28*density,["Four of a Kind"]=19*density,
        ["Full House"]=21*density,Straight=distinct/5,Flush=math.max(0,34*p.weight/p.n-6)}
    for name,h in pairs(g.hands) do
        if planets[name] and (base[name] or (h.played or 0)>0) then
            local links=p.links[name] or 0
            local score=(base[name] or 0)+math.sqrt(math.min(25,h.played or 0))*(p.early and 1 or 2)+math.sqrt((h.level or 1)-1)*5+links*7
            p.hands[#p.hands+1]={name=name,score=score,level=h.level or 1,plays=h.played or 0,links=links}
        end
    end
    table.sort(p.hands,function(a,b) if a.score==b.score then return a.name<b.name end return a.score>b.score end)
    if not p.hands[1] then return end
    p.main=p.hands[1].name
    local top=p.hands[1]
    p.flexible=(top.links==0 and top.level<=1 and top.plays<5) or
        (p.hands[2] and top.score-p.hands[2].score<2) or false
    p.flush=p.main:find("Flush")~=nil and not p.flexible
    p.fragile=p.early and p.boosts==0
    return p
end
local function conversion(live,c,p)
    if not p or not c then return end
    local k=keyOf(c)
    local cfg=c.config.center.config or {}
    local row=items(live.hand)
    if #row==0 then return end
    local strong,weak={},{}
    for i,card in ipairs(row) do
        if card.facing=="back" and A.protect then return L("暗牌保护：不推荐目标","Hidden cards: targets unavailable") end
        local id=card.base.id or 0
        local special=card.edition or card.seal or (card.ability.set=="Enhanced") or (card.ability.perma_bonus or 0)>0
        local value=(card.base.nominal or 0)+(p.ranks[id] or 0)*2+
            ((p.flush and card.base.suit==p.suit) and 18 or 0)+(special and 30 or 0)
        local v={i=i,value=value,c=card}
        if not special then weak[#weak+1]=v end
        strong[#strong+1]=v
    end
    local function less(a,b) if a.value==b.value then return a.i<b.i end return a.value<b.value end
    table.sort(weak,less);table.sort(strong,function(a,b)return less(b,a) end)
    if k=="c_death" then
        local dest,src=weak[1],strong[1]
        if not dest or not src or src.value<=dest.value then return L("暂无明显复制收益","No clear copy gain") end
        return L("死神：左放 #","Death: put left #")..dest.i..L("，右放 #"," and right #")..src.i
    end
    local list,limit,label={},cfg.max_highlighted or 1,nil
    local function collect(t,pred)
        for _,v in ipairs(t) do if #list<limit and pred(v.c) then list[#list+1]=v.i end end
    end
    if k=="c_hanged_man" then
        label=L("考虑移除","Remove")
        collect(weak,function(x)return not (p.flush and x.base.suit==p.suit) and (p.main~="Straight" or (p.ranks[x.base.id] or 0)>1) end)
    elseif k=="c_strength" then
        label=L("升点补同点牌","Rank up for matches")
        collect(weak,function(x)
            local id=x.base.id
            return id and (p.ranks[id==14 and 2 or id+1] or 0)>(p.ranks[id] or 0)
        end)
    elseif cfg.suit_conv then
        label=L("改花色","Change suit")
        collect(weak,function(x)return x.base.suit~=cfg.suit_conv and not (p.flush and x.base.suit==p.suit) end)
    elseif k=="c_cryptid" then label=L("复制","Duplicate");list={strong[1].i}
    elseif k=="c_aura" then label=L("加版本","Edition");collect(strong,function(x)return not x.edition end)
    elseif ({c_medium=true,c_talisman=true,c_deja_vu=true,c_trance=true})[k] then
        label=L("加蜡封","Seal")
        collect(k=="c_medium" and weak or strong,function(x)return not x.seal end)
    elseif cfg.mod_conv then
        label=L("增强目标","Enhance")
        local hold=k=="c_chariot" or k=="c_devil" or k=="c_tower"
        collect(hold and weak or strong,function(x)return x.ability.set~="Enhanced" end)
    else return end
    if #list==0 then return L("暂不建议改牌","No clear target") end
    return label..L(" · 手牌位 "," · hand #")..table.concat(list," "),list
end
local function strategyText(live)
    local p=live and profile(live)
    if not p then return {L("进入一局游戏后查看分析","Start a run to analyze your deck")} end
    local out={(p.flexible and L("观察期 · 候选 ","Flexible · ") or L("主攻 ","Focus: "))..handWord(p.main)..L("   优先星球：","    Planet: ")..L(unpack(planets[p.main]))}
    for i=1,math.min(3,#p.hands) do
        local h=p.hands[i]
        out[#out+1]=i..". "..handWord(h.name).."  Lv."..h.level..L("   已打 ","   Plays ")..h.plays..L("   牌型联动 ","   Synergies ")..h.links
    end
    out[#out+1]=L("偏好花色 ","Suit: ")..L(suitNames[p.suit],p.suit).."  "..(p.suits[p.suit] or 0).."/"..p.n..
        L("    高密度点数 ","   Common rank ")..(({[11]="J",[12]="Q",[13]="K",[14]="A"})[p.rank] or p.rank).." ×"..p.max
    out[#out+1]=p.flush and L("优先转成目标花色，保留高价值增强牌","Convert toward that suit; keep enhanced cards") or
        p.main=="Straight" and L("保留连续点数，减少断档","Keep consecutive ranks") or
        L("集中常见点数，优先复制带加成的牌","Concentrate ranks and duplicate strong cards")
    out[#out+1]=p.fragile and L("缺少直接得分，先补筹码或倍率","Prioritize immediate chips or mult") or
        L("增强牌 ","Enhanced ")..p.enhanced..L(" · 可用增强来源 "," · Enhancers ")..p.fuel
    out[#out+1]=L("按牌组、牌型等级和使用记录排序，非胜率","Based on deck, levels and usage. Not win odds.")
    return out
end
