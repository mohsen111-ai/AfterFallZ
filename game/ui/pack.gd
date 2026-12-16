## Left page for carried items, right page for the current task.
extends "res://ui/blueprints.gd"

signal closed
signal changed
signal placing(item: String, amount: int)

const FILTER_X := [20, 93, 231, 329, 424, 516]
const NAV := ["MAP", "CRAFT", "GEAR", "BUILD"]
const ACTION := Rect2(577, 463, 499, 69)
const UTILITY := Rect2(576, 502, 498, 51)

var key := ""
var inspected := ""
var message := ""
var tab := 0
var category := 0
var page := 0
var section := 0
var other_page := 0
var _touch_id := -1
var _down := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()


func open(survivor: Survivor, container: String) -> void:
	run = survivor
	key = container
	category = 0
	page = 0
	other_page = 0
	section = 0
	tab = 0
	selected = ""
	confirming = false
	if run.base.parts.has(key):
		selected = key
		tab = 3
	if run.station(key) != "Hand":
		tab = 1
		section = 1 if run.station(key) == "Bench" else 2
	message = ""
	inspected = ""
	_touch_id = -1
	show()
	queue_redraw()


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


func _list(take: bool) -> Array:
	var stock: Dictionary = run.opened.get(key, {}) if take else run.bag
	var result := []
	for item in Survivor.ITEMS:
		if stock.has(item) and (take or category == 0 or Survivor.ITEMS[item][4] == category):
			result.append(item)
	return result


func _container() -> bool:
	return key != "" and run.opened.has(key)


func _storage() -> bool:
	return _container() and run.storage_limit(key) > 0


func _finish(text: String) -> void:
	message = text
	if key.begins_with("built") and not run.camps.has(key):
		closed.emit()
		return
	changed.emit()
	queue_redraw()


func _activate(p: Vector2) -> void:
	if not REMOVE.has_point(p) or tab != 3 or inspected != "":
		confirming = false
	message = ""
	queue_redraw()
	if CLOSE.has_point(p):
		closed.emit()
		return
	if p.x < 536:
		_left_tap(p)
		return
	if inspected != "":
		_inspect_tap(p)
		return
	if _container():
		_container_tap(p)
		return
	if key.ends_with("/Read note"):
		return
	for i in NAV.size():
		if _nav_rect(i).has_point(p):
			tab = i
			return
	if tab == 0 and CHART.has_point(p):
		var pin := ((p - CHART.get_center()) / CHART.size) * 1000
		run.marker = Vector2.INF if pin.distance_to(run.marker) < 35 else pin
		_finish("Waypoint cleared" if run.marker == Vector2.INF else "Waypoint set")
	elif tab == 1:
		_craft_tap(p)
	elif tab == 3:
		_build_tap(p)
	elif tab == 2:
		for i in 2:
			if _pair(i, 498).has_point(p) and run.quick[i] != "":
				run.quick[i] = ""
				_finish("Quick slot cleared")
				break


func _left_tap(p: Vector2) -> void:
	for i in Survivor.FILTERS.size():
		if _filter_rect(i).has_point(p):
			category = i
			page = 0
			inspected = ""
			return
	var options := _list(false)
	if _pager_tap(p, options.size(), false):
		return
	for i in 5:
		var index := page * 5 + i
		if index >= options.size() or not _row_rect(i, false).has_point(p):
			continue
		var item: String = options[index]
		var meta: Array = Survivor.ITEMS[item]
		inspected = ""
		if p.x < 94:
			inspected = item
		elif _storage():
			var n := run.store(key, item, run.bag[item])
			_finish("Stored × %d" % n if n else "Storage full")
		elif meta[4] == Survivor.CAMP:
			placing.emit(item, 0)
		elif meta[4] == Survivor.MATERIAL:
			inspected = item
		elif run.use(item):
			_finish(meta[0] + (" equipped" if meta[4] == Survivor.GEAR else " used"))
		else:
			message = "Already equipped" if meta[4] == Survivor.GEAR else "Already full or healing"
		return


