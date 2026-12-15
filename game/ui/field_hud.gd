extends Control

signal action(key: String)

const FONT = preload("res://fonts/BarlowCondensed-SemiBold.ttf")
const INK := Color("0b151ad9")
const WHITE := Color("fff8e8")
const AMBER := Color("ffc170")
const RADII := {"move": 91.0, "jump": 49.0, "use": 51.0, "pause": 33.0}

const Walker = preload("res://player/walker.gd")
var walker: Walker
var prefs: Dictionary
var editing := false
var completed := 0
var goal := Vector3.ZERO
var reachable := false
var _owners := {}
var _stats := ""
var _time := 0.0
var _slowest := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _radius(key: String) -> float:
	return RADII[key] * prefs.scale


func center(key: String) -> Vector2:
	var base := {
		"move": Vector2(172, size.y - 166),
		"jump": size - Vector2(114, 112),
		"use": size - Vector2(268, 202),
		"pause": Vector2(size.x - 81, 64)
	}
	var edge := Vector2.ONE * (_radius(key) + 17)
	var pos: Vector2 = prefs.layout[key] * size if prefs.layout.has(key) else base[key]
	return pos.clamp(edge, size - edge)


func clear_input() -> void:
	_owners.clear()
	walker.stop()


func _press(id: int, p: Vector2) -> void:
	if editing and p.y < 98:
		if absf(p.x - size.x * .5 - 292.0) < 93:
			action.emit("done")
			return
		if absf(p.x - size.x * .5 + 292.0) < 93:
			prefs.layout.clear()
			return
	for key in RADII:
		if p.distance_to(center(key)) > _radius(key) * 1.18:
			continue
		if key in _owners.values():
			return
		_owners[id] = key
		if editing:
			return
		match key:
			"pause":
				action.emit("pause")
			"jump":
				walker.jump_requested = true
			"use":
				action.emit("use")
			"move":
				_move(p)
		return
	if not editing and p.x >= size.x * .38 and not "look" in _owners.values():
		_owners[id] = "look"


func _move(p: Vector2) -> void:
	var deflection := (p - center("move")) / (_radius("move") * .78)
	walker.move_stick = deflection.limit_length() if deflection.length() > .10 else Vector2.ZERO


func _drag(id: int, p: Vector2, relative: Vector2) -> void:
	var role: String = _owners.get(id, "")
	if role.is_empty():
		return
	if editing:
		var r := _radius(role)
		p = p.clamp(Vector2(r + 17, 108 + r), size - Vector2.ONE * (r + 17))
		for other in RADII:
			if role != other and center(other).distance_to(p) < r + _radius(other) + 10:
				return
		prefs.layout[role] = p / size
	elif role == "look":
		walker.look(relative)
	elif role == "move":
		_move(p)


func _release(id: int) -> void:
	if _owners.get(id) == "move":
		walker.move_stick = Vector2.ZERO
	_owners.erase(id)


func _input(event: InputEvent) -> void:
	if not visible or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		if event.pressed and not event.canceled:
			_press(event.index, event.position)
		else:
			_release(event.index)
	elif event is InputEventScreenDrag:
		_drag(event.index, event.position, event.relative)
	elif event is InputEventMouseMotion:
		if editing:
			_drag(-2, event.position, event.relative)
		elif Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			walker.look(event.relative)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if editing:
			if event.pressed:
				_press(-2, event.position)
			else:
				_release(-2)
		elif event.pressed:
			action.emit("use")
	elif event is InputEventKey and event.pressed and not event.echo and not editing:
		match event.physical_keycode:
			KEY_SPACE:
				walker.jump_requested = true
			KEY_E:
				action.emit("use")


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_slowest = maxf(_slowest, delta)
	if _time >= .5:
		_stats = (
			"%d FPS    /    %.1f ms peak    /    %.1f MiB static    /    %d draws"
			% [
				Engine.get_frames_per_second(),
				1000 * _slowest,
				OS.get_static_memory_usage() / 1048576.0,
				Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
			]
		)
		_slowest = 0
		_time = 0
	queue_redraw()


