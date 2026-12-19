extends Node3D

const Drive = preload("res://motor/drive.gd")
const Garage = preload("res://motor/garage.gd")
const Service = preload("res://ui/service.gd")
const RoadHUD = preload("res://ui/road_hud.gd")
const Builder = preload("res://building/builder.gd")
const Home = preload("res://building/homestead.gd")
const Camp = preload("res://world/camp.gd")
const PassScene = preload("res://world/pass.gd")
const Walker = preload("res://player/walker.gd")
const Menu = preload("res://ui/menu.gd")
const FieldHUD = preload("res://ui/field_hud.gd")
const FieldAudio = preload("res://audio/field_audio.gd")
const Survivor = preload("res://player/survivor.gd")
const Pack = preload("res://ui/pack.gd")
const Relief = preload("res://world/relief.gd")
const Sites = preload("res://world/sites.gd")
const Actions = preload("res://player/actions.gd")
const Infected = preload("res://world/infected.gd")
const SETTINGS_PATH := "user://settings.cfg"

var drive := Drive.new()
var service := Service.new()
var road := RoadHUD.new()
var run := Survivor.new()
var builder := Builder.new()
var camp := Camp.new()
var pack := Pack.new()
var district := PassScene.new()
var walker := Walker.new()
var actions := Actions.new()
var infected := Infected.new()
var vista := Camera3D.new()
var menu := Menu.new()
var hud := FieldHUD.new()
var sound := FieldAudio.new()
var state := ""
const Graphics = preload("res://display.gd")
var graphics := Graphics.new()
var settings_from := "title"
var prefs := {
	"quality": "MEDIUM",
	"brightness": 1.0,
	"fps": 60,
	"resolution": "PRESET",
	"shadows": "PRESET",
	"foliage": "PRESET",
	"distance": "PRESET",
	"textures": "PRESET",
	"aa": "PRESET",
	"adaptive": false,
	"stats": false,
	"sensitivity": 1.0,
	"pitch_scale": .80,
	"volume": .8,
	"opacity": .75,
	"scale": 1.0,
	"layout": {},
	"driving_layout": {}
}

var _engine_noise := 0.0
var _autosave := 0.0
var _settle_legacy := false
var _focused := ""
var _notice_time := 0.0


func _ready() -> void:
	get_tree().quit_on_go_back = false
	_load_settings()
	add_child(district)
	add_child(builder)
	builder.floors_changed.connect(district.landscape.update_plots)
	add_child(camp)
	camp.reset(run)
	builder.reset(run)
	add_child(walker)
	add_child(drive)
	add_child(infected)
	drive.contact.connect(infected.vehicle_contact)
	walker.camera.add_child(actions)
	actions.notice.connect(_notify)
	hud.actions = actions
	infected.run = run
	add_child(vista)
	vista.fov = 56
	vista.position = Vector3(-2.95, 1.95, 17.85)
	vista.look_at(Vector3(.9, 4.4, -6.5))
	menu.can_resume = run.restore()
	hud.run = run
	hud.walker = walker
	hud.infected = infected
	hud.prefs = prefs
	add_child(hud)
	road.prefs = prefs
	road.drive = drive
	add_child(road)
	add_child(service)
	road.command.connect(_motoring)
	service.command.connect(_motoring)
	service.changed.connect(_service_changed)
	add_child(menu)
	add_child(pack)
	pack.closed.connect(_back)
	pack.changed.connect(_pack_changed)
	pack.placing.connect(_preview)
	pack.construction.connect(_construct)
	add_child(sound)
	walker.step.connect(_footstep)
	walker.splash.connect(_splash)
	get_window().size_changed.connect(_render_scale)
	menu.command.connect(_command)
	menu.changed.connect(_change)
	hud.action.connect(_command)
	_apply_settings()
	_show("title")


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return
	for key in prefs:
		var value: Variant = config.get_value("game", key, prefs[key])
		if typeof(value) == typeof(prefs[key]):
			prefs[key] = value
	if prefs.quality not in ["LOW", "MEDIUM", "HIGH"]:
		prefs.quality = "MEDIUM"
	for key in Graphics.CONTROLS:
		if prefs[key] not in Graphics.CONTROLS[key]:
			prefs[key] = Graphics.CONTROLS[key][0]
	if prefs.fps not in Graphics.FPS:
		prefs.fps = 60
	prefs.sensitivity = clampf(prefs.sensitivity, .3, 2.5)
	prefs.pitch_scale = clampf(prefs.pitch_scale, .4, 1.4)
	prefs.scale = clampf(prefs.scale, .75, 1.35)
	prefs.brightness = clampf(prefs.brightness, .75, 1.5)
	prefs.volume = clampf(prefs.volume, 0, 1)
	prefs.opacity = clampf(prefs.opacity, .3, 1)
	for layout in [prefs.layout, prefs.driving_layout]:
		for key in layout.keys():
			if not layout[key] is Vector2 or not layout[key].is_finite():
				layout.erase(key)


