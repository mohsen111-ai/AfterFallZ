## All lasting state of one expedition. No references to streamed nodes.
extends RefCounted

const ITEMS := {
	"water": ["Bottled water", "Drink", Vector3(0, 0, 38)],
	"beans": ["Tinned beans", "Eat", Vector3(0, 36, 4)],
	"bar": ["Oat bar", "Eat", Vector3(0, 18, 0)],
	"juice": ["Apple juice", "Drink", Vector3(0, 7, 24)],
	"bandage": ["Bandage", "Apply", Vector3(32, 0, 0)]
}
const LABELS := ["Health", "Food", "Water"]
const POOLS := {
	"Refrigerator": ["water", "juice", "beans"],
	"Nightstand": ["bandage", "bar"],
	"Writing desk": ["bar", "bandage", "water"],
	"Kitchen drawers": ["beans", "bar", "juice"],
	"Produce crate": ["beans", "juice", "bar"],
	"Medical case": ["bandage", "bandage", "water"],
	"Camp trunk": ["beans", "water", "bandage"]
}
const PATH := "user://district.save"
const BACKUP := PATH + ".previous"
const VERSION := 1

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


func advance(seconds: float, sprinting: bool) -> bool:
	var cost := seconds * (1.35 if sprinting else 1.0)
	vitals.y = maxf(0, vitals.y - cost * .044)
	vitals.z = maxf(0, vitals.z - cost * .064)
	if vitals.y == 0 or vitals.z == 0:
		vitals.x = maxf(0, vitals.x - seconds * .78)
	return vitals.x == 0


func search(key: String) -> Dictionary:
	if not opened.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = world_seed ^ key.hash()
		var name := key.get_slice("/", 1)
		var pool: Array = POOLS.get(name, ["bar", "bandage", "water", "beans"])
		var contents := {}
		for i in rng.randi_range(2, 4):
			var item: String = pool[0] if i == 0 else pool[rng.randi_range(0, pool.size() - 1)]
			contents[item] = contents.get(item, 0) + 1
		opened[key] = contents
	return opened[key]


func collect(key: String, item: String) -> void:
	if not opened.has(key) or not opened[key].has(item):
		return
	bag[item] = bag.get(item, 0) + opened[key][item]
	opened[key].erase(item)
	scavenged = true


func use(item: String) -> bool:
	if not bag.has(item):
		return false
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
	if not d is Dictionary or d.get("version") != VERSION:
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
		or d.position.y < -.5
		or d.position.y > 15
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
