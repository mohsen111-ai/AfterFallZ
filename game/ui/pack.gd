## A paused field kit. The right page holds either the map or the container.
extends Control

signal closed
signal changed

const Survivor = preload("res://player/survivor.gd")
const Atlas = preload("res://world/atlas.gd")
const Sites = preload("res://world/sites.gd")
const Relief = preload("res://world/relief.gd")
const CONDITION := {
	"water": "Sealed bottle  /  Clean water",
	"beans": "Dented tin  /  Seal intact",
	"bar": "Dry  /  Wrapper intact",
	"juice": "Sealed carton  /  Safe to drink",
	"bandage": "Sterile  /  Unopened",
	"gloves": "Reinforced work gloves  /  18 hits"
}
const FONT = preload("res://fonts/BarlowCondensed-SemiBold.ttf")
const HEAD = preload("res://fonts/Anton-Regular.ttf")
const PAPER := Color("f3ead7")
const MUTED := Color("b6c3bd")
const GOLD := Color("ffc479")
const RED := Color("d95431")
const COLORS := [Color("eb7259"), Color("e8b16d"), Color("83c7cf")]
const CHART := Rect2(607, 113, 448, 448)
const SIDE := Rect2(0, 0, 536, 642)
const CLOSE := Rect2(905, 573, 176, 62)
const ALL := Rect2(577, 486, 499, 73)

var run: Survivor
var key := ""
var inspected := ""
var message := ""
var _touch_id := -1
var _down := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()


func open(survivor: Survivor, container: String) -> void:
	run = survivor
	key = container
	message = ""
	inspected = ""
	_touch_id = -1
	show()
	queue_redraw()


func _offset() -> Vector2:
	return (size - Vector2(1100, 642)) * .5


func _input(event: InputEvent) -> void:
	if not visible or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.physical_keycode in [KEY_TAB, KEY_I, KEY_M]
	):
		get_viewport().set_input_as_handled()
		closed.emit()
		return
	if not (
		event is InputEventScreenTouch
		or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
	):
		return
	var id: int = event.index if event is InputEventScreenTouch else -2
	get_viewport().set_input_as_handled()
	if event.pressed:
		_down = event.position
		_touch_id = id
	elif _touch_id == id:
		_touch_id = -1
		if not event.canceled and _down.distance_to(event.position) < 35:
			_activate(event.position - _offset())


func _activate(p: Vector2) -> void:
	if CLOSE.has_point(p):
		closed.emit()
		return
	if inspected != "" and p.x > 552:
		inspected = ""
		queue_redraw()
		return
	var note := key.ends_with("/Read note")
	if key.is_empty() and CHART.has_point(p):
		var pin: Vector2 = ((p - CHART.get_center()) / CHART.size) * 1000
		run.marker = Vector2.INF if pin.distance_to(run.marker) < 35 else pin
	elif not note and not key.is_empty() and ALL.has_point(p):
		if run.opened[key].is_empty():
			return
		for item in run.opened[key].keys():
			run.collect(key, item)
		message = "All supplies packed"
	else:
		var slots := _slots(run.bag, false)
		if not note and not key.is_empty():
			slots.append_array(_slots(run.opened[key], true))
		var hit := false
		for slot in slots:
			if not slot.rect.has_point(p):
				continue
			hit = true
			var item: String = slot.item
			if p.x - slot.rect.position.x < 73:
				inspected = item
				queue_redraw()
				return
			inspected = ""
			if slot.take:
				run.collect(key, item)
				message = Survivor.ITEMS[item][0] + " packed"
			elif run.use(item):
				message = Survivor.ITEMS[item][0] + " used"
			else:
				message = "Gloves already new" if item == "gloves" else "Already full"
			break
		if not hit:
			return
	changed.emit()
	queue_redraw()


