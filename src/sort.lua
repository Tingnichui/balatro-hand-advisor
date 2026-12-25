-- Automatic joker ordering. Only the final, rechecked winner touches the card area.
local pref="hand-advisor-sort.txt"
local S={on=true}
local ok,value=pcall(function() return love.filesystem.read(pref) end)
if ok and value=="off" then S.on=false end

local cache={}
local function resetSort()
    cache={}
    S.job,S.key,S.status,S.gain,S.last,S.manual=nil,nil,nil,nil,nil,nil
end
local function toggleSort()
    S.on=not S.on
    resetSort()
    local saved,result=pcall(function()
        return love.filesystem.write(pref,S.on and "on" or "off")
    end)
    S.unsaved=not (saved and result)
end
local function sameList(a,b)
    if not a or #a~=#b then return false end
    for i,c in ipairs(a) do if c~=b[i] then return false end end
    return true
end
local function higher(x,y)
    return x.lo>y.lo or (x.lo==y.lo and x.hi>y.hi)
end
local function candidates(job)
    return coroutine.wrap(function()
        local base=job.original
        local n=#base
        if n<=7 then
            local order={unpack(base)}
            local function permute(i)
                if i==n then
                    if not sameList(order,base) then coroutine.yield(order) end
                    return
                end
                for j=i,n do
                    order[i],order[j]=order[j],order[i]
                    permute(i+1)
                    order[i],order[j]=order[j],order[i]
                end
            end
            permute(1)
        else
            -- Larger rows use a bounded local search starting from the last winner.
            for pass=1,4 do
                local start=job.order
                for i=1,n do
                    for j=1,n do
                        if i~=j then
                            local a={unpack(start)}
                            table.insert(a,j,table.remove(a,i))
                            coroutine.yield(a)
                            if j>i+1 then
                                a={unpack(start)}
                                a[i],a[j]=a[j],a[i]
                                coroutine.yield(a)
                            end
                        end
                    end
                end
                if start==job.order then break end
            end
        end
    end)
end

-- Copy effects can change income, card creation, discards or end-of-round triggers.
-- Only redirect them among known score-only jokers.
local pure={j_joker=true,j_duo=true,j_trio=true,j_family=true,j_order=true,j_tribe=true,
    j_jolly=true,j_zany=true,j_mad=true,j_crazy=true,j_droll=true,j_sly=true,
    j_wily=true,j_clever=true,j_devious=true,j_crafty=true,j_blackboard=true,
    j_stencil=true,j_mystic_summit=true,j_gros_michel=true,j_cavendish=true,
    j_half=true,j_abstract=true,j_banner=true,j_fortune_teller=true,j_popcorn=true,
    j_ice_cream=true,j_ramen=true,j_bull=true,j_bootstraps=true,j_swashbuckler=true,
    j_fibonacci=true,j_even_steven=true,j_odd_todd=true,j_scholar=true,j_photograph=true,
    j_baron=true,j_steel_joker=true,j_drivers_license=true,j_card_sharp=true}
local function safeOrder(job,order)
    for _,c in ipairs(job.copies) do
        local function target(row)
            for i,j in ipairs(row) do
                if j==c then
                    if c.config.center.key=="j_brainstorm" then return row[1] end
                    return row[i+1]
                end
            end
        end
        local old,new=target(job.original),target(order)
        if old~=new and ((old and not pure[old.config.center.key]) or
                         (new and not pure[new.config.center.key])) then return false end
    end
    return true
end

local function consider(job,live,row)
    job.count=job.count+1
    if not safeOrder(job,row) then return end
    local r,why=preview(live,job.ids,row)
    if not r then
        if why=="error" then job.failed=true end
        return
    end
    if r.cash.min<job.base.cash.min or r.cash.max<job.base.cash.max then return end
    local moves=0
    for i,c in ipairs(row) do if c~=job.original[i] then moves=moves+1 end end
    if higher(r,job.best) or (r.lo==job.best.lo and r.hi==job.best.hi and moves<job.moves) then
        job.best,job.moves,job.order=r,moves,{unpack(row)}
    end
end

local function finishSort(live,job)
    S.job=nil
    S.status="same"
    if job.failed then S.status="skip";return end
    if not job.cached then
        table.insert(cache,1,{key=S.key,original=job.original,order=job.order,moves=job.moves})
        cache[9]=nil
    end
    if job.moves==0 then return end
    local area=live.jokers
    local fresh=preview(live,job.ids,job.order)
    local base=preview(live,job.ids)
    if not fresh or not base or not higher(fresh,base) or not sameList(job.original,area.cards)
        or fresh.cash.min<base.cash.min or fresh.cash.max<base.cash.max then S.status="skip";return end
    for i,c in ipairs(job.order) do area.cards[i]=c end
    local aligned=pcall(area.align_cards,area)
    if not aligned or not sameList(area.cards,job.order) then
        for i,c in ipairs(job.original) do area.cards[i]=c end
        pcall(area.align_cards,area)
        S.status="skip"
        return
    end
    S.last=job.order
    S.status="done"
    S.gain={base.lo,fresh.lo,base.hi,fresh.hi}
    S.key=signature(live).."#"..A.selected
    A.key=nil
    A.active=false
end

local function sortTick(live)
    if not S.on or A.pause then resetSort();return end
    local area=live.jokers
    local row=area.cards
    local ctrl=live.CONTROLLER
    local drag=ctrl and ctrl.dragging and ctrl.dragging.target
    local blocked=(ctrl and ctrl.locked) or live.OVERLAY_MENU or live.STATE_COMPLETE==false
    for _,c in ipairs(row) do
        if c==drag or (c.states and c.states.drag and c.states.drag.is) then
            S.manual=A.selected
        end
        if c.pinned or c.highlighted or c.getting_sliced then blocked=true end
    end
    if S.last and not sameList(S.last,row) then
        local seen={}
        for _,c in ipairs(S.last) do seen[c]=true end
        local same=#row==#S.last
        for _,c in ipairs(row) do if not seen[c] then same=false end end
        if same then S.manual=A.selected else S.manual=nil end
    end
    S.last={unpack(row)}
    if S.manual~=A.selected then S.manual=nil end
    if S.manual or blocked or drag or #row<2 then
        S.job,S.key,S.gain=nil,nil,nil
        S.status=S.manual and "manual" or "wait"
        return
    end
    local key=A.key.."#"..A.selected
    local now=love.timer.getTime()
    if key~=S.key then
        S.key,S.job,S.gain,S.status,S.start=key,nil,nil,"wait",now
    end
    if S.status=="wait" then
        if now-S.start<0.30 then return end
        local base=A.current
        if A.selected=="" then
            if A.next or A.failed then return end
            base=A.picks[1]
        end
        if not base then return end
        local job={original=S.last,order=S.last,base=base,best=base,moves=0,count=0,
            ids=base.ids,copies={}}
        for _,c in ipairs(row) do
            local k=c.config.center.key
            if k=="j_blueprint" or k=="j_brainstorm" then table.insert(job.copies,c) end
        end
        for _,item in ipairs(cache) do
            if item.key==key and sameList(item.original,row) then
                job.cached,job.moves,job.order=true,item.moves,item.order
                finishSort(live,job)
                return
            end
        end
        job.next=candidates(job)
        S.job,S.status=job,"run"
    end
    local job=S.job
    if not job then return end
    local deadline=now+0.003
    for _=1,80 do
        local candidate=job.next()
        if not candidate or job.count>=5040 then finishSort(live,job);return end
        consider(job,live,candidate)
        if love.timer.getTime()>=deadline then break end
    end
end