func _save_settings() -> void:
	var config := ConfigFile.new()
	for key in prefs:
		config.set_value("game", key, prefs[key])
	if config.save(SETTINGS_PATH) != OK:
		push_warning("Settings could not be saved")


func _footstep(foot: Vector3) -> void:
	infected.noise(foot, 2.5 if walker.crouched else (18.0 if walker.running else 8.0))
	var wet := Relief.water_depth(foot) > .025
	var terrain := &"wood" if builder.floor_at(foot) else PassScene.Atlas.surface_at(foot)
	sound.step(&"water" if wet else terrain, walker.crouched)


func _splash(strong: bool) -> void:
	sound.splash(strong)
	infected.noise(walker.position, 14.0 if strong else 9.0)


func _change(key: String, value: Variant) -> void:
	prefs[key] = value
	if key == "quality":
		for control in Graphics.CONTROLS:
			if control != "adaptive":
				prefs[control] = "PRESET"
	_apply_settings()


func _apply_settings() -> void:
	district.weather.refresh(run.hours, prefs.brightness, hud.completed == 3)
	walker.sensitivity = prefs.sensitivity
	walker.pitch_scale = prefs.pitch_scale
	Engine.max_fps = prefs.fps
	AudioServer.set_bus_volume_linear(0, prefs.volume)
	var shadows := Graphics.tier(prefs, "shadows")
	district.sunlight.shadow_enabled = shadows > 0
	district.sunlight.directional_shadow_max_distance = 26 if shadows == 1 else 40
	walker.torch.shadow_enabled = shadows == 2
	var aa: String = prefs.aa
	if aa == "PRESET":
		# Reserve multisampling for the 30 Hz quality target. FXAA and
		# multisampling remain available as independent overrides.
		aa = "MSAA 2X" if prefs.quality == "HIGH" and prefs.fps == 30 else "OFF"
	var viewport := get_viewport()
	viewport.msaa_3d = {
		"MSAA 2X": Viewport.MSAA_2X, "MSAA 4X": Viewport.MSAA_4X
	}.get(aa, Viewport.MSAA_DISABLED)
	viewport.screen_space_aa = (
		Viewport.SCREEN_SPACE_AA_FXAA if aa == "FXAA" else Viewport.SCREEN_SPACE_AA_DISABLED
	)
	# Keep the same close meshes, spend fewer vertices on subpixel details.
	viewport.mesh_lod_threshold = 1.6 if prefs.quality == "HIGH" else 1.9
	get_viewport().use_occlusion_culling = true
	var bias: float = [1.35, .53, 0.][Graphics.tier(prefs, "textures")]
	Relief.surfaces("mip_bias", bias)
	district.landscape.foliage.set_shader_parameter("mip_bias", bias * .62)
	var distance := Graphics.tier(prefs, "distance")
	district.weather.view_range = [118., 148., 174.][distance]
	district.landscape.detail(Graphics.tier(prefs, "foliage"), distance)
	var refresh := roundi(DisplayServer.screen_get_refresh_rate()) if OS.has_feature("android") else 0
	graphics.reset(_base_scale() * get_window().size.y, refresh)
	_render_scale()


