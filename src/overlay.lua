autoScore=function(actual)
    pcall(market.track,_G.G,actual)
    if not pcall(pilot.settle,actual) then pilot.stop("score log failed") end
end
local mouseDown=love.mousepressed
love.mousepressed=function(...)
    if pilot.on then pilot.stop("manual") end
    return mouseDown(...)
end
local gfx=love.graphics
local origUpdate,origDraw,origKey=love.update,love.draw,love.keypressed
local font,cn
local function makeFont()
    local path=(os.getenv("WINDIR") or "C:/Windows").."/Fonts/msyh.ttc"
    local f=io.open(path,"rb")
    if f then
        local data=f:read("*a")
        f:close()
        local ok,res=pcall(function()
            return gfx.newFont(love.filesystem.newFileData(data,"msyh.ttc"),22)
        end)
        if ok then font,cn=res,true;return end
    end
    font=gfx.newFont(22)
end
local function tr(zh,en) return cn and UI.lang~="en" and zh or en end
local function num(n)
    if math.abs(n)>=1e7 then return string.format("%.3g",n) end
    return tostring(n)
end
local function range(a,b)
    return a==b and num(a) or num(a).."~"..num(b)
end
local names={["High Card"]="高牌",Pair="对子",["Two Pair"]="两对",["Three of a Kind"]="三条",
    Straight="顺子",Flush="同花",["Full House"]="葫芦",["Four of a Kind"]="四条",
    ["Straight Flush"]="同花顺",["Five of a Kind"]="五条",["Flush House"]="同花葫芦",["Flush Five"]="同花五条"}
