## Positions in metres. North points along -Z. The map, road builder, foliage
## exclusions and streaming jobs all read from this district layout.
extends RefCounted

const LIMIT := 500
const CELL := 100
const HIGHWAYS := [-300, 0, 300]
const STREETS := [-350, -100, 175, 400]
const PAD := Rect2(4.25, -19.5, 17.5, 31)
const STOP := Rect2(-10, -32, 36, 46)
const TOWN := Vector3(0, 0, -100)
const FIRST := Vector3(-12, 0, -45)
# x, z, clockwise quarter turns from a south-facing entrance, building design.
const LOTS := [
	[-17, -45, 1, 0],
	[18, -52, -1, 2],
	[-18, -73, 1, 1],
	[18, -77, -1, 4],
	[-44, -84, 2, 2],
	[44, -84, 2, 0],
	[-18, -119, 0, 3],
	[18, -119, 0, 5],
	[46, -119, 0, 1],
	[-46, -119, 0, 2],
	[18, -146, -1, 0],
	[-18, -151, 1, 2],
	[-17, 54, 1, 1],
	[18, 86, -1, 2],
	[102, 156, 0, 0],
	[134, 156, 0, 1],
	[-279, 194, 0, 4],
	[-320, 156, 2, 2],
	[-320, 194, 0, 1],
	[-282, 135, -1, 0],
	[282, -119, 0, 3],
	[319, -119, 0, 0],
	[319, -79, 2, 2],
	[282, -79, 2, 1],
	[-282, -330, 2, 1],
	[-319, -367, 0, 0],
	[-248, -367, 0, 2],
	[18, -369, 0, 4],
	[280, 380, 2, 1],
	[318, 417, 0, 2],
	[-18, 416, 0, 0],
	[-319, 420, 0, 3],
	[-412, 86, 1, 0],
	[423, -260, -1, 2],
	[193, -435, 0, 1],
	[-205, 315, 2, 0],
	[-121, -193, 0, 6],
	[179, 55, 1, 6],
	[-412, -428, 2, 6],
	[428, 302, -1, 6],
	[-78, 294, 0, 6],
	[375, -391, 0, 6],
	[-406, -37, 2, 6],
	[68, -296, 1, 6]
]
# One worthwhile find in each occupied building. The same addresses drive
# the patrols, so a supply case cannot silently move to an unguarded lot.
const GUARDED := {
	"18,-77": ["Medical case", "bandage"],
	"-44,-84": ["Supply crate", "gloves"],
	"-18,-119": ["Produce crate", "beans"],
	"18,-119": ["Parcel bin", "gloves"],
	"18,-146": ["Nightstand", "bandage"],
	"-279,194": ["Medical case", "bandage"],
	"319,-119": ["Supply crate", "gloves"],
	"-282,-330": ["Refrigerator", "water"],
	"18,-369": ["Medical case", "bandage"],
	"280,380": ["Nightstand", "gloves"],
	"-319,420": ["Produce crate", "beans"],
	"423,-260": ["Supply crate", "gloves"]
}
const NAMES := {
	"Mercy Pass": Vector2(0, 0),
	"Alder Creek": Vector2(0, -100),
	"Eastgate": Vector2(300, -100),
	"Orchard": Vector2(-300, 175),
	"North Ridge": Vector2(-300, -350),
	"Lowfields": Vector2(300, 400)
}


static func cell_at(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / CELL), floori(p.z / CELL))


static func road_distance(p: Vector2) -> float:
	var d := INF
	for x in HIGHWAYS:
		d = minf(d, absf(p.x - x))
	for z in STREETS:
		d = minf(d, absf(p.y - z))
	return d


static func surface_at(foot: Vector3) -> StringName:
	var p := Vector2(foot.x, foot.z)
	var distance := road_distance(p)
	if distance <= 4.25:
		return &"asphalt"
	if PAD.has_point(p):
		return &"concrete"
	if distance <= 5.25:
		return &"gravel"
	for lot in LOTS:
		if lot[3] == 6:
			continue
		var delta := (p - Vector2(lot[0], lot[1])).abs()
		if delta.x <= 5 and delta.y <= 5:
			return &"wood"
	return &"grass"
