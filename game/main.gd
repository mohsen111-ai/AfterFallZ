extends Node3D

const PassScene = preload("res://world/pass.gd")
const Walker = preload("res://player/walker.gd")
const Menu = preload("res://ui/menu.gd")
const FieldHUD = preload("res://ui/field_hud.gd")
const FieldAudio = preload("res://audio/field_audio.gd")
const Survivor = preload("res://player/survivor.gd")
const Pack = preload("res://ui/pack.gd")
const SETTINGS_PATH := "user://settings.cfg"

var run := Survivor.new()
var pack := Pack.new()
var district := PassScene.new()
var walker := Walker.new()
var vista := Camera3D.new()
var menu := Menu.new()
var hud := FieldHUD.new()
var sound := FieldAudio.new()
var state := ""
var settings_from := "title"
var prefs := {
	"quality": "MEDIUM",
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
var _focused := ""
var _notice_time := 0.0


func _ready() -> void:
	get_tree().quit_on_go_back = false
	_load_settings()
	add_child(district)
	add_child(walker)
	add_child(vista)
	vista.fov = 56
	vista.position = Vector3(-2.95, 1.95, 17.85)
	vista.look_at(Vector3(.9, 4.4, -6.5))
	menu.can_resume = run.restore()
	hud.run = run
	hud.walker = walker
	hud.prefs = prefs
	add_child(hud)
	add_child(menu)
	add_child(pack)
	pack.closed.connect(_back)
	pack.changed.connect(_save_run)
	add_child(sound)
	walker.step.connect(_footstep)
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
	sound.step(PassScene.Atlas.surface_at(foot))


func _change(key: String, value: Variant) -> void:
	prefs[key] = value
	_apply_settings()


func _apply_settings() -> void:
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
	if next != "pack":
		pack.hide()
	state = next
	hud.clear_input()
	walker.set_physics_process(state == "play")
	walker.set_process(state == "play")
	hud.editing = state == "layout"
	hud.visible = state in ["layout", "play"]
	menu.open(state, prefs)
	if state == "title":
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
	run = candidate
	hud.run = run
	walker.reset()
	if resume:
		walker.position = run.position
		walker.rotation.y = run.angles.x
		walker.camera.rotation = Vector3(run.angles.y, run.angles.x, 0)
	district.landscape.follow(walker.position, true)
	hud.completed = run.panels
	district.update_lights(run.panels)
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
		"use":
			if state == "play":
				if _focused != "":
					run.search(_focused)
					_open_pack(_focused)
				else:
					_use_panel()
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
	_autosave += delta
	if _autosave >= 30:
		_save_run()
	if _notice_time > 0:
		_notice_time -= delta
		if _notice_time <= 0:
			hud.notice = ""
			hud.queue_redraw()
	var speed := Vector2(walker.velocity.x, walker.velocity.z).length()
	if run.advance(delta, speed > 4.4):
		walker.reset()
		district.landscape.follow(walker.position, true)
		run.vitals = Vector3(50, 36, 34)
		_notify("You collapsed and woke at Mercy Pass")
		_save_run()
	_update_goal()


func _update_goal() -> void:
	var heading := "MERCY PASS    /    %d OF 3" % hud.completed
	var objective := "Restore tower power"
	var goal := Vector3.INF
	var prompt := ""
	if _focused != "":
		var empty: bool = run.opened.has(_focused) and run.opened[_focused].is_empty()
		prompt = ("EMPTY" if empty else "SEARCH") + "    /    " + _focused.get_slice("/", 1)
	if walker.position.distance_to(PassScene.Atlas.TOWN) < 24:
		run.arrived = true
	hud.reachable = hud.completed < 3 and _near_panel()
	if run.marker.is_finite():
		goal = Vector3(run.marker.x, 0, run.marker.y)
		if walker.position.distance_to(goal) < 5:
			run.marker = Vector2.INF
			_notify("Waypoint reached")
		heading = "DISTRICT  01    /    WAYPOINT"
		objective = "Follow your map pin"
		if hud.reachable:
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


func _physics_process(_delta: float) -> void:
	if state == "play":
		_focused = walker.search_target()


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
			_show("pause")
		"confirm":
			_show("title")
		"pack":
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
