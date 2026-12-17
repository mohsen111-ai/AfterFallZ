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
def lid(a):
 return np.interp(a,[1.7,2.04,2.38,2.67,3.06,3.45,3.78,4.12,4.36,4.61],[158.73,158.99,159.16,159.255,159.326,159.325,159.276,159.17,159.05,158.89])
def form(p):
 x,y,z=p;a=abs(x);s=sign(x)
 if y<143 or z<2.3:return p
 def G(i,j,u,v):return spot(a,y,i,j,u,v)
 # Anatomical proportions and age. Offset one cheek to follow the crooked smile.
 r=smooth((z-2.4)/6)
 dx=-.34*G(5.3,151.2,2.3,3.54)-.23*G(2.51,148.94,1.91,2.1)
 dy=.16*G(1.55,148.69,4.86,2.1)
 dz=.03*G(.35,149.14,1.8,1.34)-.152*G(0,150.67,1.4,.42)
 dx-=.301*G(5.87,156.64,2.21,1.65)
 dz+=.134*G(4.9,157,2.3,1.12)-.28*G(5.43,154.,2,1.53)
 dz+=.24*G(3.33,155.9,1.63,1.04)-.096*G(3.15,153.45,1.14,1.14)
 # Tapering nasal bridge, columella, wings and the small break above the tip.
 dz+=.24*G(.03,157.28,.78,1.49)-.12*G(.95,156.75,.42,1.16)-.021*G(.1,156.26,.86,.51)-.137*G(.12,155.62,.78,.57)
 dy-=.115*G(.3,155.3,1.78,1.32)
 dx+=.035*G(1.153,155.04,.53,.63)
 # Tilt the lateral canthus and lift the lid on her left.
 dy+=G(3.,158.86,2.46,1.1)*(.095*(a-3.0)+.057*(y-158.86)-.008*s)
 dy+=G(4.17,161.0,2.1,1.03)*(.155+.184*s)
 dz+=.16*G(4.,160.41,2.63,.59)-.074*G(2.4,157.81,1.51,.44)
 # Lip seal, bow and lifted cheek.
 dy+=.125*G(.63,153.49,.51,.47)-.061*G(.03,153.22,.31,.48)
 dy-=.229*(y-152.46)*G(0,152.42,3.6,1.58)+.173*G(.45,152.4,2.45,1.56)
 dy+=(-.075+.207*s)*G(2.61,152.88,1.44,1.68)
 dz-=.105*G(.25,152.45,1.74,.99)+(.18+.052*s)*G(2.97,152.95,.48,.68)
 dx+=.044*G(2.3,152.6,1.14,1.1)
 dy+=.042*np.tanh((152.47+.063*a*a-y)*14)*G(0,152.5,2.89,.43)
 dy-=.21*G(2.83,159.42,4.88,2.87)
 dz+=.118*G(3.74,160.42,1.87,.84)-.094*G(3.16,158.97,1.92,.65)
 # Orbital roll, the lower lid, and gentle cheek lift under the outside of the eye.
 top=lid(a) if 157.55<y<160.48 else 159.
 dz+=G(3.14,top+.157,1.18,.147)*.093-G(3.14,top+.385,1.34,.113)*.067
 dz+=G(3.26,158.251,1.24,.164)*.057
 dy+=G(4.52,156.87,1.55,1.62)*(.095+.052*s)
 return p+V([dx*s,dy,dz])*r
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
socket.ball([0,152.47,13.19],(2.39,.74,.96),'39171b',20,8)
eye=Mesh('Eyes | amber hazel',fac=0,mat=2)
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
   return form(center+V([dx-.037*s,dy+.055,z+.052+.042*exp(-(r/.58)**4)]))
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
  lashes.line([root(a) for a in np.linspace(1.73,4.71,22)],[.009+.044*sin(i/21*pi)**.78+.016*i/21 for i in range(22)],'36201b',5,Z,1.28)
  for k in range(38):
   t=(k+rnd.random()*.4)/38;a=1.99+t*2.64;pt=root(a)
   sz=(.175+.411*t**.7)*rnd.uniform(.7,1.17)
   v=V([s*(.07+.91*t),.22+.14*t,.65-.15*t])
   a1=pt+sz*(v*.54-.04*U)
   b1=pt+sz*(v+U*rnd.uniform(.09,.37))
   lashes.line([pt-.02*Z,a1,b1],[.022,.015,.001],'34201b',3,up=Z)
  goldmesh.hoop([s*7.74,153.15,4.82],1.06,.096,'d7a062',axis=norm(V([s*.83,.024,-.57])),n=24,k=6)
  goldmesh.ball((s*7.61,154.18,4.91),.207,'ce9051')
make_eyes()
if __name__=='__main__':np.save('surface',surface())
