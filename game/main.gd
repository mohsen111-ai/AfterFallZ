extends Node3D

const PassScene = preload("res://world/pass.gd")
const Walker = preload("res://player/walker.gd")
const Menu = preload("res://ui/menu.gd")
const FieldHUD = preload("res://ui/field_hud.gd")
const FieldAudio = preload("res://audio/field_audio.gd")
const SETTINGS_PATH := "user://settings.cfg"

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


func _ready() -> void:
	get_tree().quit_on_go_back = false
	_load_settings()
	add_child(district)
	add_child(walker)
	add_child(vista)
	vista.fov = 56
	vista.position = Vector3(-2.95, 1.95, 17.85)
	vista.look_at(Vector3(.9, 4.4, -6.5))
	hud.walker = walker
	hud.prefs = prefs
	add_child(hud)
	add_child(menu)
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
	sound.step(PassScene.Landscape.surface_at(foot))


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
	state = next
	hud.clear_input()
	walker.set_physics_process(state == "play")
	walker.set_process(state == "play")
	hud.editing = state == "layout"
	hud.visible = state in ["layout", "play"]
	menu.open(state, prefs)
	if state == "title":
		vista.make_current()
	elif state == "play":
		walker.camera.make_current()
	if not OS.has_feature("mobile"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_CAPTURED if state == "play" else Input.MOUSE_MODE_VISIBLE
		)


func _command(action: String) -> void:
	match action:
		"start":
			walker.reset()
			hud.completed = 0
			district.update_lights(0)
			_show("play")
		"resume":
			_show("play")
		"settings":
			settings_from = state
			_show("settings")
		"done", "back":
			_back()
		"use":
			_use_panel()
		"title", "pause", "layout", "credits":
			_show(action)


func _process(_delta: float) -> void:
	if state == "play" and hud.completed < PassScene.PANELS.size():
		hud.goal = PassScene.PANELS[hud.completed]
		hud.reachable = _near_panel()


func _near_panel() -> bool:
	return walker.position.distance_to(PassScene.PANELS[hud.completed]) < 2.65


func _use_panel() -> void:
	if state != "play" or hud.completed >= PassScene.PANELS.size() or not _near_panel():
		return
	hud.completed += 1
	hud.reachable = false
	district.update_lights(hud.completed)
	sound.power(hud.completed == PassScene.PANELS.size())


func _back() -> void:
	match state:
		"play":
			_show("pause")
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
			_save_settings()
			AudioServer.set_bus_mute(0, true)
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			AudioServer.set_bus_mute(0, false)