local mint={0.40,0.97,0.78}
local gold={1,0.81,0.44}
local white={0.92,0.96,1}
local gray={0.70,0.78,0.86}
local function render(live)
    if not font then makeFont() end
    UI.noChinese=not cn
    local w,h=gfx.getDimensions()
    local s=math.min(w/1500,h/900)
    -- Keep the score panel above the active hand, including raised cards.
    if A.active and live and live.ROOM and live.hand and live.hand.T then
        local top=(live.ROOM.T.y+live.hand.T.y-(live.HIGHLIGHT_H or 0))*live.TILESCALE*live.TILESIZE
        if top>h*0.42 then s=math.min(s,math.max(h/1450,(top-h*0.265-6)/403)) end
    end
    gfx.origin()
    gfx.setScissor()
    gfx.setFont(font)
    if UI.menu then drawCenter(gfx,font,tr,num,names);return end
    if pilot.on or pilot.message then
        local msg=keyName("f10")..(pilot.on and tr(" 自动中 "," Auto ") or tr(" 已停止 "," Off "))..
            pilot.count.."  "..(pilot.message or tr("准备","Ready"))
        gfx.setColor(0.03,0.06,0.09,0.94)
        gfx.rectangle("fill",w*0.32,3,w*0.36,34,7,7)
        gfx.setColor(unpack(pilot.on and mint or gold))
        gfx.print(msg,w*0.32+8,5,0,math.min(1,(w*0.36-16)/font:getWidth(msg)),1)
        if not (A.active or A.shop or A.boss or A.tip or A.budget) then return end
    end
    s=math.min(s*UI.scale/100,w/372,h/403)
    local function panel(name,x,y,height)
        local l,t=place(gfx,name,x,y,s,height)
        gfx.setColor(0.035,0.075,0.11,UI.alpha/100)
        return l,t
    end
    local function line(y,msg,col,x,width)
        gfx.setColor(unpack(col or white))
        gfx.print(msg,x or 16,y,0,math.min(1,(width or 340)/math.max(1,font:getWidth(msg))),1)
    end
    gfx.setColor(0.035,0.075,0.11,0.94)
    if A.tip or A.budget then
        local t=A.tip or A.budget
        local height=55+32*#t.lines
        panel(A.tip and "advice" or "budget",w-386*s,h*0.26,height)
        gfx.rectangle("fill",0,0,372,height,14,14)
        line(9,t.title,mint)
        for i,r in ipairs(t.lines) do line(13+32*i,r.text,r.accent and gold or white) end
        return
    end
    if A.boss then
        local b=A.boss
        gfx.origin()
        panel("boss",w-386*s,12*s,b.disabled and 85 or 165)
        gfx.rectangle("fill",0,0,372,b.disabled and 85 or 165,14,14)
        line(8,tr("Boss 预警 · "..b.rule[1],"Boss · "..tostring((live.P_BLINDS and live.P_BLINDS[b.id] and live.P_BLINDS[b.id].name) or b.id)),gold)
        if b.disabled then line(42,tr("有奇科特，预计禁用 Boss","Chicot active"),mint);return end
        line(40,tr(b.rule[2],bossEnglish[b.id] or "Plan for this Boss"),white)
        line(72,(b.main and (tr("常用 ","Main ")..(cn and UI.lang~="en" and names[b.main] or b.main)) or "")..
            (b.count and tr("  受影响 ","  Affected ")..b.count.."/"..b.total or ""),mint)
        if b.result then
            line(106,tr("8 手抽样 · 下限均值 ","8 samples · mean low ")..string.format("%+.1f%%",b.result),gold)
        else line(106,b.co and tr("估算首手影响中","Estimating") or
            tr("按当前牌组预警","Current deck"),gray) end
        return
    end
    if A.shop then
        panel("shop",w-386*s,h*0.265,306)
        gfx.rectangle("fill",0,0,372,306,14,14)
        line(12,tr("购买试算  $","Shop estimate  $")..num(A.shop.cost),mint)
        local r=A.shop.result
        if not r or r.unsupported or r.blocked then
            line(60,A.shop.co and tr("相同起手牌对比中","Sampling hands") or
              r and r.blocked and tr("资金或可替换槽位不足","No affordable eligible slot") or
              tr("无法可靠估计","Unsupported"),gold)
            if r and r.protected then line(106,tr("负片已保护 · 卖出不会腾空位","Negative protected: no free slot"),gray) end
            return
        end
        line(51,tr("8 组抽样 · 首手 ","8 samples · ")..(cn and UI.lang~="en" and names[r.name] or r.name),gray)
        line(86,(r.two and tr("两手合计均值 ","Two-play mean ") or tr("首手均值 ","First mean "))..num(r.before)..tr(" → "," > ")..num(r.after),white)
        if r.two then line(118,tr("其中第二手 ","Second play ")..num(r.secondBefore)..tr(" → "," > ")..num(r.secondAfter),gray) end
        line(150,tr("槽位 ","Slots ")..r.used.."/"..r.limit..tr(" → "," > ")..r.finalUsed.."/"..r.finalLimit..
             (r.protected and tr(" · 负片已保护"," · Negative protected") or ""),mint)
        line(183,tr("余额 $","Cash $")..r.cash..tr("  利息变动 ","  Interest ")..(-r.lost),white)
        local label=r.sold and (tr("试换 #","Swap #")..r.sold.." "..localized(r.victim)) or tr("直接新增","Add directly")
        line(220,r.after>r.before and label or tr("未见提分，暂不建议购买","No gain: consider saving"),gold)
        line(258,tr("按得分下限估算 · 不含 Boss","Lower-bound samples · no Boss"),gray)
        return
    end
    local left,top=panel("play",w-386*s,h*0.265,403)
    gfx.rectangle("fill",0,0,372,403,14,14)
    line(12,tr("出牌助手","HAND ADVISOR").."    "..tr("还差 ","Need ")..num(A.need),mint)
    if A.pause then
        line(63,A.pause=="hidden" and tr("有暗牌，已暂停预览","Hidden cards: paused")
             or tr("钩子随机弃牌，暂停预览","Hook: preview unavailable"),gold)
    else
        local r=A.current
        local function name(v) return cn and UI.lang~="en" and names[v.name] or v.name end
        if r then
            line(53,name(r).."    "..range(r.lo,r.hi),r.lo>=A.need and mint or white)
            local status=r.lo>=A.need and tr("预计达标","Likely clear") or
                r.hi<A.need and tr("预计不足","Below target") or tr("看随机效果","Uncertain")
            line(84,status.."     $"..range(r.cash.min,r.cash.max),gold)
        else
            local why={forced=tr("请带上强制选牌","Include forced card"),
                blocked=tr("本手无分","No score"),error=tr("本手无法估算","Unavailable")}
            line(56,why[A.why] or tr("选牌查看分数和收益","Select cards to preview"),gray)
        end
        line(127,tr("推荐 · 从左数牌位","Top picks · positions").."   "..A.done..
             (A.next and "..." or (A.failed and " !" or "")),gray)
        for i,v in ipairs(A.picks) do
            local y=131+i*39
            line(y,table.concat(v.ids," ").."   "..name(v),i==A.page and gold or white,16,177)
            line(y,range(v.lo,v.hi),v.lo>=A.need and mint or white,201,155)
        end
    end
    local state=dropSelection() and tr("预选弃牌 · 暂停排序","Discard · paused") or tr("等待计算","Waiting")
    if S.status=="run" then state=tr("计算中 ","Searching ")..S.job.count
    elseif S.status=="same" then state=tr("无需调整","No change")
    elseif S.status=="manual" then state=tr("保留手动顺序","Manual order")
    elseif S.status=="skip" or A.pause then state=tr("已暂停","Paused")
    elseif S.gain then
        local v=S.gain
        state=range(v[1],v[3])..tr(" → "," > ")..range(v[2],v[4])
        if v[1]>0 and v[1]~=v[2] then state=state..string.format("  +%.1f%%",100*(v[2]/v[1]-1)) end
    end
    line(275,keyName("f9")..tr(" 小丑牌自动排序  "," Auto-sort  ")..(S.on and tr("开","ON") or tr("关","OFF"))..
         (S.unsaved and tr(" · 未保存"," · unsaved") or ""),S.on and mint or gray)
    if S.on then line(304,state,gold) end
    line(341,keyName("f1")..tr(" 选手牌"," play"),mint,16,100)
    line(341,keyName("f2")..tr(" 选弃牌"," drop"),gold,135,100)
    line(341,keyName("f3")..tr(" 设置"," menu"),white,266,90)
    zone(left+10*s,top+337*s,108*s,31*s,"play")
    zone(left+129*s,top+337*s,109*s,31*s,"discard")
    zone(left+251*s,top+337*s,118*s,31*s,"exit")
    if UI.msg and love.timer.getTime()<UI.msg[3] then
        line(370,tr(UI.msg[1],UI.msg[2]),gold)
    elseif A.audit and A.audit.miss then
        line(370,tr("上手估分有误 · 实得 ","Last mismatch ")..num(A.audit.actual),gold)
    else line(370,A.protect and tr("暗牌保护开 · 分数仅供参考","Privacy on · estimates only")
        or tr("暗牌保护关 · 分数仅供参考","Privacy off · estimates only"),gold) end
    if A.impacts and live.ROOM then
        gfx.origin()
        local unit=live.TILESCALE*live.TILESIZE
        local labels={score="计分",utility="功能",money="经济",growth="成长",copy="复制"}
        for i,d in ipairs(A.impacts) do
            local c=live.jokers.cards[i]
            if c and c.VT then
                local x=(live.ROOM.T.x+c.VT.x)*unit
                local y=(live.ROOM.T.y+c.VT.y+c.VT.h)*unit
                local width=math.min(114*s,c.VT.w*unit*0.96)
                local nxt=live.jokers.cards[i+1]
                if nxt and nxt.VT then width=math.min(width,(nxt.VT.x-c.VT.x)*unit-2) end
                if width>22 then
                    local delta=d.loss and (d.loss==0 and "0%" or string.format("%+.0f%%",-d.loss)) or "?"
                    local text=(d.negative and "+" or "")..tr(labels[d.role],d.role).." "..delta
                    gfx.setColor(0.03,0.07,0.10,UI.alpha/100)
                    gfx.rectangle("fill",x,y,width,23*s,4,4)
                    gfx.setColor(unpack(d.money and gold or white))
                    gfx.print(text,x+3,y,0,math.min(0.74*s,(width-6)/font:getWidth(text)),0.74*s)
                end
            end
        end
        gfx.translate(w-386*s,h*0.265)
        gfx.scale(s)
    end
    local forecast=A.discard
    if forecast then
        gfx.origin()
        panel("discard",w-772*s,h*0.265,forecast.result and 133 or 45)
        gfx.rectangle("fill",0,0,372,forecast.result and 133 or 45,12,12)
        local r=forecast.result
        if r then
            line(8,tr("弃 ","Drop ")..table.concat(r.ids," ")..tr("   留 ","   Keep ")..table.concat(r.keep or {}," "),mint)
            line(39,(r.exact and tr("枚举 ","Exact ") or tr("抽样 ","Sample "))..r.n..
                tr(" 次 · 下手达标 "," · clear ")..string.format("%.0f%%",r.rate*100),white)
            line(70,tr("常见首选 ","Top play ")..(cn and UI.lang~="en" and names[r.name] or r.name)..string.format(" %.0f%%",r.freq*100),white)
            line(99,tr("下限均值 ","Mean low ")..num(math.floor(r.mean)),gold)
        else line(8,forecast.co and tr("分析弃牌中","Analyzing discards") or
            forecast.err and tr("弃牌估算不可用","Unavailable") or tr("暂无更优弃法","No better discard found"),gray) end
    end
    local j=A.joint and A.joint.result
    if j then
        gfx.origin()
        panel("joint",w-772*s,h*0.265+(forecast and 142*s or 0),j.changed and 108 or 46)
        gfx.rectangle("fill",0,0,372,j.changed and 108 or 46,12,12)
        line(9,(j.full and tr("联合枚举 ","Exhaustive ") or tr("联合近似 ","Approx. "))..
            (j.changed and range(j.lo,j.hi) or tr("未找到更优解","No improvement")),j.changed and mint or gray)
        if j.changed then
            line(41,tr("出牌顺序  ","Play # ")..table.concat(j.ids," "),white)
            line(73,tr("小丑牌序  ","Jokers # ")..table.concat(j.order," "),gold)
        end
    end
    if A.route then
        local r=A.route.result
        local offset=(forecast and 142 or 0)+(j and (j.changed and 116 or 54) or 0)
        local height=r and 135 or 45
        panel("route",w-772*s,h*0.265+offset*s,height)
        gfx.rectangle("fill",0,0,372,height,12,12)
        if r then
            line(8,tr("本关达标 ","Clear blind ")..r.hit.."/"..r.n.."  "..string.format("%.0f%%",100*r.hit/r.n),mint)
            line(39,(r.drop and tr("先弃牌位 ","Discard # ") or tr("建议首手牌位 ","First play # "))..table.concat(r.ids," "),gold)
            local values={}
            for i,v in ipairs(r.steps) do values[i]=num(v) end
            line(70,tr("逐手均分 ","Means ")..table.concat(values," / "),white)
            line(101,tr("最多 ","Up to ")..r.limit..tr(" 手 · 含弃牌模拟"," plays · simulated discards"),gray)
        else
            line(9,A.route.co and tr("推演剩余出牌中","Forecasting") or tr("本关暂不估算","Forecast unavailable"),gray)
        end
    end
    local pick=A.picks[A.page]
    if pick then
        gfx.origin()
        gfx.setLineWidth(3*s)
        gfx.setColor(unpack(gold))
        for _,idx in ipairs(pick.ids) do
            local c=live.hand.cards[idx]
            if c and c.VT and live.ROOM then
                local unit=live.TILESCALE*live.TILESIZE
                local x=(live.ROOM.T.x+c.VT.x+c.VT.w*0.3)*unit
                local y=(live.ROOM.T.y+c.VT.y)*unit
                gfx.circle("fill",x,y-9*s,6*s)
            end
        end
    end