func _inspect_tap(p: Vector2) -> void:
	for i in 2:
		if (
			_pair(i, 294).has_point(p)
			and run.bag.has(inspected)
			and Survivor.ITEMS[inspected][4] == Survivor.FOOD
		):
			run.bind_slot(i, inspected)
			_finish("Quick slots updated")
			return
		if _pair(i, 378).has_point(p) and run.bag.has(inspected):
			var count: int = 1 if i == 0 else run.bag[inspected]
			if _storage():
				var n := run.store(key, inspected, count)
				inspected = ""
				_finish("Stored × %d" % n if n else "Storage full")
			else:
				placing.emit(inspected, count)
			return
	inspected = ""


func _container_tap(p: Vector2) -> void:
	var options := _list(true)
	if _pager_tap(p, options.size(), true):
		return
	if ALL.has_point(p):
		if options.is_empty():
			if run.camps.has(key) and run.pack_up(key):
				_finish("Chest packed")
			elif run.camps.has(key):
				message = "Make room in your backpack"
			return
		var n := 0
		for item in options:
			n += run.collect(key, item)
		_finish("Took %d items" % n if n else "Backpack full")
		return
	for i in 4:
		var index := other_page * 4 + i
		if index >= options.size() or not _row_rect(i, true).has_point(p):
			continue
		var item: String = options[index]
		if p.x < 649:
			inspected = item
		else:
			var amount := run.collect(key, item)
			_finish(
				"Took %s × %d" % [Survivor.ITEMS[item][0], amount] if amount else "Backpack full"
			)
		return


func _recipes() -> Array:
	var result := []
	for item in Survivor.RECIPES:
		if Survivor.RECIPES[item][0] == Survivor.STATIONS[section]:
			result.append(item)
	return result


func _craft_tap(p: Vector2) -> void:
	for i in 3:
		if _station_rect(i).has_point(p):
			section = i
			return
	var recipes := _recipes()
	for i in recipes.size():
		if _recipe_rect(i).has_point(p):
			var item: String = recipes[i]
			var station := run.station(key)
			if run.craft(item, station):
				category = 0
				page = _list(false).find(item) / 5
				_finish("Made " + Survivor.ITEMS[item][0])
			else:
				message = run.craft_error(item, station)
			return
	if not UTILITY.has_point(p) or not run.camps.has(key):
		return
	if run.camps[key][0] == "fire" and p.x < 822:
		if run.feed_fire(key):
			_finish("Added four hours of fuel")
		else:
			message = "Need wood"
	elif run.pack_up(key):
		_finish("Packed")
	else:
		message = "Backpack full"


func _pager_tap(p: Vector2, count: int, take: bool) -> bool:
	var per := 4 if take else 5
	var last := ceili(float(count) / per) - 1
	if last < 1:
		return false
	for side in 2:
		if _page_rect(side, take).has_point(p):
			var direction := -1 if side == 0 else 1
			if take:
				other_page = clampi(other_page + direction, 0, last)
			else:
				page = clampi(page + direction, 0, last)
			return true
	return false


func _draw() -> void:
	if not run:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("071014d9"))
	draw_set_transform(_offset())
	draw_rect(SIDE, Color("152225fa"))
	draw_rect(Rect2(553, 0, 547, 642), Color("101c20fa"))
	draw_rect(Rect2(0, 0, 105, 6), RED)
	_left_page()
	if inspected != "":
		_inspect_page()
	elif key.ends_with("/Read note"):
		_note_page()
	elif _container():
		_storage_page()
	else:
		match tab:
			0:
				_map()
			1:
				_craft_page()
			2:
				_gear_page()
			3:
				_build_page()
		for i in NAV.size():
			_box(_nav_rect(i), NAV[i], RED if tab == i else SLATE)
	_box(CLOSE, "CLOSE", Color("344447"), PAPER, 24)


