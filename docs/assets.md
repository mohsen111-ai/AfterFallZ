# AfterFallZ asset register

## In the preview

| Source | Terms and credit | Integration |
|---|---|---|
| AfterFallZ original work | Project artwork, geometry, interface, procedural sky and synthesized sounds | Mercy Pass, Alder Creek, the surrounding district and menus |
| [Godot 4.6.3](https://github.com/godotengine/godot/tree/4.6.3-stable) | [MIT](https://github.com/godotengine/godot/blob/4.6.3-stable/LICENSE.txt) and bundled third-party notices | Engine, built-in font and Android template. Credits show engine copyrights and license texts. |
| [Anton Regular](https://github.com/google/fonts/tree/main/ofl/anton) | [SIL OFL 1.1](../game/fonts/Anton-OFL.txt), The Anton Project Authors | Unmodified title and location signage |
| [Barlow Condensed SemiBold](https://github.com/google/fonts/tree/main/ofl/barlowcondensed) | [SIL OFL 1.1](../game/fonts/BarlowCondensed-OFL.txt), The Barlow Project Authors | Unmodified UI type |

Both original font licenses accompany the font files in Git and the APK. Open Settings → Credits. The font SHA-256 digests are recorded for repeatability.

- Anton Regular `a4ba3a92350ebb031da0cb47630ac49eb265082ca1bc0450442f4a83ab947cab`
- Barlow Condensed SemiBold `7b619d14bc2327509a9ef32b0890f709626f7ecc9ff61191c2a4314c5499d2d9`

### District models in 0.2.0

The following static props are covered by [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). The pack licenses allow commercial use, adaptation and redistribution, including on GitHub. Credit is optional. Settings → Credits acknowledges Kenney. The original sites were inaccessible from the build environment. We used the free [archived packs at commit 406a8d7](https://github.com/eturner58/game-assets/tree/406a8d7d97e27901225791fd01359775dd13295a/kenney/3D%20assets) and checked the included license for each version. Each download matched its Git blob ID.

| Original pack | License in archived pack | Used in 0.2.0 |
|---|---|---|
| [Kenney Furniture Kit 2.1](https://kenney.nl/assets/furniture-kit) | [CC0](https://github.com/eturner58/game-assets/blob/406a8d7d97e27901225791fd01359775dd13295a/kenney/3D%20assets/Furniture%20Kit/License.txt) | 21 furniture and appliance models |
| [Kenney Nature Kit 2.1](https://kenney.nl/assets/nature-kit) | [CC0](https://github.com/eturner58/game-assets/blob/406a8d7d97e27901225791fd01359775dd13295a/kenney/3D%20assets/Nature%20Kit/License.txt) | 8 trees, bushes, rocks, logs and campsite models |
| [Kenney Food Kit 2.0](https://kenney.nl/assets/food-kit) | [CC0](https://github.com/eturner58/game-assets/blob/406a8d7d97e27901225791fd01359775dd13295a/kenney/3D%20assets/Food%20Kit/License.txt) | 3 food and drink props |
| [Kenney Survival Kit 2.0](https://kenney.nl/assets/survival-kit) | [CC0](https://github.com/eturner58/game-assets/blob/406a8d7d97e27901225791fd01359775dd13295a/kenney/3D%20assets/Survival%20Kit/License.txt) | 2 storage and barrel models |

[The bake script](../tools/bake_kenney.gd) lists the exact models. To reproduce the library, place the four named Kit folders in an isolated Godot 4.6.3 project. Retain the subfolders `Models/GLTF format` for Furniture and Nature and `Models/GLB format` for Food and Survival, including both `Textures/colormap.png` files. Import with `godot --headless --import` and run the bake script with `godot --headless --script /absolute/path/to/tools/bake_kenney.gd` there. The script bakes the child transforms and muted palette into vertex colors and centers the floor pivots. Copy the generated `kenney.res` to `game/art/`. The game batches static props into shared surfaces. No external textures, animations, scripts or plug-ins are needed at runtime.

The included mesh library has SHA-256 `6db726a391f52420c97d51151b9e3ee9a2795c09cbcc0589802f9315c811a265`.

### World additions in 0.2.1

The following files are integrated into the preview and covered by [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) unless marked CC BY. The source archives were checked against the licenses linked below. Downloaded files matched the Git blob IDs in the pinned trees. CC0 permits redistribution and modification without credit. The game also credits these contributors under Settings → Credits.

| Source | License record | In the game |
|---|---|---|
| [Quaternius](https://quaternius.com/) via the [model archive](https://github.com/beep2bleep/FreeAssetsByKenneyNLandQuaternius/tree/dea756baf3b3a4889d8c245e456a4791f961578a/FreeModels%20by%20Quaternius%5BPatreon%5D) | [CC0](https://github.com/beep2bleep/FreeAssetsByKenneyNLandQuaternius/blob/dea756baf3b3a4889d8c245e456a4791f961578a/FreeModels%20by%20Quaternius%5BPatreon%5D/License.txt) | Nine posed, scaled and recolored meshes in `game/art/valley.res` |
| [Kenney Impact Sounds 1.0](https://kenney.nl/assets/impact-sounds) | [CC0](https://github.com/eturner58/game-assets/blob/406a8d7d97e27901225791fd01359775dd13295a/kenney/Audio/Impact%20Sounds/License.txt) | Five each of the grass, concrete and wood footsteps |
| [Fantozzi's Footsteps](https://opengameart.org/content/fantozzis-footsteps-grasssand-stone) | [CC0 archive credits](https://github.com/petroulacl/fps-asset-kit/blob/a19b7458a593598211c95ec46ef4eb4b6d1f94d7/README.md) | Six stone and six sand recordings for asphalt and gravel |
| [lavenderdotpet public domain sounds](https://github.com/lavenderdotpet/CC0-Public-Domain-Sounds/tree/f2b6264f9ab89fabc266914c3654685d68c5a39b) | [CC0](https://github.com/lavenderdotpet/CC0-Public-Domain-Sounds/blob/f2b6264f9ab89fabc266914c3654685d68c5a39b/LICENSE) | Wet footsteps 01–03 from 100 CC0 SFX 2, water_flowing from 30 CC0 SFX Loops and loop_rain from 40 CC0 Water Splash Slime SFX |
| [Best Cardinal Bird](https://soundbible.com/1515-Best-Cardinal-Bird.html) by PsychoBird | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) | Daytime bird call, `bird.ogg` |
| [Crickets At Night](https://soundbible.com/365-Crickets-At-Night.html) by Mike Koenig | [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/) | Nighttime ambience, `night.ogg` |

Both CC BY recordings come from the [Cat5TV archive and license record](https://github.com/Cat5TV/tps_ambience/blob/4bac5f2e2f1a00fb5b34b216650893776e9358da/sounds/SoundLicenses.txt) as `cardinal.ogg` and `cricket.ogg`. Keep their titles, authors, links, license and edit disclosure in the game credits and in any redistribution of the sound files. All field audio was leveled, edited for playback and converted to 24 kHz mono. Continuous ambience has crossfaded loops. Footsteps are trimmed and filtered WAV files.

### Rebuilding the static scenes

Only the baked mesh library ships. Its SHA-256 is `1329daf29c0f2f6db102d9c6205132615cd832154fe3a01fc0b9602b6c3f0cf2`. The developer tools are optional. Normal Godot and Android builds need no Blender installation or external downloads for these models.

Use a separate, empty folder with a minimal Godot 4 project and a `models` subfolder. Copy only the following Blender files into `models` from the Quaternius archive.

- Animated Men Characters and Animated Women Characters (February 2019) supply Male_Casual, Male_LongSleeve and Female_Casual.
- Animal Pack Vol.2 (July 2017) and Animals Pack (October 2016) supply Wolf and Red Fox.
- Public Transport Pack (February 2017) and Basic Car Pack (January 2017) supply Ambulance, Bus, TrafficCone and BasicCar.

Run Blender 4.3.2 with `blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P /absolute/path/to/tools/pose_valley.py`. The script samples the final pose of each survivor's fall animation and exports static triangles. In the same staging directory, run `godot --headless --script /absolute/path/to/tools/bake_valley.gd` with Godot 4.6.3. Copy `valley.res` to `game/art/`. Keep the staging files outside the game project.

## Candidate library

The full shortlist follows. Except for the assets documented above, these remain candidates pending availability, license, price, commercial use, modification, redistribution and compatibility checks. Keep restricted originals out of Git and build artifacts. Verify the exact free edition before each import.

| Group | Preferred sources |
|---|---|
| People and animals | [Sidekick Starter](https://syntystore.com/products/sidekick-modular-characters-starter-pack), [Poly Molly](https://polymolly.dev/library), [Quaternius Animals](https://quaternius.com/packs/ultimateanimatedanimals.html) |
| Infected | [Denys Almaral](https://sketchfab.com/3d-models/polyart-zombies-with-animations-free-pack-d9bcfdd88f5348549bc947226af7c314), [Polyy](https://polyyai.itch.io/3d-zombies-pack), [255 Pixel Studios](https://assetstore.unity.com/packages/3d/characters/creatures/polygon-zombie-pack-81953) |
| Towns | [Quaternius Downtown](https://quaternius.com/packs/downtowncitymegakit.html), Kenney [Suburban](https://kenney.nl/assets/city-kit-suburban), [Commercial](https://kenney.nl/assets/city-kit-commercial), [Industrial](https://kenney.nl/assets/city-kit-industrial), [Roads](https://kenney.nl/assets/city-kit-roads) |
| Vehicles | [Conquer](https://sketchfab.com/3d-models/conquer-89-pickup-low-poly-model-6c48c94be8974dc7a5932f697c0ba68f), [Doutrive](https://sketchfab.com/3d-models/doutrive-78-low-poly-model-30700a84311c4bea9ef722f0773ce92a), [Bokaroo](https://sketchfab.com/3d-models/bokaroo-67-low-poly-model-22015d1863d6455aa31cfd738b972c50), [Shvan](https://sketchfab.com/3d-models/shvan-92-low-poly-model-09d718c9cf72401b8534d265a06a803f), [Daniel Zhabotinsky](https://sketchfab.com/DanielZhabotinsky), [AssetSmithy wrecks](https://assetsmithy.itch.io/12-free-low-poly-post-apocalyptic-vehicle-wrecks-road-props-unity-godot-sampler), [BePlay](https://beplay.itch.io/beplay-militarylandvehicles-jeep), [Poly Molly](https://polymolly.dev/pack/post-apocalyptic-wasteland) |
| Garage | [Amano007](https://amano007.itch.io/low-poly-garage-props-free-sample), Grab3D [V8](https://grab3d.com/models/vehicles/v8-engine/) and [Car Engine](https://grab3d.com/models/vehicles/car-engine/), [Kkyqr wheels](https://kkyqr.itch.io/car-wheels-tires-low-poly-3d-models), [Car materials](https://sketchfab.com/3d-models/low-poly-car-material-system-public-domain-e6f91667186448a2af1cdd24340cbd45) |
| Equipment | [Quaternius](https://quaternius.com/packs/ultimategun.html) |
| Nature | [Quaternius](https://quaternius.com/packs/ultimatenature.html), [Kenney](https://kenney.nl/assets/nature-kit) |
| Interiors | [Quaternius](https://quaternius.com/packs/ultimatehomeinterior.html), [Kenney](https://kenney.nl/assets/furniture-kit) |
| Construction | [Modular Survival Base](https://3dassets.dev/packs/modular-survival-base-builder), [Quin GS](https://quin-gs.itch.io/treehouse), [Kenney Survival](https://kenney.nl/assets/survival-kit) |
| Food and loot | [Kenney Food](https://kenney.nl/assets/food-kit), [Quaternius Survival](https://quaternius.com/packs/survival.html) |
| Abandoned sites and props | [ithappy](https://ithappystudios.com/free/apocalypse-free/) / [Fab](https://www.fab.com/listings/9bff6d51-efcf-4979-9d9d-210d684e67ab), [Low Poly Wasteland](https://heyheythere.itch.io/low-poly-wasteland), [Majadroid](https://majadroid.itch.io/3d-apocalyptic-building-city-cc0), [AssetSmithy](https://assetsmithy.itch.io/12-free-low-poly-post-apocalyptic-survival-props-3d-unity-godot-sampler), [Poly Molly](https://polymolly.dev/pack/military-outpost), [PtDesigns](https://ptdesigns.itch.io/abandoned-research-outpost), [KB Games](https://kb-gamesassets.itch.io/fbxgltf-modular-post-apocalyptic-barricade-prop-kit-8-free-assets) |
| Animation | Quaternius Universal [1](https://quaternius.com/packs/universalanimationlibrary.html) and [2](https://quaternius.com/packs/universalanimationlibrary2.html), [Mixamo](https://www.mixamo.com/), [Rokoko](https://www.rokoko.com/resources/download-263-rokoko-motion-capture-assets), [MoCap Central](https://www.mocapcentral.com/resources/monthly-freebie) only if still free, [WRAD](https://wriks.itch.io/wrad-arms) |
| Sound | [Sonniss](https://sonniss.com/gameaudiogdc/), [LESED](https://lesed.itch.io/horror-sound-library-1500-free-horror-sfx-pricing), [OpenGameArt](https://opengameart.org/content/zombies-sound-pack), [Threshold](https://dohsk.itch.io/threshold), [Soundza](https://soundza.com/packs/car-engine-gear-shift-and-hum-loops), [Synthforge](https://synthforge-sfx.itch.io/vehicles-engines-sfx-free), [Weather](https://heyheythere.itch.io/weather-nature-sfx-free), [Kenney Interface](https://kenney.nl/assets/interface-sounds) |
| Music | Scott Buckley [Shadows and Dust](https://www.scottbuckley.com.au/library/shadows-and-dust/) and [Incantation](https://www.scottbuckley.com.au/library/incantation/), [Soundscapes](https://swarajthegreat.itch.io/post-apocalyptic-soundscapes) |
| Surfaces and weather | [Poly Haven](https://polyhaven.com/textures), [GDQuest Sky](https://github.com/gdquest-demos/godot-4-stylized-sky) (MIT shader, exclude noncommercial art), Gennai [rain](https://gennai.itch.io/free-rain-vfx-godot-4) and [fog](https://gennai.itch.io/free-fog-vfx-godot-4), [Stylized Water Lite](https://tinylanterndev.itch.io/stylized-water) |
| VFX | [Antxxn](https://antxxnassets.itch.io/lowpoly-vfx-godot4-free), [PYROLUX Lite](https://gennai.itch.io/pyrolux-lite), Kenney [Smoke](https://kenney.nl/assets/smoke-particles) and [Particle Pack](https://kenney.nl/assets/particle-pack) |
| Icons | [Game Icons](https://game-icons.net/) (check each artist for CC BY 3.0 or CC0) |
