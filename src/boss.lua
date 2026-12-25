-- The game exposes the chosen Boss even before the small blind.
local warnings={
    bl_club={"梅花失效","改用其他花色或准备换 Boss"},
    bl_goad={"黑桃失效","留意依赖黑桃的加成"},
    bl_window={"方片失效","检查方片与万能牌的占比"},
    bl_head={"红桃失效","换花色，留意血石等联动"},
    bl_plant={"人头牌失效","准备数字牌，检查人头牌联动"},
    bl_mark={"人头牌背面朝上","尽量保留可见的数字牌"},
    bl_pillar={"本底注打过的牌失效","保留未打出的关键牌"},
    bl_manacle={"手牌上限减一","准备对子等容易凑齐的牌型"},
    bl_eye={"每种牌型只能打一次","提前准备第二种计分牌型"},
    bl_mouth={"只能重复第一手的牌型","第一手选能稳定重复的牌型"},
    bl_needle={"仅可出牌一次","先弃牌找齐关键牌再出手"},
    bl_water={"没有弃牌机会","规划用出牌换牌，保存关键牌"},
    bl_psychic={"必须打出五张牌","补牌时留意是否改变原牌型"},
    bl_wheel={"部分牌背面朝上","预留弃牌次数，避免依赖暗牌"},
    bl_house={"起手全部背面朝上","准备通过弃牌换出明牌"},
    bl_fish={"出牌后新牌背面朝上","尽量用首手获得高分"},
    bl_hook={"出牌后随机弃掉两张","留手加成可能失效，暂停估分"},
    bl_flint={"基础筹码和倍率减半","多利用小丑牌提供的固定加成"},
    bl_wall={"目标为基础盲注的四倍","优先补强当前得分"},
    bl_ox={"常用牌型会让资金归零","改打其他牌型或提前消费"},
    bl_arm={"打出的牌型降一级","尽量少出手，避免反复降级"},
    bl_tooth={"每打出一张牌扣 $1","够分时减少附带的牌"},
    bl_serpent={"出牌或弃牌后只补三张","尽量少换牌，留住手牌数量"},
    bl_final_bell={"强制选中一张牌","先看锁定牌再规划组合"},
    bl_final_leaf={"出售小丑牌前所有扑克牌失效","预留一张可以出售的小丑牌"},
    bl_final_vessel={"目标为基础盲注的六倍","优先提高乘算倍率"},
    bl_final_acorn={"小丑牌翻面并打乱","检查复制关系，暗牌保护会暂停估分"},
    bl_final_heart={"每手随机禁用一张小丑牌","留意禁用位置和复制关系"}
}
local suits={bl_club="Clubs",bl_window="Diamonds",bl_head="Hearts",bl_goad="Spades"}
local function affected(c,k,faces)
    if k=="bl_pillar" then return c.ability.played_this_ante end
    if k=="bl_final_leaf" then return true end
    if c.ability.effect=="Stone Card" then return false end
    if suits[k] then return c:is_suit(suits[k],true) end
    if k=="bl_plant" or k=="bl_mark" then return faces or (c.base.id>=11 and c.base.id<=13) end
end
local function bossSamples(live,k,faces)
    local deck=pool(live.playing_cards)
    local n=math.min(#deck,live.hand.config.card_limit or 8)
    if n<1 or n>12 then return end
    local rand=rng(2481)
    local before,after=0,0
    for i=1,8 do
        local hand,remaining=draw(deck,n,rand)
        local v=scenario(live,hand,remaining)
        v.GAME.blind={disabled=true}
        local cr=v.GAME.current_round
        cr.hands_left,cr.discards_left,cr.hands_played,cr.discards_used=live.GAME.round_resets.hands,live.GAME.round_resets.discards,0,0
        for _,c in ipairs(v.hand.cards) do c.debuff=false end
        local choices=options(v,n<=5)
        before=before+bestPlay(v,nil,choices).lo
        for _,c in ipairs(v.hand.cards) do c.debuff=not not affected(c,k,faces) end
        after=after+bestPlay(v,nil,choices).lo
    end
    if before>0 then return 100*(after-before)/before end
end
local function bossTick(live)
    if not A.visible or not live or not live.STATES or not live.STATES.BLIND_SELECT or
        live.STATE~=live.STATES.BLIND_SELECT or live.SETTINGS.paused then A.boss=nil;return end
    local game=live.GAME
    local k=game.round_resets.blind_choices.Boss
    if not warnings[k] then A.boss=nil;return end
    local key=k..signature(live)
    if not A.boss or A.boss.key~=key then
        local b={key=key,rule=warnings[k],id=k,total=#live.playing_cards}
        A.boss=b
        local faces=false
        for _,j in ipairs(live.jokers.cards) do
            if keyOf(j)=="j_pareidolia" and not j.debuff then faces=true end
            if keyOf(j)=="j_chicot" and not j.debuff then b.disabled=true;return end
        end
        local max=0
        for name,h in pairs(game.hands) do
            if h.played>max then max=h.played;b.main=name end
        end
        if suits[k] or k=="bl_plant" or k=="bl_mark" or k=="bl_pillar" or k=="bl_final_leaf" then
            b.count=0
            for _,c in ipairs(live.playing_cards) do if affected(c,k,faces) then b.count=b.count+1 end end
            if k~="bl_mark" then b.co=coroutine.create(function()return bossSamples(live,k,faces)end) end
        end
    end
    if A.boss.co then slice(A.boss) end
end

local bossEnglish={
 bl_club="Clubs debuffed · save other suits",bl_goad="Spades debuffed · check suit Jokers",
 bl_window="Diamonds debuffed · check wild cards",bl_head="Hearts debuffed · check Bloodstone",
 bl_plant="Face cards debuffed · keep number cards",bl_mark="Faces drawn down · keep visible ranks",
 bl_pillar="Avoid cards already played this Ante",bl_manacle="Smaller hand · try pairs",
 bl_eye="No repeat hands · plan a second type",bl_mouth="Repeat one hand type · choose carefully",
 bl_needle="One play only · use discards first",bl_water="No discards · cycle through plays",
 bl_psychic="Play five cards · check the hand type",bl_wheel="Some cards face down · save discards",
 bl_house="Opening hand face down · discard first",bl_fish="New cards hidden after each play",
 bl_hook="Two random discards · held effects at risk",bl_flint="Base chips and mult halved · add Jokers",
 bl_wall="Target x4 · boost score",bl_ox="Most-played hand wipes money",
 bl_arm="Hands lose a level · minimize plays",bl_tooth="Lose $1 per played card",
 bl_serpent="Only three drawn after play or discard",bl_final_bell="One forced card · build around it",
 bl_final_leaf="Sell a Joker to remove debuffs",bl_final_vessel="Target x6 · prioritize multipliers",
 bl_final_acorn="Jokers flipped and shuffled · check copies",bl_final_heart="One random Joker disabled per play"
}
