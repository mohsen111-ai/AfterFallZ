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

# Fine needles are baked once. Each drooping twig has a dark underside,
# a tapered woody core, green tips and a separate highlight on new growth.
def twig(p, a, length, value, size):
    end = shift(p, a, length)
    pen.line((p, end), shade(.63*value, 1.25), max(1, int(size*4)))
    for i in range(16):
        t = (i+u(0,.85))/16
        centre = shift(p, a, length*t)
        for sign in (-1, 1):
            angle = a+sign*u(.26,1.28)
            leaf(centre, angle, size*u(18,43)*(1.-.57*t),
                 size*u(4,8), value*(.74+.37*t)*u(.81,1.2))

def spray(p, a, extent, value, size):
    last = p
    for j in range(14):
        t = (j+1)/14
        q = shift(p, a+.18*sin(pi*t), extent*t)
        pen.line([last,q],shade(96,1.32),max(1,int(size*(9-6*t))))
        for side in (-1,1):
            offset = a+side*u(.53,1.56)*(1.-.4*t)
            length = size*u(80,166)*(1.-.66*t)
            twig(q,offset,length,value*(.73+.34*t)*u(.82,1.21),size)
        last = q
    twig(q,a,64*size,1.22*value,size)

# A distant fir seen in elevation. Higher whorls shade lower ones.
start()
for i in reversed(range(12)):
    t = i/12
    height = 64+745*t
    for sign in (-1,1):
        width = (42+415*t**.81)*u(.59,1.1)
        start_at = (512+9*sin(i),height+u(-14,14))
        end = (512+width*sign,height+width*(.09+.15*t))
        pen.line((start_at,end),shade(94,1.2),6)
        for j in range(10):
            z = j/10
            point = (512+sign*width*z,height+width*(.09+.15*t)*z+.086*width*sin(z*pi))
            light = (202-42*t)*(.69+.43*z)
            for offset in (2.34,1.75,.84):
                spray(point,sign*(offset+u(-.24,.24)),u(33,97)*(.51+.5*t),
                      light*u(.81,1.3),.14+.092*t)
    spray((512,height+34),u(-.8,.8),98,204,.25)
twig((512,98),.025,79,236,.26)
done(0)

# Forked broadleaf spray. Larger sunlit leaf clusters break up the outline.
start()
clusters = []
for i in range(25):
    a = (i%2*2-1)*u(.11,1.63)
    centre = shift((512,609),a,u(211,403))
    pen.line(((512,975),centre),shade(99,1.25),7)
    for j in range(8):
        p = shift(centre,u(-pi,pi),u(15,116))
        pen.line((centre,p),shade(104,1.19),4)
        clusters.append((p,u(128,225)))
for (x,y),v in sorted(clusters, key=lambda c:-c[0][1]):
    for j in range(53):
        a = u(-pi,pi)
        r = u(1,91)
        leaf(shift((x,y),a,r),a+u(-.7,.7),u(16,48),u(7,16),v*u(.7,1.17)*(1.+.15*cos(a)))
done(1)

# A single fir bough viewed from above, including the bare branch heel.
start()
pen.line(((512,1019),(512,168)),shade(121,1.25),17)
for j in reversed(range(13)):
    t = j/13
    for sign in (-1,1):
        angle = sign*(.52+.91*t+u(-.15,.18))
        origin = (512,239+t*662+u(-21,21))
        reach = (136+259*t**.61)*u(.75,1.1)
        spray(origin,angle,reach,196-24*t,u(.61,.96))
        spray(origin,angle*.69,reach*.78,221-22*t,.66)
spray((512,288),-.06,214,229,.7)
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
