from geo import *
from landmarks import fs,uv,groups
from scipy.interpolate import CubicSpline
lookup={i:g for g,ids in enumerate(groups) for i in ids}
def mapcoord(i):
 u,v=uv[i];g=lookup[i]
 if g==0:return (.5+(v-.483)*1.466,.212+(.996-u)*2.186)
 if g==1:return (.014+(u-.218)*1.64,.009+(v-.79)*1.02)
 if g==2:return (.575+(u-.755)*1.11,.01+(v-.01)*1.24)
 return (.781+.104*(g-3)+(u-(.011 if g==3 else .085))*1.32,.016+(v-.547)*1.6)
from anatomy import form,lid
skin=Mesh('Mara | sculpt',fac=0)
facesuv=[];basepoints=[];idmap={}
def addpt(j):
 if j not in idmap:
  idmap[j]=skin.vert(form(vs[j]),W[j]);basepoints.append(vs[j])
 return idmap[j]
for f,t in fs:
 skin.face([addpt(i) for i in f],'ca8666')
 facesuv.append([mapcoord(i) for i in t])
# The face atlas is painted in resting anatomical coordinates, deformed with the sculpt.
def surface():
 tri=[]
 for f,t in zip(skin.f,facesuv):
  for k in range(1,len(f)-1):
   tri.append([[*t[j],*basepoints[f[j]]] for j in [0,k,k+1]])
 return V(tri,dtype=np.float32)
socket=Mesh('Mouth | inner',fac=0)
socket.ball([0,152.81,12.68],(2.065,.69,.82),'562d29',20,8)
eye=Mesh('Eyes | olive hazel',fac=0,mat=2)
eyeuv=[]
lashes=Mesh('Lashes | tapered',fac=0)
goldmesh=Mesh('Ear hoops',fac=0,mat=1)
# Individual tapering lash groups are rooted in the upper lid edge.
def brow(s,x):return 160.68+.474*sin((x-1.32)*.794)-.098*(x-3.3)**2+.115*s
def make_eyes():
 for s in (1,-1):
  center=V([s*3.068,158.867,11.58])
  # Continuous corneal dome, with iris and sclera on the same UV island.
  def dome(t,r):
   dx=sin(t)*r;dy=cos(t)*r
   z=sqrt(max(.005,1.526**2-(dx-.037*s)**2-(dy+.061)**2))
   return form(center+V([dx-.018*s,dy+.045,z+.047+.063*exp(-(r/.58)**4)]))
  angles=rg(28)
  rows=[]
  for r in [.0001,.23,.43,.57,.73,.98,1.24,1.4,1.503]:
   rows.append([(eye.vert(dome(t,r)),[.5+sin(t)*r/3.2,.5+cos(t)*r/3.2]) for t in angles])
  for r0,r1 in zip(rows,rows[1:]):
   for k in range(28):
    a=[r0[k-1],r0[k],r1[k],r1[k-1]]
    eye.face([j for j,t in a],'ffffff');eyeuv.append([t for j,t in a])
  def root(a):
   h=lid(a)
   z=np.interp(a,[1.66,1.93,2.25,2.67,3.08,3.49,3.82,4.11,4.34,4.73],[13.06,13.12,13.19,13.29,13.36,13.32,13.20,13.04,12.86,12.53])
   return form(V([a*s,h,z+.029]))
  lashes.line([root(a) for a in np.linspace(1.73,4.71,22)],[.006+.035*sin(i/21*pi)**.78+.015*i/21 for i in range(22)],'36201b',5,Z,1.28)
  for k in range(38):
   t=(k+rnd.random()*.4)/38;a=1.99+t*2.64;pt=root(a)
   sz=(.159+.474*t**.85)*rnd.uniform(.7,1.17)
   v=V([s*(.07+.91*t),.19+.21*t,.68-.14*t])
   a1=pt+sz*(v*.54-.04*U)
   b1=pt+sz*(v+U*rnd.uniform(.09,.37))
   lashes.line([pt-.02*Z,a1,b1],[.015,.012,.001],'34201b',3,up=Z)
  def lower(a):
   y=np.interp(a,[1.78,2.08,2.40,2.7,3.03,3.5,3.79,4.04,4.31,4.58],[158.66,158.506,158.409,158.34,158.30,158.31,158.37,158.49,158.61,158.86])
   z=np.interp(a,[1.78,2.1,2.4,2.71,3.03,3.5,3.79,4.04,4.3,4.58],[12.99,13.06,13.18,13.2,13.22,13.184,13.111,13.,12.845,12.511])
   return form(V([a*s,y,z]))
  for k in range(19):
   t=k/19;pt=lower(2.63+t*1.77)
   end=pt+V([(t+.03)*s,-.66-.18*sin(k),.69])*rnd.uniform(.125,.258)
   lashes.line([pt-.034*Z,(pt+end)*.5+.02*Z,end],[.011,.009,.001],'623b2f',3,up=Z)
  goldmesh.hoop([s*7.74,153.28,4.82],0.91,.077,'d7a062',axis=norm(V([s*.83,.024,-.57])),n=24,k=6)
  goldmesh.ball((s*7.61,154.18,4.91),.207,'ce9051')
make_eyes()
if __name__=='__main__':np.save('surface',surface())
