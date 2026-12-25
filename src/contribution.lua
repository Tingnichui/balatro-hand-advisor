local function keyOf(c) return c.config.center.key end
local roles={}
local function group(name,keys)
    for k in keys:gmatch("%S+") do roles["j_"..k]=name end
end
group("money","golden business to_the_moon mail rebate parking reserved_parking rocket satellite ticket delayed_grat ritual offering egg gift_card cloud_9 faceless rough_gem business_card matador chaos credit_card bull bootstraps")

group("growth","ride_the_bus runner square green_joker spare_trousers trousers constellation hologram vampire campfire wee flash card_sharp red_card supernova obelisk lucky_cat madness ceremonial_dagger castle throwback glass steel yorick canio hit_the_road")
group("copy","blueprint brainstorm")
group("utility","four_fingers shortcut smeared burglar mime chad hanging_chad seance splash pareidolia showman luchador diet_cola invisible turtle_bean troubadour dna trading oops_6th_sense sixth_sense certificate perkeo chaos splash bones gift_card space burnt")
local handRules={j_four_fingers=true,j_shortcut=true,j_smeared=true}
local function slot(c) return c.edition and c.edition.card_limit or 0 end
local function impact(live,base,i)
    local c=live.jokers.cards[i]
    local data={role=roles[keyOf(c)] or "score",negative=slot(c)>0}
    if handRules[keyOf(c)] then return data end
    local row={unpack(live.jokers.cards)}
    table.remove(row,i)
    local r,why=preview(live,base.ids,row)
    if r or why=="blocked" then
        data.after=r and r.lo or 0
        if base.lo>0 then data.loss=100*(base.lo-data.after)/base.lo end
        if r and r.cash.min<base.cash.min then data.money=base.cash.min-r.cash.min end
    end
    return data
end
local function contributions(live)
    if not A.active or A.pause or not A.key then A.impacts=nil;return end
    local base=A.current or (A.selected=="" and not A.next and A.picks[1])
    if not base then A.impacts=nil;return end
    local key=A.key.."#"..A.selected.."#"..table.concat(base.ids,",")
    if not A.impacts or A.impactKey~=key then A.impacts={};A.impactKey=key end
    for i=#A.impacts+1,math.min(#live.jokers.cards,#A.impacts+3) do
        A.impacts[i]=impact(live,base,i)
    end
end
