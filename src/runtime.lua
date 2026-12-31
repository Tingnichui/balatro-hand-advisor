local game = require("src.game")
local tactics = require("src.tactics")
local market = require("src.market")
local panel=require("src.panel")
local runtime = {}

local function button(box,id,action)
    local b=box and box:get_UIE_by_ID(id)
    if b and b.config.button==action then return b end
end

local function findButton(node,action)
    if node.config and node.config.button==action then return node end
    for _,child in pairs(node.children or {}) do
        local b=findButton(child,action)
        if b then return b end
    end
end

local function nextAction(v,p)
    local state,s=v.STATE,v.STATES
    local g=v.GAME
    if state==s.BLIND_SELECT then
        local k=g.blind_on_deck
        local box=k and v.blind_select_opts and v.blind_select_opts[k:lower()]
        local b=button(box,"select_blind_button","select_blind")
        if not b or b.config.ref_table~=v.P_BLINDS[g.round_resets.blind_choices[k]] then return end
        for _,j in ipairs(v.jokers.cards) do
            if j.facing~="back" and #v.jokers.cards>1 and
                (j.config.center.key=="j_ceremonial" or j.config.center.key=="j_madness") then
                return {kind="review",reason="destructive joker"}
            end
        end
        local kind=market.blind(v)
        if kind=="reroll_boss" then
            for _,ui in ipairs(v.I.UIBOX) do
                local e=not ui.REMOVED and ui.UIRoot and findButton(ui.UIRoot,"reroll_boss")
                if e then
                    return {kind=kind,button=e,reason="boss risk"}
                end
            end
            kind="blind"
        end
        if kind=="skip" then
            local container=box:get_UIE_by_ID("tag_container")
            local skip=container and findButton(container,"skip_blind")
            if skip then b=skip else kind="blind" end
        end
        return {kind=kind,button=b,reason=k}
    elseif state==s.ROUND_EVAL and v.round_eval then
        local b=button(v.round_eval,"cash_out_button","cash_out")
        for _,box in ipairs(v.I.UIBOX) do
            if not b and not box.REMOVED and box.UIRoot then b=button(box,"cash_out_button","cash_out") end
        end
        if b then return {kind="cash",button=b} end
    elseif state==s.SHOP then
        local b=button(v.shop,"next_round_button","toggle_shop")
        if not b or not v.shop_jokers then return end
        if p.purchase then
            local c=p.purchase
            assert(c.area==v.shop_jokers and c.cost==p.cost and market.fits(v.jokers,c)
                and c.cost<=g.dollars-g.bankrupt_at,"sold, offer changed")
            return {kind="buy",card=c}
        end
        local a=market.held(v) or market.shop(v,p.rolls)
        if a.kind=="leave" then a.button=b end
        return a
    elseif state==s.BUFFOON_PACK or state==s.TAROT_PACK or state==s.SPECTRAL_PACK
        or state==s.PLANET_PACK or state==s.STANDARD_PACK then
        if v.pack_cards and #v.pack_cards.cards>0 then return market.pack(v) end
    end
end

local actions={
    play={"play_cards_from_highlighted","can_play"},discard={"discard_cards_from_highlighted","can_discard"},
    buy={"buy_from_shop","can_buy"},sell={"sell_card","can_sell_card"},release={"sell_card","can_sell_card"},
    use={"use_card","can_use_consumeable"},take={"use_card","can_select_card"},
    pack={"use_card","can_open"},voucher={"use_card","can_redeem"},
    skip_pack={"skip_booster","can_skip_booster"},roll={"reroll_shop","can_reroll"},
    leave={"toggle_shop"},blind={"select_blind"},cash={"cash_out"},skip={"skip_blind"},
    reroll_boss={"reroll_boss","reroll_boss_button"}
}

local function describe(a)
    if not a then return "" end
    local text=a.kind.." "..table.concat(a.slots or {},",").." "..(a.reason or "")
    if a.hits and a.cases>1 then text=text.."  "..a.hits.."/"..a.cases
    elseif a.lo then text=text.."  "..a.lo.."-"..a.hi
    elseif a.score then text=text.."  "..math.floor(a.score) end
    return text
end

local function log(p,event,text)
    local line=table.concat({p.count,event,tostring(text):gsub("[\r\n\t]"," "):sub(1,250)},"\t")
    assert(love.filesystem.append("advisor-core.tsv",line.."\n"))
end

