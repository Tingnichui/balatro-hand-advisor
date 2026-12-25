-- Fixed-policy rollout for the current blind, never a prediction of the whole run.
local dynamic={["The Hook"]=true,["The Mouth"]=true,["The Eye"]=true,["The Arm"]=true,
 ["The Serpent"]=true,["Cerulean Bell"]=true,["Crimson Heart"]=true,["The Fish"]=true,
 ["The Wheel"]=true,["The Mark"]=true,["Amber Acorn"]=true}
local function routeTick(live)
    if not A.active or not A.key or A.pause or A.next or not A.picks[1] or A.failed
        or A.picks[1].lo>=A.need or (live.GAME.current_round.hands_left or 0)<2
        or #live.hand.cards>12 or #live.deck.cards>300 then A.route=nil;return end
    if not A.route or A.route.key~=A.key or A.route.need~=A.need then
        local picks,need=A.picks,A.need
        local blind=live.GAME.blind
        A.route={key=A.key,need=need}
        if not blind.disabled and dynamic[blind.name] then A.route.unsupported=true;return end
        A.route.co=coroutine.create(function()return runPaths(live,picks,need)end)
    end
    if A.route.co and not S.job and not (A.discard and A.discard.co) then for i=1,3 do if A.route.co then slice(A.route) end end end
end
