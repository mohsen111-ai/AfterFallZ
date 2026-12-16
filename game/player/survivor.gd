## All lasting state of one expedition. No references to streamed nodes.
extends RefCounted

const Atlas = preload("res://world/atlas.gd")
const ITEMS := {
	"water": ["Bottled water", "Drink", Vector3(0, 0, 38)],
	"beans": ["Tinned beans", "Eat", Vector3(0, 36, 4)],
	"bar": ["Oat bar", "Eat", Vector3(0, 18, 0)],
	"juice": ["Apple juice", "Drink", Vector3(0, 7, 24)],
	"bandage": ["Bandage", "Apply", Vector3(32, 0, 0)],
	"gloves": ["Work gloves", "Wear", Vector3.ZERO]
}
const LABELS := ["Health", "Food", "Water"]
const POOLS := {
	"Refrigerator": ["water", "juice", "beans"],
	"Nightstand": ["juice", "bar"],
	"Writing desk": ["bar", "water"],
	"Kitchen drawers": ["beans", "bar", "juice"],
	"Produce crate": ["beans", "juice", "bar"],
	"Camp trunk": ["beans", "water", "bar"]
}
const PATH := "user://district.save"
const BACKUP := PATH + ".previous"
const VERSION := 4
const GLOVE_LIFE := 18
const RESILIENCE := 6
const HOURS_PER_SECOND := 1.0 / 120.0
const CLEARED := ["-18,-151", "-320,156", "319,-79", "-248,-367", "318,417", "-412,86"]
const SPECIAL := {
	"-17,-45/Supply crate": {"water": 1},
	"ridge/Emergency locker": {"bandage": 1},
	"bus/Driver’s satchel": {"bar": 1},
	"farm/Sealed tin": {"beans": 1},
	"camp/Trail pack": {"juice": 1}
}
const HOME_SLOTS := [
	"Nightstand", "Refrigerator", "Refrigerator", "Kitchen drawers", "Writing desk", "Supply crate"
]
var needs_settle := false
var hours := 17.0
var discovered: Dictionary = {}
var flashlight := false
var crouched := false

var gloves := GLOVE_LIFE
# Keyed by the route origin, independent of the reusable body or spawn order.
var wounds := {}

var vitals := Vector3(100, 68, 60)
var bag: Dictionary = {}
var opened: Dictionary = {}
var world_seed := randi()
var panels := 0
var scavenged := false
var arrived := false
var marker := Vector2.INF
var position := Vector3.ZERO
var angles := Vector2.ZERO
var _old_lots := {}


func advance(seconds: float, sprinting: bool, moving := true) -> bool:
	hours += seconds * HOURS_PER_SECOND
	var cost := seconds * (1.55 if sprinting else (1.0 if moving else .12))
	vitals.y = maxf(0, vitals.y - cost * .011)
	vitals.z = maxf(0, vitals.z - cost * .016)
	if vitals.y == 0 or vitals.z == 0:
		vitals.x = maxf(0, vitals.x - seconds * .32)
	return vitals.x == 0


func sleep() -> bool:
	var hour := fposmod(hours, 24)
	if hour >= 6 and hour < 18:
		return false
	var duration := fposmod(6.5 - hour, 24)
	hours += duration
	vitals.y = maxf(0, vitals.y - .33 * duration)
	vitals.z = maxf(0, vitals.z - .45 * duration)
	flashlight = false
	return true


func search(key: String) -> Dictionary:
	if not opened.has(key):
		opened[key] = _roll(key)
	return opened[key]


# One deterministic roll per address. Empty drawers cannot roll again, and
# searching rooms in a different order never changes which item is there.
func _roll(key: String) -> Dictionary:
	if SPECIAL.has(key):
		return SPECIAL[key].duplicate()
	var address := key.get_slice("/", 0)
	if address in CLEARED or address in ["-17,-45", "102,156", "-78,294"]:
		return {}
	if not _old_lots.has(address) and Atlas.GUARDED.has(address):
		var reward: Array = Atlas.GUARDED[address]
		return {reward[1]: 1} if key.get_slice("/", 1) == reward[0] else {}
	var rng := RandomNumberGenerator.new()
	rng.seed = world_seed ^ address.hash()
	var design := -1
	for lot in Atlas.LOTS:
		if "%d,%d" % [lot[0], lot[1]] == address:
			design = lot[3]
			break
	var chance := rng.randf()
	var slot := ""
	match design:
		0, 1, 2:
			if chance < (.52 if _old_lots.has(address) else .34):
				slot = HOME_SLOTS[rng.randi_range(0, HOME_SLOTS.size() - 1)]
		3:
			if chance < (.88 if _old_lots.has(address) else .64):
				slot = "Produce crate" if rng.randf() < .5 else "Refrigerator"
		4:
			if chance < .66:
				slot = "Medical case"
		5:
			if chance < .46:
				slot = "Parcel bin" if rng.randf() < .5 else "Front desk"
		6:
			if chance < (.44 if _old_lots.has(address) else .32):
				slot = "Camp trunk"
	if slot == "" or slot != key.get_slice("/", 1):
		return {}
	if slot == "Medical case" or (slot == "Nightstand" and rng.randf() < .24):
		return {"bandage": 1}
	var pool: Array = POOLS.get(slot, ["water", "bar"])
	var item: String = pool[rng.randi_range(0, pool.size() - 1)]
	return {item: 1}


