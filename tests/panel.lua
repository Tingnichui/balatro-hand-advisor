-- Exercise the single-line HUD without starting a game.
local panel=require("src.panel")
local w,h,lines,baseline,depth
local function noop() end
love={graphics={
    getWidth=function() return w end, getHeight=function() return h end,
    newFont=function(_,px)
        return {getHeight=function() return px end,
            getWidth=function(_,s) return #s*px/2 end}
    end,
    push=function() depth=depth+1 end, pop=function() depth=depth-1 end,
    translate=function(x,y) assert(x>=0 and y>=0) end,
    scale=function(x,y) assert(x==y and x>0 and x<=1) end,
    origin=noop,setScissor=noop,setFont=noop,setColor=noop,
    rectangle=function(_,x,y,width,height) assert(width>0 and height>0) end,
    print=function(s,x,y)
        assert(not baseline or baseline==y)
        baseline=y
        lines[#lines+1]=s
    end
}}
local function check(state,expected)
    lines,baseline,depth={},nil,0
    panel.draw(state)
    assert(depth==0 and table.concat(lines,"|")==expected,table.concat(lines,"|"))
end
for _,height in ipairs({540,720,1080,1440,2160}) do
    h,w=height,height*16/9
    check({},"助手待命|F10|自动")
    check({on=true,job=true},"自动运行中|F10|停止")
    check({job=true},"计算中…")
    check({plan={kind="play",slots={1,3,4,5,8},score=1280}},"出牌  ①③④⑤⑧|预计 1,280")
    check({plan={kind="discard",slots={2,11},hits=4,cases=16,reason="sampled"}},"弃牌  ②[11]|抽样  命中 4/16")
    check({reason="won"},"已通关")
end
print("PASS: HUD states and single-line layout")
