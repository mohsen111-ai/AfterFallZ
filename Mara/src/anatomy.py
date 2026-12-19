"""Mara 04. Edit in cm in the MPFB landmark space. X is her left, Z toward the camera.
A common transform binds the eyelid edge, cornea, waterline and lashes to one another.
The MPFB mesh supplies loops and their UV correspondence only. The planes and profile
below are designed together from the centre outwards, including the neck silhouette.
"""
from geo import *
from scipy.interpolate import PchipInterpolator

def lid(a):
 return np.interp(a,[1.7,2.04,2.38,2.67,3.06,3.45,3.78,4.12,4.36,4.61],[158.73,158.99,159.16,159.255,159.326,159.325,159.276,159.17,159.05,158.89])

# Midsagittal section. Independent depth for the tip, subnasale, lip seal, mental
# crease and chin pad, with no changes to the posterior cranium or jacket fit.
section=V([
 [144,0,0],[146,.53,-.18],[147.55,1.05,-.51],[148.39,.92,-.68],
 [149,.84,-.59],[149.66,.67,-.54],[150.36,.57,-.5],[150.67,.53,-.48],
 [151.1,.53,-.62],[151.83,.43,-.57],[152.38,.32,-.52],
 [152.74,.28,-.66],[153.19,.21,-.73],[153.39,.21,-.74],
 [154.19,.09,-.75],[154.36,.08,-.76],[154.63,.09,-.68],
 [155,.07,-.43],[155.3,.115,-.31],[155.59,.14,-.227],
 [155.82,.147,-.194],[156,.14,-.179],[156.22,.12,-.15],[156.52,.105,-.11],
 [156.82,.10,.015],[157.16,.09,.038],[157.53,.064,.091],[158.0,.036,.116],
 [158.35,.0,.088],[158.67,-.035,.042],[159,-.05,-.057],
 [159.56,-.06,-.074],[160.4,-.054,-.035],[161.8,0,.01],[164,0,0]])
profile=PchipInterpolator(section[:,0],section[:,1:],axis=0)

def form(p):
 x,y,z=p;a=abs(x);s=sign(x)
 if y<139 or y>165:return p
 def G(i,j,u,v):return spot(a,y,i,j,u,v)
 def T(t):return smooth(t)
 # Reduce the neck section below the mandibular angle. Retain the SCM line.
 neck=exp(-((y-146.25)/4.24)**2)*T((9.-z)/2.2)
 taper=1-.097*neck
 p=V([x*taper,y,z-.14*neck])
 if z<2.35 or y<144:return p
 f=T((z-2.35)/5.9)
 width=1.14+2.36*T((155.8-y)/1.96)
 u,v=profile(min(y,164.))
 axis=exp(-(a/width)**2)
 dy=u*(axis+(1-axis)*T((153.1-y)/3.1))
 dz=v*axis
 dx=0.
 # Soft V-shaped mandible rising toward the ear, high outer cheek ledge,
 # narrow temple, subtle buccal hollow and an off-centre chin apex.
 dx-=.49*G(5.62,151.65,2.01,3.65)+.29*G(2.80,149.68,1.77,1.98)
 dx-=.22*G(1.8,148.43,1.54,1.59)
 dx-=.31*G(6.35,156.,1.57,1.94)+.21*G(6.84,160.3,1.41,1.88)
 dy+=.19*G(5.18,150.64,2.43,2.39)+.21*G(2.03,148.61,1.51,1.37)
 dz-=.16*G(4.24,151.66,1.91,1.97)+.118*G(5.28,153.96,1.65,1.51)
 dz+=.118*G(4.64,156.48,2.04,1.48)+.17*G(3.26,155.91,1.64,1.37)
 dy+=(.225+.057*s)*G(4.04,156.17,2.02,1.36)
 dz+=.052*G(1.73,149.63,1.31,1.01)+.15*G(1.43,150.7,1.67,.63)
 dz-=.094*G(2.71,153.8,.57,1.22)
 # Slim tapered nose bridge, shaped ala, nostril notch and columella.
 dx-=.106*G(.82,157.33,.56,1.86)+.166*G(1.16,155.29,.61,.73)
 dz-=.342*G(1.05,156.1,.52,1.02)+.318*G(1.29,155.15,.67,.62)
 dz+=.082*G(.33,155.75,.36,.27)-.097*G(.57,154.86,.34,.26)
 dy+=.108*G(1.31,154.86,.64,.41)-.046*G(.4,155.1,.47,.28)
 # The seal slopes down at the sides of the cupid's bow and relaxes across
 # both corners. Distinct vermilion rolls, a little more weight on her left.
 dx-=.343*G(2.69,152.55,1.4,1.29)+.073*G(1.17,152.68,1.12,.78)
 dy+=.147*G(2.2,152.0,1.43,1.88)
 dy-=.128*G(1.67,152.76,.68,.56)+.028*G(.02,153.3,.26,.42)
 dy+=(-.103+.093*s)*G(2.81,152.92,.73,.91)
 dy+=.056*G(.60,153.39,.34,.38)+.077*G(.63,152.56,.44,.41)
 dy-=.091*G(1.15,151.84,.69,.41)
 dz+=.083*G(1.2,151.87,.72,.47)+.081*G(.47,153.66,.24,.54)
 dz+=.117*G(.72,153.16,.38,.51)-.152*G(1.65,153.23,.79,.6)
 dz-=.092*G(1.79,152.05,.62,.74)+.114*G(2.78,152.91,.32,.45)
 dy+=-.016*tanh((y-152.432-.049*a*a)*14)*G(0,152.51,1.79,.38)
 # Orbital rim, dimensional mobile lid, lower roll and tear trough.
 orbit=G(3.2,158.89,2.25,1.31)
 dx+=(.098*(a-3.15)+.049)*orbit
 dy+=(.044*(a-3.2)-.035+.079*(y-158.88))*orbit
 dy+=(.011-.015*s)*G(2.89,159.35,1.27,.47)
 dy+=.055*G(4.27,158.53,.77,.62)+.044*G(3.56,158.32,1.1,.28)
 dz+=.075*orbit-.043*G(2.49,157.75,1.31,.41)
 dz+=.148*G(3.34,160.27,1.77,.52)-.086*G(4.12,159.72,1.07,.42)
 dy-=(.307-.097*s)*G(3.51,160.94,2.83,.966)
 if 157.44<y<160.88 and a<5.35:
  ridge=lid(a)
  dz+=.091*G(3.08,ridge+.17,1.24,.133)-.092*G(3.1,ridge+.419,1.55,.147)
  dz+=.054*G(3.26,158.155,1.14,.151)
 return p+V([s*dx,dy,dz])*f
