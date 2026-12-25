love={timer={getTime=os.clock},graphics={},update=function()end,draw=function()end,keypressed=function()end}
local f=love.graphics
for _,n in ipairs({"origin","setScissor","scale","translate","setColor","rectangle","setFont","push","pop","print","setLineWidth","circle"}) do
    f[n]=function() end
end
f.newFont=function() return {getWidth=function(_,s)return #s*11 end} end
f.getDimensions=function() return 1600,900 end
G.hand={cards={},highlighted={}}
G.STATE=1
G.STATES={SELECTING_HAND=1}
G.SETTINGS={}
G.playing_cards={}
G.play={}
G.jokers={cards={}}
G.consumeables={cards={}}
G.deck={cards={}}
G.GAME={hands={},blind={chips=300,debuff_hand=Blind.debuff_hand},chips=0,dollars=5,
    current_round={hands_left=4},pseudorandom={},modifiers={},probabilities={normal=1},
    used_vouchers={},selected_back={name="Red Deck"}}
for name,v in pairs({["High Card"]={5,1},Pair={10,2},["Two Pair"]={20,2},
    ["Three of a Kind"]={30,3},["Full House"]={40,4},Flush={35,4},Straight={30,4},
    ["Five of a Kind"]={120,12},["Flush House"]={140,14},["Flush Five"]={160,16},["Straight Flush"]={100,8},["Four of a Kind"]={60,7}}) do
    G.GAME.hands[name]={chips=v[1],mult=v[2],played=0,played_this_round=0,level=1}
end
function deal()
    G.hand.cards={}
    for i,n in ipairs({8,8,5,4,4,4,2,13}) do
        G.hand.cards[i]={ability={bonus=0,mult=0,x_mult=1,p_dollars=0,h_mult=0,h_x_mult=0},
            T={x=i},sort_id=i,base={id=n,nominal=math.min(n,10),suit=({"Hearts","Clubs","Hearts","Hearts","Clubs","Diamonds","Hearts","Spades"})[i]},
            get_id=Card.get_id,is_suit=Card.is_suit,get_nominal=function(self)return self.base.id end}
    end
end
deal()
