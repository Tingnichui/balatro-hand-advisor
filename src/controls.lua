local UI={scale=100,alpha=94,positions={},zones={},path="hand-advisor-ui.txt"}
local function clamp(x,a,b) return math.max(a,math.min(b,x)) end
local actions={"f1","f2","f3","f6","f7","f8","f9","f10"}
local function validKey(k)
    local n=tonumber(k:match("^f(%d+)$"))
    return n and n>=1 and n<=11
end
local function keyName(id) return UI.map[id]:upper() end
local function binding(key)
    for _,id in ipairs(actions) do if UI.map[id]==key then return id end end
end
local function loadUI()
    local data=readFile(UI.path)
    UI.lang=data:find("lang=en",1,true) and "en" or "zh"
    UI.map={}
    for _,id in ipairs(actions) do UI.map[id]=id end
    local mapping,used={},{}
    for _,id in ipairs(actions) do
        local k=data:match("bind:"..id.."=(f%d+)") or id
        if validKey(k) and not used[k] then mapping[id]=k;used[k]=true end
    end
    if not mapping.f10 then
        for i=1,11 do if not used["f"..i] then mapping.f10="f"..i;break end end
    end
    if mapping.f1 and mapping.f2 and mapping.f3 and mapping.f6 and mapping.f7 and mapping.f8 and mapping.f9 then UI.map=mapping end
    UI.scale=clamp(tonumber(data:match("size=(%d+)")) or 100,70,150)
    UI.alpha=clamp(tonumber(data:match("alpha=(%d+)")) or 94,30,100)
    A.protect=not data:find("privacy=0",1,true)
    for name,x,y in data:gmatch("pos:(%a+)=(%d+),(%d+)") do
        UI.positions[name]={clamp(tonumber(x)/10000,0,1),clamp(tonumber(y)/10000,0,1)}
    end
