"""Tileable UV maps for the gathered hair ribbons and the folded workwear."""
from paint import N,write,gaussian_filter,pi,cos,sin,np
from scipy.ndimage import map_coordinates
rng=np.random.default_rng(12013)
def noise(y,x):
 a=rng.standard_normal((N,N),dtype='f')
 b=gaussian_filter(a,(y,x),mode='wrap')
 return b/b.std()
def pbr(name,albedo,height,rough):
 du,dv=[(np.roll(height,1,d)-np.roll(height,-1,d))*.5 for d in (1,0)]
 m=np.stack([du,dv,np.ones_like(dv)],axis=2);m/=np.linalg.norm(m,axis=2)[:,:,None]
 write(name+'-Normal',m*.5+.5)
 write(name+'-BaseColor',albedo)
 write(name+'-Roughness',rough)
v,u=np.indices((N,N),dtype='f')
x=u*2*pi/N;y=v*2*pi/N
def strands():
 # Bundles and single fibers sweep along the V coordinate of each hair section.
 flow=u+3.31*sin(x*9+y*2)+7.2*cos(5*x-y)+2.87*sin(12*x+5*y)
 def stream(y,x):
  return map_coordinates(noise(y,x),[v,flow],order=1,mode='grid-wrap')
 w=stream(36,2.16);k=stream(65,8);t=stream(15,.7)
 crest=np.cos(.23*flow+y) +.33*np.sin(.92*flow+y*3)
 a=.82+.080*w+.086*k+.058*t+.041*crest
 pbr('Chestnut',a,.28*w+.49*k+.071*t+.156*crest,.525-.035*w-.028*k+.018*t)
def twill():
 warp=cos(326*x+.34*sin(15*y));weft=cos(326*y+.22*cos(12*x))
 diag=sin(163*x-163*y+.31*sin(x*3))
 f=noise(.53,.53); lint=noise(1.03,11.3);dye=noise(19,18)
 h=.122*(warp*(1+diag)+weft*(1-diag))+.094*diag+.048*f+.063*lint
 a=.886+.017*dye+.031*lint+.021*f+.163*h
 pbr('Twill',a,h,.758+.16*h+.034*lint+.018*dye)
strands()
twill()
