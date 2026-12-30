local fs=love.filesystem
fs.setIdentity(SAVE_ID)
assert(fs.getSaveDirectory():find(SAVE_ID,1,true))
fs.setSource(GAME_PATH)
for _,m in ipairs({'timer','event','system','mouse','keyboard','math','data','image','sound','audio','joystick','thread','touch','video','font'}) do require('love.'..m) end
love.audio.setVolume(0)
love.window.setMode(960,540,{x=-5000,y=-5000,borderless=true})
love.window.setMode=function() return true end
love.window.updateMode=love.window.setMode
love.window.setPosition=function()end
love.window.setFullscreen=function()return true end
love.mouse.setPosition=function()end
love.mouse.setVisible=function()end
love.system.openURL=function()return false end
_RELEASE_MODE=true;_DEMO=false;arg={}
local src=fs.read("functions/state_events.lua")
src=src:gsub("(G%.FUNCS%.play_cards_from_highlighted = function%(e%))","%1\nif BHA_audit then pcall(BHA_audit,'start') end")
src=src:gsub("(check_and_set_high_score%('hand', hand_chips%*mult%))","if BHA_audit then pcall(BHA_audit,'end',math.floor(hand_chips*mult)) end\n%1")
package.preload['functions/state_events']=assert(loadstring(src))
require("main")
local f=assert(io.open(MOD_PATH,'rb'))
local mod=f:read("*a");f:close()
local source,n = mod:gsub("modules%['src.runtime'%]%.install%(%)","_CORE=modules _TESTP=modules['src.runtime'].install()")
assert(n==1)
-- Observe requests in the isolated worker only. Never feed trace data into play.
if TRACE then
    source,n=source:gsub('log%(p,"request",detail%)','BHA_trace(v,p.count,a,detail,describe) %0')
    assert(n==1)
    local forecast,lastBig
    if EVIDENCE then
        -- Reuse the exact forecast that priced the shop, without another evaluation.
        source,n=source:gsub('return {kind="leave",reason="save interest"}',
            'BHA_forecast(p,base,danger) %0')
        assert(n==1,"missing shop forecast hook")
        function BHA_forecast(p,base,danger)
            forecast={p.ante,base.target or p.target,base.now,base.route,danger and 1 or 0}
        end
    end
    local entering=true
    local function visible(area,hand)
        local out={}
        for i,c in ipairs(area and area.cards or {}) do
            if c.facing~="front" then out[i]="?"
            elseif hand then
                out[i]=table.concat({c.base.value or "-",c.base.suit or "-",c.config.center.key,
                    c.seal or "-",c.edition and c.edition.type or "-",c.debuff and "off" or "on"},"/")
            else out[i]=c.config.center.key.."@"..tostring(c.cost) end
        end
        return table.concat(out,",")
    end
    function BHA_trace(v,id,a,detail,describe)
        local g,k=v.GAME,a.kind
        local c=a.victim or a.card
        if EVIDENCE and k=="cash" then
            -- The game resets hands_left during cash-out. Keep public counts only.
            local r,states=g.current_round,g.round_resets.blind_states or {}
            lastBig=nil
            if states.Big=="Defeated" and states.Boss~="Defeated"
                and (r.hands_played or 0)>0 and (r.hands_left or -1)>=0 then
                lastBig={ante=g.round_resets.ante,used=r.hands_played,total=r.hands_played+r.hands_left}
            end
        end
        if EVIDENCE and v.STATE==v.STATES.SELECTING_HAND then
            print("PUBLIC",id,"hand",g.current_round.hands_left,g.current_round.discards_left,
                visible(v.hand,true),a.alternative and describe(a.alternative) or "-")
        elseif EVIDENCE and v.STATE==v.STATES.SHOP then
            if lastBig and lastBig.ante==g.round_resets.ante and (g.round_resets.blind_states or {}).Big=="Defeated" then
                print("PUBLIC",id,"big",lastBig.ante,lastBig.used,lastBig.total,tostring(lastBig.used*4>=lastBig.total*3))
            end
            print("PUBLIC",id,"shop",g.current_round.reroll_cost,visible(v.shop_jokers),
                visible(v.shop_vouchers),visible(v.shop_booster))
            if k=="leave" and forecast then print("PUBLIC",id,"forecast",unpack(forecast)) end
        end
        if k=="leave" or k=="blind" or k=="skip" then lastBig=nil end
        forecast=nil
        if k=="blind" then entering=true end
        if entering and (k=="play" or k=="discard") then
            local row={}
            for i,j in ipairs(v.jokers.cards) do
                row[i]=j.facing=="front" and j.config.center.key or "?"
            end
            print("ROUND",id,g.round_resets.ante,g.blind.name,g.blind.chips,g.dollars,
                g.current_round.hands_left,g.current_round.discards_left,table.concat(row,","))
            entering=false
        end
        local cost=k=="roll" and g.current_round.reroll_cost or
            ((k=="pack" or k=="buy" or k=="voucher") and c.cost or 0)
        print("ACTION",id,k,g.dollars,cost,g.chips or 0,c and c.config.center.key or "-",
            a.name or "-",detail)
    end
