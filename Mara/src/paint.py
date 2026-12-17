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
 c=np.zeros((*r.shape,3),dtype='f')+color('c9b9a7')
 def wash(col,t):
  nonlocal c
  c+=(color(col)-c)*np.clip(t,0,1)[:,:,None]
 wash('9f5548',.75*mask((abs(x)-.69)*1.25))
 wash('884837',.73*mask((r-.66)/.74)*mask((abs(y)-.16)/.4))
 wash('33251d',mask((.601-rad)*56))
 wash('5b5235',mask((.552-rad)*19))
 wash('764729',mask((.462+fibers*.07-rad)*9))
 wash('382718',.52*mask((.357+fibers*.19-rad)*16))
 c*=1+((fibers+texture)*mask((.559-r)*50)*mask((r-.228)*30))[:,:,None]
 wash('291c19',mask((.276-rad)*52))
 wash('141215',mask(( .25-r)*91))
 wash('231616',.43*mask((y+.14)*1.76))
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
 c=np.zeros((len(x),3),dtype='f')+color('be805e')
 h=.005*q
 rough=.551+.013*q
 def wash(col,t):
  c[:]+=(color(col)-c)*np.clip(t,0,1)[:,None]
 wash('c58762',.86*mask((y-144)/6))
 wash('ab5f48',.66*mask((a-6.3)/1.53)*mask((y-151)/3))
 wash('89533b',.53*mask((y-153)/2)*mask((2-z)/2))
 wash('542f21',mask((y-153.7)/1.7)*mask((1.-z)/1.7))
 wash('db996d',.65*g(0,159.73,5.4,6.16))
 wash('de9c72',.47*g(1.6,153.6,4.1,3.1))
 wash('d99063',.44*g(4.4,156.65,2.15,1.05))
 wash('aa4532',.43*g(4.85,155.76,2.37,1.32))
 wash('884c3c',.24*g(5.78,153.5,1.96,1.46))
 wash('b75640',.5*g(.24,155.3,1.41,.88))
 wash('f3b787',.51*g(0,157.4,.47,1.65))
 wash('773528',.47*g(1.28,154.95,.55,.35))
 wash('602f22',.39*g(.05,154.54,.65,.19))
 wash('6a261d',.74*g(.82,154.79,.42,.16))
 wash('8a4a39',.29*g(1.18,156.89,.37,1.23))
 wash('965137',.29*g(.1,153.93,.16,.46))
 wash('914534',.37*g(.0,150.53,1.31,.43))
 wash('aa5e4c',.26*g(3.9,157.45,1.76,.52))
 wash('764034',.375*g(3.17,159.54,2.02,.87))
 wash('6d3a2c',.29*g(1.61,159.4,.66,.79))
 wash('774335',.48*g(4.73,158.92,.75,.71))
 rough-=.12*g(0,156.83,.88,2.8)+.05*g(4.,156.66,2.41,.78)
 i=np.where((a<6.7)&(z>9)&(y>157.28)&(y<163.24))[0]
 def local(col,t):
  c[i]+=(color(col)-c[i])*np.clip(t,0,1)[:,None]
 A=a[i];B=y[i];S=s[i]
 eyeline=np.interp(A,[1.56,2.04,2.38,2.66,3.07,3.45,3.78,4.12,4.36,4.69],[158.65,158.99,159.16,159.255,159.326,159.325,159.276,159.17,159.05,158.89])
 bound=mask((A-1.54)*4)*mask((4.74-A)*4)
 lift=.187+.158*np.sin(np.clip((A-1.42)/3.42,0,1)*pi)
 local('e7a87d',.435*bound*exp(-((B-eyeline-lift*.58)/.117)**2))
 crease=bound*exp(-((B-eyeline-lift)/.061)**2)
 local('633627',.53*crease)
 local('b87951',.28*bound*exp(-((B-eyeline-lift-.153)/.185)**2))
 h[i]-=.094*crease
 local('49241d',bound*.80*exp(-((B-eyeline)/.081)**2))
 local('884132',.67*bound*exp(-((B-158.314-.155*(A-3.03)**2)/.091)**2))
 local('ca846c',.38*g(2.87,158.13,1.4,.09)[i])
 # Brows grow up at the inner end, then sweep laterally. A nick divides her left brow.
 t=np.clip((A-1.23)/4.41,0,1)
 by=160.47+.454*sin(t*3.14)+.03*t-.33*mask((t-.73)/.27)+.079*S
 bw=.092+.181*np.maximum(0,sin(pi*t))**.44+.023*(1.-t)-.074*t*t
 rel=(B-by)/bw
 flow=sin((A-(B-by)*(.16+1.59*t))*73.13+S*2.3+.56*sin(10*A))+sin((A-(B-by)*(.37+1.36*t))*108.48)
 hair=mask((A-1.18)/.34)*mask((5.79-A)/.47)*mask((1.44-abs(rel)+.115*flow)/.94)
 scar=(A-4.23+.32*(B-161.16))+.024*cos(11*B)
 cut=mask((.107-abs(scar))/.069)*(S>0)*mask((B-159.94)*2)*mask((162.31-B)*2)
 local('593323',hair*(.84+.104*flow)*(1-cut))
 local('341f19',hair**1.6*(.41+.273*flow)*(1-cut))
 # Offset fine tapering strokes break up the brow silhouette.
 for side in [-1,1]:
  for k in range(81):
   t0=(k+.4+rng.uniform(-.4,.4))/81
   x0=1.24+t0*4.28
   y0=160.47+.454*sin(t0*pi)+.03*t0-.33*mask((t0-.73)/.27)+.079*side
   curl=rng.uniform(.096,.29)*(1.-t0**.51)
   length=.135+t0*.412
   root=y0+rng.uniform(-.28,.01)*(1-t0)
   slope=(.43-.96*t0)+rng.uniform(-.23,.23)
   j=np.where((A>x0)&(A<x0+length)&(S==side))[0]
   t=(A[j]-x0)/length
   line=root+curl*(1-(1-t)**2)+t*length*slope+.034*sin(t*pi)
   weight=.45*(1-cut[j])*(1-t*t)*exp(-((B[j]-line)/.024)**2)
   c[i[j]]+=(color('301e17')-c[i[j]])*weight[:,None]
 local('e4a77f',cut*.64)
 h[i]+=hair*.084-cut*.073
 # Upper bow and lower lip, plus a dark, warm inner mouth.
 i=np.where((a<3.55)&(z>11.65)&(y>150.29)&(y<154.1))[0];A=a[i];B=y[i]
 mid=152.43+.059*A**2+.044*exp(-((A-1.53)/.51)**2)
 upper=153.35+.188*exp(-((A-.71)/.58)**2)-.58*(A/2.97)**2
 lower=151.17+1.69*(A/2.91)**2
 region=mask((upper-B+.17)/.24)*mask((B-lower+.125)/.28)*mask((2.99-A)/.35)
 local('994a3f',region*.97)
 local('b95b4d',region*mask((mid-B)/.23))
 local('c97058',.59*region*exp(-((B-151.8)/.275)**2-((A-.65)/1.43)**2))
 local('5e2624',mask((3.22-A)*2.65)*exp(-((B-mid)/.144)**2)*.87)
 local('4a191a',mask((14.48-.17*A*A-z[i])*4.8)*region)
 local('823b32',.61*exp(-((A-2.85)/.36)**2-((B-152.98)/.20)**2))
 rough[i]-=.156*region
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
  local('763920',(.33+.47*seed(6))*(seed(9)<range0)*np.exp(-1.37*d2))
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
