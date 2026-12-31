"""Windows offline regression runner. Use trusted local game and advisor builds only."""
import argparse
import os
import concurrent.futures
import hashlib
import json

from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import time
import uuid

from summarize import summarize

HERE = Path(__file__).resolve().parent
RUNTIME = "love lua51 mpg123 msvcp120 msvcr120 OpenAL32 SDL2".split()

def lua_string(value):
    return '"' + str(value).replace("\\", "/").replace('"', '\\"') + '"'

def run(case):
    seed, args = case
    mod=args.mod
    identity = "BHA_Trial_" + uuid.uuid4().hex
    env = dict(os.environ, ALSOFT_DRIVERS="null")
    with tempfile.TemporaryDirectory(prefix="bha-test-") as folder:
        root = Path(folder)
        for lib in RUNTIME:
            shutil.copy2(args.game.parent / (lib + ".dll"), root)
        header = "SAVE_ID,GAME_PATH,MOD_PATH,SEED,LIMIT=" + ",".join(
            lua_string(s) for s in [identity,args.game,mod,seed]) + "," + str(args.rounds)
        header += "\nFAST="+("true" if args.fast else "false")
        header += "\nTRACE="+("true" if args.trace else "false")
        header += "\nEVIDENCE="+("true" if args.evidence else "false")
        header += "\nSHOP_FROM="+str(args.shop_from or 0)
        header += "\nFRAME_GC="+("true" if args.frame_gc else "false")
        script = root / "case.lua"
        script.write_text(header+"\n"+(HERE/"core_case.lua").read_text("utf8"),encoding="utf8")
        proc = subprocess.run([sys.executable,"-u",str(HERE/"seed_worker.py"),folder,str(script)],
                              creationflags=subprocess.CREATE_NO_WINDOW,
                              cwd=root,env=env,stdout=subprocess.PIPE,stderr=subprocess.STDOUT,timeout=600)
        output=proc.stdout.decode("utf8","replace")
        if args.trace:
            lines=[line for line in output.splitlines()
                   if line.startswith(("ACTION\t","ROUND\t","POINTS\t","ACK\t","mismatch\t","PUBLIC\t"))]
            (args.trace/(seed+".tsv")).write_text("\n".join(lines)+"\n",encoding="utf8")
        if not args.report or proc.returncode or "mismatch" in output:
            print(identity,"\n".join(line for line in output.splitlines() if "LONG DT" not in line)[-1200:],flush=True)
        proc.check_returncode()
        result=next((line.split("\t") for line in output.splitlines() if line.startswith("RESULT\t")),None)
        if not result:
            raise RuntimeError("No engine result "+identity)
        run=next(line.split("\t") for line in output.splitlines() if line.startswith("RUN\t"))
        metrics=next(line.split("\t") for line in output.splitlines() if line.startswith("ADVISOR_MS\t"))
        timing=next(line.split("\t") for line in output.splitlines() if line.startswith("LOOP_SECONDS\t"))
        loop,advisor,planning=(round(float(value),6) for value in timing[1:])
        passed=("JOKERS\t150\t0" in output and "BOSSES\t28\t0" in output
                and int(result[4])>0 and not int(result[5]) and result[6] in ("ended","won","target"))
        if result[6]=="won" and int(result[7])!=8:
            raise RuntimeError("Win without round evaluation")
        phases={}
        for line in output.splitlines():
            if line.startswith("PHASE\t"):
                _,name,frames,seconds,waiting,wait_seconds,gc,events=line.split("\t")
                phases[name]=dict(frames=int(frames),seconds=float(seconds),gc_s=float(gc),event_s=float(events),
                                  waiting=int(waiting),wait_seconds=float(wait_seconds))
        return dict(seed=seed,identity=identity,deck=run[1],stake=int(run[2]),ante=int(run[3]),
                    blind=run[4],score=float(run[5]),target=float(run[6]),money=float(run[7]),
                    cashouts=int(result[2]),actions=int(result[3]),checked=int(result[4]),
                    mismatches=int(result[5]),status=result[6],state=int(result[7]),passed=passed,
                    loop_s=loop,advisor_update_s=advisor,fast_planning_s=planning,phases=phases,
                    p95=round(float(metrics[2]),3),slowest=round(float(metrics[3]),3))

def timed_run(case):
    start=time.perf_counter()
    try:
        row=run(case)
    except Exception as exc:
        row=dict(seed=case[0],status="error",passed=False,detail=str(exc))
    row["elapsed_s"]=round(time.perf_counter()-start,6)
    return row

