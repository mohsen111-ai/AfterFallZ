## Stationary vehicle view. The preview renders once per change.
extends "res://ui/pack_art.gd"

signal command(action: String)
signal changed(appearance: bool)
const Garage = preload("res://motor/garage.gd")
const Vehicles = preload("res://world/vehicles.gd")
const LEAVE := Rect2(22, 557, 134, 65)
const DRIVE := Rect2(165, 557, 304, 65)
const REFUEL := Rect2(340, 363, 129, 57)
const CARGO := Rect2(22, 470, 214, 60)
const SALVAGE := Rect2(244, 470, 225, 60)
const TABS := ["SERVICE", "PARTS", "UPGRADES"]
const PORTRAIT := Rect2(19, 95, 456, 253)
var id := -1
var section := 0
var message := ""
var _finger := -1
var _start := Vector2.ZERO
var _studio := SubViewport.new()
var _model: Node3D
var _garage: Garage
var _angle := .87


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	hide()
	_studio.size = Vector2i(760, 422)
	_studio.own_world_3d = true
	_studio.transparent_bg = true
	_studio.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_studio)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 3.94
	camera.position = Vector3(0, 3.18, 7)
	_studio.add_child(camera)
	camera.look_at(Vector3(0, 1, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-54, 36, 0)
	sun.light_energy = 1.32
	_studio.add_child(sun)
	var env := Environment.new()
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f6f8ff")
	env.ambient_light_energy = .74
	camera.environment = env


func open(profile: Survivor, index: int) -> void:
	run = profile
	_garage = run.garage
	id = index
	_garage.cars[id].seen = true
	section = 0
	_finger = -1
	_angle = .87
	message = ""
	_rebuild()
	show()
	queue_redraw()


func dismiss() -> void:
	hide()
	if is_instance_valid(_model):
		_model.free()
	_model = null


func _rebuild() -> void:
	if is_instance_valid(_model):
		_model.free()
	_model = Vehicles.visual(id, _garage.cars[id].mods, false, true)
	_studio.add_child(_model)
	_model.rotation.y = _angle
	_studio.render_target_update_mode = SubViewport.UPDATE_ONCE


func _offset() -> Vector2:
	return (size - Vector2(1100, 642)) * .5


func _input(event: InputEvent) -> void:
	if not visible or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.physical_keycode == KEY_E
	):
		get_viewport().set_input_as_handled()
		_tap(DRIVE.get_center())
		return
	if not (
		event is InputEventScreenTouch
		or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT)
	):
		return
	get_viewport().set_input_as_handled()
	var finger: int = event.index if event is InputEventScreenTouch else -2
	if event.pressed:
		_finger = finger
		_start = event.position
	elif _finger == finger:
		_finger = -1
		if not event.canceled and event.position.distance_to(_start) < 35:
			_tap(event.position - _offset())


func tab_rect(i: int) -> Rect2:
	return Rect2(521 + i * 188, 17, 181, 54)


func row_rect(i: int) -> Rect2:
	return Rect2(521, 125 + i * 61, 557, 55)


func _tap(p: Vector2) -> void:
	message = ""
	queue_redraw()
	for i in 3:
		if tab_rect(i).has_point(p):
			section = i
			return
	if LEAVE.has_point(p):
		command.emit("back")
	elif CARGO.has_point(p):
		command.emit("cargo")
	elif DRIVE.has_point(p):
		message = _garage.fault(id)
		if message.is_empty():
			command.emit("drive")
	elif PORTRAIT.has_point(p):
		_angle += PI * .5
		_model.rotation.y = _angle
		_studio.render_target_update_mode = SubViewport.UPDATE_ONCE
	else:
		_transaction(p)


func _transaction(p: Vector2) -> void:
	var before: int = _garage.cars[id].mods
	var stock: Dictionary = run.opened.get(Garage.cargo_key(id), {})
	var used := false
	if REFUEL.has_point(p):
		message = _garage.fill(id, run, run.panels == 3)
	elif SALVAGE.has_point(p):
		message = run.gather(Garage.salvage_key(id), "scrap", 2)
	else:
		for i in Garage.MODS.size() if section == 2 else Garage.PARTS.size():
			if not row_rect(i).has_point(p):
				continue
			if p.x < (825 if section == 1 else 942):
				return
			used = true
			match section:
				0:
					message = _garage.repair(id, i, run)
				1:
					message = _garage.exchange(id, i, run, p.x >= 957)
				2:
					message = _garage.modify(id, i, run, stock)
			break
		if not used:
			return
	if before != _garage.cars[id].mods:
		_rebuild()
	changed.emit(before != _garage.cars[id].mods)


