-- One native action in flight. Never persist permission to play.
local pilot={path="hand-advisor-pilot.tsv",count=0}
do
local P=pilot
local function row(area)
    local out={}
    for _,c in ipairs(items(area)) do
        local b=c.base or {}
        local id=b.suit and (b.suit..":"..tostring(b.id)) or keyOf(c)
        out[#out+1]=c.facing=="back" and "?" or
            (id..(b.suit and (":"..tostring(c.ability.effect or "")..":"..tostring(c.seal or "")) or "")..(slot(c)>0 and "+" or "")..(c.edition and ":"..tostring(c.edition.type or "edition") or "")..(c.debuff and "!" or "")..(c.cost and "@"..c.cost or ""))
    end
    return table.concat(out,",")
end
local function log(kind,detail,actual)
    local v=_G.G
    local g=v.GAME
    local r=g.current_round or {}
    local opts={}
    if A.active and not A.pause then
        for _,x in ipairs(A.picks) do
            opts[#opts+1]=x.name..":"..table.concat(x.ids,",").."="..x.lo.."~"..x.hi
        end
        if A.route and A.route.result then opts[#opts+1]=A.route.result.trace end
        local d=A.discard and A.discard.result
        if d then opts[#opts+1]="drop:"..table.concat(d.ids,",").." avg="..d.mean.." rate="..d.rate end
    end
    for _,hint in ipairs({A.budget or false,A.tip or false,A.boss or false}) do
        if hint then
            for _,line in ipairs(hint.lines or {}) do
                if type(line)=="table" and line.text then opts[#opts+1]=line.text end
            end
        end
    end
    local t={P.id,P.count,os.time(),kind,P.action or "",detail or "",g.round_resets.ante or 0,g.round or 0,
        v.STATE,g.dollars or 0,g.chips or 0,r.hands_left or 0,r.discards_left or 0,P.lo or "",P.hi or "",
        actual or "",row(v.hand),row(v.jokers),table.concat(opts,";"),row(v.shop_jokers),row(v.pack_cards),
        row(v.consumeables),row(v.shop_booster),row(v.shop_vouchers),v.jokers.config.card_limit or 0,
        (g.blind and g.blind.name) or "",(g.blind and g.blind.chips) or 0,
        math.floor(1000*(love.timer.getTime()-(P.since or love.timer.getTime())))}
    t[29]=P.run or P.id
    t[30]=P.plan and table.concat(P.plan.trace,";") or ""
    t[31]=r.reroll_cost or ""
    t[32]=P.plan and P.plan.kind or ""
    t[33]=g.interest_cap or 25
    for i,x in ipairs(t) do t[i]=tostring(x):gsub("[\t\r\n]"," ") end
    local info=love.filesystem.getInfo(P.path)
    assert(not info or info.size<16777216,"log full")
    assert(love.filesystem.append(P.path,table.concat(t,"\t").."\n"))
end
local function report(reason)
    local lines={"Session "..P.id, "Stop: "..reason,"Actions requested: "..P.count,
        "Scores: "..P.scored.." / outside preview: "..P.misses,
        "Confirmed actions:"}
    for k,n in pairs(P.stats) do lines[#lines+1]=k.." "..n end
    if P.misses>0 then lines[#lines+1]="Review scoring rules for mismatch events." end
    if reason:find("timeout") then lines[#lines+1]="Inspect pending state and native action confirmation." end
    assert(writeFile("hand-advisor-review.txt",table.concat(lines,"\n")))
end
local function stop(reason)
    P.on=false
    P.message=reason
    P.wait,P.purchase,P.sim=nil,nil,nil
    P.score=nil
    if P.id and (not pcall(log,"stop",reason) or not pcall(report,reason)) then P.message=L("日志写入失败","Log unavailable") end
    P.id,P.game,P.rolled=nil,nil,nil
end
P.stop=stop
function P.toggle(v)
    if P.on then return stop(L("手动停止","Stopped")) end
    if not v or not v.GAME or not v.GAME.current_round or not v.jokers or not A.visible or
        (v.STAGE and v.STAGES and v.STAGE~=v.STAGES.RUN) then return end
    local now=love.timer.getTime()
    P.id=tostring(os.time()).."-"..math.floor(now*1000)
    if P.lastGame~=v.GAME then
        P.lastGame,P.run=v.GAME,P.id
    end
    P.plan=nil
    P.stats,P.scored,P.misses={},0,0
    P.on,P.game,P.count,P.since,P.state=true,v.GAME,0,now,nil
    P.action,P.message,P.lo,P.hi=nil,nil,nil,nil
    if not pcall(log,"start","v0.37.0") then stop(L("日志写入失败","Log unavailable")) end
end
function P.settle(actual)
    if P.on and P.score then
        P.score=false
        P.scored=P.scored+1
        local miss=actual<P.lo or actual>P.hi
        if miss then P.misses=P.misses+1 end
        log("score",miss and "mismatch" or "ok",actual)
    end
end
local function button(box,id,name)
    local b=box and box:get_UIE_by_ID(id)
    if b and b.config.button==name then return b end
end
local function send(v,name,why,done,e,check)
    e=e or {config={}}
    if check then
        v.FUNCS[check](e)
        if e.config.button~=name then return stop("blocked: "..name) end
    end
    P.count=P.count+1
    P.action=name
    P.wait=done
    P.message=why
    log("request",why)
    P.since=love.timer.getTime()
    if v.FUNCS[name](e)==false then stop("rejected: "..name) end
end
local function use(v,c,why,check)
    local area=c.area
    local state=v.STATE
    if not area or c:check_use() then return end
    send(v,"use_card",why,function()return c.area~=area or v.STATE~=state end,{config={ref_table=c}},check)
end
local function apply(v,c,ids)
    local h=v.hand
    if ids then
        if #h.highlighted>0 then return stop("manual selection") end
        for _,i in ipairs(ids) do h:add_to_highlighted(h.cards[i],true) end
        if #h.highlighted~=#ids or not c:can_use_consumeable() then
            h:unhighlight_all()
            return stop("target unavailable")
        end
    end
    return use(v,c,localized(c)..(ids and " #"..table.concat(ids,",") or ""),"can_use_consumeable")
end
local function pack(v)
    if #items(v.pack_cards)==0 then return end
    if v.STATE==v.STATES.TAROT_PACK or v.STATE==v.STATES.SPECTRAL_PACK then
        if #items(v.hand)==0 and v.hand.config.card_limit>0 then return end
    end
    local c=A.tip and A.tip.pick
    if not A.tip then return end
    if not c or c.area~=v.pack_cards then
        return send(v,"skip_booster",L("无合适目标","Skip pack"),function()return not v.pack_cards or #items(v.pack_cards)==0 or v.STATE==v.STATES.SHOP end,nil,"can_skip_booster")
    end
    if c.ability.set=="Joker" or v.STATE==v.STATES.STANDARD_PACK then
        return use(v,c,localized(c),"can_select_card")
    end
    local ids=market.targets(v,c)
    if not ids and not market.simple(v,c) then return stop("pack changed") end
    return apply(v,c,ids)
end
local function shop(v)
    local nextButton=button(v.shop,"next_round_button","toggle_shop")
    if not nextButton or not v.shop_jokers then return end
    local g=v.GAME
    local free=v.jokers.config.card_limit-#v.jokers.cards
    if market.job and market.job.co then return end
    local plan=budget(v)
    P.plan=plan
    local c=plan.card
    if P.purchase then
        c=P.purchase
        if c.area~=v.shop_jokers or free<1 or c.cost>g.dollars then return stop("offer changed") end
        plan.kind="buy"
        P.purchase=nil
    else
        for _,held in ipairs(items(v.consumeables)) do
            if market.simple(v,held) and held:can_use_consumeable() then
                plan.kind="use"
                return apply(v,held)
            end
        end
    end
    if plan.kind=="swap" then
        if c.area~=v.shop_jokers or c.cost>g.dollars or free~=0 then return stop("offer changed") end
        local victim
        for _,j in ipairs(v.jokers.cards) do
            if j.debuff and market.replaceable(v,j) then victim=j;break end
        end
        if not victim then
            local key=signature(v)..tostring(c)..":"..c.cost
            if not P.sim or P.sim.key~=key then
                P.sim={key=key,co=coroutine.create(function()return shopEstimate(v,c,market.replaceable)end)}
            end
            if P.sim.co then slice(P.sim);return end
            local r=P.sim.result
            if not r or not r.victim or r.after<=r.before*1.15 then
                market.skipped[c]=true
                log("reject","swap under 15% or unknown")
                return
            end
            victim=r.victim
            table.insert(plan.trace,"swap="..r.before.."->"..r.after)
        end
        if victim.area~=v.jokers or not market.replaceable(v,victim) or not victim:can_sell_card() then return stop("protected") end
        P.purchase=c
        return send(v,"sell_card",localized(victim).." → "..localized(c),
            function()return victim.area~=v.jokers and #v.jokers.cards<v.jokers.config.card_limit end,
            {config={ref_table=victim}},"can_sell_card")
    elseif plan.kind=="buy" then
        if c.area~=v.shop_jokers or c.cost>g.dollars then return stop("offer changed") end
        local dest=c.ability.set=="Joker" and v.jokers or v.consumeables
        if #dest.cards>=dest.config.card_limit+slot(c) then return stop("full") end
        return send(v,"buy_from_shop",localized(c),function()return c.area==dest end,{config={ref_table=c}},"can_buy")
    elseif plan.kind=="pack" or plan.kind=="voucher" then
        if c.area~=(plan.kind=="pack" and v.shop_booster or v.shop_vouchers) then return stop("offer changed") end
        return use(v,c,plan.why,plan.kind=="pack" and "can_open" or "can_redeem")
    elseif plan.kind=="roll" then
        local old=v.shop_jokers.cards[1]
        market.rolls=market.rolls+1
        return send(v,"reroll_shop",plan.why,function()
            return v.shop_jokers and v.shop_jokers.cards[1] and v.shop_jokers.cards[1]~=old end,nil,"can_reroll")
    end
    if plan.review then return stop(L("满槽，请评估替换","Review replacement")) end
    return send(v,"toggle_shop",plan.why,function()return v.STATE~=v.STATES.SHOP end,nextButton)
end
local function hand(v)
    if A.pause then return stop("pause: "..A.pause) end
    for _,area in ipairs({v.hand,v.jokers}) do
        for _,c in ipairs(area.cards) do if c.facing=="back" then return stop("hidden") end end
    end
    if not A.active or A.next or S.job or (S.status=="wait" and #v.jokers.cards>=2 and S.start and love.timer.getTime()-S.start<0.4) or A.need<=0 or
       (A.discard and A.discard.co) then return end
    if #v.hand.highlighted==0 then
        for _,c in ipairs(items(v.consumeables)) do
            local ids=market.targets(v,c)
            if ids then return apply(v,c,ids) end
        end
    end
    local best=A.picks[1]
    if A.failed or not best or (A.discard and A.discard.err) then return stop("no reliable play") end
    local d=A.discard and A.discard.result
    local r=v.GAME.current_round
    local drop=d and best.lo<A.need and (d.rescue or
        (d.mean>best.lo*1.15 and (best.lo*r.hands_left<A.need or d.rate>=0.45)))
    local path=A.route and A.route.key==A.key and A.route
    if path and path.co then return end
    local route=path and path.result
    if route then
        drop=route.drop or false
        best=A.picks[route.index or 1]
    end
    A.page=route and route.index or 1
    if not selectCards(v,drop,route) then return stop("selection changed") end
    local n=r.discards_left
    if drop then
        return send(v,"discard_cards_from_highlighted",L("弃牌 ","Discard ")..table.concat((route or d).ids,","),
            function() return r.discards_left<n end,nil,"can_discard")
    end
    A.selected,A.current=table.concat(best.ids,","),best
    P.lo,P.hi,P.score=best.lo,best.hi,true
    send(v,"play_cards_from_highlighted",handWord(best.name).." "..best.lo,
        function() return not P.score end,nil,"can_play")
end
local function risky(c)
    local k=keyOf(c)
    return k=="j_dagger" or k=="j_madness" or k=="j_ceremonial_dagger"
end
function P.tick(v)
    if not P.on then return end
    if not v or v.GAME~=P.game or not A.visible or UI.menu or UI.drag then return stop("interrupted") end
    local s,t=v.STATE,v.STATES
    local now=love.timer.getTime()
    if s==t.GAME_OVER or s==t.MENU then return stop(v.GAME.won and "won" or "ended") end
    if s~=t.SHOP then P.sim=nil end
    if P.wait then
        if P.wait() then
            P.stats[P.action]=(P.stats[P.action] or 0)+1
            log("confirmed",P.message)
            P.wait,P.lo,P.hi,P.state,P.plan=nil,nil,nil,nil,nil
        elseif now-P.since>25 then return stop("timeout: "..P.action)
        else return end
    end
    if v.GAME.won then return stop("won") end
    if v.SETTINGS.paused or v.OVERLAY_MENU then return stop("paused") end
    if P.state~=s then P.state,P.since=s,now;return end
    if now-P.since>25 and not (market.job and market.job.co) and not (A.route and A.route.co) and not (P.sim and P.sim.co) and not (s==t.SELECTING_HAND and (A.next or S.job or (A.discard and A.discard.co))) then return stop("timeout: state "..s) end
    if now-P.since>90 then return stop("timeout: search") end
    local ctrl=v.CONTROLLER or {}
    if now-P.since<1.1 or v.STATE_COMPLETE==false or ctrl.locked or
       (ctrl.dragging and ctrl.dragging.target) or (v.GAME.STOP_USE or 0)>0 then return end
    if s==t.SELECTING_HAND then return hand(v)
    elseif s==t.BLIND_SELECT then
        for _,c in ipairs(items(v.jokers)) do
            if risky(c) and #v.jokers.cards>1 then return stop(L("选盲注可能销毁小丑牌","Destructive Joker")) end
        end
        local k=v.GAME.blind_on_deck
        local box=k and v.blind_select_opts and v.blind_select_opts[k:lower()]
        local b=button(box,"select_blind_button","select_blind")
        if b and v.blind_select and b.config.ref_table==v.P_BLINDS[v.GAME.round_resets.blind_choices[k]] then
            return send(v,"select_blind",k,function()return v.STATE~=s end,b)
        end
    elseif s==t.ROUND_EVAL then
        local b=button(v.round_eval,"cash_out_button","cash_out")
        if not b and v.round_eval then
            for _,box in ipairs(v.I and v.I.UIBOX or {}) do
                if not box.REMOVED and box.UIRoot then
                    b=button(box,"cash_out_button","cash_out")
                    if b then break end
                end
            end
        end
        if b then return send(v,"cash_out",L("结算","Cash out"),function()return v.STATE~=s end,b) end
    elseif s==t.SHOP then return shop(v)
    elseif s==t.BUFFOON_PACK or s==t.PLANET_PACK or s==t.TAROT_PACK or s==t.SPECTRAL_PACK or s==t.STANDARD_PACK then return pack(v)
    end
end
end
