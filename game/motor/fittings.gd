## All installed accessories share a single surface per vehicle.
extends RefCounted
const Geometry = preload("res://world/geometry.gd")
const Garage = preload("res://motor/garage.gd")
const IRON := Color("273338")
const STEEL := Color("596060")
const GOLD := Color("cf8d40")
const TIRE := Color("212528")
const IVORY := Color("ffe7b0")
# Cab center, height, half depth, half width and bumper height.
const ROOFS := {
	"Conquer": [.28, 1.85, .63, .68, .58],
	"Doutrive": [.19, 1.39, .51, .63, .45],
	"Bokaroo": [-.34, 1.95, 1.14, .78, .63],
	"Shvan": [-.13, 1.92, 1.57, .83, .58]
}


static func build(id: int, flags: int) -> ArrayMesh:
	var art := Geometry.new()
	var cab: Array = ROOFS[Garage.name_of(id)]
	var roof: float = cab[1] + (.055 if flags & Garage.TRAIL else 0.0)
	var z: float = cab[0]
	var depth: float = cab[2]
	var w: float = cab[3]
	var height: float = cab[4]
	var size: Vector3 = Garage.PARKED[id][3]
	var front := size.z * .5 + .08
	if flags & Garage.RACK:
		for x in [-w, w]:
			art.box(Vector3(x, roof + .146, z), Vector3(.048, .07, depth * 2), IRON)
			for d in [-depth, depth]:
				art.box(Vector3(x, roof + .05, z + d), Vector3(.053, .21, .053), IRON)
		for i in 5:
			art.box(
				Vector3(0, roof + .06, z + depth * (i * .5 - 1)),
				Vector3(w * 2.1, .044, .106),
				STEEL
			)
		for side in [-1, 1]:
			var at := Vector3(w * .44 * side, roof + .234, z)
			art.box(
				at, Vector3(w * .79, .28, .83), Color("6a684b") if side > 0 else Color("884832")
			)
			for d in [-.27, .27]:
				art.box(at + Vector3(0, 0, d), Vector3(w * .82, .29, .057), IRON)
	if flags & Garage.GUARD:
		for x in [-.64, -.27, .27, .64]:
			art.box(
				Vector3(x, height + .095, front),
				Vector3(.079, .58, .132),
				IRON,
				Basis(Vector3.RIGHT, -.12)
			)
		for h in [-.06, .21, .35]:
			art.box(Vector3(0, height + h, front + .05), Vector3(size.x + .04, .071, .09), STEEL)
		for side in [-1, 1]:
			art.box(Vector3(side * .54, height - .095, front + .1), Vector3(.13, .1, .08), GOLD)
	if flags & Garage.ARMOR:
		for side in [-1, 1]:
			var x: float = side * (size.x * .5 + .02)
			art.box(Vector3(x, height + .18, z), Vector3(.065, .45, depth * 2 + .46), IRON)
			for i in 5:
				var d: float = z + depth * (i * .5 - 1)
				art.box(
					Vector3(x, height + .2, d),
					Vector3(.087, .36, .057),
					STEEL,
					Basis(Vector3.RIGHT, -.25)
				)
			for h in [.19, .3, .41]:
				art.box(Vector3(x * .965, roof - h, z), Vector3(.05, .038, depth * 2 + .34), IRON)
			for d in [-depth, depth]:
				art.box(Vector3(x * .965, roof - .32, z + d), Vector3(.06, .5, .044), STEEL)
	if flags & Garage.LAMPS:
		var point := Vector3(0, roof + .18, z + depth + .04)
		art.box(point, Vector3(w * 1.89, .17, .139), IRON)
		for i in 8:
			art.box(
				point + Vector3((i - 3.5) * w * .23, 0, .072), Vector3(w * .191, .107, .028), IVORY
			)
	if flags & Garage.TRAIL:
		for side in [-1, 1]:
			art.box(Vector3(side * size.x * .52, height * .58, 0), Vector3(.15, .106, 1.83), STEEL)
			art.box(Vector3(side * size.x * .52, height * .58, 0), Vector3(.158, .115, .16), GOLD)
	if flags & Garage.SPARE:
		var hub := Vector3(0, height + .39, -size.z * .5 - .071)
		art.beam(hub + Vector3.BACK * .11, hub - Vector3.BACK * .17, .36, TIRE, .36, 16)
		art.beam(hub - Vector3.BACK * .16, hub - Vector3.BACK * .19, .215, STEEL, .215, 12)
		art.beam(hub - Vector3.BACK * .18, hub - Vector3.BACK * .21, .092, IRON, .092, 8)
	return art.mesh()
