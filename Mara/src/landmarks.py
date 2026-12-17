from islands import *
def vertices(k):
 ids=set(groups[k]);return set(i for f,t in fs if t[0] in ids for i in f)
if __name__=='__main__':
 for k in (4,2):
  ids=sorted(vertices(k)&vertices(0))
  if k==2:ids=[i for i in ids if vs[i,0]>=0]
  for i in ids:print(i,*vs[i].round(3))
 for s in ['helper-l-eye','joint-l-eye','helper-l-eyelashes-1','helper-l-eyelashes-2']:
  a=vs[idx[s]];print(s,len(a),a.min(0).round(3),a.max(0).round(3),a.mean(0).round(3))
 for h in range(147,168):
  b=vs[list(vertices(0))];b=b[(abs(b[:,1]-h)<.42)&(b[:,2]>5)]
  if len(b):print(h,round(b[:,0].max(),2),round(b[:,2].max(),2))
