teal='28474b';blue='355153';shade='1f3336';dark='142528';trim='536a65';stripe='caaa72'
shirt=Mesh('Ribbed cotton tee',torso,0)
coat=Mesh('Garage jacket',torso,0,jitter=.047)
edge=Mesh('Weathered placket and yoke',torso,0)
stitch=Mesh('Waxed thread',torso,.73)
sew=Mesh('Press studs',torso,.66,1)
# Rings use body measurements at the waist, rib cage, chest and shoulder.
P=V([(92,19.2,13.2,-9.1),(97,16.88,14.46,-6.72),(101,15.36,15.22,-4.98),(106,13.25,15.45,-3.45),(110,13.2,15.58,-3.55),(114,13.73,15.96,-3.69),(118,14.63,16.55,-4.68),(123,16.14,17.56,-6.62),(126,16.92,17.09,-7.23),(130,17.32,15.24,-7.5),(134,18.92,12.49,-7.62),(137,18.32,11.27,-7.11),(140,16.55,9.34,-6.14),(142,12.67,8.67,-5.02),(145,6.12,7.99,-2.6)])
def shape(y):
 w,mn,mx=[np.interp(y,P[:,0],P[:,i]) for i in (1,2,3)]
 return w,(mn+mx)/2,(mn-mx)/2
def torso3(y,x,e=0,back=1):
 w,o,d=shape(y)
 z=sqrt(max(0,1-(x/(w+e))**2))*(d+e)
 return V([x,y,o+z*back])
def shirtloop(y):
 w,o,d=shape(y)
 return [V([(w-.38*max(0,-cos(a)))*sin(a),y+.44*sin(a*2+y*.25),o+(d-.68*max(0,-cos(a))+.37*sin(.91*y-3*a)*exp(-((y-106)/7)**2))*cos(a)]) for a in rg(32)]
loops=[shirtloop(y) for y in [94,98.3,100,101.4,102.8,104,105.2,107,108.4,110,111.2,113,117,121,124,127,130,132,134]]
neck=[V([9.35*sin(a),139.65-4.15*cos(a),2.93+8.97*cos(a)]) for a in rg(32)]
shirt.grid(loops+[neck],'99452c')
shirt.line(neck,.31,'793221',5,closed=True)
shirt.grid([neck,[p+U*.46-Z*.22 for p in neck]],'903927')

shirt.line([p+U*.48-Z*.06 for p in neck],.162,'bc6037',4,closed=True)
def split(y):return interp(y,[(95,10.5),(99,10.),(107,8.46),(114,8.3),(124,9.8),(130,9.23),(135,8.6),(140,7.74),(143,7.2)])
def ext(y):return interp(y,[(93,2.4),(98,2.1),(105,3.51),(114,3.79),(125,2.49),(132,2.11),(135,2),(140,1.44),(143,1.4)])
def coatpt(y,x,v=0):return torso3(y,x,ext(y)+v)
def coatbone(p):
 x,y,z=p
 if abs(x)>14 and y>122:
  return bmap('spine_03','clavicle'+side(x),smooth((abs(x)-14)/5)*smooth((y-122)/11)*.77)
 return torso(p)
coat.bone=coatbone;edge.bone=coatbone
hl=[96,97,98.66,101.5,104.4,107,109,112.63,116,120,124,127,131.5,135,138,140.5,142,143]
def coatrow(y):
 w,o,d=shape(y);r=ext(y);a0=asin(split(y)/(w+r))
 row=[]
 for j,t in enumerate(np.linspace(a0,2*pi-a0,31)):
  jitter=.68*sin(j*pi/30)**.5*(.29*sin(t*5.1+.29*y)+.26*sin(y*.88+3.3*t))
  if y>138:jitter*=.28
  if y<101:jitter*=.14
  if 99<=y<=112:jitter*=1.74
  row.append(V([(w+r+jitter)*sin(t),y+jitter+.63*sin(t*4)*exp(-((y-105)/6)**2),o+(d+r+jitter)*cos(t)]))
 return row
cr=[coatrow(y) for y in hl];coat.grid(cr,[shade,blue]+[teal]*(len(cr)-3),False)
# Shaped yoke and a workwear seam across the back.
panelback=Mesh('Storm yoke',coatbone,0)
back=[]
for i in (12,13,14,15,16):
 row=[]
 for j in range(6,25):
  x,y,z=cr[i][j]
  row.append(V([x*1.029,y-(2.3 if i==12 else .8)*exp(-((j-15)/6)**2),z-.78]))
 back.append(row)
