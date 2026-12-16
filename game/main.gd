extends Node3D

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

var run := Survivor.new()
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
var settings_from := "title"
var prefs := {
	"quality": "MEDIUM",
	"brightness": 1.0,
	"fps": 60,
	"stats": false,
	"sensitivity": 1.0,
	"pitch_scale": .80,
	"volume": .8,
	"opacity": .75,
	"scale": 1.0,
	"layout": {}
}

var _autosave := 0.0
var _settle_legacy := false
var _focused := ""
var _notice_time := 0.0


func _ready() -> void:
	get_tree().quit_on_go_back = false
	_load_settings()
	add_child(district)
	add_child(camp)
	camp.reset(run)
	add_child(walker)
	add_child(infected)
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
	add_child(menu)
	add_child(pack)
	pack.closed.connect(_back)
	pack.changed.connect(_pack_changed)
	pack.placing.connect(_preview)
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
	if prefs.fps not in [30, 60]:
		prefs.fps = 60
	prefs.sensitivity = clampf(prefs.sensitivity, .3, 2.5)
	prefs.pitch_scale = clampf(prefs.pitch_scale, .4, 1.4)
	prefs.scale = clampf(prefs.scale, .75, 1.35)
	prefs.brightness = clampf(prefs.brightness, .75, 1.5)
	prefs.volume = clampf(prefs.volume, 0, 1)
	prefs.opacity = clampf(prefs.opacity, .3, 1)
	for key in prefs.layout.keys():
		if not prefs.layout[key] is Vector2:
			prefs.layout.erase(key)


func _save_settings() -> void:
	var config := ConfigFile.new()
	for key in prefs:
		config.set_value("game", key, prefs[key])
	if config.save(SETTINGS_PATH) != OK:
		push_warning("Settings could not be saved")


func _footstep(foot: Vector3) -> void:
	infected.noise(foot, 2.5 if walker.crouched else (18.0 if walker.running else 8.0))
	var wet := Relief.water_depth(foot) > .025
	sound.step(&"water" if wet else PassScene.Atlas.surface_at(foot), walker.crouched)


func _splash(strong: bool) -> void:
	sound.splash(strong)
	infected.noise(walker.position, 14.0 if strong else 9.0)


func _change(key: String, value: Variant) -> void:
	prefs[key] = value
	_apply_settings()


func _apply_settings() -> void:
	district.weather.refresh(run.hours, prefs.brightness, hud.completed == 3)
	walker.sensitivity = prefs.sensitivity
	walker.pitch_scale = prefs.pitch_scale
	Engine.max_fps = prefs.fps
	AudioServer.set_bus_volume_linear(0, prefs.volume)
	var quality: int = ["LOW", "MEDIUM", "HIGH"].find(prefs.quality)
	district.sunlight.shadow_enabled = quality > 0
	district.sunlight.directional_shadow_max_distance = 28 if quality == 1 else 39
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality == 2 else Viewport.MSAA_DISABLED
	_render_scale()


# Bound fill cost on high-density panels. Only the 3D buffer is scaled.
static func scale_for(quality: String, height: int) -> float:
	var level := ["LOW", "MEDIUM", "HIGH"].find(quality)
	var cap: float = [640, 800, 960][level]
	return clampf(cap / maxi(1, height), .25, [.65, .83, 1.0][level])


func _render_scale() -> void:
	get_viewport().scaling_3d_scale = scale_for(prefs.quality, get_window().size.y)


func _show(next: String) -> void:
	if next == "pause" and state == "play":
		_save_run()
	if next != "play":
		camp.cancel()
		hud.placing = false
	if next != "pack":
		pack.hide()
	state = next
	infected.pause_audio(state != "play")
	actions.pause_audio(state != "play")
	sound.pause_encounters(state != "play")
	hud.clear_input()
	walker.set_physics_process(state == "play")
	walker.set_process(state == "play")
	hud.editing = state == "layout"
	hud.visible = state in ["layout", "play"]
	menu.open(state, prefs)
	if state == "title":
		infected.reset()
		actions.reset()
		walker.torch.visible = false
		district.weather.clear_precipitation()
		district.landscape.follow(vista.position, true)
		vista.make_current()
	elif state == "play":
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
	camp.reset(run)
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
		if walker.position.y < land_y:
			walker.position.y = land_y + .03
		walker.torch.visible = run.flashlight
		walker.set_crouch(run.crouched)
		walker.rotation.y = run.angles.x
		walker.camera.rotation = Vector3(run.angles.y, run.angles.x, 0)
	district.landscape.follow(walker.position, true)
	camp.sync(walker.position)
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
		"pause", "layout", "credits", "confirm":
			_show(action)


func _use_focus() -> void:
	if infected.target:
		if actions.recovery <= 0:
			infected.shove(walker.position)
		hud.queue_redraw()
	elif camp.item != "":
		if camp.confirm(walker) != "":
			hud.placing = false
			_focused = ""
			_notify("Placed")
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
	pack.open(run, key)


func _notify(message: String) -> void:
	hud.notice = message
	_notice_time = 2.75
	hud.queue_redraw()


func _process(delta: float) -> void:
	if state != "play":
		return
	district.landscape.follow(walker.position)
	camp.sync(walker.position)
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
	var inside := PassScene.Atlas.surface_at(walker.position) == &"wood"
	weather.tick(
		delta,
		run.hours,
		walker.camera.global_position,
		inside,
		prefs.brightness,
		hud.completed == 3
	)
	sound.environment(
		delta, weather.daylight, weather.rain, 1 - smoothstep(1, 31, Relief.shore(flat)), inside
	)
	hud.conditions = weather.forecast
	_discover(flat)
	if run.advance(delta, walker.running, speed > .35):
		walker.reset()
		infected.reset()
		actions.reset()
		district.landscape.follow(walker.position, true)
		camp.cancel()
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
		if _focused.begins_with("g"):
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
		if camp.item != "":
			camp.aim(walker)
		_focused = "" if infected.target or camp.item != "" else walker.search_target()
		if _focused == "" and walker.wading and not infected.target and camp.item == "":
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
			if camp.item != "":
				camp.cancel()
				hud.placing = false
				_notify("Placement cancelled")
				return
			_show("pause")
		"confirm":
			_show("title")
		"pack":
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
		"layout", "credits":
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
			elif state == "pack":
				_save_run()
			_save_settings()
			AudioServer.set_bus_mute(0, true)
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			AudioServer.set_bus_mute(0, false)
