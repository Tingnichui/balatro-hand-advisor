-- Run summaries are separate from Balatro's saves. No save table fields are added.
local H={rows={},page=1,path="hand-advisor-history.tsv"}
local function safeText(value)
    return tostring(value or ""):gsub("[\t\r\n]"," "):sub(1,72)
end
local function readFile(path)
    local ok,v=pcall(function()return love.filesystem.read(path)end)
    if ok and type(v)=="string" then return v end
    return ""
end
local function writeFile(path,text)
    local ok,result=pcall(function()return love.filesystem.write(path,text)end)
    return ok and result
end
local function unpackDetail(data)
    local events={}
    for part in (data or ""):gmatch("[^;]+") do
        local r,a,n,score,lo,hi=part:match("^(%d+),(%d+),([^,]*),([^,]+),([^,]*),([^,]*)$")
        if r and tonumber(score) then events[#events+1]={round=r,ante=a,name=n,score=tonumber(score),lo=tonumber(lo),hi=tonumber(hi)} end
    end
    return events
end
local function packDetail(r)
    local data={}
    for i,e in ipairs(r.detail or {}) do
        data[i]=table.concat({e.round,e.ante,e.name,e.score,e.lo or "",e.hi or ""},",")
    end
    return table.concat(data,";")
end
local function loadHistory()
    H.rows={}
    for line in readFile(H.path):gmatch("[^\r\n]+") do
        local fields={}
        for f in (line.."\t"):gmatch("([^\t]*)\t") do fields[#fields+1]=f end
        if (#fields==12 or #fields==13) and tonumber(fields[1]) and tonumber(fields[6]) and tonumber(fields[7]) then
            H.rows[#H.rows+1]={time=tonumber(fields[1]),id=fields[2],deck=fields[3],state=fields[4],
                ante=tonumber(fields[5]) or 1,round=tonumber(fields[6]),hands=tonumber(fields[7]),
                total=tonumber(fields[8]) or 0,high=tonumber(fields[9]) or 0,name=fields[10],
                checked=tonumber(fields[11]) or 0,miss=tonumber(fields[12]) or 0,detail=unpackDetail(fields[13])}
        end
        if #H.rows==50 then break end
    end
end
loadHistory()
local function persistHistory()
    local lines={}
    for _,r in ipairs(H.rows) do
        lines[#lines+1]=table.concat({r.time,r.id,r.deck,r.state,r.ante,r.round,r.hands,r.total,
            r.high,r.name,r.checked,r.miss,packDetail(r)},"\t")
    end
    H.error=not writeFile(H.path,table.concat(lines,"\n"))
end
_G.BHA_startRun=function(resume)
    H.game,H.current,H.resume=nil,nil,resume
end
local function recordHand(live,actual,previous)
    local g=live.GAME
    if not g.round_resets or type(actual)~="number" then return end
    local back=g.selected_back_key or g.selected_back
    if type(back)=="table" then back=back.name or back.key end
    back=back or "unknown"
    if H.game~=g then
        H.game,H.current=g,nil
        local id=safeText(table.concat({live.SETTINGS.profile or 1,(g.pseudorandom or {}).seed or "unknown",
            g.stake or 1,back},":"))
        if H.resume then
            for i,r in ipairs(H.rows) do
                if r.id==id and r.state~="lost" and r.state~="endless" then
                    H.current=table.remove(H.rows,i);break
                end
            end
        end
        H.resume=false
        H.current=H.current or {time=os.time(),id=id,deck=safeText(back),
            state="open",hands=0,total=0,high=0,name="",checked=0,miss=0}
        table.insert(H.rows,1,H.current)
        H.rows[51]=nil
        H.page=1
    end
    local r=H.current
    r.ante=g.round_resets.ante or 1
    r.round=g.round or 0
    r.hands=r.hands+1
    r.total=r.total+actual
    if actual>=r.high then r.high,r.name=actual,safeText(g.last_hand_played) end
    r.detail=r.detail or {}
    r.detail[#r.detail+1]={round=r.round,ante=r.ante,name=safeText(g.last_hand_played):gsub("[,;]"," "),score=actual,
        lo=previous and previous.lo,hi=previous and previous.hi}
    if #r.detail>120 then table.remove(r.detail,1) end
    if previous then
        r.checked=r.checked+1
        if actual<previous.lo or actual>previous.hi then r.miss=r.miss+1 end
    end
    persistHistory()
end
local function historyTick(live)
    if not live or live.GAME~=H.game or not H.current or not live.STATES then return end
    local g,r=live.GAME,H.current
    local state=r.state
    if live.STATES.GAME_OVER and live.STATE==live.STATES.GAME_OVER then
        state=(r.state=="won" or r.state=="endless" or g.won) and "endless" or "lost"
    elseif g.won and state=="open" then state="won" end
    if state~=r.state then r.state=state;persistHistory() end
end