panelback.grid(back,'385552',False)
panelback.line(back[0],.21,'1e3435',4)
panelback.line([p+U*.35-Z*.05 for p in back[0]],.068,'8b886b',4)
for s in [-1,1]:
 # Rolled lapel, narrow leather piping, fasteners and pocket welts.
 edge.grid([[coatpt(y,(split(y)+a)*s,.26) for a in [0,.94,1.38]] for y in hl],shade,False,rev=s<0)
 edge.line([coatpt(y,s*split(y),.085) for y in hl],.22,trim,5)
 edge.line([coatpt(y,s*(split(y)+1.19),.34) for y in hl],.062,'84907a',4)
 edge.line([coatpt(y,s*split(y),-.68) for y in hl],.81,dark,6,Z,.78)
 for y in [99,105,111,117,123,129,135]:
  sew.ball(coatpt(y,s*(split(y)+.58),.43),(.26,.26,.165),brass,6,3)
 # Sewn pockets follow the curved chest. The lower flaps have a stitched border.
 def pocket(u,y,d):return coatpt(y,s*(14.4+u*3.04),d)
 us=[-1,-.79,0,.79,1]
 front=[[pocket(u,y+.89*abs(u)**2*(y<121),d-.26*abs(u)) for u in us] for y,d in [(118.98,.55),(119.68,.76),(122.41,.86),(125.12,.86),(128.32,.63)]]
 edge.grid(front,'2b4246',False,rev=s<0)
 lip=[[pocket(u,y+.84*abs(u)**2,d-.32*abs(u)) for u in us] for y,d in [(124.16,.8),(124.27,1.43),(124.88,1.35),(127.79,1.08),(128.11,.53)]]
 edge.grid(lip,['142729','5d7168','415b58','263c3d'],False,rev=s<0)
 stitch.line(lip[2],.067,'a38e68',4)
 stitch.line(front[0],.113,'53615a',4)
 for j in [0,-1]:stitch.line([row[j] for row in front[:4]],.101,'4e625a',4)
 sew.ball(coatpt(125.28,s*14.39,1.42),(.37,.37,.25),bronze,6,3)
 # Workwear slash pockets
 edge.line([coatpt(103,s*11.31,.6),coatpt(107,s*13.83,.56),coatpt(111,s*15.17,.41)],.77,shade,6,Z,.41)
 stitch.line([coatpt(103,s*11.58,.93),coatpt(107,s*14.06,.84),coatpt(111,s*15.46,.72)],.09,'827560',4)
 # Folded front face of the popped collar.
 # A single continuous folded lapel with a turned edge and double topstitching.
 lapel=V([[(6.8,145.5,7.33),(7.32,146.17,7.22),(8.55,145.92,7.33),(9.6,145.22,7.23),(10.65,144.57,7.13)],
 [(6.54,143.23,9.39),(6.98,143.4,9.43),(9.31,143.37,9.82),(11.05,143.08,9.08),(12.42,142.19,8.81)],
 [(6.91,140.46,10.8),(7.29,140.68,10.94),(10.35,140.72,11.18),(12.93,140.37,10.54),(14.29,139.78,10.32)],
 [(7.64,137.72,12.4),(8.01,137.66,12.49),(10.98,137.78,12.73),(13.62,137.49,12.23),(14.96,136.86,11.55)],
 [(8.04,134.19,14.13),(8.42,134.42,14.18),(11.65,135.68,13.97),(13.64,136.22,13.15),(15.09,136.41,11.84)]])
 lapel[:,:,0]*=s
 edge.grid(lapel,['3c5554','405d5b','405d5b','385452'],False,rev=s<0)
 border=[*lapel[:,0],*lapel[-1,1:],*lapel[:-1,-1][::-1],*lapel[0,1:-1][::-1]]
 edge.line(border,.14,'304545',6,closed=True)
 sew.ball(mirror([13.25,137.27,12.52],s),(.29,.29,.16),brass,8,4)
 for pts in [lapel[:,1],lapel[-1]+U*.31]:
  for a,b in zip(pts,pts[1:]):
   count=max(1,int(np.linalg.norm(a-b)/.35))
   for k in range(count):
    stitch.line([a+(b-a)*(k+q)/count+Z*.112 for q in [.01,.64]],.028,'969574',4)
