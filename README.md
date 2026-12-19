# AfterFallZ

AfterFallZ is a native, offline first-person Android survival RPG built with Godot 4.6.3, typed GDScript and the Mobile renderer. **0.6.5** adds a Balanced 60 setting and improves the chase camera and forest streaming across the existing 1 × 1 km district. The 36 buildings, eight camps, vehicles, quests and player-built homes remain in place.

[Download the 0.6.5 ARM64 preview](https://raw.githubusercontent.com/mohsen111-ai/AfterFallZ/downloads/AfterFallZ-0.6.5-arm64.apk) · [In-engine screenshots](docs/gallery.md) · [Asset register](docs/assets.md)

### Test the new build

Install over 0.6.4 to keep your save. Select **Settings → Advanced Graphics → Apply Balanced 60** once. Existing manual settings stay in place until you choose a profile. **HIGH / CUSTOM** means at least one graphics option overrides the preset.

With **Diagnostics** on, compare the same fast forest drive and town intersection after a few minutes of play. Watch the average FPS, 1% low and render scale. Repeat after 15 minutes to check for heat-related slowdowns. [Forest drive measurements and screenshots](docs/forest-performance.md)

### A route through the renovated district

Head north from the pumps. The first house on the right has stairs down to a cellar. Turn on the flashlight and check the wall by the barrels. Across the highway, Alder Flats has three floors. Find the tenant list by the sofa, climb to the radio room and walk out onto the balcony. The next staircase is on the opposite side of the building.

At the crossroads, turn west for the manor and print shop. The sunrooms have their own entrances. East of the crossing, check the freight garage and the ranger’s attic. Search drawers, desks and supply cases upstairs as well as downstairs. Each remodeled address has its own letter. A previous save keeps the same container IDs and already looted containers remain empty.

## Mercy Pass and Alder Creek

Start at the roadside stop on Highway 17. Follow the diamond to the three electrical boxes and tap the power icon at each one. Once the tower lights up, head north. Enter the red house on the left, look down at the blue supply cooler just inside the door and tap the magnifying glass. Take supplies and head toward the Alder Creek crossroads. You can also leave immediately and explore in any order.

**Last bus.** Read the sign on the boarded service shop. Head north to the red house and look at the wall map by the kitchen table. Follow the road to the cones and read the driver’s log. All three stops are optional.

From the bus, look for the suspended traffic signals. Turn left beneath the Willow Bridge sign to reach the river. The raised roof marks the market, the tower with the white cross marks the clinic and the clock marks the post office. The towers are exterior landmarks. All three shops use their original ground-floor entrances.

The **1 × 1 km** district has 36 enterable buildings, including six stripped houses, plus eight tent camps. Look for the crash site between the red house and Alder Creek. Read the driver’s log by the bus, follow the river west of town or look northeast for the Relay 6 antenna. Places appear on your map as you discover them. The flooded farmhouse, deserted camp and old relay have more notes and supplies. There are fallen survivors in town and some homes, and dead animals in the woods.

Walk through the shallows and swim automatically in the river channel or Lake Gray. The roads cross the river on four bridges. The service shop and relay bunker remain sealed. Look for the Conquer, Doutrive, Shvan and Bokaroo along the roads. The bus and ambulance remain scenery. Forty fallen survivors use sixteen pose and outfit combinations. Six home exteriors share the same ground-floor footprint. The boarded loft is inaccessible. Living survivors and larger hordes are planned.

### Claim a house

Gather two wood from the pile next to the Mercy Pass worktable. Enter the red house north of the station, step clear of the entrance and open **Backpack → Build → Claim**. You can claim one of 28 dry homes at a time. In a house marked with an orange X, clear its resident infected first. Lose a pursuit before claiming. The flooded farmhouse, shops, clinics and camps are excluded.

- **Shutter** opens the controls for the front door. You can also aim at the entrance from either side and tap interact. Step back before lowering the shutter.
- **Open house locker** lets you store up to 60 kg from anywhere inside. The locker is separate from existing loot. Empty it before tapping **Release house** twice on the shutter page. Releasing a house leaves its contents, chests and workstations in the world.
- **Pin home** sets a waypoint from elsewhere. The map also marks your house in gold and your foundations in green. Collapsing still returns you to Mercy Pass.

### Build a shelter

Look for flat grass south of the gas station on the same side of the highway as the pumps. Gather wood at trees and salvage a parked vehicle for scrap. Open **Backpack → Build**, choose a piece and walk or turn until the preview is green. Tap **Place** to spend the materials. Back cancels. Work makes noise.

| Piece | Cost | Placement |
|---|---|---|
| Foundation | 3 wood | A 3 × 3 m floor on dry ground away from roads and buildings |
| Wall or window wall | 2 wood | Aim at an edge of a foundation |
| Roll-up door | 2 wood and 1 scrap | Occupies one edge and starts closed |
| Fence | 1 wood | A low boundary along an edge |
| Roof | 2 wood | One tile above a foundation with a wall, window wall or door |

Stand near the center of a floor and face the edge to build on it. Look down to select a closer edge or the roof over your feet. Neighboring floors share a side. Try one foundation, two walls, a window wall, a door and a roof for **13 wood and 1 scrap**. Worktables and chests fit on foundations. Keep fires on open ground.

Aim directly at a piece and tap interact to manage it. Timber sides and shutters start at 100 strength. Two stone raise the maximum to 175. Two scrap add steel plates for 250. Alerted infected in contact can damage a barrier and break through at zero. Each wood repairs up to 75 strength. Step clear of a breach before repairing it. These are local encounters. Organized raids come later.

Dismantling takes two taps and returns one wood. Remove a roof before its last support. Clear all attached sides and supplies before removing a floor. This version supports one story and up to 192 modular pieces across the district, separate from the house claim and camps.

### Your first drive

Walk to the blue-green pickup at the Mercy Pass gas station. Aim at its side, tap the interaction button and choose **Drive**. The Conquer starts with six litres in a 20 L tank. You can leave before powering the tower. Once you inspect a vehicle the map shows a blue car at its last parked position.

| Action | Touch | Desktop |
|---|---|---|
| Inspect and enter | Aim at a vehicle, tap interact, then Drive | E, then E |
| Accelerate or reverse | Hold Gas or Rev | W or S |
| Steer | Hold the left or right arrow while moving | A or D |
| Brake | Hold Brake | Space |
| Look around | Drag outside the buttons | Move the mouse |
| Toggle headlights | Light | F |
| Get out | Brake to a stop, then tap Exit | Space, then E |

Use **Settings → Driving Layout** to move the driving buttons separately from the walking controls. Size, opacity and sensitivity apply to both. Set a map pin before driving for direction and distance. The chase camera follows turns and returns behind the vehicle after a swipe. The engine attracts nearby infected. A slow bump pushes them back, a moderate hit staggers them and a fast hit knocks them down for good. Driving through them keeps the car moving. Trees, large rocks, buildings and other vehicles remain solid. Hitting them at speed damages the vehicle. Brake and reverse to get clear. Avoid deep water and steep hills.

Steering tightens at low speeds and eases on the highway. The camera smooths changes in elevation and widens at speed. Ordinary tires retain 91% of the vehicle’s current top speed on open ground. The trail kit keeps its full fitted speed off road. Grip and speed blend over the shoulder. The tire loop continues with a quieter layer of loose grit. Engine pitch varies with model, throttle and gear.

| Model | Cargo | First local vehicle |
|---|---:|---|
| Conquer ’89 | 44 kg | Ready at Mercy Pass |
| Doutrive ’78 | 32 kg | Across the road with a broken battery |
| Bokaroo ’67 | 28 kg | Near the convoy with damaged tires |
| Shvan ’92 | 64 kg | In Alder Creek with an empty tank |

### Fuel, repairs and customization

- **Fuel.** On foot, collect a 5 L can at a red pump. Each pump replenishes after 24 in-game hours. Use the **+5 L** button with space for a full can. After all three power panels are active, a vehicle within 13 m of the pump island can refill directly with **Pump**.
- **Service.** Use **Salvage** to gather two scrap once a day per vehicle. Craft and equip a tool kit. Each repair costs one tool use and one scrap and restores up to 50 points. Check the engine, battery, wheels, transmission, radiator, tank and body. All seven must work. A weak radiator increases engine wear, a damaged tank wastes fuel and worn drivetrain parts reduce speed.
- **Parts.** Remove a part at 75% or higher to take a serviceable spare. Removing a tank requires it to be empty. Fit a spare to a vehicle with a missing component or one below 75%. Each operation uses a tool charge. Replacement parts install at 75% and replace the old part. Wheel condition represents the whole set.
- **Upgrades.** Tap the vehicle preview to rotate it. A roof rack adds 24 kg. A brush guard and armor reduce damage. The trail kit improves off-road handling and economy. A light bar adds range at the cost of battery life. A spare tire covers one flat. The screen shows scrap costs and speed penalties. Fitting or removing an upgrade uses one tool charge. Unload excess cargo before removing the rack.
- **Cargo.** Tap a backpack row to stow a stack and a cargo row to take it. Contents stay with that vehicle. Continue restores parked locations, mileage, fuel, condition and fitted accessories. A save made while driving returns you to the seat at rest.

Driving currently uses an exterior camera and a simplified model of steering, terrain contact and collisions. Cabin interiors, detailed suspension and assembling a vehicle from scratch in a player garage remain future work.

### Make your first camp

1. Find **WORKTABLE** outside the boarded service shop at Mercy Pass. Aim at the wood and stone piles beside it and use the interaction button. Each gives two pieces, enough for one fire.
2. Open **Backpack → Craft → Hand** and make a campfire kit. Tap its row under **Camp**. Move and turn until the preview is green. Tap **Place** to confirm or use Back to cancel. Fires need open ground outside. Entrances and the starting spot stay clear.
3. Wade into shallow water and tap **Collect**. Aim at your fire and use **Craft → Fire** to boil untreated water, brew herbal tea or cook bean stew. A fire burns for four in-game hours. Each piece of wood adds another four hours or relights a cold fire. Dismantling returns two stones.

Look for wood at tree trunks and logs, stone at rocks, greens at yellow flowers, cloth at sofas and scrap at parked vehicles. Gathering makes noise. These sources replenish after 24 in-game hours. Water can be collected repeatedly. Searched containers stay depleted.

### Equipment and storage

- **Carry weight** starts at 12 kg. Wear a trail pack to carry 22 kg. When taking a stack, anything that does not fit stays in the container. If an older save or a worn-out pack puts you over the limit, you keep every item. Use, drop or store supplies to make room.
- **Gear** shows durability. Make a tool kit by hand from two scrap and one wood, then tap its backpack row to equip it. It lasts 12 advanced worktable crafts. Jackets, vests and trail packs wear with incoming hits. Gloves wear with landed strikes. Equipping a spare replaces a worn item.
- **Quick slots** hold food, drinks or medical supplies. Tap a backpack icon, choose a slot, then tap the new HUD icon to use it. Tap its slot on the Gear page to clear it. An item icon also lets you drop one or the whole stack. Confirm the location as you would a campfire. You can return for it later.
- **Storage chests** cost four wood and two scrap at a worktable. Place one inside a house or outside. Open it, tap a backpack row to store a stack or a chest row to take it. Tap the backpack icon for an individual item to store just one. Each chest holds 48 kg. Empty it before packing it up. You can also make a portable worktable by hand.

### First encounters

Mercy Pass is safe. Head north toward the crashed bus for the first walker. Watch for a faster infected beyond the Alder Creek market. An amber arc shows the direction of a pursuit. When it turns red, step out of reach or face the infected and tap **SHOVE** to interrupt the attack. The shove takes 1.35 seconds to recharge and creates room to escape. An unprotected hit costs 12 health. A canvas jacket absorbs two damage and a padded vest absorbs four. Wearing both reduces a hit to six.

Crouching shortens sight and hearing range. Sprinting, splashes, opening a container, shoves and strikes can attract infected. Darkness reduces their sight range and a lit flashlight makes you easier to spot. Break sight behind a building or vehicle and move away quietly while they search. A nearby infected can draw others toward its call.

Aim at a surface within 16 metres and tap **LURE** to make a metallic clatter. The ring marks where the sound landed. Unaware infected investigate the sound. Those already chasing you keep coming. The action recharges in six seconds. The **SEARCHING** indicator means a nearby patrol is investigating something.

Tap **HIT** when facing an infected up close. Strikes check range, aim and cover at contact. A flash at the reticle confirms a hit. Work gloves last 18 landed hits. A fresh infected takes three hits with gloves or six bare-handed. Misses and shoves cause no wear. Tap **WEAR** in the backpack to replace a worn pair. The post office parcel bin is a good place to find a spare.

An orange X marks a building that was occupied during evacuation. The district has 15 street patrols, including three runners, plus 12 occupied buildings and eight woodland routes. Up to six nearby infected share a pool. Distant patrols idle and their animations update less often. Movement uses local obstacle avoidance and fixed doorways. Surviving patrols restart their routes after unloading or reloading. Injuries, defeated patrols and glove wear persist. Fallen models disappear when the pool releases them.

| Action | Touch | Desktop |
|---|---|---|
| Move or sprint | Drag the left stick to move, all the way to sprint | WASD, hold Shift |
| Look | Drag on the right | Mouse |
| Jump | Up arrow | Space |
| Toggle crouch | Crouching figure | C |
| Toggle flashlight | Flashlight icon | F |
| Read a note or sleep | Aim at a notice or bed, then tap the interaction button | E or left click |
| Strike | HIT | Right click |
| Distract a patrol | Aim at a surface and tap LURE | Q |
| Shove a nearby infected | Face it and tap SHOVE | E or left click |
| Use a nearby panel | Power button | E or left click |
| Search | Aim at a nearby crate, refrigerator, desk, cabinet or nightstand and tap the magnifying glass | E or left click |
| Open backpack and map | Backpack icon on the right | Tab, I or M |
| Manage supplies | Tap the icon to inspect, or the rest of the row to take or use | Click the icon or row |
| Gather or open a station | Aim at it and tap the interaction button | E or left click |
| Use quick slots | Tap the assigned item icon | 1 or 2 |
| Place or cancel | Tap PLACE or Android Back | E or left click, Escape to cancel |
| Mark a destination | Tap the map, then close the backpack. Tap the pin again to clear it | Click the map |
| Pause or resume | Pause icon or Android Back | Escape |

### Survival and saving

A full day lasts 48 minutes of active play, including about 16 minutes of night. New games start at 17:00. Clouds, rain, fog, daylight and ambient sound change over time. Rest at a dry bed after 18:00 or before 06:00 to wake at 06:30. Rest takes a little food and water. Powering the tower turns on nearby lights at night. Adjust Brightness in Settings.

At rest, hunger and thirst increase at 12% of the walking rate. Sprinting uses 155% of the walking rate. Sprinting and jumping have no stamina cost or cooldown. Crouching and wading slow movement. On a new run, ordinary furnished homes have a 34% chance to contain a single item. Marked buildings each hold one guaranteed item. Previously searched addresses keep their original loot rules when upgrading. The first home guarantees one bottle of water. The marked special caches have one item apiece. Look for red cases at clinics for a more reliable supply.

Food and water decline during play. An empty meter costs health. Eat beans or oat bars, drink water or juice, and use bandages to heal. A field dressing made from one cloth and two greens restores 20 health immediately, then 25 more over ten seconds. If you collapse, you wake at Mercy Pass with reduced vitals and keep your supplies. The backpack pauses time.

**Continue** restores the single local save. Progress is saved every 30 seconds of play, after changes to supplies, on restoring a panel, on pause and when leaving play. Pause → Save Game makes a manual save. New Game asks before replacing the current run. A backup can recover an interrupted write. Settings and touch layout persist separately. Earlier saves through 0.5.0 retain inventory, opened containers, vehicles, cargo, camps, progress and settings. Version 7 of the save format also records the house, locker, building layout, shutter positions, reinforcements and damage. The new terrain raises old positions above hills and moves a blocked spawn to a nearby opening. The new supply limits apply to fresh searches. Supplies in a backpack or a previously opened container keep their old quantities. Six stripped homes no longer have searchable furniture.

### Streaming

The road network and original station stay loaded. A compact 201 × 201 grid stores elevations in centimeters. Run `python3 tools/bake_relief.py` from the repository root to regenerate `game/world/relief.bin` after changes to the layout or elevation function. The district consists of 100 cells of 100 × 100 m. At most 25 cells of terrain, water, vegetation, buildings, furniture and their collision shapes are active at once. The fleet streams by current vehicle position. A driven vehicle stays active as it crosses cells. Player-built props, structures and dropped items load in a separate 3 × 3 neighborhood. Identical pieces in a 24 m block share one MultiMesh. Placing or removing a floor updates nearby grass clumps. Only the nearest burning fire within 12 m casts light. During travel, old cells retire one per frame and new cells load in stages. A tree changing detail level only moves its own instance and at most one other tree in its batch. Each frame handles terrain, buildings, grove collision, grove rendering or one of four grass patches. Loading a save completes the neighborhood immediately. A margin around grid lines prevents repeated loading when steering along a seam. Contents are seeded per address and run. The save stores the remaining stacks by location so a new visit cannot refill an emptied crate. Asphalt, concrete, gravel, grass, wooden floors and shallow water use 30 recorded footstep variations with no consecutive repeats on the same surface.

### Performance

Start with **Balanced 60** and **Diagnostics** on. The FPS limit sets a ceiling. The overlay reports the average FPS over roughly half a second, the 1% low and peak frame time over the last five seconds, and the current 3D render scale. The 1% low is the rate corresponding to the mean duration of the slowest 1% of frames. A 60 FPS frame takes about 16.7 ms. Pausing clears the history.

| Preset | 3D scale limit | Shadow distance | MSAA |
|---|---|---|---|
| Low | 65%, up to 640 px tall | Off | Off |
| Medium | 83%, up to 800 px tall | 26 m | Off |
| Balanced 60 | 100%, up to 900 px tall with adaptation | 26 m | Off |
| High at 30 FPS | 100%, up to 960 px tall | 40 m | 2× |
| High at 60 FPS | 100%, up to 900 px tall | 40 m | Off |
| High at 90 FPS | 100%, up to 864 px tall | 40 m | Off |
| High at 120 FPS | 100%, up to 800 px tall | 40 m | Off |

The UI stays at the screen resolution. Medium and High use one shadow map with a gradual distance fade to avoid the visible jump in detail near the camera.

**Settings → Frame limit** cycles through 30, 60, 90 and 120 FPS. The corresponding frame budgets are 33.33, 16.67, 11.11 and 8.33 ms. Android and the active display refresh mode can limit delivery below the selected cap. **Advanced Graphics** shows the reported refresh rate when available. It allows separate changes to 3D resolution, shadow distance, ground cover, draw distance, texture mip bias, MSAA and adaptive resolution. Selecting a preset clears overrides. Manual resolution and anti-aliasing choices take priority at any cap. FXAA is also available separately. Texture detail controls the sampled mip level. All levels share the same installed assets.

**Balanced 60** keeps full texture detail, sets normal ground cover and draw distance, uses near shadows, disables MSAA, and enables adaptive resolution. It replaces manual graphics overrides. You can edit each choice afterward.

Adaptive resolution is optional on other profiles. Heavy overload can trigger a reduction after 0.65 seconds and at least ten samples. Smaller sustained misses use a 2.5-second window. The lower bound is 640 pixels tall, clamped to 50–76% of the starting 3D height. Two healthy windows restore eight percentage points. The controller uses the lower of the frame limit and the refresh rate reported by Android at settings application time. A display operating at 60 Hz cannot present 90 distinct frames per second.

#### 0.6.5 forest drive

[See the repeatable drive and measurements](docs/forest-performance.md). The driving camera uses a lighter tier of close foliage. Branches fold aside between the camera and the car. Trunks retain their collision and the full meshes return on foot.

#### 0.6.4 workload check

We compared the same ten cloudy views at 896 × 504 with Godot 4.6.3 Mobile on software Vulkan. The lower resolution affects distance-based mesh selection, so compare only rows within this table.

| Version and preset | Visible primitives | Shadow primitives | Visible draws |
|---|---:|---:|---:|
| 0.6.2 High | 78,284 | 26,089 | 68.8 |
| 0.6.3 High | 54,661 | 24,703 | 70.4 |
| 0.6.3 Medium | 50,724 | 21,018 | 62.8 |
| 0.6.4 High | 51,329 | 16,930 | 62.0 |
| 0.6.4 Medium | 46,779 | 14,302 | 56.2 |

On High the ten views averaged 31% fewer shadow primitives, 6% fewer visible primitives and 12% fewer visible draws than 0.6.3. The close view directly under a tree used more visible triangles, rising from 14,957 to 19,258. These counts describe rendering work and cannot establish device FPS.

In one paired software Vulkan run, eight of ten views rendered faster. The mean of the ten median frame intervals fell from 72.38 to 62.20 ms. Looking straight up under a pine rose from 28.93 to 35.53 ms and the town view rose from 60.48 to 62.26 ms. These are wall times on llvmpipe with a stationary camera. They include driver scheduling and exclude streaming during travel. [See all ten measurements and reproduction steps](docs/forest-performance.md#064-performance-check).

On Long draw distance, trees use full branches within 28 m and switch back to the shared distant batch beyond 32 m. The transition margin limits repeated switching. The game updates the selection every two metres of travel. Shadow geometry uses 14 triangles per tree. Dry terrain cells simplify in the distance while retaining every boundary sample. Physics always uses the detailed terrain.

For the Infinix GT 30 Pro, compare a fixed route at 60, 90 and 120 FPS with adaptive resolution off. Record the average, 1% low, peak milliseconds and 3D scale through the forest, the town and the stairwell, then repeat after 15 minutes. Repeat one run at 75% resolution with MSAA off. A large gain points to GPU workload. If the frame time barely changes, check display mode, CPU work and streaming stalls. Phone performance and sustained 120 FPS remain unverified.

## Running and testing

Open `game/project.godot` in Godot 4.6.3 and press F5. For Linux command-line checks, put the standard editor on PATH as `godot`. Run `tools/test.sh` for headless integration tests in an isolated profile. The tests exercise spawning, simultaneous touch input, pause and resume, physical traversal of the route, interactions, layout editing, camera response, surface audio, performance diagnostics and preference reload. They also test real touch events for the backpack, persistence after reloading the scene, survival, backup recovery and streaming over the full district. The tests cover 500 loot seeds, save migration, obstructed spawns, sleep, weather, notes, wading and bridge decks. Run `tests/gallery.gd` the same way as the render probe below to regenerate the gallery in AFZ_REPORT. The grid sweep checks entrances, container keys, marked rewards and the clearance of both endpoints and the path of each patrol. The encounter tests cover touch strikes, distractions, group alerts, cover, glove wear, saving, migration and reuse of the six bodies.

The crafting tests cover full backpacks, partial transfers, equipment wear, healing, gathering from the district, station requirements, fire fuel, blocked placement, indoor storage, dropped items and loading an older save. Run `tests/camp_gallery.gd` using the same settings as the render probe with an empty, disposable profile and an existing AFZ_REPORT directory for the 0.4.0 screens.

The vehicle tests cover moving through infected in both directions, reversing from a wall, a tree and the lakeshore, climbing a hill, audio transitions, accessory alignment, driving all four models with simulated touch, part exchange, repairs, fuel consumption, upgrades, storage, collisions, terrain limits, bridge crossings, streaming, custom controls, pause and save migration. Use `tests/vehicle_gallery.gd` with the same isolated profile setup and `--fixed-fps 60` to reproduce the 0.5.0 screenshots.

The homestead tests exercise touch placement, collision, all 28 house entrances, support rules, breaches, repair, upgrades, the 192-piece limit, streaming and save recovery. A synthetic 8 × 8 site with repeated floor, wall and roof models has 192 collision bodies in three rendering groups. A varied base can need more groups. Run `tests/home_gallery.gd` with the same isolated setup as the vehicle gallery to capture a staged example.

For a repeatable geometry comparison, run `XDG_DATA_HOME="$(mktemp -d)" godot --path game --script "$PWD/tests/render_probe.gd"` with a graphical display after import. The probe samples nine camera views on High. Set AFZ_REPORT to an existing directory to save the corresponding images. Use the same viewport size and renderer across builds. The probe measures geometry and draw calls. Measure frame rate on the phone.

At 1280 × 720 on Godot 4.6.3 Mobile with software Vulkan, the nine views averaged the following counts. Smaller vegetation groups let the renderer skip more geometry at the cost of extra draw calls.

| Preview | Visible primitives | Shadow primitives | Visible draw calls |
|---|---:|---:|---:|
| 0.1.0 | 254,267 | 18,693 | 15.3 |
| 0.1.1 | 52,203 | 9,515 | 29.9 |
| 0.2.0 | 87,916 | 17,618 | 39.4 |
| 0.2.1 | 93,961 | 16,143 | 52.0 |
| 0.2.2 | 122,381 | 29,741 | 67.3 |

The measurements cover the nine original station views. In 0.2.2, using simplified tree shapes to cast shadows cut average shadow primitives from 61,647 to 29,741. The denser scenery still costs more to render than 0.2.1 and needs profiling on Android. Device checks should include rain, night lighting and moving between cells as well.

A separate test covers ten cloudy views near the first house, the forest, town and Highway 17. At 1280 × 720 on the same desktop Mobile renderer, the averages were as follows.

| Version | Visible primitives on both presets | Medium shadow primitives | High shadow primitives | Visible draw calls |
|---|---:|---:|---:|---:|
| 0.3.0 | 129,052 | 30,989 | 34,521 | 70.2 |
| 0.3.1 | 70,992 | 20,816 | 24,114 | 68.0 |
| 0.3.2 | 72,231 | 22,509 | 26,018 | 69.0 |
| 0.4.0 | 72,436 | 22,690 | 26,199 | 69.3 |
| 0.5.0 | 72,436 | 22,690 | 26,199 | 69.3 |
| 0.6.1 | 76,412 | 22,690 | 26,257 | 67.6 |
| 0.6.2 | 80,064 | 22,588 | 26,089 | 68.8 |

In 0.6.2 the ten views averaged 4.8% more visible primitives and 1.2 more visible calls than 0.6.1. Moving small plants and firewood to the nearby detail mesh kept the average shadow geometry slightly below 0.6.1. The pavement, building and vehicle materials share a mipmapped noise texture. The terrain also reads a 64 × 64 shade map per streamed cell. Geometry counts do not capture the cost of these shaders. Check the wet forecourt, steep woods and junction on a phone after sustained play.

Run `tests/district_probe.gd` in place of `tests/render_probe.gd` above with `AFZ_QUALITY=MEDIUM` or `AFZ_QUALITY=HIGH`. Use separate AFZ_REPORT directories to keep both sets of images. These counts measure rendering work in the original ten views on foot with parked vehicles, before placing a camp. The driving camera, moving wheels, headlights and upgrades need separate device profiling. Android frame rates still need a device test.

For the ARM64 preview APK, install matching Android export templates, OpenJDK 17 or later and Android SDK platform-tools and build-tools 36.0.0. Set JAVA_HOME and ANDROID_HOME, then run `tools/android.sh`. Use the Godot editor's Android paths if existing editor settings point elsewhere. The script verifies signing, alignment, package identity, architecture, offline permissions and notices. It tests the packaged Godot resources on the host before publishing `build/AfterFallZ.apk`. Device testing is still required.

### GitHub Actions and signing

The Android preview workflow runs manually from Actions when on the default branch, or on a pushed tag matching `preview-*`. Normal branch pushes spend no Actions minutes. Use the standard Linux runner within the account's included limits, with paid overages blocked. Download the one-day artifact and extract the APK before installing. No Play account is needed.

The preview uses its own package ID, `com.mohsen111ai.afterfallz.preview`. The export script creates or reuses a **development-only** PKCS12 at `$XDG_DATA_HOME/AfterFallZ-keys/preview.p12` (default data directory `~/.local/share`) or the path in AFZ_PREVIEW_KEY. Keep the file outside the repository. The preview uses a conventional test password. Never reuse this key for a public release.

Android updates require the same certificate. For repeatable CI preview signing, the repository owner can provision AFZ_PREVIEW_KEYSTORE as a GitHub Actions secret containing the base64 preview key. Without that secret, each hosted run generates a temporary key. Switching keys requires uninstalling the old preview and loses local preferences. Never send signing files in chat or commit them.

### 0.6.5 regression checks

All eight suites run against the source and the exported game resources. The new forest drive holds the accelerator across a forest streaming boundary. Additional checks exercise the Balanced 60 button, saved graphics labels, simulated slow frames, batch membership, cancellation and restoration of foliage after driving.

### 0.6.4 regression checks

The driving suite covers sustained throttle across the shoulder, gear continuity and layered tire sound. The terrain tests check the coarse grid area and shared borders, near and far tree counts and the full district sweep. The graphics tests cover 30, 60, 90 and 120 FPS settings, manual overrides and recovery after slow frames. The 0.6.4 build used seven suites.

For the driving capture use `tests/trail_view.gd` with a fresh profile, a 1440 × 720 viewport, `--fixed-fps 60` and an existing `AFZ_REPORT` directory. The script stages the pickup at highway speed, presses the accelerator via touch and checks third gear on rough ground.

### 0.6.3 regression checks

The district sweep validates all 100 cells, patrol paths and distinct letters at the 16 remodeled addresses. The renewal suite drives the player collision body up and down stairs, checks balcony and garage shelter, validates roofs, reloads a dropped pack upstairs and restores a cellar save. It also checks version 7 migration, frame limits, graphics overrides and adaptive resolution.

For screenshots run `tests/district_gallery.gd` with `AFZ_QUALITY=HIGH`, a 1280 × 720 viewport, `--fixed-fps 60` and an existing `AFZ_REPORT` directory. To capture selected views set `AFZ_ONLY=flats,manor,timber`. Use `tests/start_view.gd` to capture a new game with its touch controls.

### Phase 6 device checks

1. Choose Continue after upgrading from 0.5.0. Check vehicle positions, cargo, fuel, camp props and settings.
2. Claim the first red house. Store water, lower the shutter, save, reopen the app and check the door and locker. Raise the shutter and test Pin home from the highway.
3. Build two adjoining foundations. Try a duplicate wall, cancel a preview and attempt to close a door while standing in the opening. Confirm that rejected actions leave supplies intact.
4. Check the view through a window, footsteps, headroom and rain shelter. Reinforce a door. Check damage and repair after an encounter.
5. Drive away, return and compare diagnostics near the base with the empty clearing. Verify that the model, collision and stored supplies return together.
6. Compare the [crossroads and indoor lighting](docs/gallery.md) with the phone at dusk. Look for disappearing walls or overlapping signs. Check the front floor with the house shutter raised and lowered. Watch a patrol turn toward a noise and check that its clothes stay aligned while it moves.

### Earlier device checks

Compare both presets against the [wall and pine views](docs/gallery.md). Walk around both sides of the first house, check the walls from inside and look up from directly beneath a pine. Watch for gaps and abrupt changes in tree detail as you approach the forest.

1. Install on the Infinix GT 30 Pro and launch in airplane mode. Check landscape orientation, safe screen edges and audio.
2. Move, look and jump together. Drag the controls in Settings. Complete the three boxes, including walking around the closed service shop.
3. Enter a house, search a crate, mark a camp and exit the backpack. Switch apps while moving. Verify pause, fresh touch input on resume, Android Back and persisted settings after relaunch.
4. Check dry and wet steps, crouch, sprint, surface swimming and different interiors. Follow the road north and read the note. Check twilight, torch visibility, automatic lights after restoring power and sleeping at a dry bed.
5. Save and relaunch. Check the container, inventory, vitals and waypoint. Record diagnostics on the highway, in town and in the trees, including after 30 minutes. Sixty FPS is a target.
6. Compare walking and crouching near the convoy. Dodge, shove, check directional audio, and open the backpack during an attack. Check frame times during a pursuit at the crossroads.
7. Aim at a patch of road, tap LURE and watch the patrol investigate. Check that the clinic has an orange X next to the entrance. Test HIT and SHOVE while moving. Leave the area, save and reload to check that the defeated patrol stays gone and the glove count persists.

8. Make a campfire, collect water and boil it. Compare diagnostics with and without a lit camp at night. Check placement, cancellation and quick slots with a saved custom control layout.
9. Put supplies in a chest in the red house. Walk to Lake Gray, save, relaunch and return. Verify the contents, fuel and equipment durability.

10. Accelerate and steer with two fingers while orbiting with a third. Check pedal placement, reverse, braking and exits. Pause mid-turn and resume. Try each vehicle near the station and on a long drive across a bridge.
11. Compare night driving with and without the light bar. Record diagnostics during the drive, after crossing into town and after 30 minutes. Confirm cargo, parts, fuel and parked locations after closing and reopening the app.

## Project direction

The final world remains **8 × 8 km**. Later milestones expand survival, persistent interiors, looting and crafting and introduce upper floors, stairs, freestanding fences, watchtowers, building utilities, settlement defenses, vehicle assembly, living wildlife, more weather, additional infected and hordes, factions, companions, adult relationships, settlements, RPG progression, configurable Sandbox and a branching Story campaign with continued play. The [asset register](docs/assets.md) preserves the original candidates and documents what shipped. The development budget is $0.
