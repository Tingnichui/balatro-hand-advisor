-- Advice is read-only. Priority is an ordinal heuristic, never a success probability.
local function L(zh,en) if UI.lang=="en" or UI.noChinese then return en end return zh end
local function items(area) return area and area.cards or {} end
local function hovering(live,c)
    return (c.states and c.states.hover and c.states.hover.is) or
      (live.CONTROLLER and live.CONTROLLER.hovering and live.CONTROLLER.hovering.target==c)
end
local function localized(c)
    local center=c.config.center
    local ok,result=pcall(function() return localize{type="name_text",set=center.set,key=center.key} end)
    if UI.lang~="en" and ok and type(result)=="string" and result~="ERROR" then return result end
    return center.name or c.ability.name or center.key
end
local words={Pair="对子",Flush="同花",Straight="顺子",["Two Pair"]="两对",["High Card"]="高牌",
 ["Full House"]="葫芦",["Three of a Kind"]="三条",["Four of a Kind"]="四条",["Straight Flush"]="同花顺",
 ["Five of a Kind"]="五条",["Flush House"]="同花葫芦",["Flush Five"]="同花五条"}
local function handWord(n) return L(words[n] or n,n) end
local function common(live)
    local main,most="Pair",-1
    for n,h in pairs(live.GAME.hands) do
        local score=(h.played or 0)*3+(h.level or 1)-1+(n=="Pair" and 0.1 or 0)
        if score>most then most,main=score,n end
    end
    return main
end
local rules={
 fool={50,"复制上次消耗牌","Repeat last consumable"},magician={46,"幸运牌，有随机收益","Lucky cards"},
 high_priestess={42,"留意消耗牌槽","Needs consumable space"},emperor={52,"生成塔罗牌","Creates Tarots"},
 empress={61,"优先常计分的牌","Enhance frequent scorers"},heirophant={58,"补充基础筹码","Add chips"},
 lovers={38,"万能牌怕花色限制","Wild: suit risk"},chariot={62,"钢铁牌需留手","Hold Steel in hand"},
 justice={60,"玻璃可能碎裂","Glass may break"},wheel_of_fortune={37,"概率升级版本","Chance of edition"},
 strength={49,"点数加一","Increase rank"},hanged_man={65,"精简牌组","Thin deck"},
 death={76,"左牌变成右牌","Left copies right"},devil={57,"金牌留到回合结束","Hold gold to round end"},
 tower={32,"石头牌无花色点数","Stone loses suit/rank"},judgement={60,"随机小丑牌","Random Joker"},
 star={45,"转方片","Diamonds"},moon={45,"转梅花","Clubs"},sun={45,"转红桃","Hearts"},world={45,"转黑桃","Spades"},
 familiar={25,"随机毁一张，加人头牌","Destroy one, add faces"},grim={27,"随机毁一张，加 A","Destroy one, add aces"},
 incantation={22,"随机毁一张，加数字牌","Destroy one, add numbers"},talisman={60,"金色蜡封","Gold seal"},
 aura={70,"增加随机版本","Add edition"},wraith={26,"现金归零","Cash becomes zero"},
 sigil={32,"全部转随机花色","Random suit"},ouija={26,"手牌上限减少","Hand size down"},
 ectoplasm={48,"加槽位，手牌变少","Extra slot, smaller hand"},immolate={38,"毁五张，获得 $20","Lose 5 for $20"},
 ankh={15,"可能失去其他小丑牌","Other Jokers at risk"},deja_vu={83,"红蜡封重复触发","Red seal retriggers"},
 hex={15,"可能摧毁其他小丑牌","Other Jokers at risk"},trance={79,"蓝蜡封获星球牌","Blue seal for planets"},
 medium={65,"紫蜡封弃牌获塔罗","Discard for Tarot"},cryptid={86,"复制目标两次","Two copies"},
 soul={99,"生成传奇小丑牌","Legendary Joker"},black_hole={100,"所有牌型升级","All hands level up"}
}
local function rankOffer(live,c,pack)
    local g=live.GAME
    local k=keyOf(c):gsub("^c_","")
    local cfg=c.config.center.config or (type(c.ability.consumeable)=="table" and c.ability.consumeable) or {}
    local set=c.ability.set
    local row=items(live.jokers)
    local free=(live.jokers.config.card_limit or 5)-#row
    local vacant=(live.consumeables.config and live.consumeables.config.card_limit or 2)-#items(live.consumeables)
    if c.area==live.consumeables then vacant=vacant+1 end
    if cfg.hand_type and g.hands[cfg.hand_type] then
        local name=cfg.hand_type
        local h=g.hands[name]
        local gain=(h.chips+(h.l_chips or 0))*(h.mult+(h.l_mult or 0))-h.chips*h.mult
        return math.min(93,26+(name==common(live) and 46 or 0)+math.min(17,(h.played or 0)*2)+math.min(8,gain/100)),
         handWord(name)..L(" 基础分 +"," base +")..math.floor(gain)
    end
    if set=="Joker" then
        if pack and free+slot(c)<1 then return 0,L("无空槽，先评估替换","No free slot") end
        local role=roles[keyOf(c)]
        local bonus=c.edition and 15 or 0
        if role=="copy" then return 77+bonus,L("检查可复制目标","Check copy target") end
        if role=="money" then return (g.dollars<20 and 68 or 43)+bonus,L("经济型","Economy") end
        if role=="growth" then return 61+bonus,L("成长型","Scaling") end
        local fits=c.ability.type==common(live)
        return (fits and 73 or 48)+bonus,fits and L("契合常用牌型","Hand synergy") or L("比较计分与槽位","Check slots and score")
    end
    if set=="Default" or set=="Enhanced" then
        if c.seal or c.edition then return 65,L("蜡封或版本加成","Seal or edition") end
        if set=="Enhanced" then return 43,L("增强牌，注意稀释","Enhanced, may dilute") end
        return 14,L("普通牌，可考虑跳过","Plain card, consider skip")
    end
    if (k=="judgement" or k=="wraith" or k=="soul") and free<1 then return 0,L("需要小丑牌槽","Needs Joker slot") end
    if (k=="emperor" or k=="high_priestess" or k=="fool") and vacant<1 then return 0,L("消耗牌槽已满","No consumable space") end
    if k=="fool" and not g.last_tarot_planet then return 0,L("暂无复制目标","Nothing to copy") end
    if k=="hermit" or k=="temperance" then
        local gain=math.max(0,math.min(g.dollars,20))
        if k=="temperance" then
            gain=0;for _,j in ipairs(row) do gain=gain+(j.sell_cost or 0) end
            gain=math.min(50,gain)
        end
        return math.min(95,gain*5),L("预计获得 $","Gain $")..gain
    end
    if pack and cfg.max_highlighted and #items(live.hand)<(cfg.min_highlighted or 1) then return 0,L("目标不足","Needs targets") end
    local r=rules[k]
    if not r then return 0,L("效果待确认","Unknown effect") end
    return r[1]+(cfg.suit_conv and common(live)=="Flush" and 25 or 0),L(r[2],r[3])
