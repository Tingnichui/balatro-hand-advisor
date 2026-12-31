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
dest=root/'dist'/'core'/'BalatroHandAdvisor'
dest.mkdir(exist_ok=True,parents=True)
parts=['''\ndo
local modules = {}
local function require(key) return assert(modules[key], key) end
''']
sources=['rules','decide','rollout','game','effects','evaluate','future','consume','tactics','market','panel','runtime']
def include(name):
    text=(root/'src'/(name+'.lua')).read_text(encoding='utf8')
    parts.extend(["modules['src."+name+"'] = (function()",text,"end)()"])
for name in sources[:4]:
    include(name)
parts.append("""
do
local G, DV, hookSlots
local function find_joker(name)
    local found = {}
    for _,j in ipairs(G.jokers.cards) do
        if not j.debuff and j.ability.name==name then found[#found+1]=j end
    end
    return found
end
local function pseudorandom(_, low, high) return low or 0.5 end
local function pseudoseed() return 0 end
local function pseudorandom_element(cards)
    local i = assert(table.remove(hookSlots))
    return cards[i],i
end
""")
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
include("effects")
parts.append("end")
for name in sources[5:]:
    include(name)
parts.extend(["modules['src.runtime'].install()", "end", ""])
files={'advisor.lua':'\n'.join(parts),'upstream-LICENCE':upstream('LICENCE')}
holdouts=sorted('analysis/'+p.name for p in (root/'analysis').glob('holdout*.txt'))
for name in ['LICENSE','lovely.toml','NOTICE.md','build.py','docs/ARCHITECTURE.md',
             'docs/DECISIONS.md','analysis/seed_worker.py','analysis/core_runs.py','analysis/summarize.py','analysis/replay.py',
             'analysis/core_case.lua','analysis/heart.py','analysis/late_shops.py','analysis/growth.py','analysis/losses.py','analysis/refresh.py','analysis/shortlist.lua','analysis/decision_audit.lua',
             'tests/fixture.lua','tests/decision.lua','tests/observer.lua','tests/rollout.lua',
             'tests/core.py','tests/performance.lua','tests/parity.lua','tests/trace.lua','tests/continuation.lua',
             'tests/strategy.lua','tests/panel.lua','tests/reports.py']+holdouts+['src/'+n+'.lua' for n in sources]:
    files[name]=(root/name).read_text(encoding='utf-8-sig')
files['README.md']=(root/'README.md').read_text(encoding='utf8')
for name in ('Init','Engine','Utils','Jokers/_Vanilla'):
    files['upstream/src/'+name+'.lua']=upstream('src/'+name+'.lua')
with zipfile.ZipFile(root/'dist'/'BalatroHandAdvisor-core-alpha.zip','w',zipfile.ZIP_DEFLATED) as z:
    for name,data in files.items():
        path=dest/name
        path.parent.mkdir(parents=True,exist_ok=True)
        path.write_bytes(data.encode('utf8'))
        z.write(path,'BalatroHandAdvisor/'+name)
print(dest)
