"""Generate albedo, roughness and tangent microrelief directly on the sculpt's UV shells."""
import os
from pathlib import Path
from PIL import Image
import numpy as np
from scipy.ndimage import distance_transform_edt,gaussian_filter
from numpy import abs,sin,cos,sqrt,exp,pi
rng=np.random.default_rng(301)
N=int(os.environ.get('TEX',2048))
out=Path('../textures')
def write(name,array):
 assert np.isfinite(array).all(),name
 Image.fromarray(np.rint(np.clip(array,0,1)*255).astype('uint8')[::-1]).save(out/(name+'.png'),compress_level=4)
def mask(t):
 t=np.clip(t,0,1)
 return t*t*(3.-2.*t)
def color(s):return np.array(bytes.fromhex(s).hex() and list(bytes.fromhex(s)),dtype='f')/255
def iris():
 y,x=np.mgrid[-1:1:1024j,-1:1:1024j].astype('f')*1.6
 r=np.hypot(x,y);a=np.arctan2(y,x)
 rad=r+.003*sin(22*a)
 fibers=.13*sin(117*a+4*sin(7*a)+cos(79*a)+13*r)+.09*cos(202*a+7*r+.65*sin(33*a))+.12*sin(52*a+8*sin(6*a)+2*r)+.076*cos(332*a-4*r)
 texture=rng.normal(size=r.shape)*.033
 c=np.zeros((*r.shape,3),dtype='f')+color('c1b7ab')
 def wash(col,t):
  nonlocal c
  c+=(color(col)-c)*np.clip(t,0,1)[:,:,None]
 wash('9f5548',.75*mask((abs(x)-.69)*1.25))
 wash('884837',.73*mask((r-.66)/.74)*mask((abs(y)-.16)/.4))
 # Muted green-grey limbus, warm amber collarette and radiating fibres.
 wash('764b47',.24*mask((y+.151)*3))
 wash('252622',mask((.617-rad)*42))
 wash('515c48',mask((.565-rad)*24))
 wash('67775a',mask((.51+fibers*.07-rad)*14))
 wash('978049',mask((.439+fibers*.18-rad)*21))
 wash('4e3b25',mask((.383+fibers*.043-rad)*34))
 c*=1+((fibers*1.14+texture)*mask((.561-r)*44)*mask((r-.274)*35))[:,:,None]
 wash('251e1a',mask((.311-rad)*64))
 wash('121316',mask((.285-r)*87))
 wash('21171b',.52*mask((y+.185)*2.1))
 write('Hazel',c)
def raster():
 # Barycentric raster of UV to face coordinates, preserving all mouth, nose and eye rims.
 from head import surface
 field=np.zeros((N,N,3),dtype='f')
 for tri in surface():
  uv=tri[:,:2]*N-.5
  x0,y0=np.maximum(np.floor(uv.min(0)).astype(int),0)
  x1,y1=np.minimum(np.ceil(uv.max(0)).astype(int)+1,N)
  a,b=uv[1:]-uv[0];det=a[0]*b[1]-a[1]*b[0]
  if abs(det)<1e-7:continue
  u=np.arange(x0,x1,dtype='f')[None,:]-uv[0,0];v=np.arange(y0,y1,dtype='f')[:,None]-uv[0,1]
  s=(u*b[1]-v*b[0])/det;t=(v*a[0]-u*a[1])/det
  j=(s>=-1e-5)&(t>=-1e-5)&(s+t<=1.00001)
  field[y0:y1,x0:x1][j]=tri[0,2:]+s[j,None]*(tri[1,2:]-tri[0,2:])+t[j,None]*(tri[2,2:]-tri[0,2:])
 return field
