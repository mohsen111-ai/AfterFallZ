extends Control

signal action(key: String)

const FONT = preload("res://fonts/BarlowCondensed-SemiBold.ttf")
const INK := Color("0b151ad9")
const WHITE := Color("fff8e8")
const AMBER := Color("ffc170")
const RADII := {
	"move": 91.0,
	"jump": 49.0,
	"use": 51.0,
	"pause": 33.0,
	"pack": 39.0,
	"flashlight": 39.0,
	"crouch": 42.0,
	"strike": 53.0,
	"lure": 42.0,
	"quick1": 35.0,
	"quick2": 35.0
}

const PackArt = preload("res://ui/pack_art.gd")
const Actions = preload("res://player/actions.gd")
const Infected = preload("res://world/infected.gd")
const Walker = preload("res://player/walker.gd")
const Survivor = preload("res://player/survivor.gd")
var walker: Walker
var infected: Infected
var actions: Actions
var prefs: Dictionary
var editing := false
var placing := false
var run: Survivor
var completed := 0
var objective := ""
var heading := ""
var prompt := ""
var conditions := "Clear"
var notice := ""
var goal := Vector3.ZERO
var reachable := false
var _hit_time := 0.0
var _danger_visible := false
var _minute := -1
var _last_vitals := Vector3.ZERO
var _owners := {}
var _centers := {}
var _layout_hash := 0
var _layout_size := Vector2.ZERO
var _layout_scale := 0.0
var _last_view := Transform3D.IDENTITY
var _last_count := -1
var _last_reachable := false
var _stats := ""
var _last_frame := 0
var _frame_times: Array[int] = []
var _window_usec := 0
var _report_usec := 0
var _report_count := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _radius(key: String) -> float:
	return RADII[key] * prefs.scale


# Fitting new buttons into an older custom layout can visit every earlier
# control. Reuse those positions for both hit testing and drawing.
func center(key: String) -> Vector2:
	var layout_hash: int = prefs.layout.hash()
	if _layout_size != size or _layout_hash != layout_hash or _layout_scale != prefs.scale:
		_centers.clear()
		_layout_size = size
		_layout_hash = layout_hash
		_layout_scale = prefs.scale
	if not _centers.has(key):
		_centers[key] = _fit_control(key)
	return _centers[key]


func _fit_control(key: String) -> Vector2:
	var base := {
		"move": Vector2(172, size.y - 166),
		"jump": size - Vector2(114, 112),
		"use": size - Vector2(268, 202),
		"pause": Vector2(size.x - 81, 64),
		"pack": Vector2(size.x - 82, 286),
		"flashlight": Vector2(size.x - 216, 130),
		"crouch": size - Vector2(307, 65),
		"strike": size - Vector2(98, 266),
		"lure": Vector2(102, 302),
		"quick1": Vector2(258, 261),
		"quick2": Vector2(389, 261)
	}
	var edge := Vector2.ONE * (_radius(key) + 17)
	var pos: Vector2 = prefs.layout[key] * size if prefs.layout.has(key) else base[key]
	# Only fall back for controls introduced after a saved custom layout.
	if (
		key in ["pack", "crouch", "flashlight", "strike", "lure", "quick1", "quick2"]
		and not prefs.layout.has(key)
		and not prefs.layout.is_empty()
	):
		for candidate in [
			pos,
			size - Vector2(423, 228),
			Vector2(304, 296),
			Vector2(size.x - 206, 134),
			Vector2(size.x - 342, 134),
			Vector2(size.x - 467, 134),
			Vector2(size.x - 602, 134)
		]:
			var free_space := true
			for other in RADII:
				if (
					(
						other != key
						and (
							prefs.layout.has(other)
							or RADII.keys().find(other) < RADII.keys().find(key)
						)
					)
					and center(other).distance_to(candidate) < _radius(other) + _radius(key) + 10
				):
					free_space = false
					break
			if free_space:
				pos = candidate
				break
	return pos.clamp(edge, size - edge)


func clear_input() -> void:
	_last_count = -1
	_hit_time = 0
	_danger_visible = false
	queue_redraw()
	_owners.clear()
	_last_frame = 0
	_frame_times.clear()
	_window_usec = 0
	_report_usec = 0
	_report_count = 0
	_stats = ""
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
		if _unused_slot(key):
			continue
		if p.distance_to(center(key)) > _radius(key) * 1.18:
			continue
		if key in _owners.values():
			return
		_owners[id] = key
		if editing:
			return
		match key:
			"pause", "pack", "crouch", "flashlight", "strike", "lure", "quick1", "quick2":
				action.emit(key)
				get_viewport().set_input_as_handled()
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
		walker.look(relative, true)
	elif role == "move":
		_move(p)
		queue_redraw()


