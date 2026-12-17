from base import *
import pickle,random
from functools import lru_cache
from scipy.spatial import cKDTree
rnd=random.Random(712)
U=V([0.,1,0]); X=V([1.,0,0]); Z=V([0.,0,1])
@lru_cache(None)
def rgb(c):
 return V([int(c[k:k+2],16)/255 for k in [0,2,4]])
def C(c):
 return rgb(c) if type(c)==str else V(c)
def mix(a,b,k):return C(a)*(1-k)+C(b)*k
def clamp(k):return min(1.,max(0.,k))
def interp(x,q):return np.interp(x,[a[0] for a in q],[a[1] for a in q])
def smooth(x):x=clamp(x);return x*x*(3-2*x)
def spot(x,y,a,b,w,h):return exp(-((x-a)/w)**2-((y-b)/h)**2)
def mirror(a,s):return V(a)*[s,1.,1.]
def cross(a,b):return np.cross(a,b)
def spin(p,r):return V([cos(r)*p[0]+sin(r)*p[2],p[1],cos(r)*p[2]-sin(r)*p[0]])
def rg(k):return [i*2*pi/k for i in range(k)]
def unit(a):return sin(a)*X+cos(a)*Z
def sign(x):return -1 if x<0 else 1
objects={}
class Mesh:
 def __init__(self,name,bone='head',fac=.93,mat=0,jitter=.025):
  self.name=name;self.p=[];self.w=[];self.f=[];self.c=[];self.bone=bone;self.fac=fac;self.mat=mat;self.jitter=jitter
  objects[name]=self
 def vert(self,p,b=None):
  self.p.append(V(p));self.w.append(self.bone if b is None else b);return len(self.p)-1
 def face(self,f,c):
  f=list(f)
  if len(set(f))<3:return
  self.f.append(f)
  if callable(c):col=V([C(c(self.p[i])) for i in f])
  else:
   col=C(c)
   if col.ndim==1:col=np.tile(col,(len(f),1))
  self.c.append(col)
 def join(self,a,b,c,closed=True,rev=False):
  for i in range(len(a) if closed else len(a)-1):
   j=(i+1)%len(a)
   f=[a[i],a[j],b[j],b[i]]
   self.face(f[::-1] if rev else f,c[i] if type(c)==list else c)
 def grid(self,rows,c,closed=True,caps=False,rev=False):
  r=[[self.vert(p) for p in a] for a in rows]
  for k,(a,b) in enumerate(zip(r,r[1:])):self.join(a,b,c[k] if type(c)==list else c,closed,rev)
  if caps:
   self.face(r[0][::-1],c[0] if type(c)==list else c);self.face(r[-1],c[-1] if type(c)==list else c)
  return r
 def rings(self,rings,c,n=14,cap=True):
  rows=[[V([x+sin(a)*w,y,z+cos(a)*d]) for a in rg(n)] for x,y,z,w,d in rings]
  return self.grid(rows,c,caps=cap)
 def line(self,path,rad,c,n=6,up=None,width=1,closed=False,cap=True):
  path=V(path,dtype=float)
  if type(rad) in (int,float):rad=[rad]*len(path)
  rows=[]
  for i,p in enumerate(path):
   a=norm(path[(i+1)%len(path) if closed else min(len(path)-1,i+1)]-path[i-1 if i>0 or closed else 0])
   if up is not None:u=norm(cross(a,up))
   elif i==0:u=norm(cross(a,X if abs(a[0])<.8 else U))
   else:u=norm(u-a*(a@u))
   v=cross(u,a)
   rows.append([p+rad[i]*(sin(t)*u+cos(t)*v*width) for t in rg(n)])
  r=self.grid(rows,c,caps=cap and not closed)
  if closed:self.join(r[-1],r[0],c)
 def ball(self,p,size,c,n=10,k=6):
  p=V(p)
  if np.isscalar(size):size=(size,)*3
  self.grid([[p+size*(unit(t)*cos(phi)+U*sin(phi)) for t in rg(n)] for phi in np.linspace(-1.54,1.54,k+1)],c,caps=True)
 def hoop(self,p,r,t,c,axis=X,h=U,n=18,k=5):
  self.line([V(p)+(axis*cos(a)+h*sin(a))*r for a in rg(n)],t,c,k,up=cross(axis,h),closed=True)
 def block(self,p,s,c,bevel=.08,dx=X,dy=U,dz=Z):
  a,b,d=V(s)*.5;e=min(bevel,.67*min(a,b,d));rows=[]
  for y,g in ((-b,e),(-b+e*.85,0),(b-e*.85,0),(b,e)):
   rows.append([V(p)+dx*x+dy*y+dz*z for x,z in ((-a+e,d-g),(a-e,d-g),(a-g,d-e),(a-g,-d+e),(a-e,-d+g),(-a+e,-d+g),(-a+g,-d+e),(-a+g,d-e))] if g==0 else [V(p)+dx*x+dy*y+dz*z for x,z in ((-a+e*1.27,d-g),(a-e*1.27,d-g),(a-g,d-e*1.27),(a-g,-d+e*1.27),(a-e*1.27,-d+g),(-a+e*1.27,-d+g),(-a+g,-d+e*1.27),(-a+g,d-e*1.27))])
  self.grid(rows,c,caps=True)
 def patch(self,pts,c,rev=False):
  self.face([self.vert(p) for p in (pts[::-1] if rev else pts)],c)
 def dupe(self,s):
  if s==-1:
   self.p=[mirror(a,-1) for a in self.p];self.f=[a[::-1] for a in self.f];self.c=[a[::-1] for a in self.c]
  return self
def side(s):return '_l' if s>0 else '_r'
def bmap(b0,b1,t):
 t=clamp(t)
 if t==0:return b0
 if t==1:return b1
 return {b0:1-t,b1:t}
def torso(p):
 x,y,z=p
 if y<98:return bmap('pelvis','spine_01',(y-92)/6)
 if y<107:return bmap('spine_01','spine_02',(y-98)/9)
 return bmap('spine_02','spine_03',(y-107)/11)
def publish():
 obs=[]
 for n,m in objects.items():
  if not m.f:continue
  w=[wt(p) if callable(wt) else wt for p,wt in zip(m.p,m.w)]
  w=[{b:1.} if type(b)==str else b for b in w]
  obs.append((n,np.array(m.p),m.f,np.vstack(m.c),w,m.mat,m.fac))
 rig={k:(a,b.tolist(),c.tolist(),r) for k,(a,b,c,r) in bones.items()}
 pickle.dump((rig,obs),open('design.pkl','wb'),protocol=4)
 print(len(obs),'parts',sum(len(o[1]) for o in obs),'verts',sum(sum(len(f)-2 for f in m.f) for m in objects.values()),'tris')
gold='e3a44c';bronze='a36532';brass='d49953';iron='536067';black='211d22';saddle='6d3a26'
