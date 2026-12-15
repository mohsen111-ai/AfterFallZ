# AfterFallZ

A native, offline first-person Android survival RPG in development. **0.1.1** is the Phase 1 controls preview, built with Godot 4.6.3, typed GDScript and the Mobile renderer.

## Mercy Pass

Start Game drops you on a short stretch of Highway 17. Follow the diamond to each of the three numbered electrical boxes. At close range tap the power icon. The lamps turn green and the tower beacon comes on when all three are connected. The fenced roadside stop is a movement course. The vehicles and buildings are scenery in this build.

| Action | Touch | Desktop |
|---|---|---|
| Move or sprint | Drag the left stick to move, all the way to sprint | WASD, hold Shift |
| Look | Drag on the right | Mouse |
| Jump | Up arrow | Space |
| Use a nearby panel | Power button | E or left click |
| Pause or resume | Pause icon or Android Back | Escape |

Settings includes graphics quality, a 30 or 60 FPS limit, look sensitivity, a separate vertical swipe multiplier, volume, control size, opacity and a draggable touch layout. Preferences persist locally. The course resets when you restart. Android interruptions pause play.

In 0.1.1 the camera smooths movement between physics ticks and responds directly to swipes. Try walking from the asphalt across the gravel shoulder onto grass, then onto the concrete by the pumps. Each surface has three original footstep sounds.

### Performance

Start with **Medium**, **60** and **Diagnostics** on. The FPS limit sets a ceiling. The overlay reports the average FPS over roughly half a second, the 1% low and peak frame time over the last five seconds, and the current 3D render scale. The 1% low is the rate corresponding to the mean duration of the slowest 1% of frames. A 60 FPS frame takes about 16.7 ms. Pausing clears the history.

| Preset | 3D scale limit | Shadow distance | MSAA |
|---|---|---|---|
| Low | 65%, up to 640 px tall | Off | Off |
| Medium | 83%, up to 800 px tall | 28 m | Off |
| High | 100%, up to 960 px tall | 39 m | 2× |

The UI stays at the screen resolution. Medium and High use one shadow map with a gradual distance fade to avoid the visible jump in detail near the camera.

## Running and testing

Open `game/project.godot` in Godot 4.6.3 and press F5. For Linux command-line checks, put the standard editor on PATH as `godot`. Run `tools/test.sh` for headless integration tests in an isolated profile. The tests exercise spawning, simultaneous touch input, pause and resume, physical traversal of the route, interactions, layout editing, camera response, surface audio, performance diagnostics and preference reload.

For a repeatable geometry comparison, run `godot --path game --script "$PWD/tests/render_probe.gd"` with a graphical display after import. The probe samples nine camera views on High. Set AFZ_REPORT to an existing directory to save the corresponding images. Use the same viewport size and renderer across builds. The probe measures geometry and draw calls. Measure frame rate on the phone.

At 1280 × 720 on Godot 4.6.3 Mobile with software Vulkan, the nine views averaged the following counts. Smaller vegetation groups let the renderer skip more geometry at the cost of extra draw calls.

| Preview | Visible primitives | Shadow primitives | Visible draw calls |
|---|---:|---:|---:|
| 0.1.0 | 254,267 | 18,693 | 15.3 |
| 0.1.1 | 52,203 | 9,515 | 29.9 |

For the ARM64 preview APK, install matching Android export templates, OpenJDK 17 or later and Android SDK platform-tools and build-tools 36.0.0. Set JAVA_HOME and ANDROID_HOME, then run `tools/android.sh`. Use the Godot editor's Android paths if existing editor settings point elsewhere. The script verifies signing, alignment, package identity, architecture, offline permissions and notices. It tests the packaged Godot resources on the host before publishing `build/AfterFallZ.apk`. Device testing is still required.

### GitHub Actions and signing

The Android preview workflow runs manually from Actions when on the default branch, or on a pushed tag matching `preview-*`. Normal branch pushes spend no Actions minutes. Use the standard Linux runner within the account's included limits, with paid overages blocked. Download the one-day artifact and extract the APK before installing. No Play account is needed.

The preview uses its own package ID, `com.mohsen111ai.afterfallz.preview`. The export script creates or reuses a **development-only** PKCS12 at `$XDG_DATA_HOME/AfterFallZ-keys/preview.p12` (default data directory `~/.local/share`) or the path in AFZ_PREVIEW_KEY. Keep the file outside the repository. The preview uses a conventional test password. Never reuse this key for a public release.

Android updates require the same certificate. For repeatable CI preview signing, the repository owner can provision AFZ_PREVIEW_KEYSTORE as a GitHub Actions secret containing the base64 preview key. Without that secret, each hosted run generates a temporary key. Switching keys requires uninstalling the old preview and loses local preferences. Never send signing files in chat or commit them.

### Device checks before accepting Phase 1

1. Install on the Infinix GT 30 Pro and launch in airplane mode. Check landscape orientation, safe screen edges and audio.
2. Move, look and jump together. Drag the controls in Settings. Complete the three boxes, including walking around the closed service shop.
3. Switch apps while moving. Verify pause, fresh touch input on resume, Android Back and persisted settings after relaunch.
4. Record diagnostics with each quality setting, repeat the route after 30 minutes, and note heat, frame drops or crashes. Sixty FPS is a target.

## Project direction

The next milestone is a streamed 1 × 1 km district within the final **8 × 8 km** world. The approved scope includes survival and looting, persistent interiors, modular building, vehicles, wildlife, dynamic weather, infected and hordes, factions, companions, adult relationships, settlements, RPG progression, configurable Sandbox and a branching Story campaign with continued play. These features remain future milestones. The [asset register](docs/assets.md) preserves the original candidates and documents what actually shipped. The development budget is $0.
