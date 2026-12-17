from base import *
uv=[];fs=[];adj={}
for l in open('base.obj'):
 if l.startswith('vt '):uv.append(list(map(float,l.split()[1:3])))
 if l.startswith('g '):g=l.split()[1]
 if l.startswith('f ') and g=='body':
  p,t=V([[int(j)-1 for j in v.split('/')[:2]] for v in l.split()[1:]]).T
  x,y,z=vs[p].mean(0)
  if y>135 and abs(x)<12.0:
   fs.append((p,t))
   for a in t:adj.setdefault(a,set()).update(t)
uv=V(uv);groups=[]
while adj:
 q=[next(iter(adj))];a=[]
 while q:
  k=q.pop()
  if k in adj:q.extend(adj.pop(k));a.append(k)
 groups.append(a)
groups.sort(key=len,reverse=True)
if __name__=='__main__':
 for group in groups[:20]:
  ids=set(group)
  p=vs[list(set(i for f,t in fs if t[0] in ids for i in f))]
  t=uv[group]
  print(len(group),p.min(0).round(1),p.max(0).round(1),t.min(0).round(4),t.max(0).round(4))
