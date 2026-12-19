# 0.6.4 performance check

These results compare the [0.6.3 source](https://github.com/mohsen111-ai/AfterFallZ/tree/36c3765) with 0.6.4. The test used the Mobile renderer in Godot 4.6.3, software Vulkan via llvmpipe and the High preset with a 60 FPS target at 896 × 504. This resolution keeps both viewports at full scale. High used 2× MSAA in 0.6.3 and no antialiasing in 0.6.4. These numbers include all preset and geometry changes together.

| View | 0.6.3 median ms | 0.6.4 median ms | Change in ms |
| --- | ---: | ---: | ---: |
| wall | 75.91 | 64.35 | -11.56 |
| side | 64.54 | 57.19 | -7.35 |
| inside | 150.17 | 107.52 | -42.66 |
| pine | 70.17 | 55.40 | -14.77 |
| under | 28.93 | 35.53 | +6.60 |
| hills | 65.74 | 61.72 | -4.02 |
| valley | 62.74 | 56.21 | -6.53 |
| town | 60.48 | 62.26 | +1.78 |
| north | 63.48 | 60.69 | -2.79 |
| highway | 81.66 | 61.16 | -20.50 |

The mean of the ten medians fell from 72.38 ms to 62.20 ms. Eight views improved. The upward view under the nearest pine now draws additional branches and the town view varied by under two milliseconds. This is one paired run on a shared CPU, so small differences may be noise. It cannot establish the frame rate or the 1% low on a phone.

## Repeat the comparison

Use the same [probe script](../tests/district_probe.gd) from 0.6.4 for both projects. Set PROBE to the absolute location of that script. Run from each repository root on a machine with Vulkan and a display. Use the same display and driver for both runs.

```sh
godot --headless --path game --import
XDG_DATA_HOME="$(mktemp -d)" AFZ_QUALITY=HIGH AFZ_SAMPLE_FRAMES=30 \
  godot --audio-driver Dummy --path game --fixed-fps 60 --resolution 896x504 --script "$PROBE"
```

The script waits for streaming and camera setup, samples the visible and shadow primitive counts, then allows six more frames to warm up. It measures 30 wall-clock intervals between completed draw submissions for each view. Fixed FPS sets the simulation delta. It does not turn these wall times into device measurements. Image readback occurs after timing when AFZ_REPORT is set.

## Test on Android

Select High, 60 FPS and Diagnostics. Leave manual rendering overrides on Preset and turn adaptive resolution off for the comparison. Drive on the highway, leave the forecourt for grass, walk under the pines and return to town. Repeat after 15 minutes. Record average FPS, 1% low, worst frame and the displayed resolution percentage. Repeat at 90 or 120 only after checking the reported display Hz in Advanced Graphics. Enabling adaptive resolution for a second run can help distinguish a pixel workload issue from other bottlenecks.
