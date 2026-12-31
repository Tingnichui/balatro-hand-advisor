-- Standalone LuaJIT test. Track the objects drawn without creating a window.
local panel=require("src.panel")
local depth,marked,text,lines
local function noop() end
local face={getHeight=function() return 16 end,getWidth=function(_,s) return #s*8 end}
love={graphics={
    getWidth=function() return 1280 end, getHeight=function() return 720 end,
    newFont=function() return face end, getFont=function() return face end,
    push=function() depth=depth+1 end, pop=function() depth=depth-1 assert(depth>=0) end,
    translate=noop,scale=noop,origin=noop,setScissor=noop,setFont=noop,setColor=noop,
    rectangle=noop,setLineWidth=noop,
    line=function(...) lines[#lines+1]=select("#",...) end,
    print=function(s) text[#text+1]=s end
}}
function prep_draw(obj)
    love.graphics.push()
    marked[#marked+1]=obj.id
end
local function target(id,action)
    return {id=id,config={button=action},VT={w=2,h=3},translate_container=noop}
end
local hand={target("1"),target("2"),target("3")}
local v={STATE_COMPLETE=true,hand={cards=hand},jokers={cards={target("A"),target("B")}},
    buttons={get_UIE_by_ID=function(_,id) return target(id) end},
    shop={UIRoot={children={target("refresh","reroll_shop")}}},
    booster_pack={UIRoot={children={target("skip","skip_booster")}}}}
local function check(p,ids,labels)
    depth,marked,text,lines=0,{},{},{}
    panel.draw(p,v)
    assert(depth==0)
    assert(table.concat(marked,",")==ids,table.concat(marked,","))
    assert(table.concat(text,"|")== (labels or ""),table.concat(text,"|"))
end
local play={plan={kind="play",slots={1,3},name="High Card",score=16}}
check({},"","助手待命|F10|自动")
check({job=true},"","计算中…|F10|自动")
check(play,"1,3,play_button","出牌 · 高牌|预计 16 分")
hand[1].highlighted=true
check(play,"1,3,play_button","出牌 · 高牌|预计 16 分")
assert(lines[3]==6) -- checkmark
hand[2].highlighted=true
check(play,"1,2,3","出牌 · 高牌|预计 16 分")
hand[1].highlighted,hand[2].highlighted=false,false
check({plan={kind="discard",slots={2}}},"2,discard_button","弃牌|1 张")
check({plan={kind="order",area="jokers",slots={1,2}}},"A,B","互换|互换|互换")
check({plan={kind="sell",victim=target("old"),card=target("new")}},"old","出售|出售")
check({plan={kind="use",card=target("tarot"),slots={2}}},"2,tarot","使用|使用")
for kind,label in pairs({buy="购买",pack="开包",release="出售",voucher="兑换",take="选取"}) do
    check({plan={kind=kind,card=target("item")}},"item",label.."|"..label)
end
check({reason="manual",plan={kind="roll"}},"refresh","刷新商店")
check({plan={kind="skip_pack"}},"skip","跳过卡包")
for kind,label in pairs({cash="结算",leave="下一回合",blind="选择盲注",skip="跳过盲注",reroll_boss="重掷 Boss"}) do
    check({plan={kind=kind,button=target(kind)}},kind,label)
end
check({plan={kind="play",slots={2},name="Pair",lo=50,hi=80}},"2,play_button","出牌 · 对子|预计 50–80 分")
v.OVERLAY_MENU=true
check(play,"")
v.OVERLAY_MENU=nil
v.CONTROLLER={dragging={target=hand[1]}}
check(play,"")
v.CONTROLLER=nil
check({on=true,plan=play.plan},"","自动运行中|F10|停止")
check({plan={kind="review"}},"","请手动操作")
print("PASS: manual targets, selection feedback, automatic and hidden states")