func _text(p: Vector2, s: String, px := 25, color := PAPER, bold := false) -> void:
	draw_string(HEAD if bold else FONT, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


func _draw() -> void:
	if not run:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("071014d9"))
	draw_set_transform(_offset())
	draw_rect(SIDE, Color("152225fa"))
	draw_rect(Rect2(553, 0, 547, 642), Color("101c20fa"))
	draw_rect(Rect2(0, 0, 105, 6), RED)
	_text(Vector2(24, 62), "BACKPACK", 41, PAPER, true)
	var condition := (
		"BARE HANDS" if run.gloves == 0 else "GLOVES    %d / %d" % [run.gloves, Survivor.GLOVE_LIFE]
	)
	_text(Vector2(326, 57), condition, 22, GOLD)
	for i in 3:
		var x := 26 + 165 * i
		_text(
			Vector2(x, 115),
			Survivor.LABELS[i].to_upper() + "   %d" % ceili(run.vitals[i]),
			23,
			COLORS[i]
		)
		draw_rect(Rect2(x, 128, 145, 6), Color("334247"))
		draw_rect(Rect2(x, 128, run.vitals[i] * 1.45, 6), COLORS[i])
	if run.bag.is_empty():
		_text(Vector2(28, 243), "No supplies yet", 30)
		_text(Vector2(28, 289), "Look at a crate or fridge up close.", 24, MUTED)
		_text(Vector2(28, 323), "Tap the search icon to open it.", 24, MUTED)
	else:
		_rows(run.bag, false)
	_text(
		Vector2(26, 609),
		message if message != "" else "Tap an icon to inspect   /   × shows quantity",
		23,
		GOLD
	)
	if inspected != "":
		_text(Vector2(580, 60), "INSPECT", 36, PAPER, true)
		_symbol(inspected, Vector2(608, 173), GOLD)
		_text(Vector2(652, 184), Survivor.ITEMS[inspected][0], 32)
		_text(Vector2(587, 255), CONDITION[inspected], 26)
		_text(Vector2(587, 305), "In backpack    × %d" % run.bag.get(inspected, 0), 25, GOLD)
		_text(Vector2(587, 525), "Tap this page to return", 24, MUTED)
	elif key.ends_with("/Read note"):
		var lines: String = Sites.NOTES[key.get_slice("/", 0)]
		draw_rect(Rect2(588, 72, 476, 433), PAPER)
		draw_multiline_string(
			FONT,
			Vector2(613, 131),
			lines,
			HORIZONTAL_ALIGNMENT_LEFT,
			422,
			25,
			-1,
			Color("322e25"),
			TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
		)
	elif key.is_empty():
		_map()
	else:
		_text(Vector2(579, 60), key.get_slice("/", 1).to_upper(), 37, PAPER, true)
		_text(Vector2(579, 104), "TAP TO TAKE A STACK", 21, GOLD)
		if run.opened[key].is_empty():
			_text(Vector2(579, 227), "Empty", 31, MUTED)
		else:
			_rows(run.opened[key], true)
			draw_rect(ALL, RED)
			_text(ALL.position + Vector2(170, 47), "TAKE ALL   ›", 30)
	draw_rect(CLOSE, Color("344447"))
	_text(CLOSE.position + Vector2(54, 41), "CLOSE", 26)


func _slots(items: Dictionary, take: bool) -> Array:
	var slots := []
	var row := 0
	for item in Survivor.ITEMS:
		if not items.has(item):
			continue
		var stride := 69 if items.size() > 5 else 82
		var rect := Rect2(
			577 if take else 22,
			(136 if take else 164) + row * stride,
			499 if take else 492,
			stride - 9
		)
		slots.append({"item": item, "take": take, "rect": rect})
		row += 1
	return slots


func _rows(items: Dictionary, take: bool) -> void:
	for slot in _slots(items, take):
		var item: String = slot.item
		var rect: Rect2 = slot.rect
		var meta: Array = Survivor.ITEMS[item]
		var delta: Vector3 = meta[2]
		var color: Color = GOLD if item == "gloves" else COLORS[delta.max_axis_index()]
		draw_rect(rect, Color("223235"))
		draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), color)
		_symbol(item, rect.position + Vector2(38, rect.size.y * .5), color)
		_text(rect.position + Vector2(75, rect.size.y * .45), meta[0] + "   × %d" % items[item], 26)
		var effects := PackedStringArray()
		if item == "gloves":
			effects.append("Replace worn pair   /   18 hits")
		for i in 3:
			if delta[i] > 0:
				effects.append("+%d " % delta[i] + Survivor.LABELS[i])
		_text(rect.position + Vector2(75, rect.size.y * .45 + 24), "     ".join(effects), 20, MUTED)
		_text(
			rect.position + Vector2(377, rect.size.y * .5 + 8),
			"TAKE   ‹" if take else meta[1].to_upper() + "   ›",
			23,
			color
		)


# Small flat pictograms remain legible at mobile HUD scale.
func _symbol(item: String, at: Vector2, color: Color) -> void:
	var ink := Color("182428")
	match item:
		"gloves":
			draw_rect(Rect2(at + Vector2(-11, -3), Vector2(24, 19)), color)
			for i in 4:
				var tip := at + Vector2(-9 + i * 6, -17 + absf(i - 1) * 2)
				draw_line(tip, at + Vector2(-9 + i * 6, 0), color, 5)
			draw_line(at + Vector2(-9, 9), at + Vector2(-18, -4), color, 6)
			draw_rect(Rect2(at + Vector2(-10, 17), Vector2(22, 4)), PAPER)
		"water":
			draw_rect(Rect2(at + Vector2(-6, -22), Vector2(12, 6)), PAPER)
			draw_colored_polygon(
				PackedVector2Array(
					[
						at + Vector2(-6, -14),
						at + Vector2(6, -14),
						at + Vector2(12, -6),
						at + Vector2(12, 19),
						at + Vector2(-12, 19),
						at + Vector2(-12, -6)
					]
				),
				color
			)
			draw_rect(Rect2(at + Vector2(-12, -2), Vector2(24, 11)), PAPER)
		"juice":
			draw_rect(Rect2(at + Vector2(-13, -12), Vector2(26, 32)), color)
			draw_rect(Rect2(at + Vector2(-7, -20), Vector2(14, 7)), PAPER)
			draw_circle(at + Vector2(0, 6), 7, RED)
			draw_line(at + Vector2(0, 1), at + Vector2(5, -5), ink, 3)
		"beans":
			draw_rect(Rect2(at + Vector2(-15, -19), Vector2(30, 38)), PAPER)
			draw_rect(Rect2(at + Vector2(-15, -14), Vector2(30, 28)), RED)
			draw_circle(at, 9, color)
			draw_line(at + Vector2(-8, 18), at + Vector2(8, 18), MUTED, 2)
		"bar":
			draw_rect(Rect2(at + Vector2(-18, -11), Vector2(36, 22)), color)
			for dx in [-14, 14]:
				draw_line(at + Vector2(dx, -12), at + Vector2(dx, 12), RED, 5)
			draw_line(at + Vector2(-5, 8), at + Vector2(5, -8), PAPER, 5)
		"bandage":
			draw_rect(Rect2(at + Vector2(-18, -15), Vector2(36, 30)), PAPER)
			draw_line(at + Vector2.UP * 10, at + Vector2.DOWN * 10, RED, 6)
			draw_line(at + Vector2.LEFT * 10, at + Vector2.RIGHT * 10, RED, 6)


