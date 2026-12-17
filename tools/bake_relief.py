"""Generate the district's 5 m elevation samples. Stores signed centimetres."""
from math import sin, cos, hypot
from pathlib import Path
import ast
import struct

ROOT = Path(__file__).resolve().parents[1] / "game/world"
source = (ROOT / "atlas.gd").read_text()
lots = ast.literal_eval(source.split("const LOTS := ")[1].split("\n]")[0] + "]")
plots = [(x, z) for x, z, *_ in lots] + [(12, -7), (118, -179), (-67, 268)]


def blend(t):
    t = max(0, min(1, t))
    return t * t * (3 - 2 * t)


def elevation(x, z):
    road = min(abs(x - v) for v in (-300, 0, 300))
    road = min(road, *(abs(z - v) for v in (-350, -100, 175, 400)))
    yard = min(max(abs(x - a), abs(z - b)) for a, b in plots)
    pad = max(abs(x - 7) - 22, abs(z + 7) - 30)
    clearance = min(road - 11, yard - 15, pad)
    h = (10 + 5 * sin(.032*x + .014*z) + 4 * cos(.048*z - .022*x)
         + 2 * sin(.063*x + .041*z) + 1.4 * cos(.09*x - .075*z))
    # Rocky shoulders, smaller grassy knolls and a saddle above Lake Gray.
    h += (1.25*sin(.14*x+.073*z)*cos(.125*z-.084*x)
          + .63*cos(.24*x-.19*z) + 6*blend((x-220)/130)*blend((-z-110)/120))
    # A glacial lip along the western river bank and broken foothills in
    # the high country. Preserve all highway, farm and foundation pads.
    spine = 1 - abs(sin(.028*x + .022*z + .42*cos(z*.04)))
    h += (8*spine**2 + 1.6*cos(.084*x - .153*z)*sin(.125*z+.067*x)
          + 10*blend((abs(x)-315)/140)*blend((-z+58)/170))
    h *= blend(clearance / 41)
    river = abs(x + 162 - 15*sin(z*.023) - 6*cos(z*.054)) - 9
    lake = hypot(x-171, (z+248)*1.25)-58
    shore = min(river, lake,
                hypot(x-105, (z-293)*.85)-25, hypot(x-78, z+36)-17)
    # Flat bridge approaches and gradual, walkable banks.
    h *= blend((shore-6)/35)
    h -= 1.24 * blend((6-shore)/10)
    # The ponds stay wadeable. The deeper river channel and Lake Gray
    # let the player float without a step or vertical wall at the bank.
    h -= max(2.0 * blend((-lake-1)/14), 1.17 * blend((-river-0.5)/8))
    return max(-327, round(100*h)-3)


if __name__ == "__main__":
    grid = [elevation(x,z) for z in range(-500,501,5) for x in range(-500,501,5)]
    # Limit grades, preserving the level roads and the shoreline.
    for order in [range(len(grid)), range(len(grid)-1,-1,-1)] * 2:
        for i in order:
            for step in (1, -1, 201, -201):
                j = i+step
                if 0 <= j < len(grid) and abs(i%201-j%201)<=1:
                    grid[i] = min(grid[i],grid[j]+248)
    print(min(grid), max(grid))
    (ROOT / "relief.bin").write_bytes(struct.pack("<%dh" % len(grid), *grid))
