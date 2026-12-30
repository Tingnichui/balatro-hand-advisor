"""Summarize isolated runs. A loss label describes evidence, not a causal claim."""
import argparse
import json
from itertools import zip_longest
from math import ceil
from statistics import median
from collections import Counter, defaultdict
from pathlib import Path

from summarize import summarize


def replay(path, row):
    lines = [s.split("\t") for s in path.read_text(encoding="utf8").splitlines()]
    confirmed = {s[1] for s in lines if s[0] == "ACK"}
    rounds, hands, spend = [], Counter(), Counter()
    action = 0
    shop = Counter()
    forecasts = {}
    pending = None
    for fields in lines:
        event, *v = fields
        if event == "PUBLIC" and v[1]=="forecast":
            index, _, ante, target, power, route, danger = v
            if index in forecasts or danger not in ("0","1") or float(target)<=0:
                raise ValueError(f"{path}: invalid forecast at {index}")
            forecasts[index] = dict(ante=int(ante),target=float(target),power=float(power),
                                    route=route,danger=danger=="1")
        elif event == "ROUND":
            _, ante, blind, target, cash, plays, drops, jokers = v
            rounds.append(dict(ante=int(ante), blind=blind, target=float(target),
                               cash=float(cash), hands=int(plays), drops=int(drops),
                               jokers=jokers, plays=[], discarded=0, result="open", shop=shop))
            shop = Counter()
            if pending and pending.get("entered") and pending["ante"]==int(ante) and pending["target"]==float(target):
                rounds[-1]["forecast"] = pending
            pending = None
        elif event == "ACTION":
            index, kind, cash, cost, score, card, name, detail = v
            action += 1
            if int(index) != action:
                raise ValueError(f"{path}: missing or duplicate action")
            if kind=="leave":
                pending = forecasts.get(index) if index in confirmed else None
            elif kind in ("skip","reroll_boss"):
                pending = None
            elif kind=="blind" and pending:
                pending["entered"] = index in confirmed
            if index in confirmed and kind in ("roll", "buy", "pack", "voucher"):
                spend[kind] += float(cost)
                shop[kind] += float(cost)
            if kind == "cash":
                rounds[-1].update(result="won", score=float(score))
            if kind == "discard" and index in confirmed:
                rounds[-1]["discarded"] += 1
        elif event == "POINTS":
            points, name = v
            hands[name] += 1
            rounds[-1]["plays"].append((name, float(points)))
    if action != row["actions"] or not rounds:
        raise ValueError(f"{path}: incomplete trace")
    if row["status"] in ("won", "ended"):
        last = rounds[-1]
        if last["blind"] != row["blind"] or len(rounds) != row["cashouts"] + 1:
            raise ValueError(f"{path}: terminal blind mismatch")
        last.update(result=row["status"], score=row["score"])
    return rounds, hands, spend


def compare(before, after):
    if set(before["seeds"]) != set(after["seeds"]) or before["fast"] != after["fast"]:
        raise ValueError("Comparison requires identical seeds and speed mode")
    def results(data):
        summarize(data)
        return {r["seed"]: r["status"] for r in data["runs"]
                if r.get("passed") and r["status"] in ("won", "ended")
                and r.get("state") == (8 if r["status"] == "won" else 4)
                and r["deck"] == "Red Deck" and r["stake"] == 1}
    a, b = results(before), results(after)
    return Counter((a.get(seed), b.get(seed)) for seed in before["seeds"])


def check_build(data, folder):
    if (folder/"build.txt").read_text(encoding="ascii").strip() != data["build"]:
        raise ValueError("Trace directory and report have different builds")


