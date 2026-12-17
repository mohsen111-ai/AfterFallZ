## All lasting state of one expedition. No references to streamed nodes.
extends "res://player/kit.gd"

const Garage = preload("res://motor/garage.gd")
const Atlas = preload("res://world/atlas.gd")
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
const Home = preload("res://building/homestead.gd")
const VERSION := 8
const FIELD_POOLS := {
	"Nightstand": ["cloth", "cloth", "bar"],
	"Writing desk": ["scrap", "bar"],
	"Kitchen drawers": ["beans", "herb", "juice"],
	"Supply crate": ["cloth", "scrap", "wood"],
	"Camp trunk": ["cloth", "herb", "tools", "water"]
}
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
var base := Home.new()
var garage := Garage.new()
var needs_settle := false
var hours := 17.0
var discovered: Dictionary = {}
var flashlight := false
var crouched := false

var camps := {}
var harvested := {}
var serial := 0
# Keyed by the route origin, independent of the reusable body or spawn order.
var wounds := {}

var vitals := Vector3(100, 68, 60)
var opened: Dictionary = {}
var world_seed := randi()
var panels := 0
var scavenged := false
var arrived := false
var marker := Vector2.INF
var position := Vector3.ZERO
var angles := Vector2.ZERO
var _old_lots := {}
var _legacy_stock := {}


func advance(seconds: float, sprinting: bool, moving := true) -> bool:
	hours += seconds * HOURS_PER_SECOND
	if healing > 0 and vitals.x > 0:
		var amount := minf(healing, seconds * 2.5)
		vitals.x = minf(100, vitals.x + amount)
		healing = maxf(0, healing - amount)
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
	if not _legacy_stock.has(address):
		pool = FIELD_POOLS.get(slot, pool)
	var item: String = pool[rng.randi_range(0, pool.size() - 1)]
	return {item: 1}


func collect(key: String, item: String) -> int:
	if not opened.has(key):
		return 0
	var count := transfer(opened[key], bag, item, opened[key].get(item, 0), capacity())
	if count > 0:
		scavenged = true
		if camps.has(key) and camps[key][0] == "drop" and opened[key].is_empty():
			camps.erase(key)
			opened.erase(key)
	return count


func storage_limit(key: String) -> int:
	if camps.has(key) and camps[key][0] == "chest":
		return CHEST_LOAD
	if key == Home.STOCK and base.home >= 0:
		return Home.LOCKER_LOAD
	if key.ends_with("/Cargo"):
		for i in garage.cars.size():
			if Garage.cargo_key(i) == key:
				return garage.load_limit(i)
	return 0


func store(key: String, item: String, count: int) -> int:
	var limit := storage_limit(key)
	if limit == 0 or not opened.has(key):
		return 0
	return transfer(bag, opened[key], item, count, limit)


func use(item: String) -> bool:
	if not bag.has(item):
		return false
	if CONDITION.has(item):
		return equip(item)
	var effect: Vector3 = ITEMS[item][2]
	var after := (vitals + effect).min(Vector3.ONE * 100)
	if after.is_equal_approx(vitals) or (item == "wrap" and healing > 0):
		return false
	if item == "wrap":
		healing = 25
	vitals = after
	remove(bag, item, 1)
	return true


func gather(key: String, item: String, count: int) -> String:
	if harvested.get(key, 0.0) > hours:
		return "Already gathered here"
	if not receive(item, count):
		return "Backpack full"
	if item != "raw":
		harvested[key] = hours + 24.0
	return "+%d   %s" % [count, ITEMS[item][0]]


func place(item: String, foot: Vector3, yaw: float, drop_count: int) -> String:
	if not bag.has(item) or drop_count < 0 or drop_count > bag[item]:
		return ""
	var dropping := drop_count > 0
	if not dropping and ITEMS[item][4] != CAMP:
		return ""
	var kind := "drop" if dropping else item
	serial += 1
	var key: String = "built%d/" % serial + ("Dropped pack" if dropping else ITEMS[item][0])
	var until := hours + 4.0 if kind == "fire" else 0.0
	camps[key] = [kind, foot, yaw, until]
	if dropping:
		opened[key] = {item: drop_count}
	elif kind == "chest":
		opened[key] = {}
	remove(bag, item, maxi(1, drop_count))
	return key