end
love.update=function(dt)
    origUpdate(dt)
    pcall(historyTick,_G.G)
    if UI.menu then
        if pilot.on then pilot.stop("settings") end
        return
    end
    local ok,err=pcall(update,_G.G)
    if not dropSelection() then UI.drop=nil end
    if ok and A.active and not dropSelection() then
        local sorted,reason=pcall(sortTick,_G.G)
        if not sorted then
            resetSort()
            S.status="skip"
            if S.err~=reason then print("[Hand Advisor sort]",reason);S.err=reason end
        end
    else
        resetSort()
    end
    if ok and A.active then
        local success,err=pcall(contributions,_G.G)
        if not success then A.impacts=nil;A.impactError=err end
    else A.impacts=nil end
    if ok then
        local worked,reason=pcall(function() discardTick(_G.G);shopTick(_G.G);jointTick(_G.G);bossTick(_G.G) end)
        if not worked then A.shop,A.discard=nil,nil;A.forecastError=reason end
    else A.shop,A.discard=nil,nil end
    local fine,errTip=pcall(adviceTick,_G.G)
    if not fine then A.tip=nil;A.tipError=errTip end
    if A.tip then
        local okNote,note=pcall(function()return conversion(_G.G,A.tip.target,profile(_G.G))end)
        if okNote and note then table.insert(A.tip.lines,math.min(2,#A.tip.lines+1),{text=note,accent=true}) end
    end
    if not pcall(market.watch,_G.G) then market.job=nil end
    local economyOk,econErr=pcall(economyTick,_G.G)
    if not economyOk then A.budget=nil;A.economyError=econErr end
    local pathOK,pathErr=pcall(routeTick,_G.G)
    if not pathOK then A.route=nil;A.pathError=pathErr end
    if pilot.on then
        if not ok then pilot.stop("forecast error")
        else
            local success,why=pcall(pilot.tick,_G.G)
            if not success then pilot.stop("error "..tostring(why):sub(-85)) end
        end
    end
    if not ok then
        A.active=false
        if err~=A.updateError then print("[Hand Advisor]",err);A.updateError=err end
    end
end
love.draw=function()
    origDraw()
    UI.zones={}
    if not UI.menu and (not A.visible or not (A.active or A.shop or A.boss or A.tip or A.budget or pilot.on or pilot.message)) then return end
    gfx.push("all")
    local ok,err=pcall(render,_G.G)
    if ok and love.mouse and not love.mouse.isVisible() then
        local x,y=love.mouse.getPosition()
        if UI.menu or hit(x,y) or UI.drag then
            gfx.origin()
            gfx.setColor(0.03,0.07,0.10,1);gfx.circle("fill",x,y,6)
            gfx.setColor(0.42,1,0.79,1);gfx.circle("fill",x,y,4)
        end
    end
    gfx.pop()
    if not ok and err~=A.drawError then print("[Hand Advisor]",err);A.drawError=err end
end
love.keypressed=function(key,scan,repeatKey)
    if UI.menu and UI.capture then
        if not repeatKey then bindKey(key) end
        return
    end
    local raw=key
    key=binding(raw) or (raw=="escape" and raw or "")
    if key=="f3" or (UI.menu and key=="escape") then
        if not repeatKey then openMenu() end
        return
    end
    if UI.menu then return end
    if key=="f10" then
        if not repeatKey then pilot.toggle(_G.G) end
        return
    end
    if pilot.on and not repeatKey and key~="" then pilot.stop("manual") end
    if key=="f1" or key=="f2" then
        if not repeatKey then quickPick(_G.G,key=="f2") end
        return
    end
    if key=="f6" or key=="f7" or key=="f8" or key=="f9" then
        if repeatKey then return end
        if key=="f9" then toggleSort()
        elseif key=="f6" then resetSort();A.visible=not A.visible
        elseif key=="f8" then privacy()
        else A.page=(A.page+1)%(#A.picks+1) end
        return
    end
    return origKey(raw,scan,repeatKey)
end
