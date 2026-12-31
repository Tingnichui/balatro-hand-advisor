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
local circles={"①","②","③","④","⑤","⑥","⑦","⑧","⑨","⑩"}
local function score(n)
    local digits=tostring(math.floor(n))
    return (digits:reverse():gsub("(%d%d%d)", "%1,"):reverse():gsub("^,", ""))
end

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
    if a.hits and a.cases>1 then
        detail=detail.."  命中 "..a.hits.."/"..a.cases
    elseif a.lo and a.hi and a.hi~=a.lo then
        detail="预计 "..score(a.lo).."–"..score(a.hi)
    elseif a.score then
        detail="预计 "..score(a.score)
    end
    local slots={}
    for i,n in ipairs(a.slots or {}) do slots[i]=circles[n] or ("["..n.."]") end
    if #slots>0 then title=title.."  "..table.concat(slots) end
    return title,detail
end

local mint={0.41,0.96,0.74}
local blue={0.39,0.81,1}
local amber={1,0.76,0.37}
local function status(p)
    if p.on then return mint,"自动运行中","停止",true end
    if p.reason then
        if p.reason=="manual" then return mint,"助手待命","自动",true end
        return amber,reasons[p.reason] or p.reason,"",false
    end
    if p.job then return blue,"计算中…","",false end
    if p.plan then
        local label,info=describe(p.plan)
        return p.plan.kind=="review" and amber or blue,label,info,false
    end
    return mint,"助手待命","自动",true
end

local font,size
function panel.draw(p)
    local f=love.graphics
    local screen=f.getWidth()
    local px=math.max(12,math.min(32,math.floor(f.getHeight()/54+0.5)))
    if size~=px then
        size=px
        local ok,result=pcall(f.newFont,"resources/fonts/NotoSansSC-Bold.ttf",px)
        if ok then font=result end
    end
    local face=font or f.getFont()
    local accent,label,info,key=status(p)
    label=label:gsub("[%c]+"," ")
    info=info:gsub("[%c]+"," ")
    local u=math.max(1,math.floor(px/5+0.5))
    local h=math.max(12*u,face:getHeight()+4*u)
    local y=math.floor((h-face:getHeight())/2)
    local divider=12*u+face:getWidth(label)
    local keyWidth=key and face:getWidth("F10")+5*u or 0
    local right=divider+3*u
    local width=divider+u
    if info~="" then width=right+keyWidth+face:getWidth(info)+4*u end
    local scale=math.min(1,math.max(1,screen-12)/width,f.getHeight()*0.053/h)
    f.push("all")
    f.origin()
    f.setScissor()
    f.setFont(face)
    f.translate(math.floor((screen-width*scale)/2),math.floor(f.getHeight()*0.006))
    f.scale(scale,scale)
    local function box(x,top,w,height)
        f.rectangle("fill",x+u,top,w-2*u,height)
        f.rectangle("fill",x,top+u,u,height-2*u)
        f.rectangle("fill",x+w-u,top+u,u,height-2*u)
    end
    f.setColor(0.02,0.07,0.09,0.38)
    box(0,u,width,h)
    f.setColor(0.055,0.13,0.15,0.93)
    box(0,0,width,h)
    f.setColor(accent[1],accent[2],accent[3],0.65)
    f.rectangle("fill",2*u,0,width-4*u,math.max(1,math.floor(u/2)))
    f.setColor(accent)
    f.rectangle("fill",4*u,math.floor(h/2)-u,2*u,2*u)
    f.setColor(0.97,0.97,0.92,1)
    f.print(label,9*u,y)
    if info~="" then
        f.setColor(0.72,0.84,0.82,0.42)
        f.rectangle("fill",divider,3*u,1,h-6*u)
        if key then
            f.setColor(0.23,0.30,0.33,1)
            box(right,2*u,keyWidth-2*u,h-4*u)
            f.setColor(1,0.95,0.81,1)
            f.print("F10",right+math.floor(1.5*u),y)
        end
        f.setColor(accent)
        f.print(info,right+keyWidth,y)
    end
    f.pop()
end
return panel