func station(key: String) -> String:
	if key == "stop/Worktable":
		return "Bench"
	if camps.has(key):
		if camps[key][0] == "bench":
			return "Bench"
		if camps[key][0] == "fire":
			return "Fire" if camps[key][3] > hours else "Cold"
	return "Hand"


func feed_fire(key: String) -> bool:
	if station(key) not in ["Fire", "Cold"] or not bag.has("wood"):
		return false
	remove(bag, "wood", 1)
	camps[key][3] = maxf(hours, camps[key][3]) + 4
	return true


func pack_up(key: String) -> bool:
	if not camps.has(key) or camps[key][0] == "drop" or not opened.get(key, {}).is_empty():
		return false
	if camps[key][0] == "fire":
		if not receive("stone", 2):
			return false
	elif not receive(camps[key][0], 1):
		return false
	opened.erase(key)
	camps.erase(key)
	return true


# Write and validate a temporary copy before replacing the last good snapshot.
func save() -> bool:
	for key in harvested.keys():
		if harvested[key] <= hours:
			harvested.erase(key)
	var data := {
		"version": VERSION,
		"home": base.home,
		"parts": base.parts,
		"cars": garage.cars,
		"driver": garage.driver,
		"headlights": garage.lights,
		"equipped": equipped,
		"quick": quick,
		"healing": healing,
		"camps": camps,
		"harvested": harvested,
		"serial": serial,
		"legacy_stock": _legacy_stock,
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
	needs_settle = data.version < 8
	base = Home.new()
	if data.version >= 7:
		base.home = data.home
		base.parts = data.parts
	garage = Garage.new()
	if data.version >= 6:
		garage.cars = data.cars
		garage.driver = data.driver
		garage.lights = data.headlights
	equipped = data.get("equipped", {"coat": 0, "vest": 0, "ruck": 0, "tools": 0})
	quick = data.get("quick", ["", ""])
	healing = data.get("healing", 0.0)
	camps = data.get("camps", {})
	harvested = data.get("harvested", {})
	serial = data.get("serial", 0)
	_legacy_stock = data.get("legacy_stock", {})
	if data.version < 5:
		for key in data.opened:
			_legacy_stock[key.get_slice("/", 0)] = true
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
	if not d is Dictionary or d.get("version") not in [1, 2, 3, 4, 5, 6, 7, VERSION]:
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
	if d.version >= 7 and not Home.valid(d):
		return {}
	if d.version >= 6 and not Garage.valid(d):
		return {}
	if d.version >= 5 and not _valid_camp(d):
		return {}
	return d


static func _valid_camp(d: Dictionary) -> bool:
	if not d.get("serial") is int or d.serial < 0 or not d.get("legacy_stock") is Dictionary:
		return false
	if not d.get("quick") is Array or d.quick.size() != 2:
		return false
	for item in d.quick:
		if item != "" and (not ITEMS.has(item) or ITEMS[item][4] != FOOD):
			return false
	if not d.get("healing") is float or not is_finite(d.healing) or d.healing < 0 or d.healing > 25:
		return false
	if not d.get("equipped") is Dictionary or d.equipped.size() != 4:
		return false
	for item in ["coat", "vest", "ruck", "tools"]:
		var left: Variant = d.equipped.get(item)
		if not left is int or left < 0 or left > CONDITION[item]:
			return false
	if not d.get("harvested") is Dictionary or not d.get("camps") is Dictionary:
		return false
	for source in d.harvested:
		if (
			not source is String
			or not d.harvested[source] is float
			or not is_finite(d.harvested[source])
		):
			return false
	for key in d.camps:
		var record: Variant = d.camps[key]
		if (
			not key is String
			or not key.begins_with("built")
			or not record is Array
			or record.size() != 4
		):
			return false
		if record[0] not in ["drop", "chest", "fire", "bench"]:
			return false
		if not record[1] is Vector3 or not record[1].is_finite():
			return false
		if absf(record[1].x) > 500 or absf(record[1].z) > 500 or absf(record[1].y) > 65:
			return false
		if (
			not record[2] is float
			or not is_finite(record[2])
			or not record[3] is float
			or not is_finite(record[3])
		):
			return false
		if record[0] in ["chest", "drop"] and not d.opened.has(key):
			return false
	return true
