# AfterFallZ 0.6.1 · Last bus out of Mercy Pass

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
