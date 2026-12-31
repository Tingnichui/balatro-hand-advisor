-- Read-only guidance. Use the same container and visual transforms as the game.
local panel={}
local mint={0.41,0.96,0.74}
local red={1,0.37,0.34}
local gold={1,0.83,0.32}
local violet={0.86,0.66,1}
local amber={1,0.63,0.26}
local ink={0.04,0.10,0.13,0.96}
local labels={buy="购买",pack="开包",voucher="兑换",take="选取",use="使用",
    sell="出售",release="出售",order="互换"}
local colors={play=mint,discard=red,use=violet,sell=amber,release=amber,order={0.44,0.81,1}}
local function find(node,action)
    if not node or node.REMOVED then return end
    if node.config and node.config.button==action then return node end
    for _,child in pairs(node.children or {}) do
        local b=find(child,action)
        if b then return b end
    end
end

local function control(v,a)
    if a.button then return a.button end
    if a.kind=="play" or a.kind=="discard" then
        return v.buttons and v.buttons:get_UIE_by_ID(a.kind.."_button")
    elseif a.kind=="roll" then return find(v.shop and v.shop.UIRoot,"reroll_shop")
    elseif a.kind=="skip_pack" then return find(v.booster_pack and v.booster_pack.UIRoot,"skip_booster") end
end

local function mark(f,obj,color,symbol,caption)
    if not obj or obj.REMOVED or not obj.VT or not obj.translate_container
        or (obj.states and obj.states.visible==false) then return end
    local w,h=obj.VT.w,obj.VT.h
    if w<=0 or h<=0 then return end
    f.push()
    obj:translate_container()
    prep_draw(obj,1)
    -- Coordinates below are game tiles, including hover scale and rotation.
    local function edge(c,thickness)
        f.setColor(c)
        f.setLineWidth(thickness)
        if symbol then
            f.line(w*0.26,-0.025,w*0.74,-0.025)
        else
            f.rectangle("line",-0.035,-0.035,w+0.07,h+0.07,0.12,0.12)
        end
    end
    edge(ink,0.115)
    edge(color,0.062)
    if symbol then
        f.translate(w/2,-0.33)
        local function glyph(c,thickness)
            f.setColor(c)
            f.setLineWidth(thickness)
            if symbol=="check" then
                f.line(-0.15,0,-0.04,0.1,0.16,-0.12)
            elseif symbol=="undo" then
                f.line(-0.11,-0.11,0.11,0.11)
                f.line(-0.11,0.11,0.11,-0.11)
            else
                f.line(0,-0.16,0,0.12)
                f.line(-0.14,-0.02,0,0.13,0.14,-0.02)
            end
        end
        glyph(ink,0.16)
        glyph(color,0.09)
    elseif caption then
        -- Keep the label inside the card, even on the top joker row.
        local face=f.getFont()
        local scale=math.min(0.34/face:getHeight(),0.86*w/face:getWidth(caption))
        local width=face:getWidth(caption)*scale
        f.translate((w-width)/2,h-0.45)
        f.setColor(ink)
        f.rectangle("fill",-0.08,-0.025,width+0.16,0.39,0.055,0.055)
        f.setColor(color)
        f.print(caption,0,0,0,scale,scale)
    end
    f.pop() -- prep_draw
    f.pop()
end

local function guide(f,v,a)
    local kind=a.kind
    local color=colors[kind] or gold
    local wrong=false
    if a.slots then
        local area=v[a.area or "hand"]
        if not area then return end
        local wanted={}
        for _,i in ipairs(a.slots) do
            if not area.cards[i] then return end
            wanted[i]=true
        end
        for i,c in ipairs(area.cards) do
            if kind=="order" then
                if wanted[i] then mark(f,c,color,nil,labels.order) end
            elseif wanted[i] then
                mark(f,c,color,c.highlighted and "check" or "arrow")
            elseif c.highlighted then
                mark(f,c,amber,"undo")
                wrong=true
            end
        end
    end
    if wrong then return end
    if a.victim or a.card then
        mark(f,a.victim or a.card,color,nil,labels[kind])
    else
        mark(f,control(v,a),color)
    end
end

local hands={["High Card"]="高牌",Pair="对子",["Two Pair"]="两对",["Three of a Kind"]="三条",
    Straight="顺子",Flush="同花",["Full House"]="葫芦",["Four of a Kind"]="四条",
    ["Straight Flush"]="同花顺",["Five of a Kind"]="五条",["Flush House"]="同花葫芦",["Flush Five"]="同花五条"}
local actions={blind="选择盲注",skip="跳过盲注",reroll_boss="重掷 Boss",cash="结算",
    leave="下一回合",roll="刷新商店",skip_pack="跳过卡包"}
local function summary(a)
    local kind=a.kind
    if kind=="play" then
        local name=hands[a.name]
        local label=name and ("出牌 · "..name) or "出牌"
        local points=""
        if a.lo and a.hi and a.hi~=a.lo then
            points="预计 "..math.floor(a.lo).."–"..math.floor(a.hi).." 分"
        elseif a.score then
            points="预计 "..math.floor(a.score).." 分"
        end
        return mint,label,points,false
    elseif kind=="discard" then
        return red,"弃牌",#a.slots.." 张",false
    end
    local item=a.victim or a.card
    local info=""
    if item and item.facing~="back" and item.config and item.config.center then
        local center=item.config.center
        local ok,name=pcall(localize,{type="name_text",set=center.set,key=center.key})
        if ok and type(name)=="string" then info=name end
    end
    return colors[kind] or gold,labels[kind] or actions[kind] or "助手待命",info,false
end

local function status(p)
    if p.on then return mint,"自动运行中","停止",true end
    if not p.reason or p.reason=="manual" then
        if not p.plan then return mint,p.job and "计算中…" or "助手待命","自动",true end
        if p.plan.kind~="review" then return summary(p.plan) end
    end
    if p.reason=="won" then return mint,"已通关","",false end
    if p.reason=="ended" then return amber,"本局结束","",false end
    return amber,"请手动操作","",false
end

local font,size
function panel.draw(p,v)
    local manual=not p.on
    if manual then
        if not v or not v.STATE_COMPLETE or v.OVERLAY_MENU or v.OVERLAY_TUTORIAL or v.screenwipe
            or (v.SETTINGS and v.SETTINGS.paused) or (v.GAME and (v.GAME.STOP_USE or 0)>0) then return end
        local ctrl=v.CONTROLLER or {}
        if ctrl.locked or (ctrl.dragging and ctrl.dragging.target) then return end
        if v.STATES and v.STATE==v.STATES.MENU then return end
    end
    local f=love.graphics
    local screen=f.getWidth()
    local px=math.max(12,math.min(32,math.floor(f.getHeight()/54+0.5)))
    if size~=px then
        size=px
        local ok,result=pcall(f.newFont,"resources/fonts/NotoSansSC-Bold.ttf",px)
        if ok then font=result end
    end
    if manual and p.plan and (not p.reason or p.reason=="manual") and p.plan.kind~="review" then
        f.push("all")
        f.origin()
        f.setScissor()
        if font then f.setFont(font) end
        guide(f,v,p.plan)
        f.pop()
    end
    local face=font or f.getFont()
    local accent,label,info,key=status(p)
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