func _draw() -> void:
	if id < 0:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color("071014e5"))
	draw_set_transform(_offset())
	draw_rect(Rect2(0, 0, 491, 642), Color("152225"))
	draw_rect(Rect2(502, 0, 598, 642), Color("101c20"))
	draw_rect(Rect2(0, 0, 105, 6), RED)
	var car: Dictionary = _garage.cars[id]
	var model := Garage.name_of(id)
	var specs: Array = Garage.SPECS[model]
	var fault := _garage.fault(id)
	_text(Vector2(24, 36), "FIELD SERVICE    /    VEHICLE %02d" % (id + 1), 19, GOLD)
	_text(Vector2(23, 81), "%s  ’%s" % [model.to_upper(), specs[0]], 38, PAPER, true)
	_box(
		Rect2(279, 40, 190, 40),
		"READY" if not fault else fault.to_upper(),
		SLATE,
		MOSS if not fault else COLORS[0],
		18
	)
	draw_rect(PORTRAIT, Color("1f3236"))
	for i in 12:
		var x := 36 + i * 38
		draw_line(Vector2(x, 104), Vector2(x, 339), Color("293c40"), 1)
	for i in 6:
		var y := 125 + i * 39
		draw_line(Vector2(24, y), Vector2(469, y), Color("293c40"), 1)
	draw_set_transform(_offset() + Vector2(250, 279), 0, Vector2(1, .24))
	draw_circle(Vector2.ZERO, 164, Color("0710148e"))
	draw_set_transform(_offset())
	draw_texture_rect(_studio.get_texture(), PORTRAIT, false)
	_text(Vector2(33, 336), "TAP TO ROTATE", 16, MUTED)
	_text(Vector2(352, 336), "%.2f  KM" % car.km, 18, MUTED)
	_text(Vector2(24, 389), "FUEL     %.1f / 20 L" % car.fuel, 24)
	draw_rect(Rect2(24, 404, 294, 8), SLATE)
	draw_rect(Rect2(24, 404, 294 * car.fuel / 20, 8), GOLD)
	var pump := run.panels == 3 and Garage.PUMP.distance_to(car.pos) < 13
	_box(REFUEL, "PUMP" if pump else "+5 L   × %d" % run.bag.get("fuel", 0), SLATE, GOLD)
	var load_g := Survivor.mass(run.opened.get(Garage.cargo_key(id), {}))
	_text(
		Vector2(24, 453),
		"CARGO   %.1f / %d KG" % [load_g * .001, _garage.load_limit(id) / 1000],
		20,
		MUTED
	)
	_text(Vector2(289, 453), "MAX   %d KM/H" % roundi(_garage.top_speed(id) * 3.6), 20, MUTED)
	_box(CARGO, "OPEN CARGO", SLATE)
	var depleted: bool = run.harvested.get(Garage.salvage_key(id), 0) > run.hours
	_box(
		SALVAGE,
		"DEPLETED" if depleted else "SALVAGE   +2 SCRAP",
		SLATE,
		MUTED if depleted else GOLD
	)
	_box(LEAVE, "CLOSE", SLATE)
	_box(DRIVE, "DRIVE" if not fault else "OFFLINE", RED if not fault else SLATE)
	for i in 3:
		_box(tab_rect(i), TABS[i], RED if i == section else SLATE)
	_text(
		Vector2(524, 106),
		"TOOLS   %d / 12      SCRAP   × %d" % ([run.equipped.tools, run.bag.get("scrap", 0)]),
		21,
		GOLD
	)
	if section == 2:
		_upgrades(car)
	else:
		_parts(car)
	var hints := [
		"One tool use and one scrap restore 50 points.",
		"Remove at 75% or higher. Fitting replaces a worn part.",
		"Each change uses a tool charge. Removal returns scrap."
	]
	_text(Vector2(524, 588), message if message else hints[section], 21, GOLD if message else MUTED)
	_text(Vector2(524, 619), "Power the three panels to use the pumps at Mercy Pass.", 18, MUTED)


func _parts(car: Dictionary) -> void:
	for i in Garage.PARTS.size():
		var pos := row_rect(i).position
		draw_rect(row_rect(i), Color("203134"))
		var value: float = car.parts[i]
		var tint := MOSS if value > 55 else (GOLD if value > 0 else COLORS[0])
		_text(pos + Vector2(13, 34), Garage.NAMES[i], 21)
		_text(pos + Vector2(174, 34), "%d%%" % ceili(value) if value >= 0 else "OUT", 20, tint)
		if section == 0:
			draw_rect(Rect2(pos + Vector2(247, 24), Vector2(169, 7)), Color("101b1d"))
			draw_rect(Rect2(pos + Vector2(247, 24), Vector2(maxf(value, 0) * 1.69, 7)), tint)
			_box(
				Rect2(pos + Vector2(434, 5), Vector2(115, 45)), "REPAIR", Color("32484b"), PAPER, 19
			)
		else:
			var count: int = run.bag.get(Garage.PARTS[i], 0)
			_text(pos + Vector2(241, 34), "× %d" % count, 20, GOLD)
			_box(
				Rect2(pos + Vector2(305, 5), Vector2(126, 45)),
				"REMOVE",
				SLATE,
				GOLD if value >= 75 else MUTED,
				18
			)
			_box(
				Rect2(pos + Vector2(436, 5), Vector2(113, 45)),
				"FIT",
				Color("32484b"),
				MOSS if count else MUTED,
				18
			)


func _upgrades(car: Dictionary) -> void:
	for i in Garage.MODS.size():
		var pos := row_rect(i).position
		var mod: Array = Garage.MODS[i]
		var installed := bool(car.mods & (1 << i))
		draw_rect(row_rect(i), Color("203134"))
		_text(pos + Vector2(13, 23), mod[0], 21)
		_text(pos + Vector2(13, 45), mod[1], 17, MUTED)
		if mod[3] > 0:
			_text(pos + Vector2(260, 35), "−%d%% speed" % roundi(mod[3] * 100), 17, COLORS[0])
		_text(pos + Vector2(365, 35), "× %d" % mod[2], 19, GOLD)
		_box(
			Rect2(pos + Vector2(423, 5), Vector2(126, 45)),
			"REMOVE" if installed else "FIT",
			Color("32484b"),
			MOSS if installed else PAPER,
			19
		)
