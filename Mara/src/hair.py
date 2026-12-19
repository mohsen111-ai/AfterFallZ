cap=Mesh('Chestnut | swept crown',fac=0,jitter=.058)
lock=Mesh('Chestnut | loose curls',fac=0,jitter=.041)
wrap=Mesh('Saffron headscarf',fac=0,jitter=.04)
choc='2a1b18';coal='22181a';nut='35211c';copper='5d3121';hazel='663922';silk='70422c'
from scipy.interpolate import CubicSpline
lockuv=[]
def sweep(rows,c=nut,mesh=lock,normal=Z,n=6,scale=.50,steps=1):
 a=V(rows)
 if steps>1:
  a=CubicSpline(np.arange(len(rows)),a,bc_type='natural')(np.linspace(0,len(a)-1,steps*(len(a)-1)+1))
 r=a[:,3].clip(min=.008);path=a[:,:3]
 # A curved ribbon with a continuous, softly lit central ridge.
 crossrows=[]
 start=(len(lock.f)*.317303)%1
 span=min(.9,max(.05,np.max(r)*.61))
 for i,p in enumerate(path):
  tangent=norm(path[min(i+1,len(a)-1)]-path[max(i-1,0)])
  axis=normal[i] if np.ndim(normal)==2 else normal
  u=norm(cross(tangent,axis));v=norm(cross(u,tangent))
  row=[]
  for k,t in enumerate(rg(n)):
   col=mix(c,'191419',.12+.36*abs(2*i/(len(a)-1)-1)**2+.35*(1.-cos(t))*.5)
   if mesh==lock:
    col=mix(col,'995839',(.105+.105*cos(t))*(.29+.71*sin(pi*i/(len(a)-1))))
   else:col=C(c)
   row.append((mesh.vert(p+r[i]*(u*sin(t)+v*cos(t)*scale)),col))
  crossrows.append(row)
 for j,(r0,r1) in enumerate(zip(crossrows,crossrows[1:])):
  for k in range(n):
   vs=[r0[k-1],r0[k],r1[k],r1[k-1]]
   if mesh==lock:lockuv.append([(start+l*span/n,i/(len(a)-1)) for l,i in [(k-1,j),(k,j),(k,j+1),(k-1,j+1)]])
   mesh.face([i for i,c0 in vs],V([c0 for i,c0 in vs]))
def streak(rows,c,normal=Z,w=.4):
 data=V(rows);data[:,3]*=.716
 sweep(data,mix(c,'271a18',.38),normal=normal,scale=w*.69,steps=5,n=7)
def hairbase(a):
 phi=abs((a+pi)%(2*pi)-pi)
 h=interp(phi,[(0,163.63),(.33,164.12),(.55,163.42),(.78,162.5),(.98,160.75),(1.17,158.32),(1.35,159.42),(1.57,159.14),(1.8,155.1),(2.3,153.38),(pi,152.09)])+.193*sin(7*a)
 return V([8.64*sin(a),h,4.65+10.015*cos(a)+3.96*max(0,-cos(a))**2])
def row(a,j):
 # A low hairline at the nape. Rings tighten into the roots of the knot.
 def P(w,y,z,d):return V([w*sin(a),y,z+d*cos(a)])
 return [hairbase(a),P(8.84,160.97+3.46*cos(a),4.27,9.54),
   P(9,163.36+2.43*cos(a),4.04,10.43), P(8.24,166.14+1.9*cos(a),3.85,9.42),
   P(6.47,168.87+.9*cos(a),3.21,7.55),P(4.37,170.51+.26*cos(a),2.2,5.33),
   P(2.22,171.49,1.29,2.78)][j]
def curl(a,j):return a+.23*sin(.64*j)+.046*sin(3*a-.76*j)
N=48
rows=[[row(curl(a,j),j) for a in rg(N)] for j in range(7)]
cap.grid(rows,choc)
cap.grid([[p-V([p[0]*.16,.11,(p[2]-4.65)*.157]) for p in rows[0]],rows[0]],coal)
# Fluted waves compressed beneath the scarf, flowing into the bun.
for i,a in enumerate(rg(24)):
 pts=[]
 for j,r in enumerate([.05,1.38,1.56,1.46,1.24,.96,.41]):
  b=curl(a,j)
  p=row(b,j)+unit(b)*(.056+.061*cos(i*j))
  pts.append([*p,r*(1+.09*sin(3*j+i))])
 sweep(pts,rnd.choice([choc,'40231a',nut,'44271a','462919']),normal=unit(a),scale=.26+sin(1.42*i)*.079,steps=3,n=7)
 if i%3:
  pts=V(pts);pts[:,3]*=.17;pts[0,1]+=1.1
  pts[:,0]+=sin(a)*.33+.35*cos(a)
  pts[:,2]+=cos(a)*.33-.35*sin(a)
  sweep(pts,rnd.choice(['512f21',choc]),normal=unit(a),scale=.59,steps=3,n=5)
