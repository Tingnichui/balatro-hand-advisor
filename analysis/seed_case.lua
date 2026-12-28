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
assert(loadstring(mod:gsub("\nend\ninstallAdvisor%(%)","\n_TESTP=pilot\nend\ninstallAdvisor()"),'advisor'))()
G.SETTINGS.skip_splash="Yes"
G.SETTINGS.tutorial_complete=true
G:start_up()
G.SETTINGS.GAMESPEED=4
G.SETTINGS.tutorial_complete=true
G.SETTINGS.tutorial_progress={completed_parts={},forced_shop={}}
local observe = OBSERVE_ROOT and dofile(OBSERVE_ROOT.."/analysis/observe.lua")
local tick=love.timer.getTime
local clock=0
love.timer.getTime=function()return clock end
local function step()
    clock=clock+0.03
    love.update(0.03)
    if observe then observe() end
    if math.floor(clock*33.3333)%40~=0 then return end
    love.graphics.origin()
    love.draw()
    love.graphics.flushBatch()
end
for i=1,55 do step() end
G:start_run({seed=SEED,stake=1})
for i=1,65 do step() end
love.keypressed("f10")
for i=1,180000 do
    step()
    if not _TESTP.on or (_TESTP.stats.cash_out or 0)>=LIMIT then break end
end
if _TESTP.on then _TESTP.stop((_TESTP.stats.cash_out or 0)>=LIMIT and "target" or "frame limit") end
love.quit()
love.timer.sleep(0.3)