local function submit(v,p,a)
    local g,kind=v.GAME,a.kind
    local state,r=v.STATE,g.current_round
    local card=a.victim or a.card
    local area=card and card.area
    local hands,drops,deck=r.hands_left,r.discards_left,g.blind_on_deck
    local first=kind=="roll" and v.shop_jokers and v.shop_jokers.cards[1]
    local boss=g.round_resets.blind_choices.Boss
    p.count=p.count+1
    local detail=describe(a)
    if kind=="play" then detail=detail.." "..g.blind.name end
    if kind=="take" then detail=detail.." "..card.config.center.key end
    log(p,"request",detail)
    if kind=="order" then
        local target=v[a.area]
        local i,j=a.slots[1],a.slots[2]
        local x,y=target.cards[i],target.cards[j]
        assert(not x.pinned and not y.pinned and p.orders<8,"order limit")
        target.cards[i],target.cards[j]=y,x
        target:align_cards()
        p.orders=p.orders+1
        p.check=function() return target.cards[i]==y and target.cards[j]==x end
    else
        local spec=assert(actions[kind])
        local e=a.button or {config={ref_table=card}}
        if kind=="sell" then p.purchase,p.cost=a.card,a.card.cost end
        if a.slots then
            if kind=="use" then p.targets={} end
            for _,i in ipairs(a.slots) do
                local c=v.hand.cards[i]
                if not c.highlighted then
                    v.hand:add_to_highlighted(c,true)
                    if p.targets then p.targets[c]=true end
                end
            end
            if #v.hand.highlighted~=#a.slots then v.hand:unhighlight_all() error("selection changed") end
        end
        if spec[2] then
            v.FUNCS[spec[2]](e)
            if e.config.button~=spec[1] then
                if a.slots then v.hand:unhighlight_all() end
                error("blocked "..kind)
            end
        end
        p.check=function()
            if kind=="play" then return r.hands_left<hands end
            if kind=="discard" then return r.discards_left<drops end
            if kind=="buy" then return card.area==v.jokers or card.area==v.consumeables end
            if kind=="sell" then return card.area~=area and market.fits(v.jokers,a.card) end
            if kind=="skip" then return g.blind_on_deck~=deck end
            if kind=="reroll_boss" then return g.round_resets.blind_choices.Boss~=boss end
            if kind=="roll" then return v.shop_jokers and v.shop_jokers.cards[1] and v.shop_jokers.cards[1]~=first end
            return v.STATE~=state or (card and card.area~=area)
        end
        assert(v.FUNCS[spec[1]](e)~=false,"rejected "..kind)
    end
    p.sent,p.action=p.time,kind
end

-- Yield between evaluations, never midway through a card effect.
local sliceSeconds=0.002
local function handJob(v,p,view,token)
    local deadline
    local function expired() return p.clock()>=deadline end
    if not view.blocked then
        local job,why=p.observer.start(token,16)
        if not job then return nil,why end
        return function()
            deadline=p.clock()+sliceSeconds
            local r,status=job.step(4096,expired)
            if not r then return nil,status end
            local d=r.decision
            local a=d.best
            a.reason=d.inconclusive and "no sample hit" or r.scope
            a.alternative=d.alternative
            return a
        end
    end
    local worlds
    if view.hidden>0 or view.blocked=="hidden_joker" then
        local why
        worlds,why=p.observer.worlds(token,v,8)
        if not worlds then return nil,why end
    end
    local thread=coroutine.create(function()
        local work=0
        return tactics.choose(v,function()
            work=work+1
            if work>=24 or expired() then
                work=0
                coroutine.yield(nil,"pending")
            end
        end,worlds,function() return p.observer.worlds(token,v,4) end)
    end)
    return function()
        deadline=p.clock()+sliceSeconds
        local ok,a,status=coroutine.resume(thread)
        if not ok then error(a) end
        return a,status
    end
end