def dye(x,y,z):
 a=abs(x);s=np.sign(x)
 q=rng.standard_normal(size=len(x),dtype=np.float32)
 w=mask((z-7.4)/3.4)
 def g(i,j,u,v):return exp(-((a-i)/u)**2-((y-j)/v)**2)*w
 c=np.zeros((len(x),3),dtype='f')+color('bd8267')
 h=.005*q
 rough=.516+.013*q
 def wash(col,t):
  c[:]+=(color(col)-c)*np.clip(t,0,1)[:,None]
 wash('c18669',.8*mask((y-144)/6))
 wash('ae6255',.66*mask((a-6.3)/1.53)*mask((y-151)/3))
 wash('89533b',.53*mask((y-153)/2)*mask((2-z)/2))
 wash('542f21',mask((y-153.7)/1.7)*mask((1.-z)/1.7))
 wash('dda37f',.65*g(0,159.73,5.4,6.16))
 wash('dda583',.47*g(1.6,153.6,4.1,3.1))
 wash('e39a7c',.44*g(4.4,156.65,2.15,1.05))
 wash('bd584b',.39*g(4.85,155.76,2.37,1.32))
 wash('884c3c',.24*g(5.78,153.5,1.96,1.46))
 wash('bd604f',.41*g(.24,155.3,1.41,.88))
 wash('f6cfa4',.39*g(0,157.4,.47,1.65))
 wash('773528',.47*g(1.28,154.95,.55,.35))
 wash('602f22',.39*g(.05,154.54,.65,.19))
 wash('6a261d',.74*g(.82,154.79,.42,.16))
 wash('8a4a39',.29*g(1.18,156.89,.37,1.23))
 wash('985943',.18*g(.1,153.93,.16,.46))
 wash('99624c',.18*g(.0,150.53,1.31,.43))
 wash('9c5e50',.34*g(3.9,157.45,1.76,.52))
 wash('985e52',.223*g(3.17,159.54,2.02,.87))
 wash('854e43',.21*g(1.61,159.4,.66,.79))
 wash('925c50',.3*g(4.73,158.92,.75,.71))
 rough-=.081*g(0,156.83,.88,2.8)+.05*g(4.,156.66,2.41,.78)
 i=np.where((a<6.7)&(z>9)&(y>157.28)&(y<163.24))[0]
 def local(col,t):
  c[i]+=(color(col)-c[i])*np.clip(t,0,1)[:,None]
 A=a[i];B=y[i];S=s[i]
 eyeline=np.interp(A,[1.56,2.04,2.38,2.66,3.07,3.45,3.78,4.12,4.36,4.69],[158.65,158.99,159.16,159.255,159.326,159.325,159.276,159.17,159.05,158.89])
 bound=mask((A-1.54)*4)*mask((4.74-A)*4)
 lift=.187+.158*np.sin(np.clip((A-1.42)/3.42,0,1)*pi)
 local('e7a87d',.38*bound*exp(-((B-eyeline-lift*.58)/.117)**2))
 crease=bound*exp(-((B-eyeline-lift)/.061)**2)
 local('65362e',.36*crease)
 local('b87951',.28*bound*exp(-((B-eyeline-lift-.153)/.185)**2))
 h[i]-=.094*crease
 local('49241d',bound*.61*exp(-((B-eyeline)/.081)**2))
 local('904d40',.55*bound*exp(-((B-158.314-.155*(A-3.03)**2)/.091)**2))
 local('ca846c',.38*g(2.87,158.13,1.4,.09)[i])
 # Brow hairs cross in two layers. A scar separates a few fibres on her left.
 def browline(t,s):
  return 160.515+.382*sin((t-.097)*3.14)+.073*t-.436*mask((t-.709)/.32)+.038*s
 t=np.clip((A-1.18)/4.62,0,1)
 by=browline(t,S)
 bw=.157+.144*np.maximum(0,sin(pi*t))**.49+.059*(1.-t)-.113*t*t
 rel=(B-by)/bw
 scar=A-4.21+.32*(B-161.)+.024*cos(11*B)
 cut=mask((.084-abs(scar))/.061)*(S>0)*mask((B-160.14)*2.7)*mask((161.81-B)*2)
 body=mask((A-1.21)/.69)*mask((5.65-A)/.82)*mask((1.49-abs(rel))/.91)
 local('583726',body*.93*(1.-.79*cut))
 for side in [-1,1]:
  for k in range(208):
   t0=(k+.52+rng.uniform(-.39,.39))/215
   x0=1.24+t0*4.35
   length=(.083+.49*t0**.82)*rng.uniform(.76,1.3)
   y0=browline(t0,side)
   depth=(1.-t0**1.6)*.298
   root=rng.uniform(-depth,depth*.88)
   tilt=rng.uniform(.50,.97)
   bend=(.12+.31*(1-t0)**1.7)*rng.uniform(.44,1.2)
   j=np.where((A>x0)&(A<x0+length)&(S==side))[0]
   w0=(A[j]-x0)/length
   line=browline(t0+w0*length/4.35,side)+root*(1.-tilt*w0)+bend*w0*np.where(root>0,-.37,1.)+.041*sin(w0*pi)
   strength=.535*(1.-.89*cut[j])*(1.-w0**2)*exp(-((B[j]-line)/rng.uniform(.011,.021))**2)
   c[i[j]]+=(color(rng.choice(['291d1b','452a1e','36221d']))-c[i[j]])*strength[:,None]
   h[i[j]]+=strength*.038
 local('eabca0',cut*.38)
 h[i]+=body*.048-cut*.044
 # Upper bow and lower lip, plus a dark, warm inner mouth.
 i=np.where((a<3.55)&(z>11.65)&(y>150.29)&(y<154.1))[0];A=a[i];B=y[i]
 mid=152.427+.054*A**2+.027*exp(-((A-1.53)/.51)**2)
 upper=153.245+.193*exp(-((A-.73)/.57)**2)-.476*(A/2.97)**2
 lower=151.298+1.49*(A/2.91)**2.45-.039*exp(-((A-1.)/.73)**2)
 region=mask((upper-B+.183)/.323)*mask((B-lower+.23)/.417)*mask((3.04-A)/.49)
 local('9d4e46',region*.888)
 local('c47265',.93*region*mask((mid-B)/.23))
 local('d78974',.48*region*exp(-((B-151.8)/.275)**2-((A-.65)/1.43)**2))
 local('753332',mask((3.07-A)*2.86)*exp(-((B-mid)/.142)**2)*.81)
 local('5d2c29',mask((14.48-.17*A*A-z[i])*4.8)*region)
 local('8d5545',.57*exp(-((A-2.85)/.36)**2-((B-152.98)/.20)**2))
 rough[i]-=.162*region
 h[i]+=.018*region*np.sin(A*38+2.2*B+sin(A*19))
 # Irregular, softly feathered freckle clusters across the bridge and upper cheeks.
 i=np.where((a<6.46)&(y>153.5)&(y<158.49)&(z>9.47))[0];A=x[i];B=y[i]
 for step,r0 in [(.29,.078),(.20,.043),(.41,.096)]:
  X=A/step;Y=B/step;u=np.floor(X);v=np.floor(Y)
  def seed(n):
   f=sin(u*103.131+v*97.631+n*9.231)*3124.37
   return f-np.floor(f)
  r=r0*(.22+.78*seed(1))
  d2=((X-u-.3-.4*seed(2))*step/r)**2+((Y-v-.32-.36*seed(3))*step/(r*.87))**2
  range0=.6*exp(-((B-156.28+.092*abs(A))/.76)**2)+.22*exp(-((B-155.9)/1.39)**2)
  local('763920',(.24+.43*seed(6))*(seed(9)<range0)*np.exp(-1.37*d2))
 # Minor sun damage, skin colour breaks and one beauty mark.
 i=np.where((z>8.9)&(y>149.)&(y<163.1))[0]
 A=x[i];B=y[i]
 for u,v,w in [(-4.54,154.71,.071),(3.44,152.87,.054),(-2.77,151.57,.048),(3.38,156.87,.039)]:
  local('6c3b30',.89*exp(-((A-u)/w)**2-((B-v)/(.87*w))**2))
 # Slight flush under the skin and a softer tone under the cheek arch.
 wash('b85242',.19*g(4.03,155.96,1.93,1.18))
 wash('ab5745',.21*g(.34,155.38,1.21,.65))
 wash('965349',.144*g(4.24,153.93,1.48,1.48))
 wash('f9c394',.325*g(3.97,156.85,1.36,.53))
 c+=q[:,None]*.0047
 return c,rough,h
