# 0.6.5 forest driving test

[Download AfterFallZ 0.6.5 for ARM64 Android](https://raw.githubusercontent.com/mohsen111-ai/AfterFallZ/downloads/AfterFallZ-0.6.5-arm64.apk) · [See the paired captures](gallery.md)

The phone report showed 46 FPS in town, a 25 FPS 1% low, and 76% 3D scale. Fast forest driving sometimes fell to about 20 FPS. The settings showed Native resolution, 4× MSAA, far shadows, dense ground cover, long distance, full textures and a 60 Hz display. Native and 4× MSAA override the ordinary High preset. In 0.6.4 adaptive resolution could only reduce Native to 76% of the screen height.

## What changed

- The chase camera folds branches away from the line to the vehicle. Nearby trees use fewer overlapping layers in driving view. Full branches return on foot. Trunk collisions and the routes through the forest remain the same.
- Changing a tree's detail level updates at most two instance transforms. Old cells unload one per frame during travel. Terrain collision uses the vertices already in memory.
- Settings identifies custom overrides. **Apply Balanced 60** keeps full textures, uses near shadows, normal ground cover and normal view distance, caps the initial 3D height at 900 pixels, disables MSAA and enables adaptation. The UI stays at display resolution. The shorter ranges, softer 3D image under load and more visible jagged edges are the tradeoffs.
- Adaptive resolution tracks sustained misses against the lower of the requested cap and the reported Android refresh rate. At a 1,224-pixel starting height it can now reach 640 pixels. This also works with the manual Native setting. It cannot resolve a CPU bottleneck.

## Matched drive

The [drive test](../tests/forest_drive.gd) uses the Conquer pickup with the accelerator held for 192 physics ticks on the hillside east of Mercy Pass. It crosses one streaming threshold and finishes at the same position in third gear on every run. Each run uses a separate profile. Godot 4.6.3 Mobile ran on Vulkan llvmpipe at 960 × 432, with a fixed simulation step of 1/60 second. The table gives wall time in milliseconds between rendered frames. The software renderer runs on the host CPU. These numbers cannot establish phone FPS, GPU time or thermal behavior.

| Build and settings in run order | Median | 95th percentile | 99th percentile | Slowest frame |
| --- | ---: | ---: | ---: | ---: |
| 0.6.4 custom, run 1 | 74.78 | 97.43 | 113.15 | 116.17 |
| 0.6.5 custom, run 1 | 68.94 | 83.28 | 98.02 | 127.30 |
| 0.6.5 custom, run 2 | 70.72 | 89.36 | 110.60 | 123.31 |
| 0.6.4 custom, run 2 | 75.01 | 92.27 | 97.34 | 98.78 |
| 0.6.5 Balanced 60, separate run | 52.51 | 65.47 | 68.81 | 68.84 |

The four custom runs held 3D scale at 76% with 4× MSAA and identical High detail. Across two runs per build, the mean of the medians fell 6.8% and the mean of the 95th percentiles fell 9.0%. The 99th percentile was mixed and the slowest individual frames took longer in both 0.6.5 runs. There is no evidence yet that the worst phone stalls are resolved.

Mean visible primitives fell from 29,112 to 27,702, and shadow primitives held at 4,021. Balanced 60 averaged 25,175 visible and 3,701 shadow primitives. The separate Balanced run used 100% scale on this small window with MSAA off. Adaptation was disabled for all timed runs to avoid measuring resolution changes on the software renderer. No screenshots were taken during timing.

## Repeat the test

Run from the 0.6.5 repository with a graphical display. Use the same test script with a second imported project at commit `ff443c9` for 0.6.4. Keep the script and its sibling `vehicles.gd` together.

```sh
godot --headless --path game --import
XDG_DATA_HOME="$(mktemp -d)" AFZ_DRIVE=custom godot --audio-driver Dummy \
  --path game --fixed-fps 60 --resolution 960x432 --script "$PWD/tests/forest_drive.gd"
```

Use `AFZ_DRIVE=balanced` for the lighter profile. To capture the crossing in a separate run, set `AFZ_CAPTURE=24,46,61,96,129`, set `AFZ_REPORT` to an existing output directory and use 1280 × 576.

On the GT 30 Pro, install over 0.6.4, apply Balanced 60 once and enable Diagnostics. Repeat the same town view and drive at full throttle between the trees. Compare FPS, 1% low, peak milliseconds and 3D scale after warm-up and again after 15 minutes. Keep the display at the same refresh rate during both passes.
