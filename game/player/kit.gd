## The backpack and its transactions have no scene or UI dependencies.
## Mass is in whole grams so a stack transfer never accumulates rounding error.
extends RefCounted

const FOOD := 1
const MATERIAL := 2
const GEAR := 3
const CAMP := 4
const FILTERS := ["ALL", "AID & FOOD", "PARTS", "GEAR", "CAMP"]
const GLOVE_LIFE := 18
const CONDITION := {"gloves": GLOVE_LIFE, "coat": 18, "vest": 24, "ruck": 30, "tools": 12}
const BASE_LOAD := 12000
const EXTRA_LOAD := 10000
const CHEST_LOAD := 48000
# Label, action, vital changes, grams, category, inspection text.
const ITEMS := {
	"water":
	["Clean water", "Drink", Vector3(0, 0, 38), 500, FOOD, "Safe to drink. Also used in cooking."],
	"beans": ["Tinned beans", "Eat", Vector3(0, 36, 4), 420, FOOD, "Eat cold or cook over a fire."],
	"bar": ["Oat bar", "Eat", Vector3(0, 18, 0), 80, FOOD, "A light snack for the road."],
	"juice": ["Apple juice", "Drink", Vector3(0, 7, 24), 300, FOOD, "Sealed carton."],
	"bandage":
	["Bandage", "Apply", Vector3(32, 0, 0), 80, FOOD, "Sterile dressing. Restores health."],
	"gloves": ["Work gloves", "Wear", Vector3.ZERO, 250, GEAR, "18 hits. Replace a worn pair."],
	"stew": ["Camp stew", "Eat", Vector3(8, 58, 24), 680, FOOD, "Cooked beans and wild greens."],
	"tea": ["Herbal tea", "Drink", Vector3(12, 0, 46), 480, FOOD, "Warm tea made at a campfire."],
	"wrap":
	["Field dressing", "Apply", Vector3(20, 0, 0), 130, FOOD, "20 health now, then 25 over time."],
	"wood": ["Wood", "Info", Vector3.ZERO, 650, MATERIAL, "Gather from trunks and fallen logs."],
	"stone":
	["Stone", "Info", Vector3.ZERO, 500, MATERIAL, "Collect from boulders and rock piles."],
	"scrap":
	[
		"Scrap metal",
		"Info",
		Vector3.ZERO,
		450,
		MATERIAL,
		"Search parked vehicles and salvage piles."
	],
	"cloth":
	["Cloth", "Info", Vector3.ZERO, 120, MATERIAL, "Find fabric rolls at work sites and in homes."],
	"herb":
	["Wild greens", "Info", Vector3.ZERO, 40, MATERIAL, "Gather yellow flowers in the woods."],
	"raw":
	[
		"Untreated water",
		"Info",
		Vector3.ZERO,
		500,
		MATERIAL,
		"Collect in shallows. Boil at a lit campfire."
	],
	"tools":
	["Tool kit", "Equip", Vector3.ZERO, 800, GEAR, "12 uses. Needed for advanced bench recipes."],
	"coat":
	[
		"Canvas jacket",
		"Wear",
		Vector3.ZERO,
		860,
		GEAR,
		"Reduces incoming damage by 2. Lasts 18 hits."
	],
	"vest":
	["Padded vest", "Wear", Vector3.ZERO, 1600, GEAR, "Reduces damage by 4. Wear over a jacket."],
	"ruck": ["Trail pack", "Wear", Vector3.ZERO, 850, GEAR, "Adds 10 kg capacity. Lasts 30 hits."],
	"fire":
	["Campfire kit", "Place", Vector3.ZERO, 2300, CAMP, "Outdoor cooking. Add wood for more time."],
	"chest":
	["Storage chest", "Place", Vector3.ZERO, 3200, CAMP, "Stores 48 kg indoors or outside."],
	"bench":
	["Worktable", "Place", Vector3.ZERO, 4300, CAMP, "Place on level ground to craft equipment."],
	"fuel":
	[
		"Fuel can · 5 L",
		"Info",
		Vector3.ZERO,
		4000,
		MATERIAL,
		"Add fuel from the vehicle service screen."
	],
	"motor":
	["Engine", "Info", Vector3.ZERO, 9600, MATERIAL, "Replacement engine for a parked vehicle."],
	"battery":
	[
		"Battery",
		"Info",
		Vector3.ZERO,
		2800,
		MATERIAL,
		"Install in a vehicle to restore starting power."
	],
	"tires":
	["Wheel set", "Info", Vector3.ZERO, 6400, MATERIAL, "A set of wheels with serviceable tires."],
	"gearbox":
	[
		"Transmission",
		"Info",
		Vector3.ZERO,
		5800,
		MATERIAL,
		"Replacement transmission for a vehicle."
	],
	"radiator": ["Radiator", "Info", Vector3.ZERO, 3100, MATERIAL, "Replacement cooling system."],
	"tank": ["Fuel tank", "Info", Vector3.ZERO, 3400, MATERIAL, "Replacement 20 litre tank."],
	"panels":
	["Body panels", "Info", Vector3.ZERO, 4200, MATERIAL, "Restore the shell of a damaged vehicle."]
}
const STATIONS := ["Hand", "Bench", "Fire"]
# Station, materials, whether a tool kit use is required.
const RECIPES := {
	"fire": ["Hand", {"wood": 2, "stone": 2}, false],
	"tools": ["Hand", {"scrap": 2, "wood": 1}, false],
	"wrap": ["Hand", {"cloth": 1, "herb": 2}, false],
	"bench": ["Hand", {"wood": 5, "scrap": 3}, false],
	"chest": ["Bench", {"wood": 4, "scrap": 2}, false],
	"ruck": ["Bench", {"cloth": 3, "scrap": 1}, true],
	"coat": ["Bench", {"cloth": 3}, true],
	"vest": ["Bench", {"scrap": 3, "cloth": 2}, true],
	"gloves": ["Bench", {"cloth": 2}, true],
	"water": ["Fire", {"raw": 1}, false],
	"tea": ["Fire", {"water": 1, "herb": 1}, false],
	"stew": ["Fire", {"beans": 1, "water": 1, "herb": 1}, false]
}