func _left_page() -> void:
	_text(Vector2(22, 51), "BACKPACK", 36, PAPER, true)
	var load_g := Survivor.mass(run.bag)
	var cap := run.capacity()
	var color := RED if load_g > cap else GOLD
	_text(Vector2(303, 43), "%.1f  /  %.0f KG" % [load_g * .001, cap * .001], 23, color)
	draw_rect(Rect2(303, 51, 207, 4), SLATE)
	draw_rect(Rect2(303, 51, 207 * minf(1, float(load_g) / cap), 4), color)
	for i in 3:
		var x := 23 + i * 166
		_text(
			Vector2(x, 81),
			Survivor.LABELS[i].to_upper() + "   %d" % ceili(run.vitals[i]),
			20,
			COLORS[i]
		)
		draw_rect(Rect2(x, 89, 148, 4), SLATE)
		draw_rect(Rect2(x, 89, run.vitals[i] * 1.48, 4), COLORS[i])
	for i in Survivor.FILTERS.size():
		_box(
			_filter_rect(i),
			Survivor.FILTERS[i],
			Color("af4b30") if category == i else SLATE,
			PAPER,
			18
		)
	var options := _list(false)
	page = clampi(page, 0, maxi(0, ceili(options.size() / 5.0) - 1))
	if options.is_empty():
		_text(Vector2(26, 230), "No items here", 29)
		_text(Vector2(26, 280), "Gather wood, stone and greens outdoors.", 22, MUTED)
		_text(Vector2(26, 316), "Check sofas for cloth and vehicles for scrap.", 22, MUTED)
		_text(Vector2(26, 352), "Worktable by the service shop at Mercy Pass.", 22, GOLD)
	else:
		_rows(options, false)
	_pager(options.size(), false)
	var hint := "Tap icon for details   /   Tap row to use"
	if _storage():
		hint = "Tap a row to store   /   Tap icon to split"
	_text(Vector2(23, 615), message if message else hint, 22, GOLD if message else MUTED)


func _storage_page() -> void:
	_text(Vector2(578, 52), key.get_slice("/", 1).to_upper(), 34, PAPER, true)
	var options := _list(true)
	other_page = clampi(other_page, 0, maxi(0, ceili(options.size() / 4.0) - 1))
	var title := "TAP A ROW TO TAKE A STACK"
	if _storage():
		title = (
			"STORED    %.1f  /  %.0f KG"
			% [Survivor.mass(run.opened[key]) * .001, run.storage_limit(key) * .001]
		)
	_text(Vector2(579, 95), title, 21, GOLD)
	if options.is_empty():
		_text(Vector2(580, 209), "Empty", 30, MUTED)
		if _storage():
			_text(Vector2(580, 257), "Tap a backpack item to store it here.", 23)
			if run.camps.has(key):
				_box(ALL, "PACK UP EMPTY CHEST", SLATE, GOLD)
	else:
		_rows(options, true)
		_pager(options.size(), true)
		_box(ALL, "TAKE ALL   ›", RED, PAPER, 26)


func _rows(options: Array, take: bool) -> void:
	var stock: Dictionary = run.opened[key] if take else run.bag
	var per := 4 if take else 5
	var start := per * (other_page if take else page)
	for i in mini(per, options.size() - start):
		var item: String = options[start + i]
		var meta: Array = Survivor.ITEMS[item]
		var rect := _row_rect(i, take)
		var color := _tint(item)
		draw_rect(rect, Color("223235"))
		draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), color)
		_symbol(item, rect.position + Vector2(37, 32), color)
		_text(rect.position + Vector2(73, 28), meta[0] + "   × %d" % stock[item], 24)
		var sub := "%.2f kg" % (stock[item] * meta[3] * .001)
		for j in 3:
			if meta[2][j] > 0:
				sub += "   +%d %s" % [meta[2][j], Survivor.LABELS[j]]
		if item in Survivor.CONDITION:
			sub += "    %d durability" % Survivor.CONDITION[item]
		_text(rect.position + Vector2(73, 52), sub, 17, MUTED)
		var verb: String = "TAKE" if take else ("STORE" if _storage() else meta[1].to_upper())
		_text(rect.position + Vector2(387, 40), verb + "  ›", 20, color)