def trace_diff(previous, data, before, after):
    check_build(previous,before)
    check_build(data,after)
    def completed(batch):
        return {r["seed"]:r for r in batch["runs"] if r["status"] in ("won","ended")}
    def events(folder, row):
        path = folder/(row["seed"]+".tsv")
        replay(path,row)
        groups = defaultdict(list)
        for line in path.read_text(encoding="utf8").splitlines():
            kind, _, value = line.partition("\t")
            if kind in ("ACTION","ACK","ROUND","POINTS","mismatch"):
                groups[kind].append(value.strip())
        return groups
    old, new = completed(previous), completed(data)
    pairs = old.keys() & new.keys()
    changes = []
    action_changes = 0
    for seed in sorted(pairs):
        a,b = old[seed],new[seed]
        left,right = events(before,a),events(after,b)
        fields = [k for k in ("status","state","ante","blind","score","target","money","cashouts",
                              "actions","checked","mismatches","passed") if a.get(k)!=b.get(k)]
        fields += [k for k in ("ROUND","ACK","POINTS","mismatch") if left[k]!=right[k]]
        first = next(((i,x,y) for i,(x,y) in enumerate(zip_longest(left["ACTION"],right["ACTION"]),1)
                      if x!=y),None)
        if first:
            action_changes += 1
            i,x,y = first
            fields.append(f"第 {i} 步 `{x or '缺失'}` → `{y or '缺失'}`".replace("\t"," "))
        if fields:
            changes.append(f"- {seed} · {a['status']} → {b['status']} · " + "、".join(fields))
    return ["### 全部配对局的操作与结算对照", "",
            f"有终局记录的配对 {len(pairs)} 局，未配对 {len(data['seeds'])-len(pairs)} 局，"
            f"操作记录不同 {action_changes} 局，任一字段不同 {len(changes)} 局。"
            "操作包含资金、分数和描述，仅列首处差异，不能据此判定败因。", "", *changes, ""]