var bag := {}
var gloves := GLOVE_LIFE
var equipped := {"coat": 0, "vest": 0, "ruck": 0, "tools": 0}
var quick := ["", ""]
var healing := 0.0


static func mass(stock: Dictionary) -> int:
	var total := 0
	for item in stock:
		total += int(ITEMS[item][3]) * int(stock[item])
	return total


func capacity() -> int:
	return BASE_LOAD + (EXTRA_LOAD if equipped.ruck > 0 else 0)


static func remove(stock: Dictionary, item: String, count: int) -> void:
	stock[item] -= count
	if stock[item] == 0:
		stock.erase(item)


func receive(item: String, count: int) -> bool:
	if not ITEMS.has(item) or count <= 0 or mass(bag) + ITEMS[item][3] * count > capacity():
		return false
	bag[item] = bag.get(item, 0) + count
	return true


# A full bag may take part of a stack. Anything that did not fit stays put.
static func transfer(
	source: Dictionary, dest: Dictionary, item: String, count: int, limit: int
) -> int:
	if not source.has(item) or count < 1:
		return 0
	var free := maxi(0, limit - mass(dest))
	var fit := floori(float(free) / ITEMS[item][3])
	var amount := mini(mini(source[item], count), fit)
	if amount > 0:
		remove(source, item, amount)
		dest[item] = dest.get(item, 0) + amount
	return amount


func condition(item: String) -> int:
	return gloves if item == "gloves" else equipped.get(item, 0)


func equip(item: String) -> bool:
	if not bag.has(item) or not CONDITION.has(item) or condition(item) == CONDITION[item]:
		return false
	if item == "gloves":
		gloves = GLOVE_LIFE
	else:
		equipped[item] = CONDITION[item]
	remove(bag, item, 1)
	return true


func absorb_hit(damage: int) -> int:
	var reduction := (2 if equipped.coat > 0 else 0) + (4 if equipped.vest > 0 else 0)
	for item in ["coat", "vest", "ruck"]:
		equipped[item] = maxi(0, equipped[item] - 1)
	return maxi(0, damage - reduction)


func craft_error(item: String, station: String) -> String:
	if not RECIPES.has(item):
		return "Unknown recipe"
	var recipe: Array = RECIPES[item]
	if recipe[0] != "Hand" and recipe[0] != station:
		return "Use a lit campfire" if recipe[0] == "Fire" else "Use a worktable"
	if recipe[2] and equipped.tools == 0:
		return "Equip a tool kit first"
	var cost: Dictionary = recipe[1]
	for part in cost:
		if bag.get(part, 0) < cost[part]:
			return "Need more " + ITEMS[part][0].to_lower()
	var extra: int = ITEMS[item][3] - mass(cost)
	if extra > 0 and mass(bag) + extra > capacity():
		return "Not enough room"
	return ""


func craft(item: String, station: String) -> bool:
	if craft_error(item, station) != "":
		return false
	var cost: Dictionary = RECIPES[item][1]
	for part in cost:
		remove(bag, part, cost[part])
	if RECIPES[item][2]:
		equipped.tools -= 1
	bag[item] = bag.get(item, 0) + 1
	return true


func bind_slot(index: int, item: String) -> void:
	if index not in [0, 1] or not bag.has(item) or ITEMS[item][4] != FOOD:
		return
	if quick[1 - index] == item:
		quick[1 - index] = ""
	quick[index] = "" if quick[index] == item else item
