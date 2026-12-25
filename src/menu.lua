local deckNames={
    ["Red Deck"]="红色牌组",["Blue Deck"]="蓝色牌组",["Yellow Deck"]="黄色牌组",
    ["Green Deck"]="绿色牌组",["Black Deck"]="黑色牌组",["Magic Deck"]="魔法牌组",
    ["Nebula Deck"]="星云牌组",["Ghost Deck"]="幽灵牌组",["Abandoned Deck"]="废弃牌组",
    ["Checkered Deck"]="方格牌组",["Zodiac Deck"]="黄道牌组",["Painted Deck"]="彩绘牌组",
    ["Anaglyph Deck"]="浮雕牌组",["Plasma Deck"]="等离子牌组",["Erratic Deck"]="古怪牌组"
}
local function drawCenter(gfx,font,tr,num,names)
    local w,h=gfx.getDimensions()
    local s=math.min(w/800,h/690,1.35)
    local x,y=(w-670*s)/2,(h-606*s)/2
    gfx.origin();gfx.setScissor()
    gfx.setColor(0.01,0.025,0.045,0.62)
    gfx.rectangle("fill",0,0,w,h)
    gfx.translate(x,y);gfx.scale(s);gfx.setFont(font)
    local light={0.92,0.96,1}
    local muted={0.68,0.79,0.86}
    local green={0.36,0.95,0.75}
    local yellow={1,0.8,0.44}
    local function box(l,t,width,height,color)
        gfx.setColor(unpack(color));gfx.rectangle("fill",l,t,width,height,10,10)
    end
    local function text(l,t,value,color,size,width)
        value=tostring(value)
        size=size or 1
        gfx.setColor(unpack(color or light))
        gfx.print(value,l,t,0,math.min(size,(width or 620)/math.max(1,font:getWidth(value))),size)
    end
    local function button(id,l,t,width,value,active)
        local isHover=false
        if love.mouse then
            local mx,my=love.mouse.getPosition()
            isHover=mx>=x+l*s and mx<x+(l+width)*s and my>=y+t*s and my<y+(t+42)*s
        end
        box(l,t,width,42,active and {0.11,0.36,0.32} or isHover and {0.18,0.31,0.37} or {0.115,0.19,0.25})
        local scale=math.min(0.9,(width-12)/math.max(1,font:getWidth(value)))
        text(l+(width-font:getWidth(value)*scale)/2,t+8,value,active and green or light,scale)
        zone(x+l*s,y+t*s,width*s,42*s,id)
    end
    box(0,0,670,606,{0.036,0.075,0.11})
    text(26,20,tr("出牌助手","Hand Advisor"),green,1.22)
    text(185,29,"v0.13",muted,0.75)
    button("exit",540,16,104,tr("关闭  F3","Close F3"))
    button("prefs",26,77,196,tr("助手设置","Preferences"),UI.tab=="prefs")
    button("history",235,77,196,tr("对局历史","Run history"),UI.tab=="history")
    button("strategy",444,77,200,tr("流派建议","Strategy"),UI.tab=="strategy")
    if UI.tab=="strategy" then
        local ok,lines=pcall(strategyText,_G.G)
        if not ok then lines={tr("暂无可用数据","No data")} end
        for i,v in ipairs(lines) do
            local top=144+(i-1)*54
            if i>=2 and i<=4 then box(26,top,618,48,{0.065,0.128,0.169}) end
            text(39,top+8,v,i==1 and green or i==5 and yellow or i>=7 and muted or light,0.95,590)
        end
    elseif UI.tab=="prefs" then
        local function metric(top,label,val,dec,inc)
            text(31,top+6,label)
            button(dec,413,top,56,"-")
            text(486,top+8,val.."%",green,0.92,76)
            button(inc,585,top,56,"+")
        end
        metric(144,tr("面板大小","Scale"),UI.scale,"smaller","larger")
        metric(202,tr("背景不透明度","Opacity"),UI.alpha,"faint","solid")
        local function toggle(top,label,id,enabled)
            text(31,top+6,label)
            button(id,487,top,154,enabled and tr("已开启","ON") or tr("已关闭","OFF"),enabled)
        end
        toggle(260,tr("暗牌保护   F8","Hidden cards   F8"),"privacy",A.protect)
        toggle(318,tr("小丑牌自动排序   F9","Joker sort   F9"),"sort",S.on)
        box(26,385,618,118,{0.063,0.125,0.166})
        text(42,397,tr("F1  选推荐手牌     F2  选推荐弃牌","F1  Select play     F2  Select discard"),green,0.92)
        text(42,433,tr("F6  隐藏助手          F7  切换推荐组合","F6  Hide     F7  Cycle recommendations"),light,0.87)
        text(42,469,tr("选牌后由你确认出牌或弃牌。拖动面板标题可移动。","Drag headers to move. Confirm play or discard yourself."),muted,0.8,575)
        button("reset",26,532,183,tr("恢复默认布局","Reset layout"))
        text(235,541,(UI.error or S.unsaved) and tr("保存失败","Save failed") or tr("更改自动保存在本机","Saved locally"),muted,0.85)
    else
        local wins,hands,high,verified,miss=0,0,0,0,0
        for _,r in ipairs(H.rows) do
            if r.state=="won" or r.state=="endless" then wins=wins+1 end
            high=math.max(high,r.high)
            hands=hands+r.hands;verified=verified+r.checked;miss=miss+r.miss
        end
        text(28,137,tr("最近 ","Recent ")..#H.rows..tr(" 局    通关 ","   Wins ")..wins..
             tr("    出牌 ","   Plays ")..hands..tr("    最高单手 ","   Best ")..num(high),green,0.89,610)
        local status={open=tr("未结算","Open"),won=tr("已通关","Won"),endless=tr("通关结束","Won"),lost=tr("未通关","Lost")}
        for i=1,5 do
            local r=H.rows[(H.page-1)*5+i]
            if not r then break end
            local top=177+(i-1)*65
            box(26,top,618,60,{0.065,0.128,0.169})
            text(38,top+4,os.date("%m-%d %H:%M",r.time).."    "..tr(deckNames[r.deck] or r.deck,r.deck),light,0.81,267)
            text(324,top+4,tr("底注 ","Ante ")..r.ante..tr("  回合 ","  Round ")..r.round,muted,0.81,186)
            text(523,top+4,status[r.state] or "?",yellow,0.81,112)
            text(38,top+31,tr("出牌 ","Plays ")..r.hands..tr("   均分 ","  Avg ")..num(math.floor(r.total/math.max(1,r.hands)))..
                tr("   最高 ","  Best ")..num(r.high).."  "..tr(names[r.name] or r.name,r.name),green,0.78,590)
        end
        if #H.rows==0 then text(47,267,tr("新版首次结算手牌后，这里会显示记录。","Your first scored hand starts the history."),muted,0.96) end
        text(28,511,tr("已核对 ","Verified ")..verified..tr(" 手   超出预计范围 ","   Outside range ")..miss,muted,0.76)
        text(28,548,H.error and tr("本机写入失败","Write failed") or tr("仅保留最近 50 局","Last 50 runs"),muted,0.76)
        button("back",373,533,88,tr("上页","Prev"))
        text(475,542,H.page.."/"..math.max(1,math.ceil(#H.rows/5)),light,0.8,72)
        button("more",553,533,88,tr("下页","Next"))
    end
end
