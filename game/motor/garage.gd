## Fleet state is indexed by the original spawn slot, never by a moving position.
extends RefCounted

const Kit = preload("res://player/kit.gd")
const PARKED := [
	["Conquer", Vector3(8, 0, 6.7), -1.07, Vector3(1.86, 1.66, 5.13)],
	["Doutrive", Vector3(-6.6, -.03, -15), .58, Vector3(1.73, 1.34, 4.66)],
	["Bokaroo", Vector3(-1.9, 0, -66), 1.07, Vector3(1.88, 1.76, 4.29)],
	["Shvan", Vector3(14, 0, -102), -1.3, Vector3(1.96, 1.9, 4.84)],
	["Doutrive", Vector3(-283, 0, 172), 1.53, Vector3(1.73, 1.34, 4.66)],
	["Bokaroo", Vector3(303, 0, 392), 2.85, Vector3(1.88, 1.76, 4.29)],
	["Shvan", Vector3(-315, 0, -347), 1.6, Vector3(1.96, 1.9, 4.84)],
	["Conquer", Vector3(291, 0, -103), 1.5, Vector3(1.86, 1.66, 5.13)]
]

const SPECS := {
	# Year, speed in m/s, cargo kg, acceleration and fuel use in litres per kilometre.
	"Conquer": ["89", 19.0, 44, 5.5, 3.2],
	"Doutrive": ["78", 21.0, 32, 6.2, 2.8],
	"Bokaroo": ["67", 18.0, 28, 6.0, 3.0],
	"Shvan": ["92", 16.0, 64, 4.7, 3.6]
}
const PARTS := ["motor", "battery", "tires", "gearbox", "radiator", "tank", "panels"]
const NAMES := [
	"Engine", "Battery", "Wheels & tires", "Transmission", "Radiator", "Fuel tank", "Bodywork"
]
const RACK := 1
const GUARD := 2
const ARMOR := 4
const TRAIL := 8
const LAMPS := 16
const SPARE := 32
# Label, benefit, scrap cost, road speed penalty.
const MODS := [
	["Roof rack", "+24 kg cargo", 3, .04],
	["Brush guard", "Less collision wear", 2, .03],
	["Armor & grilles", "Protects the body", 4, .08],
	["Trail kit", "Off-road speed & grip", 3, .05],
	["Light bar", "Longer beam · battery wear", 2, 0.0],
	["Spare tire", "Auto-fix a flat once", 2, .02]
]
const CAPACITY := 20.0
const PUMP := Vector3(11.75, 0, -5)
var cars := []
var driver := -1
var lights := false


func _init() -> void:
	for i in PARKED.size():
		var entry: Array = PARKED[i]
		var parts: Array = []
		for j in PARTS.size():
			parts.append(65.0 + float((i * 13 + j * 7) % 32))
		# Some wrecks need work. The first pickup is ready immediately.
		var broken := [-1, 1, 2, -1, 4, -1, 0, 3]
		if broken[i] >= 0:
			parts[broken[i]] = 0.0
		cars.append(
			{
				"pos": entry[1],
				"yaw": entry[2],
				"fuel": [6.0, 4.0, 7.0, 0.0, 6.0, 3.0, 9.0, 4.0][i],
				"parts": parts,
				"mods": 0,
				"seen": false,
				"km": 0.0
			}
		)


static func name_of(id: int) -> String:
	return PARKED[id][0]


static func cargo_key(id: int) -> String:
	return "car%d/Cargo" % id


static func salvage_key(id: int) -> String:
	var origin: Vector3 = PARKED[id][1]
	return "gcar%d,%d/scrap" % [origin.x, origin.z]


func load_limit(id: int) -> int:
	var kg: int = SPECS[name_of(id)][2]
	return (kg + (24 if cars[id].mods & RACK else 0)) * 1000


func top_speed(id: int) -> float:
	var car: Dictionary = cars[id]
	var penalty := 0.0
	for j in MODS.size():
		if car.mods & (1 << j):
			penalty += MODS[j][3]
	var power := clampf(minf(car.parts[0], car.parts[3]) / 55, 0, 1)
	return SPECS[name_of(id)][1] * (1.0 - penalty) * (.55 + .45 * power)


func fault(id: int) -> String:
	var car: Dictionary = cars[id]
	for j in PARTS.size():
		if car.parts[j] <= 0:
			return NAMES[j] + (" missing" if car.parts[j] < 0 else " broken")
	if car.fuel <= 0:
		return "Empty tank"
	return ""


func fill(id: int, kit: Kit, powered: bool) -> String:
	var car: Dictionary = cars[id]
	if car.parts[5] <= 0:
		return "Fix the tank first"
	if car.fuel >= CAPACITY:
		return "Tank full"
	if powered and car.pos.distance_to(PUMP) < 13:
		car.fuel = CAPACITY
		return "Filled at Mercy Pass"
	if not kit.bag.has("fuel"):
		return "Get a can at the Mercy Pass pumps"
	if car.fuel > CAPACITY - 5:
		return "Need 5 L of space in the tank"
	Kit.remove(kit.bag, "fuel", 1)
	car.fuel += 5.0
	return "Added 5 litres"


