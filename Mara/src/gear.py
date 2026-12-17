# Worn brass house key threaded through a small chain.
necklace=Mesh('Last key | necklace','spine_03',.5,1)
for s in (-1,1):
 necklace.line([mirror(q,s) for q in [(4.1,144.,.66),(5.49,142.83,2.74),(5.69,142.04,5.09),(5.6,140.94,6.49),(5.14,139,8.44),(3.5,135.18,12.26),(1.34,132.66,14.21),(0.,131.68,15.08)]],.084,'dfab58',5)
necklace.hoop((0,131.6,15.07),.28,.104,brass,X,norm(U-Z*.41),11)
necklace.hoop((0,130.68,15.65),.82,.23,gold,X,norm(U-Z*.55),14)
necklace.line([(0,129.92,16.09),(.4,127.55,17.53)],.22,brass)
for j in [0,1]:necklace.line([(.36-j*.1,127.78+j*.6,17.45-j*.3),(.93-j*.22,127.87+j*.64,17.45-j*.3)],.14,gold,4)
# Sunrise shoulder insignia
patch=Mesh('Mercy Pass | sewn badge',coatbone,.86)
ctr=V([14.53,131.94,12.54])
horizontal=norm(V([1,.02,-.74]));vertical=norm(V([-.11,1,-.57]));out=norm(cross(horizontal,vertical))
def badge(x,y,z=.0):
 p=ctr+x*horizontal+y*vertical
 return coatpt(p[1],p[0],.62-.019*(x*x+y*y))+out*z
def patchcircle(r,c,d):
 for t in rg(24):
  patch.patch([badge(0,0,d),badge(r*cos(t),r*sin(t),d),badge(r*cos(t+pi/12),r*sin(t+pi/12),d)],c)
patchcircle(3.06,'362c23',.04)
patchcircle(2.83,'df8c3c',.125)
patchcircle(2.58,'243640',.21)
for i in range(11):
 t=pi*i/11+.021;p=pi*(i+1)/11-.021
 patch.patch([badge(0,-.61,.42),badge(2.45*cos(t),2.45*sin(t),.3),badge(2.45*cos(p),2.45*sin(p),.3)],'e78238')
for i,col in [(0,'263633'),(1,'dfa556')]:
 path=[(-2.46,-.32),(-1.53,.71),(-.59,.12),(.52,1.25),(2.48,-.36)]
 patch.grid([[badge(x,y-.3*i,.59+.16*i),badge(x,y-.3*i-.38,.61+.16*i)] for x,y in path],col,False)
# Cross-body strap. Each stitch follows the strap over the shoulder onto the back.
hide=Mesh('Oiled leather | crossbody strap',torso,0,3)
rings=Mesh('Harness | brass slider',torso,.7,1)
rail=V([(-24.1,88.9,-5.3),(-21,95.6,-6.96),(-16.,103,-7.85),(-8,112,-8.66),(-2,119,-9.1),(4.6,127,-10.49),(7.52,131.21,-10.57),(10,135,-9.58),(12.85,139.3,-6.97),(13.82,141.5,-3.88),(15.39,142.78,1.13),(15.55,142.49,5.05),(14.29,139.69,11.99),(13.35,137.13,13.89),(10.52,133.74,16.28),(8.8,130.21,17.5),(5.21,125.21,18.48),(1.08,119.81,18.1),(-2.23,115.34,17.72),(-7.73,108.54,18.45),(-11.91,103.42,16.09),(-15.28,98.52,14.63),(-18.31,94.12,12.25),(-19.,89.81,10.27)])
def strip(i):
 tangent=norm(rail[min(i+1,len(rail)-1)]-rail[max(0,i-1)])
 axis=norm(X-tangent*tangent[0])
 return axis,norm(cross(tangent,axis))
def on(i,x,v=0):
 h,z=strip(i)
 return rail[i]+x*h+z*v
hide.grid([[on(i,dx,dz) for dx,dz in [(-1.79,.32),(-1.97,.16),(-1.97,-.22),(-1.8,-.4),(1.8,-.4),(1.97,-.22),(1.97,.16),(1.79,.32)]] for i in range(len(rail))],['613727']*(len(rail)-1),rev=False,caps=True)
for dx in (-1.49,1.49):
 hide.line([on(i,dx,.35) for i in range(len(rail))],.063,'b57a4f',4)
for start in [4,14,19]:
 a=rail[start];b=rail[start+1];t=norm(b-a);h,d=strip(start)
 if start==4:continue
 origin=.46*a+.54*b+.51*d
 rings.line([origin+i*h+j*t for i,j in [(2.33,1.64),(-2.33,1.64),(-2.33,-1.64),(2.33,-1.64)]],.295,brass,6,d,closed=True)
 rings.line([origin-2.32*h,origin+2.32*h],.226,gold,6)