end
loadUI()
local function saveUI()
    local parts={"size="..UI.scale,"alpha="..UI.alpha,"privacy="..(A.protect and 1 or 0)}
    parts[#parts+1]="lang="..UI.lang
    for _,id in ipairs(actions) do parts[#parts+1]="bind:"..id.."="..UI.map[id] end
    for name,p in pairs(UI.positions) do
        parts[#parts+1]=string.format("pos:%s=%.0f,%.0f",name,p[1]*10000,p[2]*10000)
    end
    UI.error=not writeFile(UI.path,table.concat(parts,"\n"))
end
local function bindKey(key)
    if key=="escape" then UI.capture=nil;return end
    if not validKey(key) then return end
    local other=binding(key)
    if other and other~=UI.capture then UI.map[other]=UI.map[UI.capture] end
    UI.map[UI.capture]=key
    UI.capture=nil;saveUI()
end
local function notice(zh,en)
    UI.msg={zh,en,love.timer.getTime()+1.6}
end
local function selectCards(live,discard,route)
    if not A.visible or not A.active or A.pause or not live or live.STATE~=live.STATES.SELECTING_HAND
        or live.SETTINGS.paused or live.OVERLAY_MENU or live.STATE_COMPLETE==false or
        (live.CONTROLLER and (live.CONTROLLER.locked or live.CONTROLLER.dragging and live.CONTROLLER.dragging.target))
        or (live.play and live.play.cards[1]) then return false end
    local area=live.hand
    if A.next or A.key~=signature(live) then return false end
    local candidate
    if discard then
        if (live.GAME.current_round.discards_left or 0)<1 or not A.discard or A.discard.key~=A.key then return false end
        candidate=route or A.discard.result
    else
        if (live.GAME.current_round.hands_left or 0)<1 then return false end
        candidate=A.picks[A.page>0 and A.page or 1]
    end
    if not candidate or #candidate.ids<1 or #candidate.ids>math.min(5,area.config.highlighted_limit or 5) then return false end
    local wanted={}
    for _,i in ipairs(candidate.ids) do
        if not area.cards[i] or wanted[i] then return false end
        wanted[i]=true
    end
    for i,c in ipairs(area.cards) do
        if c.ability.forced_selection and not wanted[i] then return false end
    end
    local before={unpack(area.highlighted)}
    local function apply(list)
        area:unhighlight_all()
        for _,c in ipairs(list) do
            if not c.highlighted then area:add_to_highlighted(c,true) end
        end
    end
    local chosen={}
    for _,i in ipairs(candidate.ids) do chosen[#chosen+1]=area.cards[i] end
    local ok=pcall(apply,chosen)
    for i,c in ipairs(area.cards) do
        if (not not c.highlighted)~=(not not wanted[i]) then ok=false end
    end
    if not ok then pcall(apply,before);return false end
    A.current,A.selected=nil,nil
    S.job,S.key=nil,nil
    UI.drop=discard and {key=A.key,selection=table.concat(candidate.ids,",")} or nil
    return true
end
local function quickPick(live,drop)
    local ok,selected=pcall(selectCards,live,drop)
    if ok and selected then
        if drop then notice("已选弃牌，请确认后手动弃牌","Selected only · confirm discard")
        else notice("已选手牌，请确认后手动出牌","Selected only · confirm play") end
    else notice("暂无有效建议，已保留原选择","No valid suggestion") end
end
local function dropSelection()
    return UI.drop and UI.drop.key==A.key and UI.drop.selection==A.selected
end
local function zone(x,y,w,h,action)
    UI.zones[#UI.zones+1]={x=x,y=y,w=w,h=h,action=action}
end
local function hit(x,y)
    for i=#UI.zones,1,-1 do
        local r=UI.zones[i]
        if x>=r.x and x<r.x+r.w and y>=r.y and y<r.y+r.h then return r.action end
    end
end
local function place(gfx,name,x,y,s,height)
    local w,h=gfx.getDimensions()
    local width=372*s
    local dx,dy=math.max(0,w-width),math.max(0,h-height*s)
    local pos=UI.positions[name]
    if pos then x,y=pos[1]*dx,pos[2]*dy end
    x,y=clamp(x,0,dx),clamp(y,0,dy)
    gfx.origin();gfx.translate(x,y);gfx.scale(s)
    zone(x,y,width,math.min(39,height)*s,{name=name,x=x,y=y,dx=dx,dy=dy})
    return x,y
end
local function movePanel(x,y)
    local t=UI.drag
    if not t then return end
    UI.positions[t.name]={clamp((x-t.ox)/math.max(1,t.dx),0,1),clamp((y-t.oy)/math.max(1,t.dy),0,1)}
end
local function privacy()
    A.protect=not A.protect;A.key=nil;A.active=false
    saveUI()
end
local function openMenu()
    UI.menu=not UI.menu
    UI.capture=nil;UI.tab="prefs";UI.zones={};UI.drag=nil;UI.msg=nil
    H.page=1
end
local function action(id)
    UI.capture=nil
    if id=="exit" then openMenu()
    elseif id=="keys" then UI.tab="keys"
    elseif id=="language" then UI.lang=UI.lang=="zh" and "en" or "zh";saveUI()
    elseif id=="defaultKeys" then for _,k in ipairs(actions) do UI.map[k]=k end;saveUI()
    elseif id:sub(1,5)=="bind:" then UI.capture=id:sub(6)
    elseif id:sub(1,7)=="review:" then
        UI.review=H.rows[tonumber(id:sub(8))]
        if UI.review then UI.tab="review";UI.reviewPage=1 end
    elseif id=="older" then UI.reviewPage=UI.reviewPage+1
    elseif id=="newer" then UI.reviewPage=math.max(1,UI.reviewPage-1)
    elseif id=="prefs" or id=="history" or id=="strategy" then UI.tab=id
    elseif id=="privacy" then privacy()
    elseif id=="sort" then toggleSort()
    elseif id=="back" then H.page=math.max(1,H.page-1)
    elseif id=="more" then H.page=math.min(math.max(1,math.ceil(#H.rows/5)),H.page+1)
    elseif id=="play" or id=="discard" then quickPick(_G.G,id=="discard")
    else
        if id=="reset" then UI.positions={};UI.alpha=94;UI.scale=100
        elseif id=="smaller" or id=="larger" then UI.scale=clamp(UI.scale+(id=="larger" and 10 or -10),70,150)
        elseif id=="faint" or id=="solid" then UI.alpha=clamp(UI.alpha+(id=="solid" and 5 or -5),30,100) end
        saveUI()
    end
end
local press,release,motion=love.mousepressed,love.mousereleased,love.mousemoved
love.mousepressed=function(x,y,b,...)
    local live=_G.G
    local z=hit(x,y)
    if not UI.menu and (not A.visible or not live or live.SETTINGS.paused or live.OVERLAY_MENU) then z=nil end
    if UI.menu or (b==1 and z) then
        UI.captured=UI.captured or {}
        UI.captured[b]=true
        if b==1 and type(z)=="table" then
            UI.drag=z;z.ox=x-z.x;z.oy=y-z.y
        elseif b==1 and z then action(z) end
        return
    end
    if press then return press(x,y,b,...) end
end
love.mousemoved=function(x,y,...)
    if UI.drag then movePanel(x,y);return end
    if motion then return motion(x,y,...) end
end
love.mousereleased=function(x,y,b,...)
    if UI.captured and UI.captured[b] then
        UI.captured[b]=nil
        if b==1 and UI.drag then movePanel(x,y);UI.drag=nil;saveUI() end
        return
    end
    if release then return release(x,y,b,...) end
end