func _text(at: Vector2, message: String, fs := 23, color := WHITE) -> void:
	draw_string(FONT, at, message, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


func _touch_enabled() -> bool:
	return (
		DisplayServer.is_touchscreen_available()
		or OS.has_feature("mobile")
		or Input.emulate_touch_from_mouse
	)


func _draw() -> void:
	if editing:
		draw_rect(Rect2(Vector2.ZERO, size), Color("06121899"))
		draw_rect(Rect2(0, 0, size.x, 98), INK)
		_text(Vector2(size.x * .5 - 322, 58), "RESET", 28)
		_text(Vector2(size.x * .5 + 264, 58), "DONE", 28, AMBER)
		_text(Vector2(size.x * .5 - 137, 58), "DRAG THE CONTROLS TO MOVE", 25)
	else:
		_objective()
		draw_circle(size * .5, 4, INK, true, -1, true)
		draw_circle(size * .5, 2.5, WHITE, true, -1, true)
	for key in RADII:
		if not (editing or _touch_enabled()):
			continue
		_button(key, center(key), _radius(key))


func _button(key: String, p: Vector2, radius: float) -> void:
	var opacity: float = 1.0 if editing else prefs.opacity
	var color := Color(AMBER if key == "use" and reachable else WHITE, opacity)
	var alpha := .84 if key in _owners.values() else .45
	draw_circle(p, radius, Color(INK, alpha * opacity), true, -1, true)
	draw_circle(p, radius, color, false, 2.35, true)
	match key:
		"move":
			draw_circle(
				p + walker.move_stick * radius * .65,
				radius * .39,
				Color(WHITE, opacity * .82),
				true,
				-1,
				true
			)
			_chevron(p - Vector2(0, radius + 17), 9, color)
			_chevron(p - Vector2(0, radius + 26), 9, color)
		"jump":
			_chevron(p - Vector2(0, radius * .15), radius * .34, color)
			draw_line(p - Vector2(0, radius * .28), p + Vector2(0, radius * .36), color, 4, true)
		"use":
			draw_arc(p, radius * .39, -1.04, 4.18, 35, color, 4, true)
			draw_line(p, p - Vector2(0, radius * .51), color, 4, true)
		"pause":
			for x in [-.15, .15]:
				draw_line(p + Vector2(x, -.3) * radius, p + Vector2(x, .3) * radius, color, 5, true)


func _chevron(p: Vector2, w: float, color: Color) -> void:
	draw_polyline(
		PackedVector2Array(
			[p + Vector2(-w, w * .43), p - Vector2(0, w * .5), p + Vector2(w, w * .43)]
		),
		color,
		3,
		true
	)


func _objective() -> void:
	var panel := Vector2(48, 32)
	draw_rect(Rect2(panel, Vector2(278, 77)), INK)
	draw_rect(Rect2(panel, Vector2(4, 77)), AMBER)
	_text(panel + Vector2(19, 30), "MERCY PASS    /    %d OF 3" % completed, 20, AMBER)
	_text(
		panel + Vector2(19, 60), "Restore tower power" if completed < 3 else "Signal restored", 26
	)
	if prefs.stats:
		draw_rect(Rect2(48, 117, 459, 38), INK)
		_text(Vector2(60, 144), _stats, 20)
	if completed == 3:
		return
	var cam: Camera3D = walker.camera
	var target := goal + Vector3.UP * 2.4
	var point := cam.unproject_position(target)
	if cam.is_position_behind(target):
		var right := cam.global_basis.x.dot(target - cam.global_position) > 0
		point = Vector2(size.x if right else 0.0, size.y * .47)
	point = point.clamp(Vector2(55, 130), size - Vector2(55, 160))
	var caption := "%d m" % ceili(walker.position.distance_to(goal))
	if reachable:
		caption = "TAP POWER" if _touch_enabled() else "[E]  POWER ON"
	var w := FONT.get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	draw_rect(Rect2(point - Vector2(w * .5 + 9, 54), Vector2(w + 18, 34)), INK)
	_text(point - Vector2(w * .5, 30), caption, 22)
	var diamond := PackedVector2Array(
		[
			point + Vector2.UP * 12,
			point + Vector2.RIGHT * 12,
			point + Vector2.DOWN * 12,
			point + Vector2.LEFT * 12,
			point + Vector2.UP * 12
		]
	)
	draw_colored_polygon(diamond, INK)
	draw_polyline(diamond, AMBER, 3, true)
	draw_circle(point, 3, AMBER)