# Bound fill cost on high-density panels. Only the 3D buffer is scaled.
static func scale_for(quality: String, height: int, fps := 60) -> float:
	var level := ["LOW", "MEDIUM", "HIGH"].find(quality)
	var cap: float = [640, 800, 960][level]
	if quality == "HIGH":
		cap = {30: 960., 60: 900., 90: 864., 120: 800.}.get(fps, 900.)
	return clampf(cap / maxi(1, height), .25, [.65, .83, 1.0][level])


func _base_scale() -> float:
	if prefs.resolution != "PRESET":
		return [.6, .75, .9, 1.][Graphics.tier(prefs, "resolution")]
	return scale_for(prefs.quality, get_window().size.y, prefs.fps)


func _render_scale() -> void:
	get_viewport().scaling_3d_scale = maxf(.25, _base_scale() * graphics.factor)


func _show(next: String) -> void:
	if next == "pause" and state == "play":
		_save_run()
	if next != "play":
		camp.cancel()
		builder.cancel()
		hud.placing = false
	if next != "pack":
		pack.hide()
	if next != "service":
		service.dismiss()
	state = next
	var driving := run.garage.driver >= 0
	road.reset()
	road.editing = state == "driving_layout"
	road.visible = road.editing or (state == "play" and driving)
	if not driving:
		district.landscape.chase(Vector3.ZERO)
	drive.audio(state == "play" and driving)
	infected.pause_audio(state != "play")
	actions.pause_audio(state != "play")
	sound.pause_encounters(state != "play")
	hud.clear_input()
	walker.set_physics_process(state == "play" and not driving)
	walker.set_process(state == "play" and not driving)
	hud.editing = state == "layout"
	hud.visible = state == "layout" or (state == "play" and not driving)
	menu.open(state, prefs)
	if state == "title":
		drive.lamp.hide()
		infected.reset()
		actions.reset()
		walker.torch.visible = false
		district.weather.clear_precipitation()
		district.landscape.follow(vista.position, true)
		vista.make_current()
	elif state == "play":
		if driving:
			drive.camera.make_current()
		else:
			walker.camera.make_current()
	if not OS.has_feature("mobile"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_CAPTURED if state == "play" else Input.MOUSE_MODE_VISIBLE
		)


func _snapshot() -> void:
	run.position = walker.global_position
	run.angles = Vector2(walker.rotation.y, walker.camera.rotation.x)
	run.panels = hud.completed
	run.crouched = walker.crouched
	run.flashlight = walker.torch.visible


func _save_run() -> bool:
	_snapshot()
	_autosave = 0.0
	var saved := run.save()
	if saved:
		menu.can_resume = true
	else:
		_notify("Could not save progress")
	return saved


func _begin(resume: bool) -> void:
	var candidate := Survivor.new()
	if resume and not candidate.restore():
		menu.can_resume = false
		_show("title")
		return
	Relief.tick_water(0, true)
	infected.reset()
	run = candidate
	road.run = run
	walker.collision_layer = 1
	camp.reset(run)
	builder.reset(run)
	actions.reset()
	infected.run = run
	_settle_legacy = run.needs_settle
	hud.run = run
	walker.reset()
	if resume:
		walker.position = run.position
		var xz := Vector2(run.position.x, run.position.z)
		var land_y := Relief.height(xz)
		# Older flat-world saves can now be below a hill. Keep the same X/Z.
		if walker.position.y < land_y and not PassScene.Atlas.in_cellar(walker.position):
			walker.position.y = land_y + .03
		walker.torch.visible = run.flashlight
		walker.set_crouch(run.crouched)
		walker.rotation.y = run.angles.x
		walker.camera.rotation = Vector3(run.angles.y, run.angles.x, 0)
	var fleet := district.landscape.fleet
	fleet.reset(run.garage, walker.position)
	drive.reset(fleet)
	if run.garage.driver >= 0:
		_settle_legacy = false
		drive.enter(run.garage.driver, walker)
	district.landscape.follow(walker.position, true)
	camp.sync(walker.position)
	builder.sync(walker.position)
	hud.completed = run.panels
	district.update_lights(run.panels)
	district.weather.refresh(run.hours, prefs.brightness, run.panels == 3)
	_focused = ""
	hud.notice = ""
	_notice_time = 0
	_show("play")
	_update_goal()
	if not resume:
		_save_run()


