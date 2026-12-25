-- Two passive hooks at submission and before the game records the hand.
local pending,autoScore
_G.BHA_audit=function(phase,actual)
    local live=_G.G
    local previous=pending
    pending=nil
    if phase=="end" and actual then
        local ok,why=pcall(recordHand,live,actual,previous)
        if not ok then print("[Hand Advisor history]",why) end
        if autoScore then autoScore(actual) end
    end
    if phase=="start" then
        if not A.visible or not A.active or A.pause or not A.current or live.play.cards[1] then return end
        if A.key~=signature(live) then return end
        local ids={}
        for i,c in ipairs(live.hand.cards) do if c.highlighted then ids[#ids+1]=i end end
        if A.selected==table.concat(ids,",") then pending=A.current end
    elseif previous and actual then
        local miss=actual<previous.lo or actual>previous.hi
        A.audit={actual=actual,miss=miss}
        if miss then
            local msg=string.format("%s | %.14g .. %.14g | actual %.14g",previous.name,previous.lo,previous.hi,actual)
            print("[Hand Advisor] "..msg)
            local path="hand-advisor-errors.log"
            local info=love.filesystem.getInfo(path)
            if not info or info.size<262144 then love.filesystem.append(path,msg.."\n") end
        end
    end
end
