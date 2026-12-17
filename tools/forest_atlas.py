"""Alpha-cut branch and ground cover atlas for the instanced district trees.
Rasterizes original plant geometry on four transparent 1024-pixel UV tiles.
"""
from pathlib import Path
from math import sin, cos, pi
from random import Random
from PIL import Image, ImageDraw

rand = Random(4091)
u = rand.uniform
atlas = Image.new('RGBA',(2048,2048))

def start():
    global image, pen
    image = Image.new('RGBA',(1024,1024))
    pen = ImageDraw.Draw(image)

def done(j):
    atlas.paste(image,((j%2)*1024,(j//2)*1024))

def shift(p, a, length):
    return p[0]+sin(a)*length, p[1]-cos(a)*length

def shade(v, red=.92, blue=.78):
    return tuple(min(255,int(i*v)) for i in (red,1,blue))

def leaf(p, a, length, w, v):
    tip = shift(p,a,length)
    mid = shift(p,a,length*.52)
    left, right = shift(mid,a-1.58,w),shift(mid,a+1.58,w)
    pen.polygon((p,left,tip),shade(v*.85))
    pen.polygon((p,right,tip),shade(v))

def spray(p, a, length, v, scale):
    tip = shift(p,a,length)
    pen.line([p,tip],shade(v*.61,1.19),max(1,int(scale*8)))
    for i in range(23):
        t=(i+.25)/23
        at=shift(p,a,length*t)
        for s in [-1,1]:
            tilt=a+s*u(.37,1.47)
            size=scale*(43+u(-15,13))*(1-.5*t)
            leaf(at,tilt,size,scale*u(3,8),v*u(.78,1.22))

def limb(p, a, length, v):
    pen.line((p,shift(p,a,length)),shade(91,1.26),max(1,int(length/38)))
    for j in range(11):
        t=(j+.01)/11
        for s in [-1,1]:
            angle=a+s*u(.22,1.31)
            spray(shift(p,a,t*length),angle,(.36-.19*t)*length*u(.72,1.21),v*(.65+.38*t)*u(.81,1.17),length/545)

start()
for j in range(10):
    t=j/10
    for sign in (-1,1):
        p=512,92+657*t+u(-23,23)
        limb(p,sign*(1.25+.79*t+u(-.14,.23)),(91+389*t)*u(.78,1.1),189-56*t)
for j in range(18):
    t=j/18
    limb((512,145+731*t),u(-.96,.96)+pi,89+105*t,u(136,228))
spray((512,165),0,132,221,.73)
done(0)

start()
for i in range(65):
    a=i*2.398
    r=(i/65)**.48*u(283,432)
    p=shift((512,525),a,r)
    pen.line([(512,913),p],shade(96,1.15),6)
for i in range(96):
    a=i*2.398
    r=(1.-i/97)**.48*u(320,432)
    p=shift((512,499),a,r)
    light=u(121,196)+24*cos(a)
    for k in range(94):
        q=shift(p,u(0,2*pi),u(4,140))
        leaf(q,u(-2.7,2.7),u(20,56),u(6,18),light*u(.63,1.32))
done(1)

start()
for j in range(7):
    limb((512,1006),(j-3)*.244,729-54*abs(j-3),u(104,179))
limb((511,703),.04,653,209)
done(2)

start()
for j in range(15):
    a=(j-7)*.134
    length=u(598,927)-abs(a)*157
    origin=(512+u(-17,17),1014)
    last=origin
    v=u(139,236)
    for i in range(26):
        t=i/25
        point=shift(origin,a*(.59+.55*t),length*t)
        pen.line([last,point],shade(170,1.14),int(7-4*t))
        if t>.16:
            for s in (-1,1):
                leaf(point,a*1.4+s*(1.37-.51*t),length*.157*sin((t-.09)*pi)**.62,12,v*u(.68,1.19))
        last=point
done(3)
atlas.save(Path(__file__).resolve().parents[1]/'game/art/district/botany.png')