func _command(action: String) -> void:
	match action:
		"start", "continue":
			_begin(action == "continue")
		"resume":
			_show("play")
		"graphics":
			_show("graphics")
		"balanced_60":
			prefs.merge(Graphics.BALANCED, true)
			_apply_settings()
			_save_settings()
			menu.open("graphics", prefs)
		"settings":
			settings_from = state
			_show("settings")
		"done", "back":
			_back()
		"flashlight":
			if state == "play":
				walker.torch.visible = not walker.torch.visible
				hud.queue_redraw()
		"crouch":
			if state == "play":
				walker.set_crouch(not walker.crouched)
				hud.queue_redraw()
		"strike":
			if state == "play" and not walker.swimming:
				actions.strike(run.gloves > 0)
		"lure":
			if state == "play" and not walker.swimming:
				actions.distract()
		"quick1", "quick2":
			if state == "play":
				var item: String = run.quick[0 if action == "quick1" else 1]
				if run.use(item):
					_notify(Survivor.ITEMS[item][0] + " used")
					_save_run()
				else:
					_notify("No supplies or already full")
		"use":
			if state == "play":
				_use_focus()
		"pack":
			if state == "play":
				_open_pack("")
		"save":
			if _save_run():
				_notify("Game saved")
			_show("play")
		"title":
			if state == "pause" and not _save_run():
				_show("play")
				return
			_show("title")
		"pause", "layout", "driving_layout", "credits", "confirm":
			_show(action)


func _service_changed(appearance: bool) -> void:
	if appearance:
		district.landscape.fleet.refresh(service.id)
	_save_run()


func _motoring(action: String) -> void:
	if action == "pause":
		_show("pause")
	elif action == "back":
		_back()
	elif action == "lights":
		run.garage.lights = not run.garage.lights
	elif action == "cargo":
		var key := Garage.cargo_key(service.id)
		if not run.opened.has(key):
			run.opened[key] = {}
		_open_pack(key)
	elif action == "drive" and state == "service" and run.garage.fault(service.id).is_empty():
		actions.reset()
		_focused = ""
		drive.enter(service.id, walker)
		_show("play")
		_save_run()
	elif action == "exit" and run.garage.driver >= 0:
		var message := drive.leave(walker)
		if message != "":
			road.notify(message)
		else:
			_show("play")
			_save_run()


func _use_focus() -> void:
	if infected.target:
		if actions.recovery <= 0:
			infected.shove(walker.position)
		hud.queue_redraw()
	elif builder.selection != "":
		var kind := builder.selection
		if builder.confirm(walker):
			hud.placing = false
			_focused = ""
			infected.noise(walker.position, 12)
			_notify(Home.NAMES[kind] + " built")
			_save_run()
	elif run.base.parts.has(_focused):
		_open_pack(_focused)
	elif camp.item != "":
		if camp.confirm(walker) != "":
			hud.placing = false
			_focused = ""
			_notify("Placed")
			_save_run()
	elif _focused.begins_with("vehicle/"):
		_snapshot()
		_show("service")
		service.open(run, _focused.get_slice("/", 1).to_int())
	elif _focused.begins_with("pump"):
		_notify(run.gather(_focused, "fuel", 1))
		_save_run()
	elif _focused.begins_with("g"):
		var item := _focused.get_slice("/", 1)
		if item in Camp.YIELDS:
			var before: int = run.bag.get(item, 0)
			_notify(run.gather(_focused, item, Camp.YIELDS[item]))
			if run.bag.get(item, 0) > before:
				infected.noise(walker.position, 6 if walker.crouched else 11)
				_save_run()
	elif run.station(_focused) != "Hand" or run.camps.has(_focused):
		_open_pack(_focused)
	elif _focused.begins_with("rest/"):
		if infected.unsafe_to_rest:
			_notify("Lose the infected before resting")
		elif Relief.flooded(walker.position):
			_notify("The bed is soaked")
		elif run.sleep():
			walker.torch.visible = false
			district.weather.refresh(run.hours, prefs.brightness, hud.completed == 3)
			_notify("You wake at 06:30")
			_save_run()
		else:
			_notify("Rest after 18:00")
	elif _focused.ends_with("/Read note"):
		run.discovered[_focused] = true
		_open_pack(_focused)
	elif _focused != "":
		if not run.opened.has(_focused):
			infected.noise(walker.position, 4 if walker.crouched else 10)
		run.search(_focused)
		_open_pack(_focused)
	else:
		_use_panel()