end
assert(loadstring(source,"advisor"))()
local checked,misses=0,0
local audit=BHA_audit
function BHA_audit(phase,actual)
    audit(phase,actual)
    if TRACE and phase=="end" then print("POINTS",actual,G.GAME.last_hand_played or "-") end
    local a=_TESTP.plan
    if phase=="start" then
        _TESTP.bounds=nil
        for _,card in ipairs(G.hand.cards) do if card.facing~="front" then return end end
        for _,j in ipairs(G.jokers.cards) do if j.facing~="front" then return end end
        if not _TESTP.probed and #G.hand.cards>=5 then
            _TESTP.probed=true
            local n,failed=0,0
            for k,center in pairs(G.P_CENTERS) do
                if center.set=="Joker" then
                    local ability={name=center.name,set=center.set,x_mult=center.config.Xmult or 1,
                        type="",mult=0,steel_tally=0,stone_tally=0,caino_xmult=1,hands_played_at_create=0}
                    for attr,value in pairs(center.config) do ability[attr]=value end
                    local j={ability=ability,facing="front",config={center=center}}
                    local ok,reason=pcall(_CORE["src.effects"].preview,G,{1,2,3,4,5},{j})
                    if not ok or not reason then print("probe",k,reason) failed=failed+1 end
                    n=n+1
                end
            end
            print("JOKERS",n,failed)
            local count,errors=0,0
            for k,def in pairs(G.P_BLINDS) do
                if def.boss then
                    local blind=setmetatable({name=def.name,hands={},debuff=def.debuff,disabled=false},
                        {__index=G.GAME.blind})
                    local state={}
                    for name,item in pairs(G.GAME) do state[name]=item end
                    state.blind=blind
                    local test=setmetatable({GAME=state},{__index=G})
                    local ok,result=pcall(_CORE["src.effects"].preview,test,{1,2,3,4,5})
                    if not ok or not result then print("boss",k,result) errors=errors+1 end
                    count=count+1
                end
            end
            print("BOSSES",count,errors)
        end
        _TESTP.bounds=a and a.kind=="play" and a
        if _TESTP.bounds and not a.lo and not a.score then
            _TESTP.bounds=_CORE["src.effects"].preview(G,a.slots)
        end
    elseif _TESTP.bounds then
        local b=_TESTP.bounds
        local lo,hi=b.lo or b.score,b.hi or b.score
        if lo and hi and b.reason~="sampled effects" then
            checked=checked+1
            if actual<lo or actual>hi then
                misses=misses+1
                print("mismatch",lo,actual,hi,G.GAME.blind.name)
                for _,j in ipairs(G.jokers.cards) do
                    if j.facing=="front" then print(j.config.center.key,j.ability.mult) end
                end
            end
        end
        _TESTP.bounds=nil
    end
end
G.SETTINGS.skip_splash="Yes"
G.SETTINGS.tutorial_complete=true
G:start_up()
G.SETTINGS.GAMESPEED=FAST and 12 or 4
G.SETTINGS.tutorial_complete=true
G.SETTINGS.tutorial_progress={completed_parts={},forced_shop={}}
local tick=love.timer.getTime
local clock=0
local planning=0
love.timer.getTime=function()return clock end
local function step()
    local dt=FAST and clock>3 and 0.049 or 0.03
    clock=clock+dt
    love.update(dt)
    if FAST and _TESTP.on and _TESTP.job then
        -- Finish the same pure planning coroutine without simulating idle engine frames.
        local start=tick()
        repeat
            local a,status=_TESTP.job()
            if status~="pending" then
                _TESTP.plan,_TESTP.reason,_TESTP.job=a,status,nil
            end
        until not _TESTP.job
        planning=planning+tick()-start
    end
    if not FAST or clock<3 then
        if math.floor(clock*33.3333)%40~=0 then return end
        love.graphics.origin()
        love.draw()
        love.graphics.flushBatch()
    end
end
for i=1,55 do step() end
G:start_run({seed=SEED,stake=1})
for i=1,65 do step() end
love.keypressed("f10")
planning=0
local loopStart,advisor=tick(),0
local maxStep,times=0,{}
for i=1,180000 do
    local start=tick()
    local probing=not _TESTP.probed
    step()
    advisor=advisor+(_TESTP.lastStep or 0)
    maxStep=math.max(maxStep,tick()-start)
    if not (probing and _TESTP.probed) then times[#times+1]=_TESTP.lastStep or 0 end
    if not _TESTP.on or _TESTP.clears>=LIMIT then break end
end
print("LOOP_SECONDS",tick()-loopStart,advisor,planning)
local p=_TESTP
if TRACE then
    for line in fs.lines("advisor-core.tsv") do
        local id=line:match("^(%d+)\tconfirmed\t")
        if id then print("ACK",id) end
    end
end
table.sort(times)
print("ADVISOR_MS",times[math.ceil(#times*0.50)]*1000,times[math.ceil(#times*0.95)]*1000,times[#times]*1000)
-- Victory may precede the last cash-out. Never infer a win from the count.
print("RUN",G.GAME.selected_back.name,G.GAME.stake,G.GAME.round_resets.ante,G.GAME.blind.name,
    G.GAME.chips,G.GAME.blind.chips,G.GAME.dollars)
local status=p.reason or (p.clears>=LIMIT and "target" or "limit")
if G.STATE==G.STATES.GAME_OVER then status="ended"
elseif status=="won" and (not G.GAME.won or G.STATE~=G.STATES.ROUND_EVAL) then status="unverified" end
print("RESULT",SEED,p.clears,p.count,checked,misses,status,G.STATE,math.floor(maxStep*1000))
love.quit()
love.timer.sleep(0.3)
