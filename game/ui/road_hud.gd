## Hold steer and either pedal together. A third touch can orbit the camera.
extends "res://ui/pack_art.gd"

signal command(action: String)
const Drive = preload("res://motor/drive.gd")
const RADII := {
	"left": 54,
	"right": 54,
	"gas": 63,
	"brake": 51,
	"reverse": 44,
	"lights": 36,
	"exit": 38,
	"pause": 33
}
const INK := Color("0b151ada")
var editing := false
var drive: Drive
var prefs: Dictionary
var stats := ""
var _held := {}
var _defaults := {}
var _last_size := Vector2.ZERO
var _last_scale := 0.0
var _last_draw := 0.0
var _warning := ""
var _remaining := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()


func reset() -> void:
	_held.clear()
	_warning = ""
	_remaining = 0
	queue_redraw()


func notify(text: String) -> void:
	_warning = text
	_remaining = 2
	queue_redraw()


func center(key: String) -> Vector2:
	var edge: Vector2 = Vector2.ONE * (RADII[key] * prefs.scale + 16)
	if _last_size != size or _last_scale != prefs.scale:
		_defaults_for_size()
	var pos: Vector2 = (
		prefs.driving_layout[key] * size if prefs.driving_layout.has(key) else _defaults[key]
	)
	return pos.clamp(edge, size - edge)


func _defaults_for_size() -> void:
	_last_size = size
	_last_scale = prefs.scale
	var scale: float = prefs.scale
	var row := size.y - 100 * scale
	var x := size.x - 107 * scale
	_defaults = {
		"left": Vector2(98 * scale, row),
		"right": Vector2(238 * scale, row),
		"gas": Vector2(x, size.y - 159 * scale),
		"reverse": Vector2(x, size.y - 293 * scale),
		"brake": Vector2(x - 141 * scale, row),
		"pause": Vector2(size.x - 78, 67),
		"exit": Vector2(size.x - 205 * scale, 67),
		"lights": Vector2(size.x - 333 * scale, 67)
	}