func _construct(action: String) -> void:
	var error := ""
	var result := ""
	var id := pack.selected
	match action:
		"route":
			var home := Home.center(run.base.home)
			run.marker = Vector2(home.x, home.z)
			result = "Home marked"
		"locker":
			if run.base.home >= 0 and Home.inside(run.position) == run.base.home:
				_open_pack(Home.STOCK)
			return
		"claim":
			error = builder.claim(infected.unsafe_to_rest)
			result = "House claimed   /   Shutter raised"
		"toggle", "repair", "upgrade", "remove":
			error = builder.manage(id, action)
			if error == "":
				if action == "remove":
					result = "House released" if id == Home.GATE else "Recovered 1 wood"
				elif action == "toggle":
					result = "Shutter raised" if run.base.parts[id].opened else "Shutter closed"
				else:
					result = "Repaired" if action == "repair" else "Reinforced"
		_:
			if not Home.can_pay(run, action):
				pack.message = "Gather the materials shown on the plan"
				return
			_back()
			builder.begin(action)
			builder.aim(walker)
			hud.placing = true
			hud.notice = ""
			_update_goal()
			return
	if error != "":
		pack.message = error
		return
	if action in ["upgrade", "repair", "remove", "claim"]:
		infected.noise(walker.position, 12)
	_back()
	_notify(result)


func _pack_changed() -> void:
	camp.sync(walker.position, true)
	_save_run()


func _preview(item: String, amount: int) -> void:
	_back()
	camp.begin(item, amount)
	camp.aim(walker)
	hud.placing = true
	hud.notice = ""
	_update_goal()


func _open_pack(key: String) -> void:
	_snapshot()
	_show("pack")
	pack.threatened = infected.unsafe_to_rest
	pack.open(run, key)


func _notify(message: String) -> void:
	if road.visible and not road.editing:
		road.notify(message)
	hud.notice = message
	_notice_time = 2.75
	hud.queue_redraw()


