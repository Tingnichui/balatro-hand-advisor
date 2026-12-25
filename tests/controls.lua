local a,u,h=TEST.A,TEST.UI,TEST.H
local store={}
love.filesystem.read=function(k)return store[k] end
love.filesystem.write=function(k,v)store[k]=v;return true end
local function refresh()
    for i=1,10 do love.update(0.04) end
    love.draw()
    assert(not a.drawError and not a.updateError,a.drawError or a.updateError)
end
local function click(action)
    for _,r in ipairs(u.zones) do
        if r.action==action then
            love.mousepressed(r.x+2,r.y+2,1)
            love.mousereleased(r.x+2,r.y+2,1)
            love.draw()
            assert(not a.drawError,a.drawError)
            return
        end
    end
    error("button missing: "..action)
end
G.STATE=1
G.jokers.cards={}
G.GAME.blind.chips=50
local old=G.hand.cards
G.hand.cards={old[1],old[3]}
G.deck.cards={old[2],old[8]}
G.hand.config={type="hand",highlighted_limit=5}
G.hand.highlighted={}
G.hand.add_to_highlighted=CardArea.add_to_highlighted
G.hand.unhighlight_all=CardArea.unhighlight_all
G.hand.parse_highlighted=function()end
for _,c in ipairs(G.hand.cards) do
    c.highlighted=false
    c.highlight=function(self,b)self.highlighted=b end
end
refresh()
assert(a.discard.result.ids[1]==2)
love.keypressed("f1")
assert(#G.hand.highlighted==1 and old[1].highlighted and not old[3].highlighted)
refresh()
love.keypressed("f2")
assert(#G.hand.highlighted==1 and old[3].highlighted and not old[1].highlighted)
assert(G.GAME.current_round.discards_left==3 and #G.play.cards==0)
refresh()
G.GAME.chips=1
love.keypressed("f1")
assert(old[3].highlighted)
G.GAME.chips=0
refresh()
click("play")
assert(old[1].highlighted)
refresh()
love.keypressed("f7")
love.keypressed("f7")
love.keypressed("f1")
assert(#G.hand.highlighted==#a.picks[2].ids)
refresh()
local z=u.zones[1]
love.mousepressed(z.x+8,z.y+8,1)
love.mousemoved(300,200,0,0)
love.mousereleased(300,200,1)
assert(u.positions.play and u.positions.play[1]>0)
love.keypressed("f3")
love.draw()
click("larger")
click("faint")
assert(u.scale==110 and u.alpha==89)
u.positions={};u.scale=100
TEST.loadUI()
assert(u.scale==110 and u.alpha==89 and u.positions.play)
click("reset")
assert(u.scale==100 and u.alpha==94 and not u.positions.play)
click("history")
assert(u.tab=="history")
love.keypressed("escape")
assert(not u.menu)
G.GAME.round=3
G.GAME.round_resets.ante=2
G.GAME.pseudorandom.seed="SAMPLE"
G.GAME.last_hand_played="Pair"
BHA_startRun(false)
BHA_audit("end",210)
BHA_audit("end",95)
assert(h.current.high==210 and h.current.total==305 and h.current.hands==2)
TEST.loadHistory()
BHA_startRun(true)
BHA_audit("end",410)
assert(h.current.high==410 and h.current.hands==3 and h.current.total==715)
G.GAME.won=true
refresh()
assert(h.current.state=="won")
G.STATES.GAME_OVER=7
G.STATE=7
refresh()
assert(h.current.state=="endless")
G.GAME.won=false
for i=1,52 do BHA_startRun(false);BHA_audit("end",i) end
refresh()
assert(h.current.state=="lost" and #h.rows==50)
TEST.loadHistory()
assert(#h.rows==50 and h.rows[1].high==52)
love.keypressed("f3")
love.draw()
click("history");click("more")
assert(h.page==2)
click("back")
assert(h.page==1)
click("exit")
assert(not u.menu)
print("PASS: F1/F2, F7 rank, stale pick guard, drag, preferences and 50-run history")

-- Forced selection and action limits must leave the player's current cards intact.
G.STATE=1
G.GAME.won=false
G.hand:unhighlight_all()
a.page=0
old[1].ability.forced_selection=true
G.hand:add_to_highlighted(old[1],true)
refresh()
a.discard={key=a.key,result={ids={2},n=2,rate=0.5,mean=25,name="Pair",freq=0.5}}
love.keypressed("f2")
assert(old[1].highlighted and not old[3].highlighted)
G.CONTROLLER={locked=true}
a.picks[1]={ids={1,2},name="High Card",lo=13,hi=13}
love.keypressed("f1")
assert(not old[3].highlighted)
G.CONTROLLER.locked=false
a.page=0
G.hand.config.highlighted_limit=1
love.keypressed("f1")
assert(not old[3].highlighted)
love.keypressed("f3")
love.draw()
for i=1,15 do click("larger");click("faint") end
assert(u.scale==150 and u.alpha==30)
for i=1,15 do click("smaller");click("solid") end
assert(u.scale==70 and u.alpha==100)
click("exit")
print("PASS: forced selection, lockout, hand limits, slider bounds")
