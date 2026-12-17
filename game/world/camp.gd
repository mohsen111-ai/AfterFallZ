## Rebuild player-made props from save data only near the current cell.
extends Node3D

const Models = preload("res://world/camp_models.gd")
const Atlas = preload("res://world/atlas.gd")
const Relief = preload("res://world/relief.gd")
const Survivor = preload("res://player/survivor.gd")
const Walker = preload("res://player/walker.gd")
const BENCH := Vector3(18.8, 0, -11.05)
const YIELDS := {"wood": 2, "stone": 2, "scrap": 2, "cloth": 2, "herb": 2, "raw": 1}
const STARTERS := {
	"wood": Vector3(20.75, 0, -11),
	"stone": Vector3(20.77, 0, -9.7),
	"cloth": Vector3(17.14, 0, -11.13),
	"scrap": Vector3(17.14, 0, -9.95)
}
var run: Survivor
var active := {}
var item := ""
var count := 0
var reason := ""
var _preview := MeshInstance3D.new()
var _paint := StandardMaterial3D.new()
var _last := Vector2i(999, 999)
var _fires := {}
var _clock := 0.0
var _fire_light := OmniLight3D.new()
var _clearances := PackedVector3Array([Walker.SPAWN])
var _space_check := PhysicsShapeQueryParameters3D.new()
var _bounds := BoxShape3D.new()


func _ready() -> void:
	_space_check.shape = _bounds
	_space_check.collision_mask = 7
	for lot in Atlas.LOTS:
		if lot[3] != 6:
			var facing := Vector3.BACK.rotated(Vector3.UP, lot[2] * PI / 2)
			_clearances.append(Vector3(lot[0], 0, lot[1]) + facing * 5)
	_spawn("bench", BENCH, 0, "stop/Worktable")
	for kind in STARTERS:
		_spawn(kind, STARTERS[kind], 0, "gstop/" + kind)
	var sign := Label3D.new()
	sign.text = "WORKTABLE"
	sign.font = preload("res://fonts/Anton-Regular.ttf")
	sign.font_size = 74
	sign.pixel_size = .0043
	sign.outline_size = 0
	sign.modulate = Color("ffcb76")
	sign.position = BENCH + Vector3(0, 1.75, -.37)
	sign.visibility_range_end = 28
	add_child(sign)
	add_child(_preview)
	_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preview.material_override = _paint
	_preview.hide()
	add_child(_fire_light)
	_fire_light.light_color = Color("ff994b")
	_fire_light.omni_range = 6
	_fire_light.shadow_enabled = false
	_fire_light.hide()


func _spawn(kind: String, point: Vector3, yaw: float, key: String) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = point
	body.rotation.y = yaw
	if kind == "drop" or kind in YIELDS or kind == "fire":
		body.collision_layer = 4
		body.collision_mask = 0
	var hit := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Models.SIZE[kind]
	hit.shape = shape
	hit.position.y = shape.size.y * .5
	hit.set_meta("field", key)
	body.add_child(hit)
	var prop := MeshInstance3D.new()
	prop.mesh = Models.model(kind)
	prop.visibility_range_end = 48
	if kind in YIELDS or kind == "drop":
		prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		prop.visibility_range_end = 28
	body.add_child(prop)
	if kind == "fire":
		var flame := MeshInstance3D.new()
		flame.mesh = Models.model("flame")
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.visibility_range_end = 42
		body.add_child(flame)
		_fires[key] = flame
	add_child(body)
	return body


func reset(profile: Survivor) -> void:
	cancel()
	for body in active.values():
		body.free()
	active.clear()
	_fires.clear()
	_fire_light.hide()
	_last = Vector2i(999, 999)
	run = profile


func sync(eye: Vector3, force := false) -> void:
	var cell := Atlas.cell_at(eye)
	if not force and cell == _last:
		return
	_last = cell
	for key in active.keys():
		if not run.camps.has(key) or not _near(cell, active[key].position):
			active[key].free()
			active.erase(key)
			_fires.erase(key)
	for key in run.camps:
		var entry: Array = run.camps[key]
		if not active.has(key) and _near(cell, entry[1]):
			active[key] = _spawn(entry[0], entry[1], entry[2], key)
	flicker(eye, 0)