func _process(delta: float) -> void:
	if state != "play":
		return
	if prefs.adaptive and graphics.sample(Time.get_ticks_usec(), prefs.fps):
		_render_scale()
	if road.visible:
		district.landscape.chase(walker.position + Vector3.UP - drive.camera.global_position)
	district.landscape.follow(walker.position)
	camp.sync(walker.position)
	builder.sync(walker.position)
	camp.flicker(walker.position, delta)
	Relief.tick_water(delta)
	_autosave += delta
	if _autosave >= 30:
		_save_run()
	if _notice_time > 0:
		_notice_time -= delta
		if _notice_time <= 0:
			hud.notice = ""
			hud.queue_redraw()
	var speed := Vector2(walker.velocity.x, walker.velocity.z).length()
	var flat := Vector2(walker.position.x, walker.position.z)
	var weather := district.weather
	var inside := (
		PassScene.Atlas.sheltered(walker.position) or builder.floor_at(walker.position, true)
	)
	weather.tick(
		delta,
		run.hours,
		drive.camera.global_position if road.visible else walker.camera.global_position,
		inside,
		prefs.brightness,
		hud.completed == 3,
		run.base.parts.get(Home.GATE, {})
	)
	sound.environment(
		delta, weather.daylight, weather.rain, 1 - smoothstep(1, 31, Relief.shore(flat)), inside
	)
	hud.conditions = weather.forecast
	_discover(flat)
	if road.visible and prefs.stats:
		hud._measure(Time.get_ticks_usec())
		road.stats = hud._stats
	if run.advance(delta, walker.running, speed > .35):
		if road.visible:
			var id := run.garage.driver
			run.garage.driver = -1
			run.garage.lights = false
			walker.collision_layer = 1
			district.landscape.fleet.refresh(id)
			drive.reset(district.landscape.fleet)
			_show("play")
		walker.reset()
		infected.reset()
		actions.reset()
		district.landscape.follow(walker.position, true)
		# A parked vehicle may occupy the original spawn.
		walker.settle_legacy_position()
		camp.cancel()
		builder.cancel()
		hud.placing = false
		run.healing = 0
		run.vitals = Vector3(50, 36, 34)
		_notify("You collapsed and woke at Mercy Pass")
		_save_run()
	_update_goal()


func _discover(flat: Vector2) -> void:
	for names in [PassScene.Atlas.NAMES, Sites.ENTRIES]:
		for label in names:
			if run.discovered.has(label):
				continue
			var reach := 25.0
			if label == "Lake Gray":
				reach = 70
			if label == "South pool":
				reach = 34
			if flat.distance_squared_to(names[label]) < reach * reach:
				run.discovered[label] = true
				if label == "Last convoy":
					_notify("Last convoy    /    Crouch and aim LURE at the road")
				elif label != "Mercy Pass":
					_notify("Discovered    /    " + label)
				break


func _update_goal() -> void:
	var heading := "MERCY PASS    /    %d OF 3" % hud.completed
	var objective := "Restore tower power"
	var goal := Vector3.INF
	var prompt := ""
	if _focused != "":
		var empty: bool = run.opened.has(_focused) and run.opened[_focused].is_empty()
		prompt = ("EMPTY" if empty else "SEARCH") + "    /    " + _focused.get_slice("/", 1)
		if _focused.begins_with("rest/") or _focused.ends_with("/Read note"):
			prompt = _focused.get_slice("/", 1)
		if run.base.parts.has(_focused):
			var piece: Dictionary = run.base.parts[_focused]
			prompt = "MANAGE    /    " + Home.NAMES[piece.kind]
			if Home.edge(piece.kind):
				prompt += "    ·    %d / %d" % [piece.hp, Home.STRENGTH[piece.tier]]
		elif _focused.begins_with("vehicle/"):
			prompt = "VEHICLE    /    " + Garage.name_of(_focused.get_slice("/", 1).to_int())
		elif _focused.begins_with("pump"):
			prompt = (
				"COLLECT    /    Fuel can · 5 L"
				if run.harvested.get(_focused, 0.0) <= run.hours
				else "DEPLETED    /    Fuel can"
			)
		elif _focused.begins_with("g"):
			var item := _focused.get_slice("/", 1)
			if item in Camp.YIELDS:
				var caption := "COLLECT" if item == "raw" else "GATHER"
				if run.harvested.get(_focused, 0.0) > run.hours:
					caption = "DEPLETED"
				prompt = caption + "    /    " + Survivor.ITEMS[item][0]
		elif run.station(_focused) != "Hand":
			prompt = (
				"CRAFT    /    " + ("Worktable" if run.station(_focused) == "Bench" else "Campfire")
			)
		elif run.camps.has(_focused):
			prompt = "OPEN    /    " + _focused.get_slice("/", 1)
	if camp.item != "":
		prompt = ("Tap PLACE" if not camp.reason else camp.reason) + "    /    Back to cancel"
	if builder.selection != "":
		var hint := "Tap PLACE" if not builder.reason else builder.reason
		prompt = Home.NAMES[builder.selection] + "    /    " + hint + "    /    Back to cancel"
	if walker.position.distance_to(PassScene.Atlas.TOWN) < 24:
		run.arrived = true
	hud.reachable = hud.completed < 3 and _near_panel()
	if run.marker.is_finite():
		goal = Vector3(run.marker.x, Relief.height(run.marker), run.marker.y)
		if Vector2(walker.position.x, walker.position.z).distance_to(run.marker) < 5:
			run.marker = Vector2.INF
			_notify("Waypoint reached")
		heading = "DISTRICT  01    /    WAYPOINT"
		objective = "Follow your map pin"
		if hud.reachable and prompt == "":
			prompt = "Restore tower power"
	elif hud.completed < 3:
		goal = PassScene.PANELS[hud.completed]
	elif not run.scavenged:
		heading = "ALDER CREEK    /    SUPPLIES"
		objective = "Search a crate or fridge"
		if walker.position.distance_to(Vector3(-17, 0, -45)) > 6:
			goal = PassScene.Atlas.FIRST
	elif not run.arrived:
		heading = "ALDER CREEK    /    NORTH"
		objective = "Reach the crossroads"
		goal = PassScene.Atlas.TOWN
	else:
		heading = "DISTRICT  01    /    FREE ROAM"
		objective = "Explore and stay alive"
	if hud.heading != heading or hud.goal != goal or hud.prompt != prompt:
		hud.heading = heading
		hud.objective = objective
		hud.goal = goal
		hud.prompt = prompt
		hud.queue_redraw()