end
local packPolicy
local function panelList(live)
    local state=live.STATES
    local pack=live.pack_cards and (live.STATE==state.TAROT_PACK or live.STATE==state.PLANET_PACK or
      live.STATE==state.SPECTRAL_PACK or live.STATE==state.BUFFOON_PACK or live.STATE==state.STANDARD_PACK)
    local list={}
    local function add(c,i)
        local priority,why=rankOffer(live,c,pack)
        if pack and packPolicy then priority,why=packPolicy(live,c,priority,why) end
        list[#list+1]={c=c,position=i,priority=priority,reason=why,hover=hovering(live,c)}
    end
    if pack then
        for i,c in ipairs(items(live.pack_cards)) do if c.facing~="back" and not c.getting_sliced then add(c,i) end end
        table.sort(list,function(a,b)
            if a.priority==b.priority then return a.position<b.position end
            return a.priority>b.priority
        end)
    else
        for _,area in ipairs({live.consumeables,live.shop_jokers}) do
            for i,c in ipairs(items(area)) do
                if c.ability.set~="Joker" and (hovering(live,c) or c.highlighted) then add(c,i) end
            end
        end
    end
    if not list[1] then return end
    local n=pack and (live.GAME.pack_choices or 1) or 1
    local lines={}
    local target=list[1].c
    for i,r in ipairs(list) do
        if r.hover then target=r.c end
        local rec=i<=n and r.priority>=35
        lines[#lines+1]={text=(rec and "★ " or "").."#"..r.position.." "..localized(r.c).." · "..r.reason,accent=rec}
    end
    if pack and list[1].priority<35 then lines[#lines+1]={text=L("风险较高，可跳过","Consider skipping")} end
    return {title=pack and L("卡包建议 · 可选 ","Pack · picks ")..n or L("卡牌分析","Card advice"),lines=lines,pick=pack and list[1].priority>=35 and list[1].c,target=target}
end
local function adviceTick(live)
    A.tip=nil
    if not A.visible or not live or not live.GAME or not live.STATES or not live.SETTINGS or
        live.SETTINGS.paused or live.OVERLAY_MENU or not live.jokers or not live.consumeables then return end
    A.tip=panelList(live)
end
