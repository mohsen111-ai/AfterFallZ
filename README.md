# AfterFallZ

A native, offline first-person Android survival RPG in development. **0.2.0** is the Phase 2 district preview, built with Godot 4.6.3, typed GDScript and the Mobile renderer.

## Mercy Pass and Alder Creek

Start at the roadside stop on Highway 17. Follow the diamond to the three electrical boxes and tap the power icon at each one. Once the tower lights up, head north. Enter the red house on the left, look down at the taped supply crate just inside the door and tap the magnifying glass. Take supplies and head toward the Alder Creek crossroads. You can also leave immediately and explore in any order.

The **1 × 1 km** district has 36 furnished buildings with open entrances, including homes, clinics, markets and a post office. Eight tent camps have supply trunks. The original gas station service shop remains boarded up. Vehicles are scenery. The terrain is flat, buildings reuse layouts and the district has no infected, combat or NPCs yet.

| Action | Touch | Desktop |
|---|---|---|
| Move or sprint | Drag the left stick to move, all the way to sprint | WASD, hold Shift |
| Look | Drag on the right | Mouse |
| Jump | Up arrow | Space |
| Use a nearby panel | Power button | E or left click |
| Search | Aim at a nearby crate, refrigerator, desk, cabinet or nightstand and tap the magnifying glass | E or left click |
| Open backpack and map | Backpack icon on the right | Tab, I or M |
| Manage supplies | Tap a stack to take it or use one item from your bag | Click the row |
| Mark a destination | Tap the map, then close the backpack. Tap the pin again to clear it | Click the map |
| Pause or resume | Pause icon or Android Back | Escape |

### Survival and saving

Food and water decline during play. Sprinting drains both faster. An empty meter costs health. Eat beans or oat bars, drink water or juice, and use bandages to heal. Items stack without a weight limit in this preview. If you collapse, you wake at Mercy Pass with reduced vitals and keep your supplies. The backpack pauses time.

**Continue** restores the single local save. Progress is saved every 30 seconds of play, after changes to supplies, on restoring a panel, on pause and when leaving play. Pause → Save Game makes a manual save. New Game asks before replacing the current run. A backup can recover an interrupted write. Settings and touch layout persist separately. The earlier controls preview had no saved world.

### Streaming

The road network, flat ground and original station are shared. The district consists of 100 cells of 100 × 100 m. At most 25 cells of vegetation, buildings, furniture and their collision shapes are active at once. New cells load one per frame while walking. A margin around grid lines prevents repeated loading when steering along a seam. Contents are seeded per container and run. The save stores the remaining stacks by location so a new visit cannot refill an emptied crate. Asphalt, concrete, gravel, grass and wooden floors have distinct footstep sounds.

### Performance

Start with **Medium**, **60** and **Diagnostics** on. The FPS limit sets a ceiling. The overlay reports the average FPS over roughly half a second, the 1% low and peak frame time over the last five seconds, and the current 3D render scale. The 1% low is the rate corresponding to the mean duration of the slowest 1% of frames. A 60 FPS frame takes about 16.7 ms. Pausing clears the history.

| Preset | 3D scale limit | Shadow distance | MSAA |
|---|---|---|---|
| Low | 65%, up to 640 px tall | Off | Off |
| Medium | 83%, up to 800 px tall | 28 m | Off |
| High | 100%, up to 960 px tall | 39 m | 2× |

The UI stays at the screen resolution. Medium and High use one shadow map with a gradual distance fade to avoid the visible jump in detail near the camera.

## Running and testing

Open `game/project.godot` in Godot 4.6.3 and press F5. For Linux command-line checks, put the standard editor on PATH as `godot`. Run `tools/test.sh` for headless integration tests in an isolated profile. The tests exercise spawning, simultaneous touch input, pause and resume, physical traversal of the route, interactions, layout editing, camera response, surface audio, performance diagnostics and preference reload. They also test real touch events for the backpack, persistence after reloading the scene, survival, backup recovery and streaming over the full district. The grid sweep checks all building entrances by physics ray and checks that each location has distinct container keys.

For a repeatable geometry comparison, run `XDG_DATA_HOME="$(mktemp -d)" godot --path game --script "$PWD/tests/render_probe.gd"` with a graphical display after import. The probe samples nine camera views on High. Set AFZ_REPORT to an existing directory to save the corresponding images. Use the same viewport size and renderer across builds. The probe measures geometry and draw calls. Measure frame rate on the phone.

At 1280 × 720 on Godot 4.6.3 Mobile with software Vulkan, the nine views averaged the following counts. Smaller vegetation groups let the renderer skip more geometry at the cost of extra draw calls.

| Preview | Visible primitives | Shadow primitives | Visible draw calls |
|---|---:|---:|---:|
| 0.1.0 | 254,267 | 18,693 | 15.3 |
| 0.1.1 | 52,203 | 9,515 | 29.9 |
| 0.2.0 | 87,916 | 17,618 | 39.4 |

The district increases visible geometry and draw calls compared with the smaller 0.1.1 test course. These measurements cover the nine original station views. Frame rates for the district still require device testing.

For the ARM64 preview APK, install matching Android export templates, OpenJDK 17 or later and Android SDK platform-tools and build-tools 36.0.0. Set JAVA_HOME and ANDROID_HOME, then run `tools/android.sh`. Use the Godot editor's Android paths if existing editor settings point elsewhere. The script verifies signing, alignment, package identity, architecture, offline permissions and notices. It tests the packaged Godot resources on the host before publishing `build/AfterFallZ.apk`. Device testing is still required.

### GitHub Actions and signing

The Android preview workflow runs manually from Actions when on the default branch, or on a pushed tag matching `preview-*`. Normal branch pushes spend no Actions minutes. Use the standard Linux runner within the account's included limits, with paid overages blocked. Download the one-day artifact and extract the APK before installing. No Play account is needed.

The preview uses its own package ID, `com.mohsen111ai.afterfallz.preview`. The export script creates or reuses a **development-only** PKCS12 at `$XDG_DATA_HOME/AfterFallZ-keys/preview.p12` (default data directory `~/.local/share`) or the path in AFZ_PREVIEW_KEY. Keep the file outside the repository. The preview uses a conventional test password. Never reuse this key for a public release.

Android updates require the same certificate. For repeatable CI preview signing, the repository owner can provision AFZ_PREVIEW_KEYSTORE as a GitHub Actions secret containing the base64 preview key. Without that secret, each hosted run generates a temporary key. Switching keys requires uninstalling the old preview and loses local preferences. Never send signing files in chat or commit them.

### Phase 2 device checks

1. Install on the Infinix GT 30 Pro and launch in airplane mode. Check landscape orientation, safe screen edges and audio.
2. Move, look and jump together. Drag the controls in Settings. Complete the three boxes, including walking around the closed service shop.
3. Enter a house, search a crate, mark a camp and exit the backpack. Switch apps while moving. Verify pause, fresh touch input on resume, Android Back and persisted settings after relaunch.
4. Save and relaunch. Check the container, inventory, vitals and waypoint. Record diagnostics on the highway, in town and in the trees, including after 30 minutes. Sixty FPS is a target.

## Project direction

The final world remains **8 × 8 km**. Later milestones expand survival, persistent interiors and looting and introduce crafting, modular building, vehicles, wildlife, weather, infected and hordes, factions, companions, adult relationships, settlements, RPG progression, configurable Sandbox and a branching Story campaign with continued play. The [asset register](docs/assets.md) preserves the original candidates and documents what shipped. The development budget is $0.
