## Right page of the backpack. All touch and mouse actions share one set of bounds.
extends "res://ui/pack_art.gd"

signal construction(action: String)

const Home = preload("res://building/homestead.gd")
const PLANS := ["deck", "wall", "window", "door", "fence", "roof"]
const HOUSE := Rect2(574, 418, 501, 124)
const NAVIGATE := Rect2(916, 436, 146, 84)
const MANAGE := Rect2(576, 246, 499, 68)
const STRENGTHEN := Rect2(576, 330, 245, 69)
const REPAIR := Rect2(831, 330, 244, 69)
const REMOVE := Rect2(576, 473, 245, 66)
const RETURN := Rect2(831, 473, 244, 66)
const FRAME_COLOR := Color("845337")
var selected := ""
var threatened := false
var confirming := false


func _offset() -> Vector2:
	return (size - Vector2(1100, 642)) * .5


func _plan_rect(i: int) -> Rect2:
	return Rect2(574 + i % 2 * 257, 85 + (i / 2) * 109, 245, 99)


func _build_tap(at: Vector2) -> void:
	if selected != "":
		if RETURN.has_point(at):
			selected = ""
			confirming = false
		elif REMOVE.has_point(at):
			if confirming:
				confirming = false
				construction.emit("remove")
			else:
				confirming = true
		else:
			confirming = false
			if MANAGE.has_point(at) and run.base.parts[selected].kind in ["door", "gate"]:
				construction.emit("toggle")
			if Home.edge(run.base.parts[selected].kind):
				if STRENGTHEN.has_point(at):
					construction.emit("upgrade")
				if REPAIR.has_point(at):
					construction.emit("repair")
		return
	for i in PLANS.size():
		if _plan_rect(i).has_point(at):
			construction.emit(PLANS[i])
			return
	if not HOUSE.has_point(at):
		return
	if run.base.home < 0:
		construction.emit("claim")
	elif Home.inside(run.position) == run.base.home:
		if NAVIGATE.has_point(at):
			selected = Home.GATE
		else:
			construction.emit("locker")
	else:
		construction.emit("route")


func _build_page() -> void:
	if selected != "" and run.base.parts.has(selected):
		_management(run.base.parts[selected])
		return
	_text(Vector2(575, 52), "BUILD", 36, PAPER, true)
	_text(Vector2(713, 46), "Tap a plan, then aim and place", 21, MUTED)
	for i in PLANS.size():
		var kind: String = PLANS[i]
		var rect := _plan_rect(i)
		var ok := Home.can_pay(run, kind)
		draw_rect(rect, SLATE)
		draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), MOSS if ok else Color("546265"))
		_plan_art(kind, rect.position + Vector2(44, 49))
		var label := rect.position + Vector2(85, 41)
		_text(label, Home.NAMES[kind], 23)
		var cost: Dictionary = Home.COST[kind]
		_text(
			label + Vector2(0, 27),
			"%d wood" % cost.wood + (" + 1 scrap" if cost.has("scrap") else ""),
			19,
			MOSS if ok else MUTED
		)
	draw_rect(HOUSE, Color("303435"))
	var home := run.base.home
	var heading := "Claim a house"
	var line := "Enter a dry home with 2 wood."
	var button := "CLAIM"
	if home >= 0:
		if Home.inside(run.position) == home:
			heading = "Open house locker   ›"
			line = (
				"%.1f / 60 kg    ·    Tap here for storage"
				% (Survivor.mass(run.opened[Home.STOCK]) * .001)
			)
			button = "SHUTTER"
		else:
			heading = "Your house"
			line = (
				"%d m away    /    Mark it on your map"
				% roundi(run.position.distance_to(Home.center(home)))
			)
			button = "PIN HOME"
	else:
		var reason := run.base.claim_error(run.position, run.wounds, threatened)
		line = reason if reason else "2 wood    /    Shutter and 60 kg locker"
	_text(Vector2(593, 468), heading, 26, GOLD)
	_text(Vector2(593, 505), line, 20, MUTED)
	_box(NAVIGATE, button, RED if home < 0 else Color("405556"))