func _pay(kit: Kit, cost: int) -> String:
	if kit.equipped.tools <= 0:
		return "Equip a tool kit from Craft / Hand"
	if kit.bag.get("scrap", 0) < cost:
		return "Need %d scrap metal" % cost
	if cost > 0:
		Kit.remove(kit.bag, "scrap", cost)
	kit.equipped.tools -= 1
	return ""


func repair(id: int, index: int, kit: Kit) -> String:
	var parts: Array = cars[id].parts
	if parts[index] < 0:
		return "Fit a replacement from another vehicle"
	if parts[index] >= 100:
		return "Already at full condition"
	var message := _pay(kit, 1)
	if message.is_empty():
		parts[index] = minf(100.0, parts[index] + 50.0)
		return NAMES[index] + " repaired"
	return message


func exchange(id: int, index: int, kit: Kit, install: bool) -> String:
	var car: Dictionary = cars[id]
	var part: String = PARTS[index]
	if kit.equipped.tools <= 0:
		return "Equip a tool kit from Craft / Hand"
	if install and not kit.bag.has(part):
		return "No matching spare in your backpack"
	if not install:
		var error := _strip(car, index, kit)
		if error != "":
			return error
	if install:
		if car.parts[index] >= 75:
			return "Existing part is as good or better"
		Kit.remove(kit.bag, part, 1)
		car.parts[index] = 75.0
	kit.equipped.tools -= 1
	return NAMES[index] + (" installed" if install else " removed")


func _strip(car: Dictionary, index: int, kit: Kit) -> String:
	if car.parts[index] < 75:
		return "Repair to 75% before removing"
	if index == 5 and car.fuel > 0:
		return "Empty the tank first"
	if not kit.receive(PARTS[index], 1):
		return "Make room in your backpack"
	car.parts[index] = -1.0
	return ""


func modify(id: int, index: int, kit: Kit, cargo: Dictionary) -> String:
	var flag := 1 << index
	var car: Dictionary = cars[id]
	var removing: bool = bool(car.mods & flag)
	if removing and flag == RACK and Kit.mass(cargo) > load_limit(id) - 24000:
		return "Unload excess cargo before removal"
	var price: int = MODS[index][2]
	if removing and Kit.mass(kit.bag) + price * Kit.ITEMS.scrap[3] > kit.capacity():
		return "Make room for returned scrap"
	var error := _pay(kit, 0 if removing else price)
	if not error.is_empty():
		return error
	if removing:
		kit.receive("scrap", price)
	if flag == SPARE and not removing and car.parts[2] == 0:
		car.parts[2] = 60.0
		return "Spare fitted to flat tire"
	car.mods ^= flag
	return MODS[index][0] + (" removed" if removing else " fitted")


func wear(id: int, km: float, rough: bool) -> void:
	var car: Dictionary = cars[id]
	var parts: Array = car.parts
	var spec: Array = SPECS[name_of(id)]
	car.km += km
	var trail: bool = rough and (car.mods & TRAIL) == 0
	var cost: float = km * spec[4] * (1.4 if trail else 1.0) * (1.4 if parts[5] < 35 else 1.0)
	car.fuel = maxf(0, car.fuel - cost)
	parts[0] = maxf(0, parts[0] - km * (8 if parts[4] < 35 else 2))
	parts[1] = maxf(0, parts[1] - km * (5 if lights and car.mods & LAMPS else 1))
	parts[2] = maxf(0, parts[2] - km * (12 if trail else 4))
	parts[3] = maxf(0, parts[3] - km * 1.4)
	parts[4] = maxf(0, parts[4] - km * 1.1)
	if parts[2] <= 0 and car.mods & SPARE:
		car.mods &= ~SPARE
		parts[2] = 60.0


func impact(id: int, speed: float) -> void:
	if speed < 4:
		return
	var car: Dictionary = cars[id]
	var force := speed * (.52 if car.mods & GUARD else 1.0)
	var parts: Array = car.parts
	parts[6] = maxf(0, parts[6] - force * (.45 if car.mods & ARMOR else 1.15))
	parts[4] = maxf(0, parts[4] - force * .42)
	parts[5] = maxf(0, parts[5] - force * .21)


static func valid(data: Dictionary) -> bool:
	if not data.get("cars") is Array or data.cars.size() != PARKED.size():
		return false
	if (
		not data.get("driver") is int
		or data.driver < -1
		or data.driver >= PARKED.size()
		or not data.get("headlights") is bool
	):
		return false
	for car in data.cars:
		if not car is Dictionary or not car.get("pos") is Vector3 or not car.pos.is_finite():
			return false
		if maxf(absf(car.pos.x), absf(car.pos.z)) > 498 or absf(car.pos.y) > 60:
			return false
		if (
			not car.get("mods") is int
			or car.mods < 0
			or car.mods >= 1 << MODS.size()
			or not car.get("seen") is bool
		):
			return false
		for key in ["yaw", "fuel", "km"]:
			if not car.get(key) is float or not is_finite(car[key]):
				return false
		if (
			car.fuel < 0
			or car.fuel > CAPACITY
			or car.km < 0
			or not car.get("parts") is Array
			or car.parts.size() != PARTS.size()
		):
			return false
		for value in car.parts:
			if not value is float or not is_finite(value) or value < -1 or value > 100:
				return false
	return true