func _near(cell: Vector2i, point: Vector3) -> bool:
	var offset := (cell - Atlas.cell_at(point)).abs()
	return maxi(offset.x, offset.y) <= 1


func flicker(eye: Vector3, delta: float) -> void:
	if _fires.is_empty():
		_fire_light.hide()
		return
	_clock += delta
	var nearest := 12.0 * 12.0
	var pulse := sin(7.7 * _clock) * .08 + sin(18.13 * _clock) * .06
	for key in _fires:
		var flame: MeshInstance3D = _fires[key]
		flame.visible = run.station(key) == "Fire"
		if not flame.visible:
			continue
		var distance := eye.distance_squared_to(flame.global_position)
		if distance < nearest:
			nearest = distance
			_fire_light.position = flame.global_position + Vector3.UP * .86
	_fire_light.visible = nearest < 144
	_fire_light.light_energy = 2.55 + pulse * 2


func begin(selected: String, amount: int) -> void:
	item = selected
	count = amount
	var kind := "drop" if count else item
	_preview.mesh = Models.model(kind)
	_bounds.size = Models.SIZE[kind] + Vector3(.12, 0, .12)
	_preview.show()


func cancel() -> void:
	item = ""
	count = 0
	reason = ""
	_preview.hide()


func aim(walker: Walker) -> void:
	var forward := -walker.basis.z
	var foot := walker.position + forward * (1.42 if count else 1.94)
	var space := get_world_3d().direct_space_state
	var ray := PhysicsRayQueryParameters3D.create(
		foot + Vector3.UP * .48, foot + Vector3.DOWN * .7, 1, [walker.get_rid()]
	)
	var hit := space.intersect_ray(ray)
	if hit:
		foot = hit.position
	if Atlas.surface_at(foot) == &"wood" and absf(foot.y) < .1:
		foot.y = .03
	_preview.position = foot
	_preview.rotation.y = walker.rotation.y
	reason = _check(walker, hit, ray)
	_paint.albedo_color = Color("87e7b29c") if reason.is_empty() else Color("ff715598")


func _check(walker: Walker, hit: Dictionary, ray: PhysicsRayQueryParameters3D) -> String:
	var foot := _preview.position
	if hit.is_empty() or hit.normal.y < .97 or absf(foot.y - walker.position.y) > .39:
		return "Find level ground"
	if (
		walker.swimming
		or Relief.water_depth(foot) > .01
		or maxf(absf(foot.x), absf(foot.z)) > 498.9
	):
		return "Find dry ground"
	if (
		count == 0
		and item == "fire"
		and (
			Atlas.sheltered(foot)
			or Atlas.surface_at(foot) == &"wood"
			or hit.collider.has_meta("floor_tile")
		)
	):
		return "Campfires go outside"
	var space := get_world_3d().direct_space_state
	ray.from = walker.camera.global_position
	ray.to = foot + Vector3.UP * .22
	if space.intersect_ray(ray):
		return "Path blocked"
	_space_check.transform = Transform3D(
		_preview.basis, foot + Vector3.UP * (.105 + _bounds.size.y * .5)
	)
	if not space.intersect_shape(_space_check, 1).is_empty():
		return "Space occupied"
	return _clearance_error(foot)


func _clearance_error(foot: Vector3) -> String:
	if count == 0:
		for point in _clearances:
			if point.distance_squared_to(foot) < 3.1:
				return (
					"Leave the spawn clear" if point == Walker.SPAWN else "Leave the entrance clear"
				)
	return ""


func confirm(walker: Walker) -> String:
	if item.is_empty():
		return ""
	aim(walker)
	if not reason.is_empty():
		return ""
	var key := run.place(item, _preview.position, _preview.rotation.y, count)
	cancel()
	sync(walker.position, true)
	return key