func _project(p: Vector2) -> Vector2:
	return CHART.get_center() + p * .448


func _map() -> void:
	_text(Vector2(580, 55), "DISTRICT  01", 36, PAPER, true)
	_text(Vector2(934, 51), "1 × 1 KM", 24, GOLD)
	_text(Vector2(580, 92), "Tap to mark a route. Tap the pin to clear.", 21, MUTED)
	draw_rect(CHART, Color("283d39"))
	for i in range(-500, 501, 100):
		draw_line(_project(Vector2(i, -500)), _project(Vector2(i, 500)), Color("3d5049"))
		draw_line(_project(Vector2(-500, i)), _project(Vector2(500, i)), Color("3d5049"))
	var river := PackedVector2Array()
	for z in range(-500, 501, 10):
		river.append(_project(Vector2(Relief.river_x(z), z)))
	draw_polyline(river, Color("417988"), 9, true)
	for lake in [Vector3(171, -248, 55), Vector3(78, -36, 17), Vector3(105, 293, 25)]:
		draw_circle(_project(Vector2(lake.x, lake.y)), lake.z * .448, Color("417988"))
	for x in Atlas.HIGHWAYS:
		draw_line(_project(Vector2(x, -500)), _project(Vector2(x, 500)), Color("958c78"), 4)
	for z in Atlas.STREETS:
		draw_line(_project(Vector2(-500, z)), _project(Vector2(500, z)), Color("958c78"), 3)
	for lot in Atlas.LOTS:
		var p := _project(Vector2(lot[0], lot[1]))
		if lot[3] == 6:
			draw_polyline(
				PackedVector2Array([p + Vector2(-4, 3), p + Vector2(0, -4), p + Vector2(4, 3)]),
				GOLD,
				2
			)
		else:
			draw_rect(Rect2(p - Vector2(3, 3), Vector2(6, 6)), GOLD if lot[3] >= 3 else PAPER)
	for label in Sites.ENTRIES:
		if not run.discovered.has(label):
			continue
		var pin := _project(Sites.ENTRIES[label])
		draw_circle(pin, 5, GOLD)
		var label_at := pin + Vector2(9, 6)
		match label:
			"Last convoy":
				label_at += Vector2(14, -13)
			"Willow Bridge":
				label_at += Vector2(-94, 21)
			"Mill Pond":
				label_at += Vector2(7, 0)
			"Pine camp":
				label_at += Vector2(-81, 10)
			"Flooded farm":
				label_at += Vector2(4, -15)
		draw_string_outline(
			FONT, label_at, label, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 4, Color("162528")
		)
		_text(label_at, label, 16, GOLD)
	for district in Atlas.NAMES:
		if not run.discovered.has(district):
			continue
		var p := _project(Atlas.NAMES[district]) + Vector2(15, -15)
		if district == "Eastgate":
			p += Vector2(2, 26)
		elif district == "Alder Creek":
			p.x -= 120
		elif p.x > 932:
			p.x -= 102
		if district == "Mercy Pass":
			p.y += 35
		draw_string_outline(
			FONT, p, district, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, 5, Color("162528")
		)
		_text(p, district, 19)
	_text(Vector2(1029, 139), "N", 22)
	var here := _project(Vector2(run.position.x, run.position.z))
	var arrow := PackedVector2Array()
	for v in [Vector2(0, -13), Vector2(-8, 9), Vector2(0, 5), Vector2(8, 9)]:
		arrow.append(here + v.rotated(-run.angles.x))
	draw_circle(here, 13, Color("112224"))
	draw_colored_polygon(arrow, Color("8fe9f4"))
	if run.marker.is_finite():
		var pin := _project(run.marker)
		draw_circle(pin, 8, RED)
		draw_circle(pin, 8, PAPER, false, 2)
	_text(Vector2(606, 612), "▲  Camps    ■  Buildings    ●  Sites", 19, GOLD)