local function update(v,p,dt)
    p.time=p.time+dt
    if not v or not v.GAME or not v.hand or not v.STATES then return end
    local view,token=p.observer.read(v)
    if token~=p.token then p.token,p.job,p.plan,p.reason=token,nil,nil,nil end
    if not p.on and not p.visible then return end
    -- Vanilla sets won before resolving a failed final boss. Wait for the outcome.
    local lost=v.STATE==v.STATES.GAME_OVER or v.STATE==v.STATES.MENU
    local won=v.GAME.won and v.STATE==v.STATES.ROUND_EVAL
    if lost or won then
        if p.on then p.stop(lost and "ended" or "won") end
        return
    end
    if p.check then
        if p.check() then
            log(p,"confirmed",p.action)
            if p.action=="cash" then p.clears=p.clears+1 p.rolls=0 end
            if p.action=="roll" then p.rolls=p.rolls+1 end
            if p.action=="buy" then p.purchase=nil end
            if p.action~="order" then p.orders=0 end
            p.check,p.plan,p.job,p.reason=nil,nil,nil,nil
            p.ready=p.time+0.65
        elseif p.time-p.sent>12 then p.stop("timeout "..p.action) end
        return
    end
    local ctrl=v.CONTROLLER or {}
    if not v.STATE_COMPLETE or v.SETTINGS.paused or v.OVERLAY_MENU or ctrl.locked
        or (ctrl.dragging and ctrl.dragging.target) or (v.GAME.STOP_USE or 0)>0 or p.time<p.ready then return end
    -- Aura can leave our own target highlighted in a multi-pick pack.
    if p.on and p.targets then
        for i=#v.hand.highlighted,1,-1 do
            local card=v.hand.highlighted[i]
            if p.targets[card] and not card.ability.forced_selection then
                v.hand:remove_from_highlighted(card,true)
            end
        end
        p.targets=nil
    end
    -- Resume manual suggestions in the same hand after stopping the pilot.
    if view and not p.on and p.reason=="manual" then p.reason=nil end
    if view then
        if v.GAME.blind.block_play then return end
        if not p.plan and not p.reason then
            if view.blocked~="hidden_joker" then p.plan=market.release(v) or market.held(v) end
            if not p.plan then
                if not p.job then p.job,p.reason=handJob(v,p,view,token) end
                if p.job then
                    local a,status=p.job()
                    if status=="pending" then return end
                    p.job,p.plan,p.reason=nil,a,status
                end
            end
        end
        if p.reason and p.on then return p.stop(p.reason) end
    else
        p.plan=nextAction(v,p)
    end
    if p.on and not p.plan and not p.job and p.time-p.ready>30 then
        return p.stop("no confirmed action")
    end
    if p.on and p.plan then
        for _,c in ipairs(v.hand.highlighted) do
            if c.facing=="back" or not c.ability.forced_selection then return p.stop("manual selection") end
        end
        if p.plan.kind=="review" then return p.stop(p.plan.reason) end
        submit(v,p,p.plan)
    end
end

function runtime.install()
    local p={visible=true,on=false,time=0,count=0,clears=0,rolls=0,orders=0,ready=0,observer=game.new()}
    function p.stop(reason)
        p.targets=nil
        p.on,p.check,p.purchase,p.job,p.plan=false,nil,nil,nil,nil
        p.reason=reason
        pcall(log,p,"stop",reason)
    end
    function BHA_audit(phase,actual)
        if not p.on then return end
        if phase=="start" then
            local a=p.plan
            p.prediction=a and a.kind=="play" and a
        elseif phase=="end" and p.prediction then
            local a=p.prediction
            p.prediction=nil
            local lo,hi=a.lo or a.score,a.hi or a.score
            local status="sample"
            if lo and hi and a.reason~="sampled effects" then
                status=(actual<lo or actual>hi) and "mismatch" or "match"
            end
            local ok=pcall(log,p,"score",status.." "..actual)
            if not ok then p.stop("log failed") end
        end
    end
    local clock=love.timer.getTime
    p.clock=clock
    p.slowest=0
    local step,draw,key,mouse=love.update,love.draw,love.keypressed,love.mousepressed
    love.update=function(dt)
        step(dt)
        if p.fault then return end
        p.lastStep=0
        local start=clock()
        local ok,err=pcall(update,G,p,dt)
        p.lastStep=clock()-start
        p.slowest=math.max(p.slowest,p.lastStep)
        if not ok then p.stop(tostring(err)) p.fault=true end
    end
    love.keypressed=function(k,scan,rep)
        if k=="f10" and rep then return end
        if k=="f10" then
            if p.on then p.stop("manual")
            else
                p.on,p.reason,p.plan,p.job,p.fault=true,nil,nil,nil,nil
                p.ready=p.time+0.3
            end
            return
        end
        if k=="f6" and not rep then p.visible=not p.visible return end
        if p.on and not rep then p.stop("manual") end
        return key(k,scan,rep)
    end
    love.mousepressed=function(...)
        if p.on then p.stop("manual") end
        if mouse then return mouse(...) end
    end
    love.draw=function()
        draw()
        if p.visible then panel.draw(p,G) end
    end
    return p
end
return runtime