func _release(id: int) -> void:
	if _owners.get(id) == "move":
		walker.move_stick = Vector2.ZERO
	_owners.erase(id)


func _input(event: InputEvent) -> void:
	if not visible or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if editing or event is InputEventScreenTouch:
		queue_redraw()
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
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		if not editing and event.pressed:
			action.emit("strike")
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
			KEY_TAB, KEY_I, KEY_M:
				action.emit("pack")
				get_viewport().set_input_as_handled()
			KEY_F:
				action.emit("flashlight")
			KEY_C:
				action.emit("crouch")
			KEY_SPACE:
				walker.jump_requested = true
			KEY_1:
				action.emit("quick1")
			KEY_2:
				action.emit("quick2")
			KEY_Q:
				action.emit("lure")
			KEY_E:
				action.emit("use")


# Rate corresponding to the mean duration of the slowest 1% of frames.
static func low_fps(intervals: Array[int]) -> float:
	if intervals.is_empty():
		return 0.0
	var times := intervals.duplicate()
	times.sort()
	var count := ceili(times.size() * .01)
	var total := 0
	for i in count:
		total += times[-1 - i]
	return 1000000.0 * count / maxi(1, total)


func _measure(now: int) -> void:
	var elapsed := now - _last_frame
	var first := _last_frame == 0
	_last_frame = now
	if first or elapsed <= 0:
		return
	_window_usec += elapsed
	_frame_times.append(elapsed)
	while _frame_times.size() > 1 and _window_usec - _frame_times[0] >= 5000000:
		_window_usec -= _frame_times.pop_front()
	_report_usec += elapsed
	_report_count += 1
	if _report_usec < 500000:
		return
	_stats = (
		"%d FPS    /    1%% LOW  %d    /    %.1f ms peak    /    %d%% 3D"
		% [
			roundi(1000000.0 * _report_count / _report_usec),
			roundi(low_fps(_frame_times)),
			_frame_times.max() / 1000.0,
			roundi(get_viewport().scaling_3d_scale * 100)
		]
	)
	_report_count = 0
	_report_usec = 0
	queue_redraw()


func hurt() -> void:
	_hit_time = .42
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or editing:
		return
	_hit_time = maxf(0, _hit_time - delta)
	var danger := (
		infected.closest_threat != null
		or infected.target != null
		or _hit_time > 0
		or infected.searching
		or actions.recovery > 0
		or actions.lure_delay > 0
	)
	if danger or _danger_visible:
		queue_redraw()
	_danger_visible = danger
	if prefs.stats:
		_measure(Time.get_ticks_usec())
	if (
		_last_count != completed
		or _minute != int(run.hours * 60)
		or reachable != _last_reachable
		or (goal.is_finite() and _last_view != walker.camera.global_transform)
		or _last_vitals != run.vitals.ceil()
	):
		_last_vitals = run.vitals.ceil()
		_minute = int(run.hours * 60)
		_last_view = walker.camera.global_transform
		_last_count = completed
		_last_reachable = reachable
		queue_redraw()


func _text(at: Vector2, message: String, fs := 23, color := WHITE) -> void:
	draw_string(FONT, at, message, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color)


func _touch_enabled() -> bool:
	return (
		DisplayServer.is_touchscreen_available()
		or OS.has_feature("mobile")
		or Input.emulate_touch_from_mouse
	)


func _unused_slot(key: String) -> bool:
	if editing or key not in ["quick1", "quick2"]:
		return false
	return run.quick[0 if key == "quick1" else 1] == ""


func _draw() -> void:
	if editing:
		draw_rect(Rect2(Vector2.ZERO, size), Color("06121899"))
		draw_rect(Rect2(0, 0, size.x, 98), INK)
		_text(Vector2(size.x * .5 - 322, 58), "RESET", 28)
		_text(Vector2(size.x * .5 + 264, 58), "DONE", 28, AMBER)
		_text(Vector2(size.x * .5 - 137, 58), "DRAG THE CONTROLS TO MOVE", 25)
	else:
		_objective()
		_threat()
		draw_circle(size * .5, 4, INK, true, -1, true)
		draw_circle(size * .5, 2.5, WHITE, true, -1, true)
	for key in RADII:
		if _unused_slot(key) or not (editing or _touch_enabled()):
			continue
		_button(key, center(key), _radius(key))


