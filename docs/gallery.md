# AfterFallZ 0.6.5 · Driving through the trees

[Download the signed ARM64 preview](https://raw.githubusercontent.com/mohsen111-ai/AfterFallZ/downloads/AfterFallZ-0.6.5-arm64.apk) · [Verify the checksum](https://github.com/mohsen111-ai/AfterFallZ/blob/downloads/SHA256SUMS) · [Performance results](forest-performance.md)

These paired frames use the game resources extracted from each APK and the same [scripted drive](../tests/forest_drive.gd). Godot 4.6.3 Mobile ran at 1280 × 576 on software Vulkan with Android ETC2 textures decoded to RGBA. Both drives used the same 76% 3D scale and 4× MSAA. The pickup followed the same path in third gear.

| 0.6.4 | 0.6.5 |
| --- | --- |
| ![The camera enters the canopy](gallery/v64-drive-46.webp) | ![The pickup remains visible from the same position](gallery/v65-drive-46.webp) |
| ![The camera passes a trunk](gallery/v64-drive-61.webp) | ![The trunk and pickup remain in view](gallery/v65-drive-61.webp) |
| ![Driving down the slope](gallery/v64-drive-129.webp) | ![Driving down the same slope while new cells stream in](gallery/v65-drive-129.webp) |

Open **Settings → Advanced Graphics** and select **Apply Balanced 60**. These menu captures use the source project on the same desktop renderer. The display refresh rate is unavailable on the virtual display.

| Custom settings | Balanced 60 |
| --- | --- |
| ![Native and MSAA 4X warning](gallery/v65-overrides.webp) | ![Active Balanced 60 settings](gallery/v65-balanced.webp) |

# AfterFallZ 0.6.4 · Forest and driving

[Download the signed ARM64 preview](https://raw.githubusercontent.com/mohsen111-ai/AfterFallZ/downloads/AfterFallZ-0.6.4-arm64.apk) · [Verify the checksum](https://github.com/mohsen111-ai/AfterFallZ/blob/downloads/SHA256SUMS)

These frames use assets and scripts extracted from the 0.6.4 APK in Godot 4.6.3 Mobile on software Vulkan. The desktop driver decoded ETC2 textures to RGBA. High was set to 60 FPS. Phone frame rates and heat remain unmeasured.

The [driving check](../tests/trail_view.gd) stages the Conquer at road speed and holds the accelerator across the edge of the forecourt. The pickup is climbing the grassy slope in third gear at 65 km/h, 52 physics ticks into the test.

![Pickup on the slope east of Mercy Pass at 1440 × 720](gallery/v64-verge.webp)

The [district gallery](../tests/district_gallery.gd) captures the following locations at 1280 × 720 with the HUD hidden.

| Mercy Pass in 0.6.3 | Same viewpoint in 0.6.4 |
| --- | --- |
| ![Previous forest](gallery/v63-timber.webp) | ![Rebuilt forest](gallery/v64-timber.webp) |

![Fir branches from below](gallery/v64-pine.webp)

![Forest edge above the road](gallery/v64-trail.webp)

![Understory on the hill](gallery/v64-woods.webp)

![Approach to the pumps](gallery/v64-route.webp)

# AfterFallZ 0.6.3 · District renewal

[Download the signed ARM64 preview](https://raw.githubusercontent.com/mohsen111-ai/AfterFallZ/downloads/AfterFallZ-0.6.3-arm64.apk) · [Verify the checksum](https://github.com/mohsen111-ai/AfterFallZ/blob/downloads/SHA256SUMS)

The first view uses the exported game resources extracted from the APK. It shows a fresh game on Medium at 1440 × 720 with touch input emulated. The desktop Vulkan driver decoded the Android ETC2 maps to RGBA for display.

![Starting a new game with the touch controls](gallery/v63-start.webp)

The remaining 0.6.3 views use High at 1280 × 720 with the HUD hidden. The [capture script](../tests/district_gallery.gd) sets the camera, game clock, weather and power state. All views were captured in Godot 4.6.3 with the Mobile renderer on software Vulkan. Android performance still needs testing.

![The approach to Alder Creek along Highway 17](gallery/v63-road.webp)

## Alder Flats

The first flight opens onto the radio room and balcony. Cross the landing for the stairs to the bedrooms on the third floor.

![Three-storey brick walk-up](gallery/v63-flats.webp)
![Ground floor sitting room and letter](gallery/v63-flatroom.webp)
![The stairs up from the kitchen](gallery/v63-flight.webp)
![View from the balcony toward the clinic](gallery/v63-balcony.webp)

## West and east of the crossroads

The manor has two separate garden entrances. The print shop opposite has living quarters above the counter. East of town, the loading hall faces the ranger’s house.

![The abandoned manor and its sunrooms](gallery/v63-manor.webp)
![The print shop](gallery/v63-studio.webp)
![Ridge Freight and the loading bay](gallery/v63-freight.webp)
![The ranger’s house and open garage](gallery/v63-loft.webp)
![Attic bedroom below the ridge](gallery/v63-attic.webp)

## Off the main road

![Mixed woodland looking down to the valley](gallery/v63-timber.webp)
![A closer view under the pines](gallery/v63-pine.webp)
![Late light across Mill Pond](gallery/v63-pond.webp)
![The pump house cellar by flashlight](gallery/v63-cellar.webp)

## Weather and light

![Rain on the forecourt](gallery/v63-rain.webp)
![Powered station at night](gallery/v63-night.webp)
![The junction before sunrise](gallery/v63-dawn.webp)

## Advanced graphics

![Advanced controls with the High defaults](gallery/v63-graphics.webp)

---

# AfterFallZ 0.6.2 · Alder Creek

![View from the convoy to the clock tower, market and Willow Bridge turn](gallery/v62-crossing.webp)

The clock stopped during the evacuation. Across the road, the market has lost part of its awning. The clinic’s white cross is visible above the rooftops on the approach from Mercy Pass.

## Same camera, same hour

| 0.6.1 | 0.6.2 |
|---|---|
| ![Market and post office with matching shopfronts](gallery/v61-town-before.webp) | ![Raised market roof and clock tower](gallery/v62-town.webp) |
| ![Original patrol at the convoy](gallery/v61-walker-before.webp) | ![Road crew vest and facial details](gallery/v62-walker.webp) |
| ![Original kitchen](gallery/v61-kitchen-before.webp) | ![Sunlight across the floor in the red house](gallery/v62-kitchen.webp) |
| ![Original homes](gallery/v61-houses-before.webp) | ![New gable, dormers, planted yards and pavement](gallery/v62-houses.webp) |
| ![Forecourt with flat mountain silhouettes](gallery/v61-route-before.webp) | ![Ridgelines above the pumps](gallery/v62-route.webp) |

## Around the district

| Alder Market | Post office |
|---|---|
| ![Torn canvas over the boarded storefront](gallery/v62-market.webp) | ![A stopped clock above the colonnade](gallery/v62-post.webp) |
| ![Medical cross above the clinic](gallery/v62-clinic.webp) | ![Highway north from the station](gallery/v62-road.webp) |

## Near the convoy

![Infected searching near the bus](gallery/v62-scan4.webp)

Three clothing patterns share one animated model. The game varies fabric colors, hair and posture. The new head and shoulder movements layer over the existing animation clips.

Captured in Godot 4.6.3 on desktop using the Mobile renderer on High at 1280 × 720. The [capture script](../tests/art_direction.gd) hides the HUD, sets the hour and camera, and stages the infected. The left column uses the 0.6.1 source. For a repeat capture, set `AFZ_REPORT` to an existing output folder, use a fresh player profile and run `godot --path game --rendering-method mobile --resolution 1280x720 --fixed-fps 60 --script "$PWD/tests/art_direction.gd"`. See the [desktop rendering counts](../README.md) for both presets. Phone performance still needs measurement.

## AfterFallZ 0.6.1 · Last bus out of Mercy Pass

![Mercy Pass and Highway 17 in the evening](gallery/v61-pass.webp)

Start at the **Last Bus** sign on the service shop. Look for a second message on the wall map inside the red house. The trail ends at the cones behind the stranded bus.

## The same views before and after

| 0.6.0 | 0.6.1 |
|---|---|
| ![Original fuel pumps](gallery/v60-forecourt-before.webp) | ![Evacuation sign and luggage beside the pumps](gallery/v61-forecourt.webp) |
| ![Original pickup](gallery/v60-truck-before.webp) | ![Worn paint, weathered glass, grille and lamps](gallery/v61-truck.webp) |
| ![Original red house interior](gallery/v60-inside-before.webp) | ![Mara’s wall map, table and framed landscapes](gallery/v61-inside.webp) |
| ![Original road at night](gallery/v60-rain-before.webp) | ![Rain pools on Highway 17 after the lights come on](gallery/v61-rain.webp) |

## On the road

![Driving north to the convoy in the Conquer pickup](gallery/v61-drive.webp)

Infected react to the speed of a collision. A slow bump pushes one aside. A fast hit can knock one down without stopping the car. Trees and buildings still stop the vehicle.

![The bus, the handwritten log and abandoned luggage](gallery/v61-evac.webp)

Captured in Godot 4.6.3 using the Mobile renderer on desktop with High settings. The [comparison script](../tests/atmosphere.gd) stages the same camera positions and times with the HUD hidden at 1280 × 720. The [driving script](../tests/vehicle_gallery.gd) stages the pickup and controls at 1600 × 720. Use an empty profile, set `AFZ_REPORT` to an existing directory and run with `--fixed-fps 60`. Android performance remains unmeasured for this version.

## AfterFallZ 0.6.0 · Homesteads

![A three-tile timber shelter south of Mercy Pass with the shutter raised and a worktable inside](gallery/v60-entry.webp)

You can [claim a house](../README.md#claim-a-house) with two wood or [build a shelter](../README.md#build-a-shelter) on open ground. The shelter above uses three connected foundations with a fenced porch.

| Backpack → Build | Claimed house |
|---|---|
| ![Six construction plans and a house claim](gallery/v60-plans.webp) | ![The first house with its shutter lowered](gallery/v60-house.webp) |

| Preview a window wall | Finished shelter |
|---|---|
| ![Green placement preview and touch controls](gallery/v60-preview.webp) | ![Exterior with reinforced shutter, window and fence](gallery/v60-cabin.webp) |

| Repair and manage a door | Find the way back |
|---|---|
| ![Damaged steel shutter and repair control](gallery/v60-service.webp) | ![The Build page offers Pin home when outside](gallery/v60-route.webp) |

Captured in Godot 4.6.3 on desktop with the Mobile renderer, High settings and simulated touch controls. The [capture script](../tests/home_gallery.gd) stages the shelter, camera, time, supplies and damage. These screenshots show the game layout. Device performance still needs testing.

## AfterFallZ 0.5.0 · Vehicles

![Conquer pickup approaching Alder Creek on Highway 17](gallery/v50-drive.webp)

At Mercy Pass, walk to the blue-green pickup, tap the interaction button and choose **Drive**. Hold Gas and steer with the arrows. Swipe to look around. Brake to a stop before tapping Exit.

| Doutrive ’78 | Bokaroo ’67 with trail accessories |
|---|---|
| ![Doutrive passing the Mercy Pass service shop](gallery/v50-doutrive.webp) | ![Bokaroo with trail kit, roof storage and brush guard](gallery/v50-bokaroo.webp) |

| Inspect and repair | Salvage or replace parts |
|---|---|
| ![Vehicle condition and a rotating pickup preview](gallery/v50-service.webp) | ![Seven components with remove and fit buttons](gallery/v50-parts.webp) |

| Fit upgrades | Stow supplies |
|---|---|
| ![Pickup fitted with a roof rack, brush guard, light bar and armor](gallery/v50-upgrade.webp) | ![Supplies in the expanded 68 kg cargo space](gallery/v50-cargo.webp) |

| Shvan ’92 at night | Driving layout editor |
|---|---|
| ![Van headlights on the road to town](gallery/v50-lights.webp) | ![Independent controls for steering, pedals, lights and exit](gallery/v50-layout.webp) |

Captured on desktop in Godot 4.6.3 with the Mobile renderer, High settings and touch controls. The [capture script](../tests/vehicle_gallery.gd) stages the vehicles, speeds, inventory and time for comparison. See the [driving guide](../README.md#your-first-drive) for starting conditions and the [asset register](assets.md#022-district-additions) for Daniel Zhabotinsky’s CC BY 4.0 models and modifications.

## AfterFallZ 0.4.0 · Crafting and camp

![Campfire and storage chest at Lake Gray after dusk](gallery/v40-both.webp)

Start at the Mercy Pass service shop. The wood and stone beside the worktable are enough for your first campfire. Gather both piles, then open **Backpack → Craft → Hand**.

| Mercy Pass worktable | Bench recipes |
|---|---|
| ![Worktable between supplies outside the boarded service shop](gallery/v40-stop.webp) | ![Parts inventory, recipe costs and tool condition](gallery/v40-work.webp) |

| Equipment condition | Quick slots and dropping items |
|---|---|
| ![Jacket, vest, gloves, trail pack and tool kit durability](gallery/v40-gear.webp) | ![Inspecting a field dressing and assigning it to a quick slot](gallery/v40-inspect.webp) |

| Choosing a dry spot by the lake | Cooking and water purification |
|---|---|
| ![Green placement preview for a campfire on the shore](gallery/v40-preview.webp) | ![Boiling water, brewing tea and making stew at a lit campfire](gallery/v40-boil.webp) |

A chest holds 48 kg. Store supplies by tapping their rows on the left. Tap the right side to take them back.

![Open storage chest showing separate weight limits and paged contents](gallery/v40-store.webp)

Captured in Godot 4.6.3 on desktop with the Mobile renderer, High settings and touch controls. The [capture script](../tests/camp_gallery.gd) stages inventory, gear and stored items to show the menus. A new game starts with an empty backpack.

## AfterFallZ 0.3.2 · Combat and survival

Look for the orange X beside the clinic entrance. The driver's log at the bus explains what it means. Aim at the road and tap **LURE** to draw a patrol away, or close the distance and tap **HIT**.

| Alder Creek clinic | A distraction by the bus |
|---|---|
| ![Orange X on the clinic doorframe and a walker inside](gallery/v32-clinic.webp) | ![A ring marks the noise on the road while a nearby patrol searches](gallery/v32-lure.webp) |

| First-person strike | Spare work gloves |
|---|---|
| ![The glove reaches the walker and a hit marker flashes](gallery/v32-hit.webp) | ![The backpack shows a worn pair and a spare pair ready to wear](gallery/v32-gear.webp) |

Captured in Godot 4.6.3 on desktop with the Mobile renderer, High settings and touch controls. The backpack view uses a test inventory with all six item types.

## AfterFallZ 0.3.1 · Houses and pines

The side walls now extend from floor to roof around the windows. The lower pine branches meet the trunk when viewed from below. Each pair uses the same camera position and cloudy evening light in Godot 4.6.3 on desktop with the Mobile renderer and High settings.

| Before · 0.3.0 | After · 0.3.1 |
|---|---|
| ![Missing siding exposes the living room](gallery/v31-side-before.webp) | ![Complete side wall around the window](gallery/v31-side-after.webp) |
| ![Gaps behind the armchair](gallery/v31-inside-before.webp) | ![Continuous plaster behind the armchair](gallery/v31-inside-after.webp) |
| ![The pine trunk appears detached](gallery/v31-pine-before.webp) | ![The trunk meets the underside of the branches](gallery/v31-pine-after.webp) |

## AfterFallZ 0.3.0 · First encounters

The first walker approaches near the stalled convoy. The amber arc points toward the threat. A red arc signals an incoming attack. Face the walker and tap **SHOVE** or step away before its arms come down.

| Approaching the convoy | Time to shove |
|---|---|
| ![A walker approaches between the bus and the roadside houses](gallery/approach.webp) | ![The red warning and SHOVE control during the windup](gallery/shove.webp) |

Captured in Godot 4.6.3 on desktop with the Mobile renderer, High quality and touch controls visible. The [asset register](assets.md) lists the model, animation and audio sources.

## AfterFallZ 0.2.2 · Mercy Pass and Alder Creek

These in-game views were captured on desktop in Godot 4.6.3 with the Mobile renderer, Medium quality and the HUD hidden. Select an image to see it at full size.

## Along Highway 17

| Conquer ’89 at Mercy Pass | Doutrive ’78 on the shoulder |
|---|---|
| ![Blue pickup at the gas station](gallery/highway.webp) | ![Weathered red pickup along the highway](gallery/pickup.webp) |
| **Bokaroo ’67** | **Shvan ’92** |
| ![Yellow SUV in the road](gallery/convoy.webp) | ![White van outside the market](gallery/van.webp) |

The four parked vehicles are adapted from models by [Daniel Zhabotinsky](https://sketchfab.com/DanielZhabotinsky) under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). See the [asset register](assets.md) for original models, modifications and other credits.

## Around the neighborhood

| Hip roof and front porch | Boarded loft |
|---|---|
| ![Blue house with a low roof](gallery/slate.webp) | ![Tall blue house with boarded upper windows](gallery/loft.webp) |
| **Converted workshop** | **Bay window** |
| ![Red house with a sloping roof](gallery/workshop.webp) | ![Yellow bungalow with a projecting bay](gallery/bay.webp) |

## Inside the same house

| Daylight | Flashlight after dark |
|---|---|
| ![Daylight in the kitchen and living room](gallery/inside.webp) | ![The same room lit by flashlight](gallery/night.webp) |

## Beyond town

| Water tower overlook | Forest hillside |
|---|---|
| ![Town and water tower seen through the trees](gallery/woods.webp) | ![Tree-lined slope in evening light](gallery/hill.webp) |
| **Mill Pond** | **Lake Gray** |
| ![Ripples at the edge of the pond](gallery/bank.webp) | ![Looking across the lake toward the misty shore](gallery/lake.webp) |
