## Shared field journal palette, icons and map.
extends Control

const Survivor = preload("res://player/survivor.gd")
const Atlas = preload("res://world/atlas.gd")
const Sites = preload("res://world/sites.gd")
const Relief = preload("res://world/relief.gd")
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

const SLATE := Color("253537")
const MOSS := Color("92cdb4")
const BLUE := Color("83c7cf")

var run: Survivor


func _box(rect: Rect2, text: String, fill: Color, ink := PAPER, fs := 21) -> void:
	draw_rect(rect, fill)
	draw_string(
		FONT,
		rect.position + Vector2(0, rect.size.y * .5 + fs * .34),
		text,
		HORIZONTAL_ALIGNMENT_CENTER,
		rect.size.x,
		fs,
		ink
	)


func _text(p: Vector2, s: String, px := 25, color := PAPER, bold := false) -> void:
	draw_string(HEAD if bold else FONT, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


# Small flat pictograms remain legible at mobile HUD scale.
func _symbol(item: String, at: Vector2, color: Color) -> void:
	draw_symbol(self, item, at, color)


static func draw_symbol(canvas: CanvasItem, item: String, at: Vector2, color: Color) -> void:
	var ink := Color("182428")
	match item:
		"fuel":
			canvas.draw_rect(Rect2(at + Vector2(-13, -12), Vector2(28, 29)), RED)
			canvas.draw_rect(Rect2(at + Vector2(-6, -18), Vector2(17, 9)), RED, false, 3)
			canvas.draw_line(at + Vector2(-16, -15), at + Vector2(-9, -15), GOLD, 6)
			for side in [-1, 1]:
				canvas.draw_line(at + Vector2(side * 8, -6), at + Vector2(-side * 8, 11), PAPER, 2)
		"motor", "gearbox", "panels", "tank", "tires", "radiator", "battery":
			canvas.draw_circle(at, 17, SLATE)
			for i in 8:
				var v := Vector2.RIGHT.rotated(i * TAU / 8)
				canvas.draw_line(at + v * 10, at + v * 18, color, 6)
			canvas.draw_circle(at, 12, color, false, 6)
			canvas.draw_circle(at, 4, GOLD)
		"wood":
			for i in 3:
				var p := at + Vector2(0, i * 11 - 11)
				canvas.draw_line(p + Vector2(-14, 5), p + Vector2(14, -5), Color("ad7950"), 9)
				canvas.draw_circle(p + Vector2(14, -5), 4.5, GOLD)
		"stone":
			canvas.draw_colored_polygon(
				PackedVector2Array(
					[
						at + Vector2(-19, 9),
						at + Vector2(-12, -11),
						at + Vector2(4, -17),
						at + Vector2(18, 0),
						at + Vector2(13, 13),
						at + Vector2(-9, 15)
					]
				),
				MUTED
			)
			canvas.draw_line(at + Vector2(-12, -10), at + Vector2(7, 1), PAPER, 3)
		"cloth", "wrap":
			canvas.draw_rect(Rect2(at + Vector2(-14, -15), Vector2(28, 28)), PAPER)
			canvas.draw_line(
				at + Vector2(-13, -4), at + Vector2(13, 5), MOSS if item == "cloth" else RED, 6
			)
			canvas.draw_line(at + Vector2(-11, 10), at + Vector2(10, 10), Color("9b917d"), 2)
		"herb", "tea":
			for side in [-1, 1]:
				var tip := at + Vector2(16 * side, -15)
				canvas.draw_colored_polygon(
					PackedVector2Array([at, tip, at + Vector2(14 * side, 0), at + Vector2(0, 9)]),
					MOSS
				)
			canvas.draw_line(at + Vector2.UP * 6, at + Vector2.DOWN * 17, PAPER, 3)
		"fire":
			canvas.draw_colored_polygon(
				PackedVector2Array(
					[
						at + Vector2(-13, 8),
						at + Vector2(-8, -11),
						at + Vector2(-4, -4),
						at + Vector2(3, -21),
						at + Vector2(14, 6),
						at + Vector2(0, 13)
					]
				),
				Color("f3744c")
			)
			canvas.draw_circle(at + Vector2(0, 4), 6, GOLD)
			canvas.draw_line(at + Vector2(-16, 16), at + Vector2(16, 16), PAPER, 4)
		"coat", "vest":
			canvas.draw_colored_polygon(
				PackedVector2Array(
					[
						at + Vector2(-16, 17),
						at + Vector2(-13, -15),
						at + Vector2(-6, -18),
						at + Vector2(0, -9),
						at + Vector2(7, -18),
						at + Vector2(13, -15),
						at + Vector2(16, 17)
					]
				),
				MOSS if item == "coat" else GOLD
			)
			canvas.draw_line(at + Vector2(0, -9), at + Vector2(0, 17), ink, 3)
		"bench":
			canvas.draw_line(at + Vector2(-20, -8), at + Vector2(20, -8), GOLD, 7)
			for side in [-1, 1]:
				canvas.draw_line(at + Vector2(14 * side, -5), at + Vector2(14 * side, 15), PAPER, 5)
		"tools", "ruck", "chest":
			canvas.draw_rect(Rect2(at + Vector2(-10, -17), Vector2(20, 10)), MUTED, false, 3)
			canvas.draw_rect(
				Rect2(at + Vector2(-18, -10), Vector2(36, 26)),
				GOLD if item == "chest" else (MOSS if item == "ruck" else RED)
			)
			canvas.draw_line(at + Vector2(-18, -1), at + Vector2(18, -1), ink, 3)
			canvas.draw_rect(Rect2(at + Vector2(-3, -4), Vector2(6, 7)), PAPER)
		"scrap":
			for i in 2:
				var p := at + Vector2(i * 17 - 9, 5 - i * 9)
				canvas.draw_line(p + Vector2(-5, 15), p + Vector2(5, -15), MUTED, 12)
				canvas.draw_circle(p + Vector2(5, -15), 6, PAPER)
				canvas.draw_circle(p + Vector2(5, -15), 3, ink)
		"gloves":
			canvas.draw_rect(Rect2(at + Vector2(-11, -3), Vector2(24, 19)), color)
			for i in 4:
				var tip := at + Vector2(-9 + i * 6, -17 + absf(i - 1) * 2)
				canvas.draw_line(tip, at + Vector2(-9 + i * 6, 0), color, 5)
			canvas.draw_line(at + Vector2(-9, 9), at + Vector2(-18, -4), color, 6)
			canvas.draw_rect(Rect2(at + Vector2(-10, 17), Vector2(22, 4)), PAPER)
		"water", "raw":
			canvas.draw_rect(Rect2(at + Vector2(-6, -22), Vector2(12, 6)), PAPER)
			canvas.draw_colored_polygon(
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
			canvas.draw_rect(Rect2(at + Vector2(-12, -2), Vector2(24, 11)), PAPER)
		"juice":
			canvas.draw_rect(Rect2(at + Vector2(-13, -12), Vector2(26, 32)), color)
			canvas.draw_rect(Rect2(at + Vector2(-7, -20), Vector2(14, 7)), PAPER)
			canvas.draw_circle(at + Vector2(0, 6), 7, RED)
			canvas.draw_line(at + Vector2(0, 1), at + Vector2(5, -5), ink, 3)
		"beans", "stew":
			canvas.draw_rect(Rect2(at + Vector2(-15, -19), Vector2(30, 38)), PAPER)
			canvas.draw_rect(Rect2(at + Vector2(-15, -14), Vector2(30, 28)), RED)
			canvas.draw_circle(at, 9, GOLD if item == "stew" else color)
			canvas.draw_line(at + Vector2(-8, 18), at + Vector2(8, 18), MUTED, 2)
		"bar":
			canvas.draw_rect(Rect2(at + Vector2(-18, -11), Vector2(36, 22)), color)
			for dx in [-14, 14]:
				canvas.draw_line(at + Vector2(dx, -12), at + Vector2(dx, 12), RED, 5)
			canvas.draw_line(at + Vector2(-5, 8), at + Vector2(5, -8), PAPER, 5)
		"bandage":
			canvas.draw_rect(Rect2(at + Vector2(-18, -15), Vector2(36, 30)), PAPER)
			canvas.draw_line(at + Vector2.UP * 10, at + Vector2.DOWN * 10, RED, 6)
			canvas.draw_line(at + Vector2.LEFT * 10, at + Vector2.RIGHT * 10, RED, 6)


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
	for car in run.garage.cars:
		if car.seen:
			var at := _project(Vector2(car.pos.x, car.pos.z))
			draw_circle(at, 10, Color("102127"))
			draw_rect(Rect2(at - Vector2(7, 2), Vector2(14, 5)), BLUE)
			draw_rect(Rect2(at - Vector2(4, 5), Vector2(8, 4)), BLUE)
			for side in [-1, 1]:
				draw_circle(at + Vector2(4 * side, 4), 2, PAPER)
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
	for entry in run.camps.values():
		var point := _project(Vector2(entry[1].x, entry[1].z))
		var color := GOLD if entry[0] == "fire" else MOSS
		draw_circle(point, 5, Color("0a181d"))
		draw_circle(point, 3.5, color)

	for part in run.base.parts.values():
		if part.kind == "deck":
			var tile := _project(Vector2(part.at.x, part.at.z))
			draw_rect(Rect2(tile - Vector2(3, 3), Vector2(6, 6)), MOSS)
	if run.base.home >= 0:
		var house := Survivor.Home.center(run.base.home)
		var home := _project(Vector2(house.x, house.z))
		draw_circle(home, 13, Color("152326"))
		draw_rect(Rect2(home + Vector2(-6, -2), Vector2(12, 9)), GOLD)
		draw_polyline(
			PackedVector2Array(
				[home + Vector2(-9, -1), home + Vector2(0, -8), home + Vector2(9, -1)]
			),
			GOLD,
			3
		)
		draw_rect(Rect2(home + Vector2(-2, 1), Vector2(4, 6)), Color("152326"))