func collect(key: String, item: String) -> void:
	if not opened.has(key) or not opened[key].has(item):
		return
	bag[item] = bag.get(item, 0) + opened[key][item]
	opened[key].erase(item)
	scavenged = true


func use(item: String) -> bool:
	if not bag.has(item):
		return false
	if item == "gloves":
		if gloves == GLOVE_LIFE:
			return false
		gloves = GLOVE_LIFE
	else:
		var effect: Vector3 = ITEMS[item][2]
		var after := (vitals + effect).min(Vector3.ONE * 100)
		if after.is_equal_approx(vitals):
			return false
		vitals = after
	bag[item] -= 1
	if bag[item] == 0:
		bag.erase(item)
	return true


# Write and validate a temporary copy before replacing the last good snapshot.
func save() -> bool:
	var data := {
		"version": VERSION,
		"wounds": wounds,
		"gloves": gloves,
		"old_lots": _old_lots,
		"hours": hours,
		"discoveries": discovered,
		"flashlight": flashlight,
		"crouched": crouched,
		"hp": vitals,
		"bag": bag,
		"opened": opened,
		"seed": world_seed,
		"panels": panels,
		"scavenged": scavenged,
		"arrived": arrived,
		"marker": marker,
		"position": position,
		"angles": angles
	}
	var temp := PATH + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if not file:
		return false
	file.store_var(data)
	file.flush()
	var ok := file.get_error() == OK
	file.close()
	if not ok or _read(temp).is_empty():
		return false
	var dir := DirAccess.open("user://")
	if not _read(PATH).is_empty() and dir.rename(PATH, BACKUP) != OK:
		return false
	return dir.rename(temp, PATH) == OK


func restore() -> bool:
	var data := _read(PATH)
	if data.is_empty():
		data = _read(BACKUP)
	if data.is_empty():
		return false
	needs_settle = data.version < VERSION
	gloves = data.get("gloves", GLOVE_LIFE)
	wounds = data.get("wounds", {})
	_old_lots = data.get("old_lots", {})
	if data.version < 4:
		# Preserve the original roll for every partially searched address.
		for key in data.opened:
			_old_lots[key.get_slice("/", 0)] = true
	hours = data.get("hours", 17.0)
	discovered = data.get("discoveries", {})
	flashlight = data.get("flashlight", false)
	crouched = data.get("crouched", false)
	vitals = data.hp
	bag = data.bag
	opened = data.opened
	world_seed = data.seed
	panels = data.panels
	scavenged = data.scavenged
	arrived = data.arrived
	marker = data.marker
	position = data.position
	angles = data.angles
	return true


static func _valid_stack(items: Variant) -> bool:
	if not items is Dictionary:
		return false
	for item in items:
		if not ITEMS.has(item) or not items[item] is int or items[item] <= 0:
			return false
	return true


static func _read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if not f or f.get_length() < 8 or f.get_length() > 1048576:
		return {}
	var length := f.get_32()
	if length + 4 != f.get_length():
		return {}
	f.seek(0)
	var d: Variant = f.get_var(false)
	if not d is Dictionary or d.get("version") not in [1, 2, 3, VERSION]:
		return {}
	if d.version >= 4:
		if not d.get("gloves") is int or d.gloves < 0 or d.gloves > GLOVE_LIFE:
			return {}
		if not d.get("wounds") is Dictionary or not d.get("old_lots") is Dictionary:
			return {}
		for anchor in d.wounds:
			var damage: Variant = d.wounds[anchor]
			if not anchor is Vector3 or not anchor.is_finite():
				return {}
			if not damage is int or damage < 1 or damage > RESILIENCE:
				return {}
	if d.version >= 2:
		if not d.get("hours") is float or not is_finite(d.hours) or d.hours < 0:
			return {}
		if not d.get("discoveries") is Dictionary or not d.get("flashlight") is bool:
			return {}
		if not d.get("crouched") is bool:
			return {}
	if not d.get("seed") is int or not d.get("panels") is int or d.panels < 0 or d.panels > 3:
		return {}
	if not d.get("arrived") is bool or not d.get("scavenged") is bool:
		return {}
	if not d.get("marker") is Vector2 or (d.marker != Vector2.INF and not d.marker.is_finite()):
		return {}
	if not d.get("angles") is Vector2 or not d.angles.is_finite():
		return {}
	if (
		not d.get("position") is Vector3
		or not d.position.is_finite()
		or absf(d.position.x) > 500
		or absf(d.position.z) > 500
		or d.position.y < -12
		or d.position.y > 65
	):
		return {}
	if not d.get("hp") is Vector3 or not d.hp.is_finite():
		return {}
	if d.hp != d.hp.clamp(Vector3.ZERO, Vector3.ONE * 100) or not _valid_stack(d.get("bag")):
		return {}
	if not d.get("opened") is Dictionary:
		return {}
	for key in d.opened:
		if not key is String or not _valid_stack(d.opened[key]):
			return {}
	return d