hub=V([-.85,173.27,.22])
cap.ball(hub,(5.39,4.51,5.1),choc,22,10)
# Each gathered section wraps across the crown of the knot.
for i,a in enumerate(rg(13)):
 pts=[];normals=[]
 for j,b in enumerate(np.linspace(-1.2,1.98,22)):
  t=a+.82*b+.08*sin(3*b+a)
  p=hub+unit(t)*(5.48+.34*sin(2*t)+.23*cos(3*a))*cos(b)+U*(4.58+.29*cos(a*3))*sin(b)
  r=.21+1.69*max(0,sin(j/21*pi))**.55
  normals.append(unit(t)*cos(b)+U*sin(b))
  pts.append([*p,r])
 sweep(pts,rnd.choice([nut,'44271d','38231b',choc]),normal=normals,scale=.45,n=8)
 if i%2:
  p=V(pts)
  p[:,:3]+=V(normals)*p[:,3,None]*.47
  p[:,3]*=.12
  sweep(p,'573427',normal=normals,scale=.53,n=5)
def band(a,edge=0):
 return V([(9.62-.35*edge)*sin(a),164.46+3.71*cos(a)+.29*sin(4*a)+edge*1.235,3.79+cos(a)*(11.25-edge*1.13*max(.0,cos(a)))])
wrap.grid([[band(a,k)+unit(a)*v for a in rg(36)] for k,v in [(-1,-1.3),(-.94,.02),(-.36,.13),(.26,.05),(.44,.19),(1,-.06),(1.08,-1.41)]],['65371c','995f26','b67a33','8d5025','ba7936','c1864b'])
for k in [-.66,.76]:
 wrap.line([band(a,k)+unit(a)*.148 for a in rg(36)],.036,'eec47f',4,closed=True)
# Soft cloth tails escape the knot behind the ear
wrap.ball((-9.68,163.71,1.39),(1.54,1.3,1.26),'9c5226')
for i in [0,1]:
 pts=[(-8.9,163.8,1.41,.77),(-10.21,163.5,.31,1.01),(-11.47+i*1.09,162-i*1.4,-1.29,1.19),(-11.76+i*1.7,160-i*1.56,-1.77,.72),(-12.34+i*2.43,159.19-i*2.08,-.71,.02)]
 sweep(pts,'a16733' if i else 'b37938',wrap,scale=.25,n=6,steps=3)
