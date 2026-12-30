"""Review complete, disjoint cohorts from one build using only recorded outcomes."""
import argparse
import json
from collections import Counter
from pathlib import Path

from replay import check_build, late_pressure, replay
from summarize import summarize


def cohort(path, folder):
    data = json.loads(path.read_text(encoding="utf8"))
    check_build(data, folder)
    counts, _ = summarize(data)
    if counts["invalid"] or counts["errors"] or counts["won"]+counts["ended"] != len(data["seeds"]):
        raise ValueError(f"{path}: expected complete verified runs without scoring errors")
    for row in data["runs"]:
        trace = folder/(row["seed"]+".tsv")
        rounds, _, spend = replay(trace,row)
        lines = trace.read_text(encoding="utf8").splitlines()
        ack = [int(s.split("\t")[1]) for s in lines if s.startswith("ACK\t")]
        plays = sum(s.split("\t")[2]=="play" for s in lines if s.startswith("ACTION\t"))
        if sorted(ack)!=list(range(1,row["actions"]+1)) or plays!=sum(len(r["plays"]) for r in rounds):
            raise ValueError(f"{trace}: incomplete confirmations or scoring events")
        if any(r["result"]=="open" or r["target"]<=0 or
               sum(score for _,score in r["plays"])!=r["score"] for r in rounds):
            raise ValueError(f"{trace}: inconsistent round totals")
        yield data["build"],data["fast"],row["seed"],rounds,spend


def risk(rows):
    lost = sum(r["result"]=="ended" for r in rows)
    return f"{lost}/{len(rows)} ({lost/len(rows):.1%})" if rows else "—"


def coverage(rounds):
    counts = Counter()
    for r in rounds:
        counts["plays"] += len(r["plays"])
        move = r.get("two_left")
        if not move:
            continue
        counts["two"] += 1
        if move["discards"]!=0:
            continue
        counts["zero"] += 1
        if r["blind"] not in ("Big Blind","Small Blind"):
            continue
        counts["normal"] += 1
        if " two hands " in move["detail"]:
            counts["search"] += 1
    return counts


