-- Search for order-sensitive hands without modifying either live card area.
local function permuteCopy(items,visit)
    local a={unpack(items)}
    local function visitAt(i)
        if i>=#a then visit(a);return end
        for j=i,#a do
            a[i],a[j]=a[j],a[i]
            visitAt(i+1)
            a[i],a[j]=a[j],a[i]
        end
    end
    visitAt(1)
end
local function factorial(n)
    local count=1
    for i=2,n do count=count*i;if count>3200 then break end end
    return count
end
local function joint(live,base,selected,picks)
    local row={unpack(live.jokers.cards)}
    local index,copies={},{}
    for i,c in ipairs(row) do
        index[c]=i
        if keyOf(c)=="j_blueprint" or keyOf(c)=="j_brainstorm" then copies[#copies+1]=c end
    end
    local rules={original=row,copies=copies}
    local n=#live.hand.cards
    local handCount=0
    for k=1,math.min(n,5) do handCount=handCount+count(n,k)*factorial(k) end
    if selected then handCount=factorial(#base.ids) end
    local full=handCount*factorial(#row)<=3200
    local best={lo=base.lo,hi=base.hi,ids=base.ids,name=base.name,row=row}
    local failed=false
    local function evaluate(ids,order)
        coroutine.yield()
        if not safeOrder(rules,order) then return end
        for i,c in ipairs(row) do if c.pinned and c~=order[i] then return end end
        local r,why=preview(live,ids,order,true)
        if why=="error" then failed=true end
        if r and higher(r,best) then
            r.ids={unpack(ids)}
            r.row={unpack(order)}
            best=r
        end
        return r
    end
    local function allOrders(ids)
        permuteCopy(ids,function(hand)
            permuteCopy(row,function(order) evaluate(hand,order) end)
        end)
    end
    if full then
        if selected then allOrders(base.ids)
        else for ids in combos(n) do allOrders(ids) end end
    else
        local shortlist,seen={},{}
        local function add(ids)
            local k=table.concat(ids,",")
            if not seen[k] then shortlist[#shortlist+1]=ids;seen[k]=true end
        end
        if selected then add(base.ids)
        else
            for _,r in ipairs(picks) do add(r.ids) end
            for _,ids in ipairs(options(live,false)) do add(ids) end
        end
        local rand=rng(567)
        for _,ids in ipairs(shortlist) do
            local target={unpack(ids)}
            local order={unpack(row)}
            local score=preview(live,target,order,true)
            for pass=1,math.max(10,math.floor(1200/#shortlist)) do
                local h,j={unpack(target)},{unpack(order)}
                local function swap(t)
                    if #t<2 then return end
                    local x,y=rand(#t),rand(#t)
                    t[x],t[y]=t[y],t[x]
                end
                if pass%3~=0 then swap(j) end
                if pass%3~=1 then swap(h) end
                local prev=best
                local candidate=evaluate(h,j)
                if best~=prev then target,order,score=best.ids,best.row,best
                elseif candidate and (not score or higher(candidate,score)) then target,order,score=h,j,candidate end
            end
        end
    end
    local ranks={}
    for i,c in ipairs(best.row) do ranks[i]=index[c] end
    best.order=ranks
    best.full=full and not failed
    best.changed=higher(best,base)
    return best
end
local function jointTick(live)
    local base=A.current or (A.selected=="" and A.picks[1])
    if not A.active or A.pause or A.next or not base or not A.key or S.job or
        S.manual or #live.hand.cards>12 or (live.CONTROLLER and live.CONTROLLER.dragging and live.CONTROLLER.dragging.target)
        then A.joint=nil;return end
    local key=A.key.."#"..A.selected
    if not A.joint or A.joint.key~=key then
        local selected,picks=A.selected~="",A.picks
        A.joint={key=key,co=coroutine.create(function()return joint(live,base,selected,picks)end)}
    end
    if A.joint.co and not (A.discard and A.discard.co) then slice(A.joint) end
end
