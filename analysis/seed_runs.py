"""Windows offline regression runner. Use trusted local game and advisor builds only."""
import argparse
import concurrent.futures
import csv
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
RUNTIME = "love lua51 mpg123 msvcp120 msvcr120 OpenAL32 SDL2".split()

def lua_string(value):
    return '"' + str(value).replace("\\", "/").replace('"', '\\"') + '"'

def run(case):
    label, mod, seed, args = case
    identity = "BHA_Trial_" + uuid.uuid4().hex
    env = dict(os.environ, ALSOFT_DRIVERS="null")
    with tempfile.TemporaryDirectory(prefix="bha-test-") as folder:
        root = Path(folder)
        for lib in RUNTIME:
            shutil.copy2(args.game.parent / (lib + ".dll"), root)
        header = "SAVE_ID,GAME_PATH,MOD_PATH,SEED,LIMIT=" + ",".join(
            lua_string(s) for s in [identity,args.game,mod,seed]) + "," + str(args.rounds)
        script = root / "case.lua"
        if args.observe:
            header += "\nOBSERVE_ROOT=" + lua_string(HERE.parent)
            for name in ("rules", "decide", "rollout", "game"):
                header += f'\npackage.preload["src.{name}"]=assert(loadfile(OBSERVE_ROOT.."/src/{name}.lua"))'
        script.write_text(header+"\n"+(HERE/"seed_case.lua").read_text("utf8"),encoding="utf8")
        proc = subprocess.run([sys.executable,"-u",str(HERE/"seed_worker.py"),folder,str(script)],
                              creationflags=subprocess.CREATE_NO_WINDOW,
                              cwd=root,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=600)
        if proc.returncode:
            raise RuntimeError(proc.stdout.decode("utf8","replace")[-1300:])
    path = Path(os.environ["APPDATA"]) / "LOVE" / identity / "hand-advisor-pilot.tsv"
    rows=[line.split("\t") for line in path.read_text("utf8").splitlines()]
    last=rows[-1]
    scores=[r for r in rows if r[3]=="score"]
    clears=sum(r[3]=="confirmed" and r[4]=="cash_out" for r in rows)
    status="target" if clears>=args.rounds else last[5] if last[3]=="stop" else "incomplete"
    result = [label,seed,clears,last[7],last[10],len(scores),sum(r[5]=="mismatch" for r in scores),status,identity]
    if args.observe:
        events = [line.split("\t") for line in path.with_name("observer.tsv").read_text("utf8").splitlines()]
        checks = [row for row in events if row[0] == "score"]
        result.extend([sum(row[0]=="preview" for row in events), sum(row[0]=="decision" for row in events),
                       len(checks), sum(row[1]!=row[2] for row in checks)])
    return result

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("game",type=Path)
    parser.add_argument("--mod",type=Path,default=HERE.parent/"advisor.lua" if (HERE.parent/"advisor.lua").exists() else HERE.parent/"dist/BalatroHandAdvisor/advisor.lua")
    parser.add_argument("--baseline",type=Path)
    parser.add_argument("--observe",action="store_true",help="Record read-only comparisons using the source checkout")
    parser.add_argument("--rounds",type=int,choices=range(1,25),default=3)
    parser.add_argument("--repeat",type=int,default=1)
    parser.add_argument("--seeds",nargs="+",default=["CWTQ25FW","BHA20001","BHA37002"])
    parser.add_argument("--jobs",type=int,choices=[1,2],default=1)
    args=parser.parse_args()
    args.game=args.game.resolve(strict=True)
    if args.repeat<1 or not all(re.fullmatch("[A-Z0-9]{1,8}",s) for s in args.seeds):
        parser.error("Use uppercase seeds of 1–8 characters and positive repeat count")
    builds=[("current",args.mod.resolve(strict=True))]
    if args.baseline: builds.insert(0,("baseline",args.baseline.resolve(strict=True)))
    cases=[(name,mod,seed,args) for _ in range(args.repeat) for seed in args.seeds for name,mod in builds]
    writer=csv.writer(sys.stdout,lineterminator="\n")
    columns = "build seed cleared round chips hands misses status identity".split()
    if args.observe:
        columns.extend(["previews", "decisions", "checked", "differences"])
    writer.writerow(columns)
    with concurrent.futures.ThreadPoolExecutor(args.jobs) as pool:
        for result in pool.map(run,cases):
            writer.writerow(result)
            sys.stdout.flush()
