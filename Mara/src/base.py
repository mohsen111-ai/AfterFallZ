import numpy as np, gzip,json,collections
from math import *
V=np.array
def norm(p):return p/(np.linalg.norm(p)+1e-10)
grp=collections.defaultdict(list);vs=[]
for l in open('base.obj'):
 if l.startswith('v '):vs.append(list(map(float,l.split()[1:4])))
 if l.startswith('g '):g=l.strip()[2:]
 if l.startswith('f '):grp[g].append([int(i.split('/')[0])-1 for i in l.strip().split()[1:]])
idx={n:np.unique(np.array(f).flatten()) for n,f in grp.items()}
vs=V(vs)
def target(name,a):
 t=np.loadtxt(name+'.target.gz');vs[t[:,0].astype(int)]+=t[:,1:]*a
# MPFB2 neutral female, original adult proportions and expression.
targets={'caucasian-female-young':.56,'asian-female-young':.13,'african-female-young':.31,'female-young-averagemuscle-averageweight-idealproportions':.59,'universal-female-young-maxmuscle-averageweight':.19,
'head-diamond':.20,'head-age-incr':.18,'head-fat-decr':.062,
'chin-width-decr':.28,'chin-bones-incr':.28,'chin-triangle':.36,'chin-height-incr':.18,'chin-prominent-incr':.21,'chin-cleft-incr':.12,
'nose-scale-vert-incr':.18,'nose-point-up':.07,'nose-curve-concave':.17,'nose-width1-decr':.12,'nose-width2-decr':.16,'nose-width3-decr':.13,'nose-point-width-decr':.12,
'mouth-scale-horiz-incr':.28,'mouth-upperlip-height-incr':.14,'mouth-lowerlip-height-incr':.1,'mouth-cupidsbow-incr':.24,
'mouth-upperlip-volume-incr':.30,'mouth-lowerlip-volume-incr':.30,'mouth-dimples-in':.13,'mouth-angles-up':.24,'mouth-corner-puller':.32,'mouth-laugh-lines-in':.09,'mouth-upward-retraction':.096,
'eyebrows-angle-up':.27,'eyebrows-trans-up':.13}
for side in ['l-','r-']:
 for name,k in {'eye-scale-incr':.24,'eye-eyefold-up':.24,'eye-corner2-up':.26,'eye-corner1-up':.04,'eye-height2-incr':.13,'eye-trans-out':.11,'cheek-bones-incr':.43,'cheek-trans-up':.25,'cheek-inner-incr':.12,'cheek-volume-incr':.06}.items():
  targets[side+name]=k
for name,k in targets.items():target(name,k)
vs*=10
vs[:,1]-=vs[idx['body'],1].min()
vs*=170/vs[idx['body'],1].max()
def fixpoint(defn):return vs[idx[defn['cube_name']] if defn['strategy']=='CUBE' else defn['vertex_indices']].mean(0)
bones={b:(t['parent'],fixpoint(t['head']),fixpoint(t['tail']),t['roll']) for b,t in json.load(open('rig.game_engine.json')).items()}
W=collections.defaultdict(dict)
for name,weights in json.load(open('weights.game_engine.json'))['weights'].items():
 for i,w in weights: W[i][name]=w