def batch(args):
    seeds=args.seeds
    if args.holdout:
        seeds=(HERE/args.holdout).read_text().split()
        if len(seeds) not in (20,100) or len(set(seeds))!=len(seeds) or args.rounds!=24:
            raise ValueError("Expected 20 or 100 distinct full runs")
    if not all(re.fullmatch("[A-Z0-9]{1,8}",s) for s in seeds):
        raise ValueError("Invalid seed")
    if args.trace:
        if len(set(seeds))!=len(seeds):
            raise ValueError("Trace requires unique seeds")
        args.trace.mkdir(parents=True,exist_ok=False)
    rows=[]
    with tempfile.TemporaryDirectory() as folder, concurrent.futures.ThreadPoolExecutor(args.jobs) as pool:
        # Every worker gets the same frozen build, even if the workspace changes.
        frozen=Path(folder)/"advisor.lua"
        shutil.copyfile(args.mod,frozen)
        digest=hashlib.sha256(frozen.read_bytes()).hexdigest()
        report=dict(build=digest,frame_gc=not args.fast or args.frame_gc,fast=args.fast,seeds=seeds,runs=rows,jobs=args.jobs,holdout=args.holdout,
                    trace=bool(args.trace),evidence=args.evidence,late_shops=bool(args.shop_from),shop_from=args.shop_from)
        if args.trace:
            (args.trace/"build.txt").write_text(digest,encoding="ascii")
        args.mod=frozen
        start=time.perf_counter()
        jobs=[pool.submit(timed_run,(s,args)) for s in seeds]
        for job in concurrent.futures.as_completed(jobs):
            row=job.result()
            rows.append(row)
            report["elapsed_s"]=round(time.perf_counter()-start,6)
            print(len(rows),row["seed"],row["status"],row.get("cashouts"),row.get("mismatches"),flush=True)
            if args.report:
                temp=args.report.with_name(args.report.name+"."+digest[:12]+".tmp")
                temp.write_text(json.dumps(report,indent=2),encoding="utf8")
                temp.replace(args.report)
    wins=sum(r["status"]=="won" for r in rows)
    valid=all(r["passed"] and (not args.holdout or (r["deck"]=="Red Deck" and r["stake"]==1
              and r["status"] in ("ended","won"))) for r in rows)
    print(f"{wins}/{len(rows)} games won. Checks passed: {valid}")
    if args.holdout:
        _,accepted=summarize(report)
        print("Acceptance:", "PASS" if accepted else "FAIL")
        return accepted
    return valid

if __name__=="__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("game",type=Path)
    parser.add_argument("--fast",action="store_true")
    base=HERE.parent
    parser.add_argument("--mod",type=Path,default=base/"advisor.lua" if (base/"advisor.lua").exists()
                        else base/"dist/core/BalatroHandAdvisor/advisor.lua")
    parser.add_argument("--rounds",type=int,choices=range(1,25),default=24)
    parser.add_argument("--seeds",nargs="+",default=["CWTQ25FW","BHA20001","BHA37002"])
    parser.add_argument("--jobs",type=int,choices=[1,2],default=1)
    parser.add_argument("--report",type=Path)
    parser.add_argument("--trace",type=Path,help="New directory for per-seed decision logs")
    parser.add_argument("--evidence",action="store_true",help="Include public cards, offers and available alternative")
    shops=parser.add_mutually_exclusive_group()
    shops.add_argument("--late-shops",dest="shop_from",action="store_const",const=6,help="Same as --shop-from 6")
    shops.add_argument("--shop-from",type=int,choices=range(1,9),help="Trace public joker comparisons from this ante")
    parser.add_argument("--holdout",nargs="?",const="holdout7.txt",
                        choices=sorted(p.name for p in HERE.glob("holdout*.txt")))
    parser.add_argument("--frame-gc",action="store_true",help="Use the legacy synthetic GC clock for comparison")
    args=parser.parse_args()
    if args.shop_from and not args.evidence:
        parser.error("Shop comparisons require --evidence")
    if args.evidence and not args.trace:
        parser.error("--evidence requires --trace")
    args.game=args.game.resolve(strict=True)
    args.mod=args.mod.resolve(strict=True)
    if args.report and args.report.exists():
        parser.error("Choose a new report path")
    sys.exit(0 if batch(args) else 1)
