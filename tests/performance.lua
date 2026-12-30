-- Compare all output fields before timing. No wall-clock threshold in CI.
local function same(a,b)
    if a==b then return end
    if type(a)~="table" then assert(a==b,tostring(a).." vs "..tostring(b)) return end
    for k,v in pairs(a) do same(v,b[k]) end
    for k in pairs(b) do assert(a[k]~=nil,k) end
end

local deck={}
for _,s in ipairs({"C","D","H","S"}) do
    for _,r in ipairs({2,3,4,5,6,7,8,9,10,"J","Q","K","A"}) do
        deck[#deck+1]=r..s
    end
end
local seed=2026
for i=1,100000 do
    local cards={}
    for j=1,1+i%5 do
        seed=seed*16807%2147483647
        cards[j]=(seed%7==0 and "$" or "")..deck[1+seed%52]
    end
    same({baseline["src.rules"].score(cards)},{core["src.rules"].score(cards)})
end

local views={}
local function add(hand,blind,need)
    local unseen,visible={},{}
    for _,c in ipairs(hand) do visible[c:gsub("^%$","")]=true end
    for _,c in ipairs(deck) do if not visible[c] then unseen[#unseen+1]=c end end
    views[#views+1]={hand=hand,unknown=unseen,blind=blind,deckCount=44,
        need=need,hands=4,discards=4}
end
add({"2H","4H","5H","8H","9S","JD","QC","AS"},nil,300)
add({"?","4H","5H","8H","9S","JD","QC","$AS"},"The Wheel",300)
add({"2H","4H","5H","8H","9S","JD","QC","AS"},"The Psychic",10000)
add({"2H","4H","5H","8H","9H","JD","QC","$AS"},nil,20)
local function search(m)
    local out={}
    for i,v in ipairs(views) do out[i]=assert(m["src.game"].evaluate(v,16)) end
    return out
end

local positions={}
for k=1,5 do core["src.rules"].each(8,k,function(p) positions[#positions+1]=p end) end
G.jokers.cards={{config={center={key="j_joker",rarity=1}},ability={mult=4},facing="front"}}
local function preview(m)
    local out={}
    for _,blind in ipairs({"Small Blind","The Hook","The Eye"}) do
        G.GAME.blind.name,G.GAME.blind.hands=blind,{}
        for _,slots in ipairs(positions) do
            out[#out+1]=assert(m["src.effects"].preview(G,slots))
        end
    end
    for _,h in pairs(G.GAME.hands) do assert(h.played==0 and h.played_this_round==0) end
    return out
end

local function benchmark(label,run)
    same(run(baseline),run(core))
    local old,new={},{}
    local function measure(m,t)
        collectgarbage()
        local start=os.clock()
        run(m)
        t[#t+1]=os.clock()-start
    end
    for i=1,7 do
        if i%2==1 then measure(baseline,old) end
        measure(core,new)
        if i%2==0 then measure(baseline,old) end
    end
    table.sort(old)
    table.sort(new)
    print(("%s median %.3fs -> %.3fs"):format(label,old[4],new[4]))
end
benchmark("Search",search)
benchmark("Preview",preview)
return same