func _tint(item: String) -> Color:
	var meta: Array = Survivor.ITEMS[item]
	if meta[4] == Survivor.FOOD:
		return COLORS[meta[2].max_axis_index()]
	return MOSS if meta[4] == Survivor.MATERIAL else GOLD


func _pager(count: int, take: bool) -> void:
	var pages := ceili(float(count) / (4 if take else 5))
	if pages < 2:
		return
	var current := other_page if take else page
	var p := _page_rect(0, take).position
	_box(_page_rect(0, take), "‹   PREV", SLATE, MUTED if current == 0 else PAPER)
	_box(_page_rect(1, take), "NEXT   ›", SLATE, MUTED if current + 1 == pages else PAPER)
	_text(p + Vector2(225, 32), "%d / %d" % [current + 1, pages], 20, GOLD)


func _inspect_page() -> void:
	var meta: Array = Survivor.ITEMS[inspected]
	_text(Vector2(580, 55), "INSPECT", 35, PAPER, true)
	_symbol(inspected, Vector2(605, 130), _tint(inspected))
	_text(Vector2(651, 141), meta[0], 31)
	_text(Vector2(580, 196), meta[5], 22, MUTED)
	_text(
		Vector2(580, 245),
		"%.2f kg each    /    Packed × %d" % [meta[3] * .001, run.bag.get(inspected, 0)],
		22,
		GOLD
	)
	if run.bag.has(inspected):
		for i in 2:
			if meta[4] == Survivor.FOOD:
				var title := "UNBIND" if run.quick[i] == inspected else "QUICK"
				_box(_pair(i, 294), title + "   %d" % (i + 1), SLATE, MOSS)
			var verb := "STORE" if _storage() else "DROP"
			_box(_pair(i, 378), verb + ("   ONE" if i == 0 else "   STACK"), SLATE, GOLD)
	_box(ACTION, "BACK", SLATE)


func _gear_page() -> void:
	_text(Vector2(578, 53), "EQUIPMENT", 36, PAPER, true)
	_text(Vector2(579, 92), "Tap a spare in the backpack to equip or replace.", 21, MUTED)
	var names := ["gloves", "coat", "vest", "ruck", "tools"]
	var benefits := ["Hit strength", "−2 damage", "−4 damage", "+10 kg", "Bench recipes"]
	for i in names.size():
		var name_id: String = names[i]
		var value := run.condition(name_id)
		var limit: int = Survivor.CONDITION[name_id]
		var at := Vector2(576, 115 + i * 68)
		var tint := MOSS if value > 0 else MUTED
		draw_rect(Rect2(at, Vector2(501, 61)), SLATE)
		_symbol(name_id, at + Vector2(32, 31), tint)
		_text(at + Vector2(68, 29), Survivor.ITEMS[name_id][0], 23)
		_text(at + Vector2(68, 51), benefits[i], 17, tint)
		_text(at + Vector2(358, 29), "%d / %d" % [value, limit] if value else "EMPTY", 19, tint)
		draw_rect(Rect2(at + Vector2(355, 40), Vector2(121, 5)), Color("122023"))
		draw_rect(Rect2(at + Vector2(355, 40), Vector2(121 * float(value) / limit, 5)), tint)
	_text(
		Vector2(579, 485), "QUICK SLOTS   /   Set from an item icon, tap below to clear", 19, GOLD
	)
	for i in 2:
		var item: String = run.quick[i]
		var label: String = (
			"Empty" if not item else Survivor.ITEMS[item][0] + "  × %d" % run.bag.get(item, 0)
		)
		_box(_pair(i, 498), "%d   %s" % [i + 1, label], SLATE, PAPER, 19)