# Fold-over collar back and hem.
collar=[[V([r*sin(a),y+.54*cos(a),o+d*cos(a)]) for a in np.linspace(.81,2*pi-.81,24)] for y,r,o,d in [(139,14,1,8.8),(143,11.32,1,8.17),(145.61,10,1.04,8.02),(145.73,9.56,1.09,7.61),(143,9.24,1.1,7.19),(139,9.91,1.12,7.8)]]
edge.grid(collar,[teal,blue,trim,shade,shade],False)
edge.line(collar[2],.1,trim,6)
edge.line(cr[0],.29,shade,5)
edge.line(cr[2],.16,trim,4)
# Sleeve stations follow both parts of each arm, with bunched folds above the cuff.
stations=[(12.7,134.27,1.94,5.73),(15.62,134.68,1.69,7.8),(18.57,133.96,1.73,8.06),(20.94,131.42,2.15,7.83),(23.4,128.31,2.54,7.29),(25.4,126.38,2.27,7.54),(26.8,124.72,2.35,7.31),(28.12,122.32,2.36,7.59),(29.91,121.11,2.43,6.69),(31.02,119.27,2.81,7.41),(32.38,117.74,3.18,6.93),(33.35,116.29,3.46,7.44),(34.18,115.44,4.13,6.76),(34.65,114.6,4.88,7.4),(35.97,113.22,6.1,7.02),(36.58,112.74,6.97,6.71),(36.4,112.96,6.94,4.44)]
def rawpoint(i,angle,r=0):
 x,y,z,w=stations[i]
 f=clamp((i-9)/4);th=clamp((i-1)/3)
 axis=norm(V([.75-.19*f,-.13-.68*th+.21*f,.014+.64*f]))
 out=norm(cross(Z,axis));fw=cross(axis,out)
 wave=.31*sin(angle*3+i*.53)+.27*sin(2.07*angle+i*1.2)
 if i<4 or i>12:wave*=.2
 return V([x,y,z])+axis*wave*.67+(out*cos(angle)+fw*sin(angle))*(w+r+wave)
def sleevept(i,angle,r=0):
 p=rawpoint(i,angle,r)
 if i<3 or i>13:return p
 k=.22 if i<7 or i==13 else .365
 v=rawpoint(i-1,angle,r)+rawpoint(i+1,angle,r)
 return p*(1-2*k)+k*v
for s in [-1,1]:
 def sleeved(p,s=s):
  x,y,z=p
  dist=(abs(x)-16.46)*.68+(134.21-y)*.73
  if dist<6:return bmap('clavicle'+side(s),'upperarm'+side(s),smooth((dist+6)/12))
  return bmap('upperarm'+side(s),'lowerarm'+side(s),smooth((dist-20+max(0,z-3)*.43)/9))
 sleeve=Mesh('Rolled sleeve'+side(s),sleeved,0,jitter=.06)
 sleeve.grid([[sleevept(i,t,0.) for t in rg(16)] for i in range(len(stations))],[teal,teal,teal,teal,teal,teal,teal,teal,teal,teal,teal,teal,shade,trim,blue,dark],rev=True)
 for lo,hi in [(3,4),(4,5),(5,6),(6,7),(7,8)]:
  for j in [0,1]:
   a=.30+j*.22
   sleeve.grid([[sleevept(i,t,.166) for t in [a,a+.121]] for i in (lo,hi)],stripe,False,rev=True)
 for i in [3,13,15]:
  sleeve.line([sleevept(i,t,.18) for t in rg(16)],.136,trim if i==3 else '778071',4,closed=True)
 sleeve.line([sleevept(i,1.77,.12) for i in range(2,14)],.113,'233538',4)
 sleeve.line([sleevept(i,1.815,.16) for i in range(2,14)],.066,'61695c',4)
 # Workshirt sleeve keeper and its snap.
 sleeve.grid([[sleevept(i,t,.41) for t in (.77,.99,1.21)] for i in (11,12,13,14,15)],'405b55',False,rev=True)
 sleeve.ball(sleevept(11,.98,.49),.35,bronze,7,3)
 sleeve.dupe(s)
