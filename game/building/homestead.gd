## Stable grid addresses keep shared walls unique across streaming boundaries.
extends RefCounted

const Atlas = preload("res://world/atlas.gd")
const Kit = preload("res://player/kit.gd")
const Relief = preload("res://world/relief.gd")
const STEP := 3.0
const RISE := 2.58
const LIMIT := 192
const LOCKER_LOAD := 60000
const GATE := "home/gate"
const STOCK := "home/House locker"
const STRENGTH := [100, 175, 250]
const GRADES := ["Timber", "Stone reinforced", "Steel plated"]
const NAMES := {
	"deck": "Foundation",
	"wall": "Wall",
	"window": "Window wall",
	"door": "Roll-up door",
	"fence": "Fence",
	"roof": "Roof",
	"gate": "House shutter"
}
const COST := {
	"deck": {"wood": 3},
	"wall": {"wood": 2},
	"window": {"wood": 2},
	"door": {"wood": 2, "scrap": 1},
	"fence": {"wood": 1},
	"roof": {"wood": 2},
	"gate": {"wood": 2}
}
const SIDES := [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT]
var parts := {}
var home := -1


static func center(index: int) -> Vector3:
	var lot: Array = Atlas.LOTS[index]
	return Vector3(lot[0], 0, lot[1])


static func inside(p: Vector3) -> int:
	if p.y < -.2 or p.y > 2.85:
		return -1
	for i in Atlas.LOTS.size():
		var offset := (center(i) - p).abs()
		if Atlas.LOTS[i][3] < 3 and maxf(offset.x, offset.z) < 4.88:
			return i
	return -1


static func gate(index: int) -> Dictionary:
	var angle: float = Atlas.LOTS[index][2] * PI / 2
	return plan("gate", center(index) + Vector3.BACK.rotated(Vector3.UP, angle) * 5, angle)


static func plan(kind: String, at: Vector3, angle := 0.0) -> Dictionary:
	return {"kind": kind, "at": at, "yaw": angle, "tier": 0, "hp": 100, "opened": kind == "gate"}


static func key(kind: String, p: Vector3) -> String:
	if kind == "gate":
		return GATE
	var layer := "cover" if kind == "roof" else "plot"
	return "%s/%d,%d" % [layer, roundi(p.x * 2 / STEP), roundi(p.z * 2 / STEP)]


static func edge(kind: String) -> bool:
	return kind not in ["deck", "roof"]


static func can_pay(kit: Kit, kind: String) -> bool:
	for item in COST[kind]:
		if kit.bag.get(item, 0) < COST[kind][item]:
			return false
	return true


func install(kit: Kit, piece: Dictionary) -> bool:
	var id := key(piece.kind, piece.at)
	if parts.has(id) or not can_pay(kit, piece.kind):
		return false
	if id != GATE and parts.size() - int(home >= 0) >= LIMIT:
		return false
	for item in COST[piece.kind]:
		Kit.remove(kit.bag, item, COST[piece.kind][item])
	parts[id] = piece
	return true


func claim_error(p: Vector3, wounds: Dictionary, unsafe: bool) -> String:
	if home >= 0:
		return "Release your current house first"
	var lot := inside(p)
	if lot < 0:
		return "Step inside a house to claim it"
	if Relief.flooded(center(lot)):
		return "Flooded house"
	var site := center(lot)
	var facing := Vector3.BACK.rotated(Vector3.UP, Atlas.LOTS[lot][2] * PI / 2)
	var anchor := site - facing * 2.5
	if Atlas.GUARDED.has("%d,%d" % [site.x, site.z]) and wounds.get(anchor, 0) < 6:
		return "Clear the resident infected first"
	if unsafe:
		return "Lose the infected first"
	return ""


func upgrade(kit: Kit, id: String) -> String:
	var piece: Dictionary = parts[id]
	if not edge(piece.kind) or piece.tier == 2:
		return "Already reinforced"
	if piece.hp == 0:
		return "Repair the breach first"
	var item: String = "stone" if piece.tier == 0 else "scrap"
	if kit.bag.get(item, 0) < 2:
		return "Need 2 " + Kit.ITEMS[item][0].to_lower()
	Kit.remove(kit.bag, item, 2)
	piece.tier += 1
	piece.hp += 75
	return ""