func _craft_page() -> void:
	_text(Vector2(578, 51), "CRAFTING", 35, PAPER, true)
	var station := run.station(key)
	_text(Vector2(852, 46), "TOOLS   %d / 12" % run.equipped.tools, 21, GOLD)
	for i in 3:
		_box(
			_station_rect(i),
			Survivor.STATIONS[i].to_upper(),
			Color("af4b30") if section == i else SLATE
		)
	var recipes := _recipes()
	for i in recipes.size():
		var item: String = recipes[i]
		var recipe: Array = Survivor.RECIPES[item]
		var rect := _recipe_rect(i)
		var ok := run.craft_error(item, station).is_empty()
		draw_rect(rect, Color("223235"))
		_symbol(item, rect.position + Vector2(35, 33), _tint(item))
		_text(rect.position + Vector2(72, 28), Survivor.ITEMS[item][0], 23)
		var x := rect.position.x + 72
		for part in recipe[1]:
			var need: int = recipe[1][part]
			var have: int = run.bag.get(part, 0)
			var label := "%s %d/%d" % [Survivor.ITEMS[part][0], have, need]
			if part == "water":
				label = "Water %d/%d" % [have, need]
			if part == "beans":
				label = "Beans %d/%d" % [have, need]
			if part == "herb":
				label = "Greens %d/%d" % [have, need]
			_text(Vector2(x, rect.position.y + 52), label, 18, MOSS if have >= need else COLORS[0])
			x += FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x + 13
		if recipe[2]:
			_text(
				Vector2(x, rect.position.y + 52),
				"Tool",
				18,
				MOSS if run.equipped.tools else COLORS[0]
			)
		_box(
			Rect2(rect.position + Vector2(396, 8), Vector2(95, 49)),
			"MAKE",
			RED if ok else Color("162426"),
			PAPER if ok else MUTED
		)
	var hint := "Carry the kit, then tap PLACE in your backpack."
	if section == 1:
		hint = (
			"A tool kit costs 2 scrap and 1 wood."
			if station == "Bench"
			else "Use a worktable at the service shop or camp."
		)
	if section == 2:
		hint = "Collect water while wading. Use a lit fire."
		if station in ["Cold", "Fire"]:
			var remaining: float = maxf(0, run.camps[key][3] - run.hours)
			hint = "Fuel    %.1f h    /    Wood × %d" % [remaining, run.bag.get("wood", 0)]
	var bottom := 145 + recipes.size() * 71
	if not run.camps.has(key) or bottom < 462:
		_text(Vector2(579, bottom + 23), hint, 20, MUTED)
	if run.camps.has(key):
		if station in ["Cold", "Fire"]:
			_box(Rect2(576, 502, 244, 51), "+ 4 H    /    1 WOOD", SLATE, GOLD)
			_box(Rect2(831, 502, 243, 51), "RECOVER 2 STONE", SLATE)
		else:
			_box(UTILITY, "PACK UP WORKTABLE", SLATE, GOLD)


func _note_page() -> void:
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


func _row_rect(i: int, take: bool) -> Rect2:
	return Rect2(577 if take else 20, (123 if take else 160) + i * 71, 499 if take else 496, 64)


func _pair(i: int, y: int) -> Rect2:
	return Rect2(577 + i * 255, y, 243, 60)


func _filter_rect(i: int) -> Rect2:
	return Rect2(FILTER_X[i], 104, FILTER_X[i + 1] - FILTER_X[i] - 4, 46)


func _page_rect(side: int, take: bool) -> Rect2:
	return Rect2((577 if take else 20) + side * 357, 422 if take else 523, 139, 50)


func _recipe_rect(i: int) -> Rect2:
	return Rect2(576, 139 + i * 71, 500, 64)


func _nav_rect(i: int) -> Rect2:
	return Rect2(572 + i * 83, 573, 77, 62)


func _station_rect(i: int) -> Rect2:
	return Rect2(576 + i * 169, 72, 162, 54)
