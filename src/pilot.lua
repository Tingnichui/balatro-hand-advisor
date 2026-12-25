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
            (id..(slot(c)>0 and "+" or "")..(c.debuff and "!" or "")..(c.cost and "@"..c.cost or ""))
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
    P.wait=nil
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
    P.stats,P.scored,P.misses={},0,0
    P.on,P.game,P.count,P.since,P.state=true,v.GAME,0,now,nil
    P.action,P.message,P.lo,P.hi=nil,nil,nil,nil
    if not pcall(log,"start","v0.20.0") then stop(L("日志写入失败","Log unavailable")) end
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
local function hand(v)
    if A.pause then return stop("pause: "..A.pause) end
    for _,area in ipairs({v.hand,v.jokers}) do
        for _,c in ipairs(area.cards) do if c.facing=="back" then return stop("hidden") end end
    end
    if not A.active or A.next or S.job or (S.status=="wait" and #v.jokers.cards>=2 and S.start and love.timer.getTime()-S.start<0.4) or A.need<=0 or
       (A.discard and A.discard.co) then return end
    local best=A.picks[1]
    if A.failed or not best or (A.discard and A.discard.err) then return stop("no reliable play") end
    local d=A.discard and A.discard.result
    local r=v.GAME.current_round
    local drop=d and best.lo<A.need and d.mean>best.lo*1.15 and
        (best.lo*r.hands_left<A.need or d.rate>=0.45)
    A.page=1
    if not selectCards(v,drop) then return stop("selection changed") end
    local n=r.discards_left
    if drop then
        return send(v,"discard_cards_from_highlighted",L("弃牌 ","Discard ")..table.concat(d.ids,","),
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
local function usable(c)
    return not (risky(c) or keyOf(c)=="j_credit_card" or c.ability.eternal or c.ability.rental or c.ability.perishable or c.debuff or c.facing=="back")
end
local function use(v,c,why,check)
    local area=c.area
    local state=v.STATE
    if not area or c:check_use() then return end
    send(v,"use_card",why,function()return c.area~=area or v.STATE~=state end,{config={ref_table=c}},check)
end
local function consumable(v,c)
    local k=keyOf(c)
    if c.debuff or c.facing=="back" then return false end
    return c.ability.set=="Planet" or k=="c_black_hole" or k=="c_temperance" or
        (k=="c_hermit" and v.GAME.dollars>=10) or
        ((k=="c_judgement" or k=="c_soul") and #v.jokers.cards<v.jokers.config.card_limit)
end
local function pack(v)
    local best,high=nil,-1
    for _,c in ipairs(items(v.pack_cards)) do
        if c.facing~="back" and (consumable(v,c) or c.ability.set=="Joker" and usable(c) or v.STATE==v.STATES.STANDARD_PACK) then
            local n=rankOffer(v,c,true)
            if n>high then best,high=c,n end
        end
    end
    if #items(v.pack_cards)==0 then return end
    if v.STATE==v.STATES.STANDARD_PACK and high<60 then
        return send(v,"skip_booster",L("跳过普通牌","Skip plain cards"),function()return v.STATE~=v.STATES.STANDARD_PACK end,nil,"can_skip_booster")
    end
    if not best or high<=0 then return stop(L("卡包需手选","Choose pack card")) end
    use(v,best,localized(best),(best.ability.set=="Joker" or v.STATE==v.STATES.STANDARD_PACK) and "can_select_card" or "can_use_consumeable")
end
local function shop(v)
    local nextButton=button(v.shop,"next_round_button","toggle_shop")
    if not nextButton or not v.shop_jokers then return end
    local g=v.GAME
    local free=v.jokers.config.card_limit-#v.jokers.cards
    local reserve=#v.jokers.cards<2 and 0 or math.min(25,math.floor(g.dollars/5)*5)
    for _,c in ipairs(items(v.consumeables)) do
        if consumable(v,c) and c:can_use_consumeable() then
            return use(v,c,localized(c),"can_use_consumeable")
        end
    end
    local best,value=nil,0
    for _,c in ipairs(items(v.shop_jokers)) do
        if c.area==v.shop_jokers and c.ability.set=="Joker" and usable(c) and free+slot(c)>0
            and c.cost<=g.dollars-reserve then
            local n=rankOffer(v,c,false)-c.cost*2
            if n>value and (n>=43 or #v.jokers.cards<2) then best,value=c,n end
        end
    end
    if best then
        return send(v,"buy_from_shop",localized(best),function()return best.area==v.jokers end,
            {config={ref_table=best}},"can_buy")
    end
    for _,c in ipairs(items(v.shop_booster)) do
        local k=c.config.center.kind
        if c.cost<=g.dollars-reserve and ((k=="Buffoon" and free>0) or
            (k=="Celestial" and #v.jokers.cards>0)) then
            return use(v,c,localized(c),"can_open")
        end
    end
    -- The only automatic sale is a fully expired, unmodified Joker for an affordable upgrade.
    if free==0 then
        for _,offer in ipairs(items(v.shop_jokers)) do
            if offer.area==v.shop_jokers and offer.ability.set=="Joker" and usable(offer) and
                slot(offer)==0 and offer.cost<=g.dollars-reserve and rankOffer(v,offer,false)>=70 then
                for _,old in ipairs(v.jokers.cards) do
                    if old.ability.perishable and old.ability.perish_tally==0 and old.debuff and
                        not old.edition and not old.ability.eternal and old.facing~="back" and old.area==v.jokers and
                        old:can_sell_card() then
                        return send(v,"sell_card",L("已失效 ","Expired ")..localized(old),
                            function()return old.area~=v.jokers and #v.jokers.cards<v.jokers.config.card_limit end,
                            {config={ref_table=old}},"can_sell_card")
                    end
                end
            end
        end
    end
    local cost=g.current_round.reroll_cost
    if free>0 and cost and cost<=g.dollars-25 and P.rolled~=v.shop then
        P.rolled=v.shop
        local old=v.shop_jokers.cards[1]
        return send(v,"reroll_shop",L("保留 $25","Keep $25"),function()
            return v.shop_jokers and v.shop_jokers.cards[1]~=old end,nil,"can_reroll")
    end
    if free==0 then
        for _,c in ipairs(items(v.shop_jokers)) do
            if c.ability.set=="Joker" and c.cost<=g.dollars and rankOffer(v,c,false)>=70 then
                return stop(L("满槽，请评估替换","Review replacement"))
            end
        end
    end
    return send(v,"toggle_shop",L("保留资金","Save cash"),function()return v.STATE~=v.STATES.SHOP end,nextButton)
end
function P.tick(v)
    if not P.on then return end
    if not v or v.GAME~=P.game or not A.visible or UI.menu or UI.drag then return stop("interrupted") end
    local s,t=v.STATE,v.STATES
    local now=love.timer.getTime()
    if s==t.GAME_OVER or s==t.MENU then return stop(v.GAME.won and "won" or "ended") end
    if P.wait then
        if P.wait() then
            P.stats[P.action]=(P.stats[P.action] or 0)+1
            log("confirmed",P.message)
            P.wait,P.lo,P.hi,P.state=nil,nil,nil,nil
        elseif now-P.since>25 then return stop("timeout: "..P.action)
        else return end
    end
    if v.GAME.won then return stop("won") end
    if v.SETTINGS.paused or v.OVERLAY_MENU then return stop("paused") end
    if P.state~=s then P.state,P.since=s,now;return end
    if now-P.since>25 and not (s==t.SELECTING_HAND and (A.next or S.job or (A.discard and A.discard.co))) then return stop("timeout: state "..s) end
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