# Sculpted side part, sweeping out of the face on her right.
streak([(2.88,164.34,13.59,.1),(1.71,165.32,14.24,1.54),(-.52,165.11,14.98,2.01),(-3.23,163.54,14.75,1.63),(-6.29,161.98,13.84,1.31),(-8.15,161.87,11.62,1.28),(-8.44,162.58,9.36,.88),(-8.19,163.83,5.84,.02)],'492619',w=.59)
streak([(2.7,164.29,14.1,.01),(.08,164.41,15.19,.63),(-2.46,162.8,15.19,.9),(-5.38,161.14,14.36,.59),(-7.24,160.2,13.36,.39),(-8.14,158.04,13.15,.045)],'3e231b',w=.6)
streak([(2.59,165.88,13.07,.32),(.86,166.59,14.03,1.27),(-1.64,166.39,14.19,1.44),(-4.41,164.67,13.86,1.68),(-7.32,164.,11.66,.94),(-8.41,162.06,9.31,.13)],'5a3020',w=.7)
streak([(-.7,164.1,15.4,.01),(-3.1,162.8,15.5,.41),(-5.66,162.21,14.59,.71),(-7.18,160.69,13.19,.76),(-7.7,158.63,12.7,.58),(-6.53,156.41,12.28,.37),(-6.54,154.29,11.8,.19),(-7.18,152.09,10.82,.019)],'462219',w=.72)
streak([(-5.96,162.09,13.43,.07),(-8.47,159.12,11.37,.72),(-8.7,156.58,10.88,.39),(-7.75,154.36,11.78,.24),(-8.28,151.56,10.49,.22),(-7.99,150.39,10.25,.01)],'341d16',w=.78)
streak([(1.08,164.16,14.59,.14),(2.74,165.14,14.51,1.37),(4.63,164.85,14.14,1.68),(6.82,163.39,12.85,1.49),(8.,161.06,10.68,1.44),(8.11,158.56,8.96,.77),(7.47,157.1,8.62,.08)],'40241c',w=.71)
streak([(2.07,164.31,14.93,.01),(3.88,164.34,14.36,.72),(5.39,163.56,14.14,.94),(6.49,161.29,13.02,.82),(7.44,159.61,11.47,.55),(7.03,157.27,11.41,.29),(6.04,154.96,11.81,.016)],'593021',w=.59)
streak([(6.22,163.4,12.66,.05),(7.09,161.35,11.9,.36),(7.27,159.11,11.94,.39),(6.91,156.08,11.9,.23),(7.76,154.18,11.52,.015)],'362119',w=.77)
# Slim loose wisps behind the ears. Differing curl, length and tightness on either side.
for s in [-1,1]:
 path=V([[7.29,159.78,2.2,.33],[7.88,156.6,1.82,.58],[7.43,154.14,1.81,.49],[6.6,151.97,2.34,.37],[5.86,150.43,3.34,.21],[6.14,149.12,4.25,.13],[6.48,148.14,4.52,.014]])
 path[:,0]*=s;path[:,1]+=np.linspace(0,s*1.08,7)
 sweep(path,choc,normal=X*s,scale=.56,steps=4,n=6)
 path[:,3]*=.34;path[:,0]+=s*V([0,.22,.31,.56,.66,.28,.07])
 path[:,2]+=[0,0,0,.1,.48,.72,1.16];path[:,1]-=np.linspace(0,1.46,7)
 sweep(path,'43291d',normal=X*s,scale=.66,steps=4,n=5)
# Binds and individually shaped flyaways at her fringe, temples and nape.
for i in range(6):
 a=i*1.0472-.22
 path=[]
 for j,b in enumerate([-.9,-.66,-.28,.14,.58,.97,1.42,1.72]):
  t=a+.90*b
  v=hub+unit(t)*(6.29+sin(2*a)*.41+.18*cos(i*4))*cos(b)+U*(5.21+.33*cos(3*a))*sin(b)
  path.append([*v,[.09,.49,.68,.59,.42,.45,.26,.02][j]])
 sweep(path,mix('3b251b','4b2b21',i%2),normal=unit(a),scale=.46,n=6,steps=4)
for j in range(2):
 a=1.2+j*.42
 path=[(-4,171.4,3,.28),(-6.48-j*.3,172.86,3.2,.14),(-7.14,175+j*.61,3.1,.084),(-6.22,177+j*.42,2.78,.124),(-4.22,177.97,2.3,.07),(-3.1,177,2.6,.01)]
 sweep(path,'43281a',n=4,steps=2)
for path in [
[(1.8,165.32,14.84,.26),(-.3,163.42,15.46,.26),(-2.69,162.23,15.4,.135),(-5.07,161.07,14.64,.09),(-7.1,160.5,13.37,.02)],
[(-4.02,162.22,14.65,.21),(-6.3,161.2,14,.24),(-7.08,159.11,13.3,.14),(-6.48,156.51,12.86,.074),(-6.06,155.5,12.58,.012)],
[(-8.21,159.7,11.28,.19),(-8.76,157.85,11.67,.17),(-8.39,155.98,11.77,.121),(-7.8,154.01,11.3,.08),(-8.64,151.8,10.2,.011)],
[(2.5,165.73,15,.22),(4.59,164,14.84,.25),(5.92,162.54,13.94,.19),(6.6,160.83,13.39,.185),(6.57,158.73,12.77,.09),(7.41,156.92,12.4,.008)],
[(7.98,161,11.62,.16),(7.92,158.72,11.11,.25),(7.46,156.8,10.9,.19),(7.57,155.83,10.6,.098),(8.05,154.12,10.2,.012)]
]:
 sweep(path,'43271e',n=5,steps=4,scale=.61)
 fine=V(path)
 fine[:,3]*=.201;fine[:,2]+=.19
 fine[:,0]+=.23*np.sin(np.linspace(0,4.8,len(fine)))
 sweep(fine,'462619',n=4,steps=4,scale=.9)
