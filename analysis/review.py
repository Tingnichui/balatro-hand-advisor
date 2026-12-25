"""Review local pilot sessions. Only reads TSV, never edits game files."""
import argparse
import csv
import os
from collections import Counter, defaultdict
from pathlib import Path

def sessions(path):
    runs = defaultdict(list)
    with path.open(encoding="utf-8-sig", newline="") as f:
        for row in csv.reader(f, delimiter="\t", quoting=csv.QUOTE_NONE):
            if len(row) == 28 or len(row) >= 33:
                runs[row[28] if len(row)>=33 else row[0]].append(row)
    return runs

def review(rows):
    requests = {(r[0],r[1]):r for r in rows if r[3]=="request"}
    done = {(r[0],r[1]) for r in rows if r[3]=="confirmed"}
    scores = [r for r in rows if r[3]=="score"]
    misses = [r for r in scores if r[5]=="mismatch"]
    last = rows[-1]
    reason = last[5] if last[3]=="stop" else "未记录停止事件"
    yield f"## 对局 {last[28] if len(last)>=33 else last[0]} · {len(set(r[0] for r in rows))} 段 · 底注 {last[6]} · 第 {last[7]} 回合"
    yield f"已确认 {len(done)}/{len(requests)} 次操作，核对 {len(scores)} 手，超出预估 {len(misses)} 手。停止原因 {reason}。"
    for action,count in Counter(r[4] for r in rows if r[3]=="confirmed").items():
        yield f"- {action} × {count}"
    for r in rows:
        if r[3]=="request" and r[4]=="toggle_shop" and len(r)>=33:
            yield f"- 第 {r[7]} 店离开时余额 ${r[9]}，重掷价 ${r[30]}，决策 {r[29]}"
    for r in misses:
        yield f"- 核查第 {r[1]} 次操作，预估 {r[13]}–{r[14]}，实得 {r[15]}。"
    for key,r in requests.items():
        i=r[1]
        if key not in done:
            yield f"- 操作 {i} 的 {r[4]} 未确认，检查状态变化和动画时序。"
        if r[4]=="discard_cards_from_highlighted" and r[18]:
            try:
                low=float(r[18].split(";")[0].split("=")[1].split("~")[0])
                if low+float(r[10])>=float(r[26])>0:
                    yield f"- 操作 {i} 预计已达标，检查弃牌决策。"
            except (ValueError, IndexError):
                pass
        if r[4]=="buy_from_shop" and r[5] in ("Credit Card","信用卡"):
            yield f"- 操作 {i} 购买了信用卡，核查是否实际使用负债。"
    if "timeout" in reason:
        yield "- 检查最后的游戏状态、锁和按钮是否就绪。"

if __name__=="__main__":
    parser=argparse.ArgumentParser()
    parser.add_argument("path",nargs="?",type=Path,default=Path(os.getenv("APPDATA","."))/"Balatro/hand-advisor-pilot.tsv")
    args=parser.parse_args()
    if not args.path.exists():
        parser.exit(0,"尚无自动打牌日志。\n")
    for rows in sessions(args.path).values():
        print("\n".join(review(rows)))