func _threat() -> void:
	var center_at := size * .5
	_encounter(center_at)
	if _hit_time > 0:
		for i in 10:
			var inset := 5.0 * i
			var red := Color(.82, .17, .09, (1 - i * .1) * _hit_time)
			draw_rect(Rect2(Vector2.ONE * inset, size - Vector2.ONE * inset * 2), red, false, 5)
	var enemy := infected.closest_threat
	if enemy:
		var offset := enemy.position - walker.position
		var direction := Vector2(walker.basis.x.dot(offset), walker.basis.z.dot(offset)).angle()
		var swing := enemy.state == Infected.Roamer.State.SWING
		var color := Color("ff5f40") if swing else AMBER
		var radius := 43.0 if swing else 55.0
		draw_arc(center_at, radius, direction - .48, direction + .48, 20, INK, 8, true)
		draw_arc(center_at, radius, direction - .48, direction + .48, 20, color, 4, true)
	if infected.target and not _touch_enabled():
		_text(center_at + Vector2(-103, 123), "[E]  SHOVE    /    [RMB]  HIT", 22, AMBER)


func _encounter(at: Vector2) -> void:
	if actions.ringing > 0 and not walker.camera.is_position_behind(actions.lure_point):
		var source := walker.camera.unproject_position(actions.lure_point)
		var pulse := fmod(1.25 - actions.ringing, .42) / .42
		var tint := Color(AMBER, (1 - pulse) * minf(1, actions.ringing * 4))
		draw_circle(source, 5, AMBER, false, 2, true)
		draw_arc(source, 10 + 27 * pulse, 0, TAU, 36, tint, 3, true)
	if actions.feedback > 0:
		for i in 4:
			var axis := Vector2.ONE.rotated(i * PI / 2)
			draw_line(at + axis * 6, at + axis * 13, WHITE, 3, true)
	if infected.target or actions.recovery > 0:
		var label := "GLOVES   %d" % run.gloves if run.gloves > 0 else "BARE HANDS"
		_caption(at + Vector2(0, 79), label, AMBER)
	elif infected.searching and not infected.closest_threat:
		_caption(Vector2(at.x, 101), "SEARCHING", AMBER)
	elif walker.crouched and not infected.closest_threat:
		_caption(Vector2(at.x, 101), "QUIET", Color("9ed7ca"))


func _caption(at: Vector2, label: String, tint: Color) -> void:
	var width := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	draw_rect(Rect2(at - Vector2(width * .5 + 10, 15), Vector2(width + 20, 30)), INK)
	_text(at + Vector2(-width * .5, 6), label, 18, tint)