sweep([(-5.54,172.67,2.8,.18),(-5.8,175.4,2.24,.69),(-4.15,177.24,1.61,1.02),(-1.45,178.04,1.1,1.23),(1.31,177.72,.18,1.14),(4.2,176.39,-.41,.73),(5.4,173.93,-1.54,.1)],'36201b',normal=Z,n=7,steps=2,scale=.85)

# Under-fringe fill and a thin curl split at the temple.
streak([(1,164.4,13.1,.17),(-2.3,164.49,13.5,1.36),(-5.3,163.05,13.47,1.86),(-7.23,161.82,11.9,1.41),(-8.2,161.18,9.47,.84),(-7.7,160.8,7.71,.02)],'351d17',w=.68)
streak([(2.6,164.25,14.33,.13),(4.17,164.68,14.39,.66),(6.1,162.98,13,.81),(7.87,161.38,11.93,.53),(8.37,159.63,10.94,.16),(8.09,157.92,10.09,.013)],'522c20',w=.61)
for strand_side in (-1,1):
 for k in range(3):
  a=1.49+k*.216
  pts=[]
  for j,(t,h,z,r) in enumerate([(1,160,4,.04),(1.02,158,2,.24),(.98,155.6,1.2,.22),(.88,153.2,.64,.165),(.75,151.55,1.06,.083),(.665,150.4,2.31,.01)]):
   pts.append([strand_side*t*(8.22-k*.5),h-k*.8,z-k*.89,r])
  sweep(pts,'412519',normal=strand_side*X,n=5,steps=3,scale=.81)
for sign0 in [-1,1]:
 streak([(sign0*x,y,z,d) for x,y,z,d in [(5.12,163.68,12.46,.35),(6.85,162.43,11.02,1.26),(7.64,160.86,9.3,.92),(7.53,158.78,8.25,.47),(7.32,157.18,7.7,.024)]],'422518',normal=norm(X*sign0+Z),w=.69)

# Loose strands split from the frontal locks. A lifted root settles against
# the temple, and each tapered end has its own contour in side view.
for path in [
 [(2.13,165.44,14.16),(.77,164.11,15.43),(-1.12,162.91,15.42),(-3.27,162.19,14.94),(-5.29,161.04,14.5),(-6.85,159.04,13.16)],
 [(3.20,164.09,14.38),(4.91,163.95,14.62),(6.14,162.01,13.89),(6.11,159.28,13.45),(5.85,157.48,12.64),(6.49,155.71,12.04)],
 [(-4.11,162.48,14.31),(-5.99,160.47,13.78),(-6.19,158.,13.26),(-5.81,156.29,12.84),(-6.9,154.26,12.01),(-7.35,152.21,10.88)],
 [(-6.,162.49,13.88),(-7.17,159.94,13.04),(-7.88,158.16,11.53),(-7.87,156.05,11.42),(-7.46,154.01,11.86),(-7.64,151.34,10.98)],
 [(6.89,162.54,12.79),(7.32,160.4,12.19),(7.49,158.36,11.44),(7.14,156.6,10.38),(7.71,154.51,9.67),(7.53,152.96,8.49)],
 [(7.21,159.64,8.81),(7.16,158.97,8.34),(7.,156.92,8.04),(6.83,155.28,7.18),(7.23,153.66,7.32),(7.07,151.87,6.96)]
]:
 for strand in range(3):
  points=[]
  for j,(x,y,z) in enumerate(path):
   off=sin(j*.83+strand)*.132*strand
   r=[.032,.093,.067,.052,.032,.004][j]*[.83,.51,.29][strand]
   points.append((x+off,y+.137*strand,z+.084*strand,r))
  sweep(points,['41251a','63351f','4e2b20'][strand],normal=Z,n=4,steps=3,scale=.74)

# Fit the temple volume to her new cheek planes. Keep the silhouette of a
# practical gathered knot, tied toward the back rather than above the forehead.
def fit(p):
 x,y,z=p
 knot=smooth((y-169.2)/2.81)
 skull=smooth((y-157.7)/4.2)
 fringe=smooth((z-10.)/3.)*smooth((y-158.1)/3.25)*(1.-smooth((y-163.98)/3.72))
 x*=1.-skull*.061-knot*.109
 y+=.62*fringe-knot*(1.04+.217*(y-173.54))
 z-=knot*(1.67+.104*z)+.34*skull
 return V([x,y,z])
for mesh in (cap,lock,wrap):
 mesh.p=[fit(p) for p in mesh.p]
