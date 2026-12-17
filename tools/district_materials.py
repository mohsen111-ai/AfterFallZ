"""Original seamless 2K surfaces. Run offline with numpy, scipy and Pillow.
The color texture's alpha is roughness. The relief map stores tangent normal XY
and metallic in B. The building set is a four-panel repeating material atlas.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import map_coordinates, gaussian_filter
from scipy.spatial import cKDTree
from PIL import Image

DEST = Path(__file__).resolve().parents[1] / "game/art/district"
DEST.mkdir(exist_ok=True)
rng = np.random.default_rng(801)
N = 2048
y, x = np.indices((N, N), dtype='f')
S = np.sin
pi = np.pi


def noise(h, w=None):
    h, w = int(h), int(w or h)
    a = rng.standard_normal((h, w), dtype=np.float32)
    if h == w == N:
        return a
    return map_coordinates(a, (y*h/N, x*w/N), order=3, mode="grid-wrap")


def sat(a):
    return np.clip(a, 0, 1)


def cobbles(density, warp):
    pts = rng.uniform(0, N, (density, 2))
    xx, yy = (x + noise(57)*warp) % N, (y + noise(46)*warp) % N
    distances, index = cKDTree(pts, boxsize=N).query(np.stack((xx, yy), axis=-1), 2)
    return (distances[:, :, 1] - distances[:, :, 0]).astype('f'), rng.random(density, dtype=np.float32)[index[:, :, 0]]


def maps(albedo, rough, height, metal=0):
    h = gaussian_filter(height, .79, mode='wrap')
    dx, dy = [(np.roll(h, 1, i) - np.roll(h, -1, i))*.5 for i in (1, 0)]
    div = np.sqrt(dx**2 + dy**2 + 1)
    return [np.stack([*albedo, rough], axis=2), np.stack([.5+.5*dx/div, .5-.5*dy/div, metal+0*rough], axis=2)]


def save(name, pair):
    for suffix, data in zip(['color','relief'], pair):
        Image.fromarray(np.uint8(np.rint(sat(data)*255))).save(DEST / f'{name}_{suffix}.png')
    print(name, flush=True)


fine, grit, cloud, grain = noise(N), noise(746), noise(9), noise(187)
crack, plate = cobbles(94, 2.51)
chipping = sat((5.7-crack)/5.7)*sat(1.5*noise(8)+.41+.3*grit)
fissure = sat((3.2-crack)/2.8) * sat(1+noise(8)+.2*grain)
sand = grit*.085+fine*.035+grain*.028+cloud*.043
v = .68+sand+.066*plate-.38*fissure-.1*chipping
save('tarmac', maps([v,v*.994,v*.971], .81+.05*grit+.09*chipping,
                     1.01*sand+.17*grit+.135*grain-2.8*fissure-1.7*chipping))

gap, pebble = cobbles(27800, .62)
chip = sat((gap-.85)*.36) * sat((noise(24)+.66)*.93+pebble-.58)
moss = sat(.52+.36*noise(14)+.19*grain)
leaf = sat((noise(389, 92)*.47+noise(171, 559)*.42-1.02)*3)*moss
clay = .62+.058*cloud+.055*grain+.058*grit+.041*fine
v = clay + chip*(pebble-.42)*.39 + leaf*.19
save('loam', maps([v*(1.04-moss*.18), v*(.93+moss*.09), v*.776],
                  .81-.071*chip+.042*grain, chip*1.77+leaf*.81+.32*grain+.17*grit+.14*fine))

N = 1024
y, x = np.indices((N, N), dtype='f')
fine, grit, grain, cloud = noise(N), noise(411), noise(63), noise(7)
wear = sat((noise(14)+grit*.29-.58)*1.34)
boards = y+S(x*2*pi/N)*1.34+noise(32, 4)*.49
warp = boards+noise(63, 5)*2.36+noise(37, 12)*1.17
knot = np.hypot((x-497)*.46,(y-352))
warp += (y-352)*.67*np.exp(-knot*.022)
groove = sat((1.7-abs(boards-128*np.rint(boards/128)))*1.3)
fibers = noise(557, 29)*.065 + S(warp*pi*.25)*.034 + noise(136, 9)*.066
v = .74+fibers+fine*.021-.33*groove-.081*wear
timber = maps([v,v*(.95+wear*.059),v*(.89+wear*.11)], .76+fibers-.043*wear, fibers*2.39-2.06*groove)
pits = sat((-grit-1.17)*.8)
v = .771+.04*cloud+.037*noise(26)+.04*grit+.025*fine-.18*pits-.11*wear
lime = maps([v,v*.987,v*.94], .86+grit*.025, v*1.45-pits*.66+grain*.127)
rust = sat((noise(13)+grit*.29+grain*.36-.66)*2.32)
v = .77+noise(27,347)*.029+grit*.021+cloud*.052
iron = maps([v+.044*rust, v-.25*rust,v-.38*rust], .48+.38*rust+fine*.033,
            rust*(.56+.15*grit)+fine*.069,.76*(1-rust))
weave = S(x*pi/2)*S(y*pi*.5)+.44*S((x-y)*pi*.125)
v = .78+.043*weave+cloud*.036+fine*.025-.1*wear
cloth = maps([v,v,v*.99], .88+.024*grit, weave*.106+.06*grit)
save('workshop', [np.vstack([np.hstack([a,b]),np.hstack([c,d])]) for a,b,c,d in zip(timber,lime,iron,cloth)])