func _button(key: String, p: Vector2, radius: float) -> void:
	var opacity: float = 1.0 if editing else prefs.opacity
	var color := Color(AMBER if key == "use" and (reachable or prompt != "") else WHITE, opacity)
	if key == "crouch" and walker.crouched or key == "flashlight" and walker.torch.visible:
		color = AMBER
	var alpha := .84 if key in _owners.values() else .45
	draw_circle(p, radius, Color(INK, alpha * opacity), true, -1, true)
	draw_circle(p, radius, color, false, 2.35, true)
	match key:
		"quick1", "quick2":
			var slot := 0 if key == "quick1" else 1
			var item: String = run.quick[slot]
			if editing:
				_caption(p, str(slot + 1), color)
			else:
				var effect: Vector3 = Survivor.ITEMS[item][2]
				var tint: Color = PackArt.COLORS[effect.max_axis_index()]
				draw_set_transform(p, 0, Vector2.ONE * radius / 37.0)
				PackArt.draw_symbol(self, item, Vector2.ZERO, tint)
				draw_set_transform(Vector2.ZERO)
				_caption(p + Vector2(0, radius * .89), "× %d" % run.bag.get(item, 0), AMBER)
		"strike", "lure":
			var hit := key == "strike"
			var progress := (
				1
				- (
					actions.recovery / Actions.DURATION
					if hit
					else actions.lure_delay / Actions.LURE_DELAY
				)
			)
			var label := "HIT" if hit else "LURE"
			var tint := Color(AMBER if hit and infected.target else WHITE, opacity)
			if progress < 1:
				tint = Color(tint, opacity * .5)
				draw_arc(p, radius, -PI / 2, TAU * progress - PI / 2, 48, AMBER, 4, true)
			elif hit and infected.target:
				draw_circle(p, radius - 4, Color("a23c26bb"))
			var fs := roundi(radius * (.55 if hit else .47))
			var width := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			_text(p + Vector2(-width * .5, fs * .32), label, fs, tint)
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
		"flashlight":
			draw_rect(
				Rect2(p + Vector2(-.13, -.075) * radius, Vector2(.26, .56) * radius),
				color,
				false,
				3
			)
			draw_rect(
				Rect2(p + Vector2(-.24, -.25) * radius, Vector2(.48, .18) * radius), color, true
			)
			for dx in [-1, 0, 1]:
				draw_line(
					p + Vector2(dx * .12, -.32) * radius,
					p + Vector2(dx * .29, -.56) * radius,
					color,
					2,
					true
				)
		"crouch":
			draw_circle(p + Vector2(.21, -.39) * radius, .125 * radius, color)
			var pts := PackedVector2Array()
			for v in [Vector2(.12, -.23), Vector2(-.3, .08), Vector2(.21, .14), Vector2(.33, .47)]:
				pts.append(p + v * radius)
			draw_polyline(pts, color, 4, true)
			draw_line(
				p + Vector2(-.37, .48) * radius, p + Vector2(.01, .48) * radius, color, 4, true
			)
		"pack":
			draw_rect(
				Rect2(p + Vector2(-.38, -.36) * radius, Vector2(.76, .86) * radius),
				color,
				false,
				3,
				true
			)
			draw_arc(p + Vector2.UP * radius * .35, radius * .22, PI, TAU, 15, color, 3, true)
			draw_line(p + Vector2(-.29, .1) * radius, p + Vector2(.29, .1) * radius, color, 3, true)
		"use":
			if not editing and infected.target:
				var ready := infected.cooldown <= 0 and actions.recovery <= 0
				var tint := Color(AMBER if ready else WHITE, opacity)
				var progress := (
					1.0
					- maxf(
						infected.cooldown / Infected.COOLDOWN, actions.recovery / Actions.DURATION
					)
				)
				draw_arc(p, radius, -PI / 2, TAU * progress - PI / 2, 48, tint, 4, true)
				var fs := roundi(radius * .44)
				var w := FONT.get_string_size("SHOVE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				_text(p + Vector2(-w * .5, fs * .32), "SHOVE", fs, tint)
				return
			if placing and not editing:
				var fs := roundi(radius * .43)
				var width := FONT.get_string_size("PLACE", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				_text(p + Vector2(-width * .5, fs * .32), "PLACE", fs, AMBER)
				return
			if prompt != "":
				draw_circle(p - Vector2.ONE * radius * .1, radius * .29, color, false, 4, true)
				draw_line(
					p + Vector2.ONE * radius * .11, p + Vector2.ONE * radius * .41, color, 5, true
				)
				return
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
	var mid := size.x * .5
	var minutes := int(run.hours * 60) % 1440
	draw_rect(Rect2(mid - 104, 32, 208, 46), INK)
	_text(
		Vector2(mid - 86, 63),
		"%02d:%02d    /    %s" % [floori(minutes / 60.0), minutes % 60, conditions.to_upper()],
		22,
		WHITE
	)
	var panel := Vector2(48, 32)
	draw_rect(Rect2(panel, Vector2(314, 118)), INK)
	draw_rect(Rect2(panel, Vector2(4, 118)), AMBER)
	_text(panel + Vector2(18, 29), heading, 19, AMBER)
	_text(panel + Vector2(18, 58), objective, 25)
	var tones := [Color("eb7259"), Color("e8b16d"), Color("83c7cf")]
	for i in 3:
		var at := panel + Vector2(18 + 96 * i, 89)
		var value := ceili(run.vitals[i])
		var color: Color = Color("ff6945") if value < 16 else tones[i]
		_text(at, Survivor.LABELS[i] + "  %d" % value, 18, color)
		draw_rect(Rect2(at + Vector2(0, 8), Vector2(83, 4)), Color("526064"))
		draw_rect(Rect2(at + Vector2(0, 8), Vector2(value * .83, 4)), color)
	if prefs.stats and not _stats.is_empty():
		draw_rect(Rect2(48, 158, 459, 38), INK)
		_text(Vector2(60, 185), _stats, 20)
	if infected.target or actions.recovery > 0:
		return
	if notice != "" or prompt != "":
		var info := notice if notice != "" and not placing else prompt
		var width := FONT.get_string_size(info, HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x
		var center_at := size * .5 + Vector2(0, 192 if placing else 87)
		draw_rect(Rect2(center_at - Vector2(width * .5 + 16, 32), Vector2(width + 32, 47)), INK)
		_text(center_at - Vector2(width * .5, 0), info, 25, AMBER)
	if not goal.is_finite() or prompt != "":
		return
	var cam: Camera3D = walker.camera
	var target := goal + Vector3.UP * 2.4
	var point := cam.unproject_position(target)
	if cam.is_position_behind(target):
		var right := cam.global_basis.x.dot(target - cam.global_position) > 0
		point = Vector2(size.x if right else 0.0, size.y * .47)
	point = point.clamp(Vector2(75, 130), size - Vector2(75, 160))
	if _touch_enabled():
		var pack_at := center("pack")
		var overlap := point - Vector2(0, 24) - pack_at
		if absf(overlap.x) < _radius("pack") + 55 and absf(overlap.y) < _radius("pack") + 36:
			point.x = (
				pack_at.x - (_radius("pack") + 65)
				if pack_at.x > size.x * .5
				else pack_at.x + _radius("pack") + 65
			)
	if point.x < 514 and point.y < 263:
		point.y = 263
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
