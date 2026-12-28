"""Build a self-contained source distribution using a pinned upstream checkout."""
from pathlib import Path
import subprocess, sys, zipfile

root = Path(__file__).resolve().parent
rev = '271fa1bba35815fcd9b2cad4cb35976fe07376c6'
dep = Path(sys.argv[1]) if len(sys.argv)>1 else root/'vendor'/'Balatro-Simulation'
if not dep.exists():
    subprocess.run(['git','clone','--no-checkout','https://github.com/DivvyCr/Balatro-Simulation.git',str(dep)],check=True)
def upstream(name):
    return subprocess.check_output(['git','-C',str(dep),'show',rev+':'+name]).decode('utf8')
dest=root/'dist'/'BalatroHandAdvisor'
dest.mkdir(exist_ok=True,parents=True)
parts=['\ndo','local function installAdvisor()', 'local G, DV',
       'local function find_joker(name) local found={} for _,j in ipairs(G.jokers.cards) do if not j.debuff and j.ability.name==name then found[#found+1]=j end end return found end',
       'local function pseudorandom(_, low, high) return low and high and low or 0.5 end']
for file in ('Init','Engine','Utils','Jokers/_Vanilla'):
    source=upstream('src/'+file+'.lua')
    if file=='Utils':
        # Removing a Bonus enhancement drops its temporary chips. Permanent chips are separate.
        old='bonus = (card_data.ability and card_data.ability.bonus or 0) + (center.config.bonus or 0)'
        assert source.count(old)==1
        source=source.replace(old,'bonus = center.config.bonus or 0')
    if file=='Engine':
        # The upstream blind check reads env.poker_hands, but init only stores the name.
        source=source.replace('DV.SIM.env.scoring_name = hand_name','DV.SIM.env.scoring_name = hand_name; DV.SIM.env.poker_hands = poker_hands')
    parts.extend(['do',source,'end'])
sources=['console.lua','adapter.lua','search.lua','sort.lua','records.lua','audit.lua','contribution.lua','forecast.lua','controls.lua','shop.lua','joint.lua','boss.lua','advice.lua','strategy.lua','menu.lua','economy.lua','trials.lua','route.lua','pilot.lua','overlay.lua']
for name in sources:
    parts.append((root/'src'/name).read_text(encoding='utf8'))
parts.extend(['end','installAdvisor()','end',''])
files={'advisor.lua':'\n'.join(parts),'upstream-LICENCE':upstream('LICENCE')}
offline=['src/rules.lua','src/decide.lua','src/rollout.lua','src/game.lua','analysis/observe.lua',
         'tests/decision.lua','tests/observer.lua','tests/rollout.lua']
for name in ['README.md','LICENSE','lovely.toml','NOTICE.md','build.py','docs/PLAN.md','docs/RELEASE.md','docs/PLAYTEST.md','analysis/review.py','analysis/seed_runs.py','analysis/seed_case.lua','analysis/seed_worker.py']+offline+['src/'+n for n in sources]:
    files[name]=(root/name).read_text(encoding='utf-8-sig')
for name in ('Init','Engine','Utils','Jokers/_Vanilla'):
    files['upstream/src/'+name+'.lua']=upstream('src/'+name+'.lua')
with zipfile.ZipFile(root/'dist'/'BalatroHandAdvisor-0.37.0-alpha.zip','w',zipfile.ZIP_DEFLATED) as z:
    for name,data in files.items():
        path=dest/name
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_bytes(data.encode('utf8'))
        z.write(path,'BalatroHandAdvisor/'+name)
print(dest)
