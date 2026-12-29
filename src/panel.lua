-- Display only. Keyboard handling and submissions stay in runtime.
local panel={}
local actions={play="出牌",discard="弃牌",order="调整顺序",buy="购买",sell="换购",release="出售",
    leave="离开商店",use="使用",take="选取",pack="开包",skip_pack="跳过卡包",voucher="兑换",
    roll="刷新",blind="进入盲注",skip="跳盲",reroll_boss="重掷 Boss",cash="结算",review="请接管"}
local reasons={["build growth"]="保留达标组合，先成长",direct="本手达标",sampled="抽样",endgame="残局枚举",["sampled effects"]="特殊效果抽样",
    ["two hands"]="比较后续一手",["clear now"]="本手达标",["best visible score"]="明牌最高分",
    ["improve hand"]="换牌补强",["no sample hit"]="样本未达标",["draw for hand"]="补成牌型",
    ["last hand redraw"]="末手补牌",["improve order"]="调整触发顺序",["save interest"]="留钱吃利息",
    ["keep purchase budget"]="预留购买费用",["reveal replacements"]="换掉暗牌",["cycle blocked cards"]="换出受限牌",
    Small="小盲",Big="大盲",Boss="Boss",won="已通关",ended="本局结束",manual="已交还操作"}
local function describe(a)
    local title=actions[a.kind] or a.kind
    if a.area then title=title..(a.area=="hand" and "·手牌" or "·小丑") end
    local detail=reasons[a.reason] or a.reason or ""
    if a.card and a.card.facing~="back" and a.kind~="sell" then
        local center=a.card.config.center
        local ok,name=pcall(localize,{type="name_text",set=center.set,key=center.key})
        if ok and type(name)=="string" then detail=name end
        if a.kind=="buy" or a.kind=="pack" or a.kind=="voucher" then detail=detail.." $"..a.card.cost end
    end
    if a.hits and a.cases>1 then detail=detail.."  "..a.hits.."/"..a.cases
    elseif a.lo and a.hi~=a.lo then detail=detail.."  "..a.lo.."–"..a.hi
    elseif a.score then detail=detail.."  "..math.floor(a.score) end
    return title.."  "..table.concat(a.slots or {},",").."   "..detail
end

local font
function panel.draw(p,v)
    local f=love.graphics
    if not font then
        local ok,result=pcall(f.newFont,"resources/fonts/NotoSansSC-Bold.ttf",14)
        if ok then font=result end
    end
    f.push("all")
    f.origin()
    f.setScissor()
    if font then f.setFont(font) end
    local width=math.min(465,f.getWidth()-24)
    f.setColor(0.04,0.08,0.13,0.95)
    f.rectangle("fill",12,12,width,99,8,8)
    f.setScissor(15,14,width-6,94)
    f.setColor(0.59,0.96,0.78,1)
    f.print("出牌助手     F6 显示面板     F10 "..(p.on and "停止自动" or "开始自动"),24,17)
    f.setColor(1,1,1,1)
    local status=p.reason and (reasons[p.reason] or p.reason)
    f.print(status or (p.job and "计算中…") or (p.plan and describe(p.plan)) or "等待局面",24,40)
    f.setColor(0.75,0.81,0.89,1)
    if p.plan and p.plan.alternative then f.print("备选   "..describe(p.plan.alternative),24,62) end
    local g=v and v.GAME
    if g and g.current_round and g.blind and g.blind.chips and v.STATE==v.STATES.SELECTING_HAND then
        local r=g.current_round
        f.print("还差 "..math.max(0,g.blind.chips-g.chips).." 分     出牌 "..r.hands_left.."     弃牌 "..r.discards_left,24,84)
    elseif g and g.dollars then f.print("余额 $"..g.dollars.."     已结算 "..p.clears.." 关",24,84) end
    f.pop()
end
return panel
