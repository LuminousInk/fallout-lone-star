"""Read only the pinned MPFB CC0 data. Local coordinates are X right, Y up, Z towards viewer."""
import gzip
import json
from pathlib import Path
from collections import defaultdict
import numpy as np

ROOT=Path(__file__).resolve().parents[2]
ASSET=ROOT/'.tools/mpfb'
base=[]
groups=defaultdict(list)
group='body'
for line in (ASSET/'base.obj').read_text().splitlines():
    if line.startswith('v '):
        base.append(tuple(map(float,line.split()[1:])))
    elif line.startswith('g '):
        group=line.split()[1]
    elif line.startswith('f '):
        groups[group].append(tuple(int(i.split('/')[0])-1 for i in line.split()[1:]))
base=np.array(base)
weights=json.loads((ASSET/'weights.game_engine.json').read_text())['weights']
rig=json.loads((ASSET/'rig.game_engine.json').read_text())
def anatomy(female,blend=(.74,.12,.14),muscle=.36,age=0,role=""):
    gender='female' if female else 'male'
    verts=base.copy()
    def target(name,scale):
        if abs(scale)<.0001:return
        with gzip.open(ASSET/(name+'.target.gz')) as f:
            rows=np.loadtxt(f)
        verts[rows[:,0].astype(int)]+=rows[:,1:]*scale
    for region,fac in zip(('caucasian','african','asian'),blend):
        target(region+'-'+gender+'-young',fac)
    target('universal-'+gender+'-young-maxmuscle-averageweight',muscle)
    if female:
        target('female-young-averagemuscle-averageweight-maxcup-averagefirmness',.30)
        target('hip-scale-horiz-incr',.1)
    if role=='Envoy7': age=.47
    if role=='Envoy3': age=.32
    target('caucasian-'+gender+'-old',age)
    target('caucasian-'+gender+'-young',-age)
    face={'Envoy2':(.38,0,.45,.17,.11),'Envoy6':(.21,0,.2,-.17,.35),'Envoy1':(.34,0,.37,.33,.14),
          'Envoy7':(0,.4,.11,.34,-.18),'Envoy3':(0,.1,-.17,.21,-.17),'Medic':(0,.56,-.08,-.3,.17),
          'Officer':(.53,0,.29,.25,-.09),'Driver':(.25,0,.22,.24,.34),'Engineer':(0,.18,-.15,.17,-.24),
          'Scout':(.16,0,.1,-.18,.1),'Trader':(0,.46,.26,.39,-.12),'Worker':(0,.21,.35,.21,.26),
          'Mercenary':(.59,0,.35,.28,.08)}
    for key,n in zip(('head-square','head-round','chin-width-incr','nose-scale-horiz-incr','mouth-scale-horiz-incr'),face.get(role,())):
        target(key,n)
    target('universal-'+gender+'-young-averagemuscle-maxweight',{'Envoy7':.18,'Medic':.075,'Trader':.265,'Worker':.095}.get(role,0))
    def center(key):
        return verts[sorted({i for face in groups[key] for i in face})].mean(0)
    verts-=center('joint-ground')
    verts*=5.72/verts[:13380,1].max()
    joints={k:center(k) for k in groups if k.startswith('joint-')}
    for key,entry in rig.items():
        j=entry['head']
        if 'cube_name' in j: joints[key]=center(j['cube_name'])
        elif 'vertex_indices' in j:joints[key]=verts[j['vertex_indices']].mean(0)
    return verts,joints
