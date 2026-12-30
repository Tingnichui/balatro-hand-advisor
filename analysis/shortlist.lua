-- Offline candidate for future.finish. Preserve each shape's original
-- representative. Include scoring groups of modified cards, and alternatives
-- that keep steel cards in hand. Never examine cards outside the visible hand.
local rules,effects=core["src.rules"],core["src.effects"]
local length={["High Card"]=1,Pair=2,["Three of a Kind"]=3,["Two Pair"]=4,["Four of a Kind"]=4}
local ranks={[11]="J",[12]="Q",[13]="K",[14]="A"}
return function(v,tick)
    local plain,top,extra,flags={},{},{},{}
    local modified=false
    for i,c in ipairs(v.hand.cards) do
        if c.facing=="back" then return 0 end
        local r,a=c.base.id,c.ability
        if not r then return 0 end
        plain[i]=(ranks[r] or r)..c.base.suit:sub(1,1)
        if c.debuff or (a.h_x_mult or 0)>1 or (a.h_mult or 0)>0 then
            flags[i]=-1
        elseif c.edition or c.seal=="Red" or (a.perma_bonus or 0)>0 or (a.bonus or 0)>0
            or (a.mult or 0)>0 or (a.x_mult or 1)>1 then
            flags[i]=2^(i-1)
        else flags[i]=0 end
        if flags[i]~=0 then modified=true end
    end
    rules.scan(plain,function(slots,score,name)
        local prev=top[name]
        if not prev or score>prev.score then
            top[name]={kind="play",slots=slots,score=score,name=name}
        end
        if not modified or #slots~=(length[name] or 5) then return end
        local mask=0
        for _,i in ipairs(slots) do
            if flags[i]<0 then return end
            mask=mask+flags[i]
        end
        local groups=extra[name]
        if not groups then groups={} extra[name]=groups end
        local old=groups[mask]
        if not old or score>old.score then
            groups[mask]={kind="play",slots=slots,score=score,name=name}
        end
    end)
    local score,choice,priority=0,nil,0
    local function consider(m,id)
        local result=effects.preview(v,m.slots,nil,tick)
        if result.score>score or result.score==score and choice and
            (m.name<choice.name or m.name==choice.name and id<priority) then
            score,choice,priority=result.score,m,id
        end
    end
    for name,m in pairs(top) do
        consider(m,-1)
        if extra[name] then
            for id,option in pairs(extra[name]) do
                if option.slots~=m.slots then consider(option,id) end
            end
        end
    end
    return score,choice
end