func _physics_process(delta: float) -> void:
	if state == "play":
		if road.visible:
			drive.tick(delta, road.controls(), road.braking(), walker)
			infected.tick(delta, walker, district.weather.daylight)
			_engine_noise -= delta
			if _engine_noise <= 0 and drive.motor.playing:
				infected.noise(walker.position, 17 + absf(drive.speed) * 1.5)
				_engine_noise = .45
			return
		if _settle_legacy:
			walker.settle_legacy_position()
			_settle_legacy = false
		if infected.tick(delta, walker, district.weather.daylight):
			var capacity := run.capacity()
			run.vitals.x = maxf(0, run.vitals.x - run.absorb_hit(12))
			if run.capacity() < capacity:
				_notify("Trail pack worn out")
			hud.hurt()
		actions.tick(delta, walker, infected)
		var warning := builder.pressure(delta, infected.active)
		if warning:
			_notify(warning)
		if builder.selection != "":
			builder.aim(walker)
		if camp.item != "":
			camp.aim(walker)
		_focused = "" if infected.target or hud.placing else walker.search_target()
		if _focused == "" and walker.wading and not infected.target and not hud.placing:
			_focused = "gshore/raw"


func _near_panel() -> bool:
	return walker.position.distance_to(PassScene.PANELS[hud.completed]) < 2.65


func _use_panel() -> void:
	if hud.completed >= PassScene.PANELS.size() or not _near_panel():
		return
	hud.completed += 1
	district.update_lights(hud.completed)
	sound.power(hud.completed == PassScene.PANELS.size())
	_update_goal()
	_save_run()


func _back() -> void:
	match state:
		"play":
			if hud.placing:
				camp.cancel()
				builder.cancel()
				hud.placing = false
				_notify("Placement cancelled")
				return
			_show("pause")
		"confirm":
			_show("title")
		"pack", "service":
			camp.sync(walker.position, true)
			_focused = ""
			_save_run()
			_show("play")
			_update_goal()
		"pause":
			_show("play")
		"settings":
			_save_settings()
			_show(settings_from)
		"layout", "driving_layout", "credits", "graphics":
			_save_settings()
			_show("settings")
		"title":
			if OS.has_feature("android"):
				get_tree().quit()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_back()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_back()
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if state == "play":
				_show("pause")
			elif state in ["pack", "service"]:
				_save_run()
			_save_settings()
			AudioServer.set_bus_mute(0, true)
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			AudioServer.set_bus_mute(0, false)