def review(pairs):
    seen, builds, costs = set(), set(), Counter()
    losses, bosses, sources = [], [], []
    scans,late = [],[]
    for path,folder in pairs:
        sources.append(path.name)
        scanned = Counter()
        for build,fast,seed,rounds,spend in cohort(path,folder):
            if seed in seen:
                raise ValueError(f"Repeated seed {seed}")
            seen.add(seed)
            builds.add((build,fast))
            costs.update(spend)
            scanned.update(coverage(rounds))
            for i,r in enumerate(rounds):
                prev = rounds[i-1] if i else None
                if r["result"]=="ended":
                    losses.append((seed,r,prev))
                if (prev and prev["ante"]==r["ante"] and prev["blind"]=="Big Blind"
                        and r["blind"] not in ("Big Blind","Small Blind")):
                    bosses.append((r,len(prev["plays"])>=prev["hands"]))
                    pressure = late_pressure(prev,r)
                    if pressure is not None:
                        late.append((r,pressure))
        scans.append((path.stem,scanned))
    if len(builds)!=1:
        raise ValueError("Expected one build and speed mode")
    build,_ = builds.pop()
    out = [f"# 白注红牌组失败复盘 · {build[:12]}","",
           f"来源 {'、'.join(sources)}。共 {len(seen)} 局，落败 {len(losses)} 局。"
           "仅作历史诊断。每步需有确认，每关结算分合计需与报告一致。","",
           "## 失败分布","","| 底注 | 落败 | 其中 Boss | 得分不足 75% | 差距 ≤5% |",
           "|---|---:|---:|---:|---:|"]
    for ante in [*range(1,9),None]:
        rows = [r for _,r,_ in losses if ante is None or ante==r["ante"]]
        boss = sum(r["blind"] not in ("Small Blind","Big Blind") for r in rows)
        low = sum(r["score"]<.75*r["target"] for r in rows)
        near = sum(r["score"]>=.95*r["target"] for r in rows)
        out.append(f"| {ante or '合计'} | {len(rows)} | {boss} | {low} | {near} |")
    out += ["","## 上关是否已出现压力","",
            "仅比较同底注大盲后直接挑战 Boss 的记录。按大盲结算手数是否达到入关可用手数分组，"
            "列出 Boss 落败数 / 遭遇数。分组未控制阵容、Boss 类型或主动刷成长，不能解释因果。","",
            "| 底注 | 大盲用满出牌 | 大盲有余量 |","|---|---:|---:|"]
    for ante in [*range(1,9),None]:
        groups = [risk([r for r,used in bosses if (ante is None or r["ante"]==ante) and used==flag])
                  for flag in (True,False)]
        out.append(f"| {ante or '合计'} | {groups[0]} | {groups[1]} |")
    out += ["","## 后期 Boss 与大盲消耗","",
            "按上关已用出牌次数是否达到入关次数的四分之三分组。只统计同底注大盲直接接 Boss。"
            "每格为 Boss 落败数 / 遭遇数，包含主动刷成长的局面。","",
            "| 底注 | 大盲使用 ≥75% | 大盲使用 <75% |","|---|---:|---:|"]
    for ante in (6,7,8,None):
        groups = [risk([r for r,used in late if (ante is None or r["ante"]==ante) and used==flag])
                  for flag in (True,False)]
        out.append(f"| {ante or '合计'} | {groups[0]} | {groups[1]} |")
    out += ["","## 同分换牌的历史覆盖范围","",
            "从入关次数扣除先前结算手数及已确认弃牌。各列逐步筛选，最后一列要求操作描述含 "
            "`two hands`。历史日志未记录当时全部候选、剩余牌堆张数或关内次数变化，不能确认实际触发。","",
            "| 批次 | 出牌 | 剩两手 | 且零弃 | 且小盲或大盲 | 且标注续手搜索 |",
            "|---|---:|---:|---:|---:|---:|"]
    for name,c in scans:
        out.append(f"| {name} | {c['plays']} | {c['two']} | {c['zero']} | {c['normal']} | {c['search']} |")
    out += ["","## 已确认消费","",
            "全部对局按标价统计，不抵扣卖牌收入。未记录放弃的商品，不能估算刷新净收益。","",
            " · ".join(f"{k} ${costs[k]:g} ({costs[k]/costs.total():.1%})" for k in sorted(costs))
            if costs.total() else "无支出","",
            "## 逐局调查清单","",
            "按缺口比例从小到大排列。上关指上次实际挑战，消费指两关间确认的标价，"
            "刷新金额已计入总消费。入关余额取首次出牌或弃牌前的记录。","",
            "| 种子 | 底注 | 关卡 | 缺分 | 达成 | 上关出牌 | 消费 / 刷新 | 余额 | 本关弃牌 | 最高单手 |",
            "|---|---:|---|---:|---:|---:|---:|---:|---:|---:|"]
    for seed,r,prev in sorted(losses,key=lambda x:-x[1]["score"]/x[1]["target"]):
        used = f"{len(prev['plays'])}/{prev['hands']}" if prev else "—"
        peak = max((s for _,s in r["plays"]),default=0)
        out.append(f"| {seed} | {r['ante']} | {r['blind']} | {r['target']-r['score']:g} | "
                   f"{r['score']/r['target']:.1%} | {used} | {r['shop'].total():g} / {r['shop']['roll']:g} | "
                   f"{r['cash']:g} | {r['discarded']}/{r['drops']} | {peak:g} |")
    return "\n".join(out)+"\n"


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--pair",nargs=2,action="append",type=Path,required=True,metavar=("REPORT","TRACES"))
    parser.add_argument("output",type=Path)
    args = parser.parse_args()
    args.output.write_text(review(args.pair),encoding="utf8")