def bake():
 field=raster(); valid=field[:,:,1]>0
 pix=field[valid]
 alb=np.zeros_like(field);rough=np.zeros((N,N),dtype='f');height=rough.copy()
 result=[dye(*p.T) for p in np.array_split(pix,12)]
 alb[valid]=np.concatenate([r[0] for r in result]);rough[valid]=np.concatenate([r[1] for r in result]);height[valid]=np.concatenate([r[2] for r in result])
 near=distance_transform_edt(~valid,return_indices=True,return_distances=False)
 key=tuple(near)
 grain=rng.standard_normal(size=(N,N),dtype=np.float32)
 # Height-to-tangent bake for pores, brow grain, lip furrows and scar.
 high=gaussian_filter(height[key],.52)+gaussian_filter(grain,.79)*.032
 v,u=np.gradient(high)
 m=np.stack([-u,-v,np.ones_like(u)],axis=2)
 m/=np.linalg.norm(m,axis=2)[:,:,None]
 normals=m*.5+.5
 normals[~valid]=[.5,.5,1]
 wash=gaussian_filter(grain,6)*.112+gaussian_filter(grain,2.22)*.026
 write('Skin-BaseColor',alb[key]+(wash*valid)[:,:,None])
 write('Skin-Roughness',rough[key])
 write('Skin-Normal',normals)
 print('Skin UV area',valid.mean())
if __name__=='__main__':iris();bake()
