"""Bake original mono loops for Godot. Requires NumPy and FFmpeg."""
from pathlib import Path
import subprocess

import numpy as np

RATE = 24000
N = RATE * 4
rng = np.random.default_rng(861)


def band(samples, low, high):
    # Circular filter so the tails of the resonances survive the loop point.
    freq = np.fft.rfftfreq(N, 1 / RATE)
    gain = 1 / np.sqrt((1 + (freq / high)**6) * (1 + (low / (freq + .001))**6))
    filtered = np.fft.irfft(np.fft.rfft(samples) * gain)
    return filtered / filtered.std()


def noise(low, high):
    return band(rng.normal(size=N), low, high)


def bake(name, stream):
    target = Path(__file__).resolve().parents[1] / 'game/audio/field' / (name + '.ogg')
    pcm = np.tanh(stream * .44) * .88
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(RATE),
                    '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', '4', str(target)],
                   input=pcm.astype('<f4').tobytes(), check=True)


# Offset the pulses within each cycle. Filtering the whole loop gives the
# exhaust low resonances with a shorter burst of rough intake sound.
pulses = np.zeros(N)
for cycle in range(48):
    for index, force in enumerate([1, .67, .9, .85]):
        beat = cycle + index * .25 + rng.uniform(-.008, .008)
        sample = round((beat + .019 * np.sin(beat * .785398)) * RATE / 12)
        pulses[sample % N] = force * rng.uniform(.72, 1.15)

pressure = band(pulses, 42, 184)
texture = band(pulses, 205, 460)
breath = noise(136, 1170) * (.4 + np.abs(texture) * .52)
bake("motor", pressure + .46 * texture + .37 * breath + .17 * noise(45, 102))
bake("tarmac", noise(62, 210) * .63 + noise(240, 1280) * (.51 + .075 * noise(1, 7))
     + .22 * noise(1220, 3000))
grit = np.zeros(N)
grit[rng.integers(0, N, 235)] = rng.uniform(.05, 1, 235)**2
bake("grit", .73 * noise(48, 139) + .43 * band(grit, 230, 1980)
     + .48 * noise(300, 3800) * (.64 + .3 * noise(3, 30)))