def report(data, traces, previous=None, before_traces=None):
    digest = traces / "build.txt"
    if digest.exists():
        check_build(data,traces)
    if before_traces and not previous:
        raise ValueError("--before-traces requires --before")
    totals, passed = summarize(data)
    n = len(data["seeds"])
    output = [f"# 白注红牌组复盘 · {data['build'][:12]}", "",
              f"共 {n} 局，通关 {totals['won']} 局，落败 {totals['ended']} 局，"
              f"其余 {n-totals['won']-totals['ended']} 局。核分 {totals['checked']} 手，"
              f"越界 {totals['errors']} 手。验收{'通过' if passed else '未通过'}。", ""]
    if "elapsed_s" in data and data["runs"]:
        times = sorted(r["elapsed_s"] for r in data["runs"])
        output += [f"{data['jobs']} 个工作线程，已返回 {len(times)}/{n} 局，"
                   f"批次墙钟 {data['elapsed_s']:.2f} 秒，单局中位数 {median(times):.2f} 秒，"
                   f"P95 {times[ceil(.95*len(times))-1]:.2f} 秒（含启动、退出和异常局）。", ""]
    if previous:
        changes = compare(previous, data)
        flips = changes["ended","won"] + changes["won","ended"]
        same = changes["won","won"] + changes["ended","ended"]
        output += [f"与 {previous['build'][:12]} 对比，负转胜 {changes['ended','won']} 局，"
                   f"胜转负 {changes['won','ended']} 局，胜负未变 {same} 局，"
                   f"无有效配对 {n-same-flips} 局。", ""]
        if before_traces:
            output += trace_diff(previous,data,before_traces,traces)
    antes, bosses, styles = (defaultdict(Counter) for _ in range(3))
    spend, failures, issues = Counter(), [], []
    forecasts, surprises, observed = defaultdict(Counter), [], 0
    for row in sorted(data["runs"], key=lambda r:r["seed"]):
        seed, status = row["seed"], row["status"]
        if not row["passed"] or status not in ("won","ended"):
            issues.append(f"- {seed} · {status} · 核分越界 {row.get('mismatches','未知')}")
        if status not in ("won","ended"):
            continue
        rounds, hands, costs = replay(traces / (seed+".tsv"), row)
        spend.update(costs)
        styles[hands.most_common(1)[0][0] if hands else "未知"][status] += 1
        for r in rounds:
            observed += 1
            f = r.get("forecast")
            if f and r["result"] in ("won","ended"):
                ratio = f["power"]/f["target"]
                forecasts[f["danger"]][r["result"]] += 1
                if r["result"]=="ended" and ratio>=1.1:
                    surprises.append(f"- {seed} · 底注 {r['ante']} {r['blind']} · {f['route']} · "
                                     f"预测 {ratio:.1%} · 实得 {r['score']/r['target']:.1%} · "
                                     f"{'已预警' if f['danger'] else '未预警'}")
            if r["blind"] not in ("Small Blind", "Big Blind"):
                bosses[r["blind"]][r["result"]] += 1
                antes[r["ante"]][r["result"]] += 1
            elif r["result"] == "ended":
                antes[r["ante"]]["ended"] += 1
        if status == "ended":
            last = rounds[-1]
            ratio = last["score"]/last["target"]
            label = "差距≤5%" if ratio>=.95 else "不足一半" if ratio<.5 else "分数不足"
            if last["cash"] >= 25:
                label += "、入关持有≥25"
            line = "、".join(f"{name} {score:g}" for name,score in last["plays"]) or "无有效计分"
            failures.append(f"| {seed} | {last['ante']} | {last['blind']} | {ratio:.1%} | {label} | "
                            f"{last['discarded']}/{last['drops']} | {line} | {last['jokers']} |")
    if issues:
        output += ["## 异常与核分问题", "", *issues, ""]
    if data.get("evidence") or forecasts:
        matched = sum(c.total() for c in forecasts.values())
        output += ["## 离店预测与下一关", "",
                   f"终局记录中 {observed} 关，匹配 {matched} 关。首关、缺记录、跳关、重掷 Boss 或目标变化等不匹配。"
                   "预警取商店实际风险判断，战力比值不代表概率。", "",
                   "| 离店判断 | 通过 | 落败 |", "|---|---:|---:|"]
        for flag,label in ((False,"未预警"),(True,"已预警")):
            c = forecasts[flag]
            output.append(f"| {label} | {c['won']} | {c['ended']} |")
        output += ["",f"预测战力达到目标 110% 仍落败 {len(surprises)} 关。", "", *surprises, ""]
    output += ["以下统计只含正常结束的对局。主力牌型取全局计分次数最多的一种，"
               "仅用于分组。消费按已确认交易的标价累计，不抵扣卖牌收入。", "",
               " · ".join(f"{k} ${spend[k]:g}" for k in ("buy","roll","pack","voucher")), ""]
    for title, groups in (("底注",antes),("Boss",bosses),("主力牌型",styles)):
        output += [f"| {title} | 通过 | 落败 | 通过率 |","|---|---:|---:|---:|"]
        for key, c in sorted(groups.items()):
            output.append(f"| {key} | {c['won']} | {c['ended']} | {c['won']/c.total():.1%} |")
        output.append("")
    output += ["## 落败关卡", "", "达成率按实际得分除以目标计算。标签描述观察到的情况，不能直接判定失败原因。", "",
               "| 种子 | 底注 | 关卡 | 达成率 | 标签 | 弃牌使用 | 出牌与得分 | 初始阵容 |",
               "|---|---:|---|---:|---|---|---|---|", *failures]
    return "\n".join(output)+"\n"


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("batch", type=Path)
    parser.add_argument("traces", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--before", type=Path)
    parser.add_argument("--before-traces", type=Path)
    args = parser.parse_args()
    def load(path):
        return json.loads(path.read_text(encoding="utf8"))
    args.output.write_text(report(load(args.batch), args.traces, load(args.before) if args.before else None,
                                  args.before_traces),
                           encoding="utf8")