func repair(kit: Kit, id: String) -> String:
	var piece: Dictionary = parts[id]
	var limit: int = STRENGTH[piece.tier]
	if piece.hp == limit:
		return "Already at full strength"
	if not kit.bag.has("wood"):
		return "Need 1 wood"
	Kit.remove(kit.bag, "wood", 1)
	piece.hp = mini(limit, piece.hp + 75)
	return ""


func dismantle(kit: Kit, id: String, camps: Dictionary) -> String:
	var piece: Dictionary = parts[id]
	var at: Vector3 = piece.at
	if piece.kind == "deck":
		for side in SIDES:
			if parts.has(key("wall", at + side * STEP * .5)):
				return "Remove the attached sides first"
		for prop in camps.values():
			var delta: Vector3 = (prop[1] - at).abs()
			if maxf(delta.x, delta.z) <= STEP * .5 + .01:
				return "Move the supplies on this floor first"
	elif piece.kind in ["wall", "door", "window"]:
		for side in SIDES:
			var tile: Vector3 = at + side * STEP * .5
			if parts.has(key("roof", tile)) and not supported(tile, id):
				return "Take down the roof first"
	if not kit.receive("wood", 1):
		return "Make room for 1 wood"
	parts.erase(id)
	return ""


func supported(tile: Vector3, skip := "") -> bool:
	for side in SIDES:
		var id := key("wall", tile + side * STEP * .5)
		if id != skip and parts.has(id) and parts[id].kind in ["wall", "window", "door"]:
			return true
	return false


static func valid(data: Dictionary) -> bool:
	if not data.get("home") is int or data.home < -1 or data.home >= Atlas.LOTS.size():
		return false
	if not data.get("parts") is Dictionary or data.parts.size() > LIMIT + int(data.home >= 0):
		return false
	var saved: Dictionary = data.parts
	if saved.has(GATE) != (data.home >= 0) or data.opened.has(STOCK) != (data.home >= 0):
		return false
	if data.home >= 0:
		var house := center(data.home)
		if (
			inside(house) != data.home
			or Relief.flooded(house)
			or Kit.mass(data.opened[STOCK]) > LOCKER_LOAD
		):
			return false
	for id in saved:
		var piece: Variant = saved[id]
		if not piece is Dictionary or not NAMES.has(piece.get("kind")):
			return false
		if (
			not piece.get("at") is Vector3
			or not piece.at.is_finite()
			or not piece.get("yaw") is float
		):
			return false
		if not piece.get("tier") is int or piece.tier not in [0, 1, 2]:
			return false
		if not piece.get("hp") is int or piece.hp < 0 or piece.hp > STRENGTH[piece.tier]:
			return false
		if not piece.get("opened") is bool or (piece.opened and piece.kind not in ["door", "gate"]):
			return false
		if not is_finite(piece.yaw) or maxf(absf(piece.at.x), absf(piece.at.z)) > 500:
			return false
		if id != key(piece.kind, piece.at):
			return false
		if id == GATE:
			var expected := gate(data.home)
			if not piece.at.is_equal_approx(expected.at) or piece.yaw != expected.yaw:
				return false
		elif not _valid_grid(piece):
			return false
	var check := new()
	check.parts = saved
	for piece in saved.values():
		if piece.kind == "roof":
			var below: Dictionary = saved.get(key("deck", piece.at), {})
			if (
				not below
				or not check.supported(piece.at)
				or not is_equal_approx(piece.at.y, below.at.y + RISE)
			):
				return false
		if piece.kind in ["deck", "roof", "gate"]:
			continue
		var axis := Vector3.BACK if piece.yaw == 0.0 else Vector3.RIGHT
		var found := false
		for signum in [-1, 1]:
			var tile: Vector3 = piece.at + axis * STEP * .5 * signum
			var floor_piece: Dictionary = saved.get(key("deck", tile), {})
			if floor_piece and is_equal_approx(floor_piece.at.y, piece.at.y):
				found = true
		if not found:
			return false
	return true


static func _valid_grid(piece: Dictionary) -> bool:
	var p: Vector3 = piece.at
	if maxf(absf(p.x), absf(p.z)) > 499.5 or absf(p.y) > 65:
		return false
	var x := fposmod(p.x, STEP)
	var z := fposmod(p.z, STEP)
	if not edge(piece.kind):
		return x == 0 and z == 0 and piece.yaw == 0 and piece.tier == 0 and piece.hp == 100
	if piece.yaw == 0:
		return x == 0 and z == STEP * .5
	return piece.yaw == PI / 2 and x == STEP * .5 and z == 0
