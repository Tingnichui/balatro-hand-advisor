"""Build an isolated, single-change trial for core_runs.py --mod. Does not install."""
import argparse
import hashlib
from pathlib import Path


def candidate(source,protect=False):
    # Reuse tactics' refresh ranking, but keep the original winner and scoring.
    # Only add a tied move to the common-refill comparison with two plays left.
    params=",refresh,keep" if protect else ",refresh"
    extra=",keep,spent,worth" if protect else ""
    # Rank a second alternative separately to keep the aggressive redraw available.
    reserve="""                local cost=0
                for _,i in ipairs(slots) do
                    local c=cards[i]
                    local a=c.ability
                    if not c.debuff and (c.seal or c.edition or (a.bonus or 0)>0
                        or (a.perma_bonus or 0)>0 or (a.mult or 0)>0 or (a.x_mult or 1)>1
                        or (a.h_x_mult or 0)>1 or (a.h_dollars or 0)>0) then cost=cost+1 end
                end
                if not keep or r.score>keep.score or r.score==keep.score and
                    (r.cash>keep.cash or r.cash==keep.cash and
                        (cost<spent or cost==spent and r.refresh>worth)) then
                    keep,spent,worth=r,cost,r.refresh
                end
""" if protect else ""
    offer="    if keep and keep.score==play.score then add(keep) end\n" if protect else ""
    changes = [
        ("local grow,avoidFace,farm", "local grow,avoidFace,farm,refresh,quality"+extra),
        ("if cycle and r.score*round.hands_left<need then",
         "if cycle and (r.score*round.hands_left<need or round.hands_left==2 and r.score<need) then"),
        ("if grow and #slots==1", """if r.refresh and r.score*round.hands_left>=need then
                if not refresh or r.score>refresh.score or r.score==refresh.score and r.refresh>quality then
                    refresh,quality=r,r.refresh
                end
"""+reserve+"""                r.refresh=nil
            end
            if grow and #slots==1"""),
        ("refills,tick,byName)", "refills,tick,byName"+params+")"),
        ("discard,worlds,tick,byName)", "discard,worlds,tick,byName"+params+")"),
        ("add(play)\n", "add(play)\n"+offer+"    if refresh and refresh.score==play.score then add(refresh) end\n"),
    ]
    for old,new in changes:
        if source.count(old)!=1:
            raise ValueError(f"Unexpected build at {old!r}")
        source=source.replace(old,new)
    return source


if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline",type=Path)
    parser.add_argument("output",type=Path)
    parser.add_argument("--protect",action="store_true",help="Also compare retaining scoring and reward cards")
    args=parser.parse_args()
    data=args.baseline.read_bytes()
    if hashlib.sha256(data).hexdigest()!="e0d18cb4e0765aecc4af08ffd9c2cfdf3c7048436598a30351d68ee22de5da6d":
        parser.error("Expected the frozen 030f175 advisor.lua")
    result=candidate(data.decode("utf8"),args.protect).encode("utf8")
    with args.output.open("xb") as f:
        f.write(result)
    print(hashlib.sha256(result).hexdigest(),args.output)