func _management(part: Dictionary) -> void:
	_text(Vector2(578, 52), "FIELD SERVICE", 34, PAPER, true)
	_box(Rect2(904, 17, 170, 41), "HOME" if selected == Home.GATE else "STRUCTURE", SLATE, GOLD, 18)
	draw_rect(Rect2(576, 84, 499, 139), SLATE)
	_plan_art(part.kind, Vector2(626, 147))
	_text(Vector2(685, 126), Home.NAMES[part.kind], 27)
	var limit: int = Home.STRENGTH[part.tier]
	_text(Vector2(685, 163), Home.GRADES[part.tier] if part.hp else "Breached", 20, MUTED)
	_text(Vector2(947, 163), "%d / %d" % [part.hp, limit], 21, GOLD)
	draw_rect(Rect2(685, 180, 361, 7), Color("142224"))
	draw_rect(Rect2(685, 180, 361.0 * part.hp / limit, 7), MOSS if part.hp >= 50 else RED)
	if part.kind in ["door", "gate"]:
		var label := "LOWER SHUTTER" if part.opened else "RAISE SHUTTER"
		_box(
			MANAGE, label if part.hp else "BREACHED    /    REPAIR BELOW", RED if part.hp else SLATE
		)
	elif Home.edge(part.kind):
		_text(Vector2(579, 287), "Reinforce against infected at the perimeter.", 22, MUTED)
	else:
		_text(Vector2(579, 287), "Remove attached pieces before dismantling.", 22, MUTED)
	if Home.edge(part.kind):
		var label: String = ["STONE    /    2 STONE", "STEEL    /    2 SCRAP", "MAX GRADE"][
			part.tier
		]
		_box(STRENGTHEN, label, SLATE, GOLD if part.tier < 2 else MUTED, 19)
		_box(REPAIR, "REPAIR    /    1 WOOD", SLATE, MOSS if part.hp < limit else MUTED, 19)
	_text(
		Vector2(580, 447),
		(
			"Empty your locker to release this house."
			if selected == Home.GATE
			else "Dismantling returns 1 wood."
		),
		20,
		MUTED
	)
	var verb := "RELEASE HOUSE" if selected == Home.GATE else "DISMANTLE"
	_box(REMOVE, "TAP TO CONFIRM" if confirming else verb, RED if confirming else SLATE)
	_box(RETURN, "ALL PLANS", SLATE, GOLD)


func _plan_art(kind: String, origin: Vector2) -> void:
	draw_set_transform(_offset() + origin)
	var ink := Color("152326")
	var wood := Color("c38b60")
	var iron := Color("638487")
	var short := kind == "fence"
	if kind in ["deck", "roof"]:
		var face: Color = iron if kind == "roof" else wood
		for i in 7:
			var p := Vector2(-30 + i * 6, 5 - i * 3)
			draw_colored_polygon(
				PackedVector2Array(
					[p, p + Vector2(5, -2.5), p + Vector2(24, 9), p + Vector2(19, 11.5)]
				),
				face.lightened(i % 3 * .055)
			)
		draw_polyline(
			PackedVector2Array([Vector2(-30, 9), Vector2(-11, 21), Vector2(31, 0)]),
			face.darkened(.31),
			4
		)
		if kind == "roof":
			for x in [-26, 26]:
				draw_line(Vector2(x, 14), Vector2(x, 25), wood, 4)
	else:
		var top := -6 if short else -24
		for i in 7:
			draw_rect(Rect2(-27 + i * 8, top, 7, 24 - top), wood.darkened((i % 3) * .09))
		for y in [top + 2, 17]:
			draw_rect(Rect2(-29, y, 58, 5), FRAME_COLOR)
		if kind in ["door", "gate"]:
			draw_rect(Rect2(-18, -20, 36, 45), ink)
			for i in 6:
				draw_rect(Rect2(-16, -13 + i * 6, 32, 5), iron)
			for x in [-14, -5, 4, 13]:
				draw_line(Vector2(x, -20), Vector2(x - 3, -15), GOLD, 4)
		if kind == "window":
			draw_rect(Rect2(-20, -12, 41, 19), ink)
			draw_rect(Rect2(-2, -13, 4, 21), FRAME_COLOR)
	draw_set_transform(_offset())