func _input(event: InputEvent) -> void:
	if not visible or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if editing:
		_edit(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_F:
				command.emit("lights")
			KEY_E:
				command.emit("exit")
			_:
				return
	elif event is InputEventScreenDrag:
		if _held.get(event.index) == "look":
			drive.look(event.relative * prefs.sensitivity)
	elif event is InputEventMouseMotion:
		drive.look(event.relative * prefs.sensitivity)
	elif event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_press(event.index, event.position)
		else:
			_held.erase(event.index)
		queue_redraw()
	else:
		return
	get_viewport().set_input_as_handled()


func _edit(event: InputEvent) -> void:
	if (
		event is InputEventScreenTouch
		or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
	):
		var id: int = event.index if event is InputEventScreenTouch else -2
		var point: Vector2 = event.position
		if not event.pressed:
			_held.erase(id)
		elif point.y < 97 and absf(point.x - 113) < 83:
			prefs.driving_layout.clear()
		elif point.y < 97 and absf(point.x - 653) < 83:
			command.emit("back")
		else:
			for key in RADII:
				if center(key).distance_to(point) < RADII[key] * prefs.scale:
					_held[id] = key
					break
	elif event is InputEventScreenDrag or event is InputEventMouseMotion:
		var id: int = event.index if event is InputEventScreenDrag else -2
		if _held.has(id):
			_reposition(_held[id], event.position)
	else:
		return
	get_viewport().set_input_as_handled()
	queue_redraw()


func _reposition(key: String, p: Vector2) -> void:
	var margin: float = RADII[key] * prefs.scale + 16
	p = p.clamp(Vector2(margin, margin + 94), size - Vector2.ONE * margin)
	for other in RADII:
		if (
			key != other
			and center(other).distance_to(p) < (RADII[other] + RADII[key]) * prefs.scale + 8
		):
			return
	prefs.driving_layout[key] = p / size


func _press(id: int, point: Vector2) -> void:
	for key in RADII:
		if center(key).distance_to(point) > RADII[key] * prefs.scale * 1.12:
			continue
		if key in ["pause", "exit", "lights"]:
			command.emit(key)
		else:
			_held[id] = key
		return
	if not _held.values().has("look"):
		_held[id] = "look"


func controls() -> Vector2:
	var buttons := _held.values()
	var left := Input.is_physical_key_pressed(KEY_A) or buttons.has("left")
	var right := Input.is_physical_key_pressed(KEY_D) or buttons.has("right")
	var gas := Input.is_physical_key_pressed(KEY_W) or buttons.has("gas")
	var reverse := Input.is_physical_key_pressed(KEY_S) or buttons.has("reverse")
	return Vector2(float(right) - float(left), float(gas) - float(reverse))


func braking() -> bool:
	return Input.is_physical_key_pressed(KEY_SPACE) or _held.values().has("brake")


func _process(delta: float) -> void:
	if not visible:
		return
	_remaining -= delta
	_last_draw += delta
	if _last_draw >= .05:
		_last_draw = 0
		queue_redraw()


func _draw() -> void:
	if editing:
		draw_rect(Rect2(Vector2.ZERO, size), Color("081316de"))
		for key in RADII:
			_button(key)
		_box(Rect2(35, 17, 156, 62), "RESET", SLATE)
		_box(Rect2(201, 17, 364, 62), "DRAG DRIVING CONTROLS", INK, PAPER, 24)
		_box(Rect2(575, 17, 156, 62), "DONE", RED)
		return
	var id := run.garage.driver
	if id < 0:
		return
	var car: Dictionary = run.garage.cars[id]
	draw_rect(Rect2(38, 28, 281, 112), INK)
	draw_rect(Rect2(38, 28, 4, 112), RED)
	_text(
		Vector2(57, 59),
		Survivor.Garage.name_of(id).to_upper() + "   /   " + ("TRAIL" if drive.rough else "ROAD"),
		20,
		GOLD
	)
	_text(Vector2(57, 113), "%02d" % roundi(absf(drive.speed) * 3.6), 44, PAPER, true)
	_text(Vector2(115, 111), "KM/H", 18, MUTED)
	var gear := "R" if drive.gear == 0 else "D%d" % drive.gear
	_box(Rect2(170, 77, 41, 43), gear, SLATE, MOSS)
	_text(Vector2(228, 98), "%.1f L" % car.fuel, 20)
	draw_rect(Rect2(226, 110, 76, 6), SLATE)
	draw_rect(Rect2(226, 110, 76 * car.fuel / 20, 6), RED if car.fuel < 3 else GOLD)
	for j in 3:
		var point := Vector2(58 + j * 83, 126)
		draw_rect(Rect2(point, Vector2(73, 4)), SLATE)
		draw_rect(Rect2(point, Vector2(73 * run.vitals[j] * .01, 4)), COLORS[j])
	if prefs.stats and not stats.is_empty():
		draw_rect(Rect2(38, 148, 465, 38), INK)
		_text(Vector2(50, 175), stats, 20)
	var text := drive.warning if _remaining <= 0 else _warning
	if text == "":
		text = run.garage.fault(id)
	if text == "" and run.marker.is_finite():
		var offset := run.marker - Vector2(car.pos.x, car.pos.z)
		var angle := wrapf(atan2(offset.x, offset.y) - car.yaw, -PI, PI)
		var direction := "AHEAD" if absf(angle) < .22 else ("LEFT" if angle > 0 else "RIGHT")
		text = "PIN    /    %d M    /    %s" % [roundi(offset.length()), direction]
	if text != "":
		_box(Rect2(size.x * .5 - 172, 35, 344, 49), text, INK, GOLD)
	if (
		DisplayServer.is_touchscreen_available()
		or OS.has_feature("mobile")
		or Input.emulate_touch_from_mouse
	):
		for key in RADII:
			_button(key)


func _button(key: String) -> void:
	var p := center(key)
	var r: float = RADII[key] * prefs.scale
	var active: bool = (
		_held.values().has(key) or (key == "lights" and not editing and run.garage.lights)
	)
	var ink := Color(GOLD if active else PAPER, 1.0 if editing else prefs.opacity)
	draw_circle(
		p, r, Color(RED if active else INK, prefs.opacity * (.84 if active else .6)), true, -1, true
	)
	draw_circle(p, r, ink, false, 2.35, true)
	if key in ["left", "right"]:
		var step := r * (1 if key == "right" else -1)
		draw_polyline(
			PackedVector2Array(
				[
					p + Vector2(-step * .17, -r * .38),
					p + Vector2(step * .21, 0),
					p + Vector2(-step * .17, r * .38)
				]
			),
			ink,
			5,
			true
		)
	elif key == "pause":
		for side in [-1, 1]:
			draw_line(
				p + Vector2(side * .14, -.3) * r, p + Vector2(side * .14, .3) * r, ink, 5, true
			)
	else:
		var word: String = {
			"lights": "LIGHT", "gas": "GAS", "reverse": "REV", "brake": "BRAKE", "exit": "EXIT"
		}[key]
		_box(
			Rect2(p - Vector2(r, r), Vector2.ONE * r * 2),
			word,
			Color.TRANSPARENT,
			ink,
			roundi(r * .47)
		)
