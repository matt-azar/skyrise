class_name ShoalBed
extends RefCounted
## How high the sand and the rocks stand in a tank, on a coarse grid, so that
## animals swim over them. Read from the finished scenery, once for each tank.

const CELL := 0.2
const HARD: Array[String] = ["ground", "rock", "coral", "things"]

var _from := Vector2.ZERO
var _wide := 1
var _deep := 1
var _tops := PackedFloat32Array()
var _sands := PackedFloat32Array()
var _roof := 0.0


static func of(tank: Tank) -> ShoalBed:
	if not tank.has_meta(&"shoal_bed"):
		tank.set_meta(&"shoal_bed", ShoalBed.new(tank))
	return tank.get_meta(&"shoal_bed")


func _init(tank: Tank) -> void:
	var water := tank.water
	_from = Vector2(water.position.x, water.position.z)
	_wide = ceili(water.size.x / CELL)
	_deep = ceili(water.size.z / CELL)
	_roof = water.end.y
	_tops.resize(_wide * _deep)
	_tops.fill(water.position.y + 0.1)
	_sands = _tops.duplicate()
	var scenery := tank.get_node_or_null(^"Scenery") as MeshInstance3D
	if scenery == null or not scenery.mesh is ArrayMesh:
		return
	var mesh := scenery.mesh as ArrayMesh
	for surface: int in mesh.get_surface_count():
		var id := mesh.surface_get_name(surface)
		if id not in HARD:
			continue
		var points: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for point: Vector3 in points:
			var cell := clampi(int((point.z - _from.y) / CELL), 0, _deep - 1) * _wide + clampi(int((point.x - _from.x) / CELL), 0, _wide - 1)
			if point.y > _tops[cell]:
				_tops[cell] = point.y
		if id == "ground":
			_sands = _tops.duplicate()


## The highest hard thing under a place.
func top(x: float, z: float) -> float:
	return _tops[clampi(int((z - _from.y) / CELL), 0, _deep - 1) * _wide + clampi(int((x - _from.x) / CELL), 0, _wide - 1)]


## The sand there, smoothly.
func sand(x: float, z: float) -> float:
	var u := clampf((x - _from.x) / CELL - 0.5, 0.0, _wide - 1.001)
	var v := clampf((z - _from.y) / CELL - 0.5, 0.0, _deep - 1.001)
	var cell := int(v) * _wide + int(u)
	var right := 1 if _wide > 1 else 0
	var down := _wide if _deep > 1 else 0
	return lerpf(lerpf(_sands[cell], _sands[cell + right], u - int(u)), lerpf(_sands[cell + down], _sands[cell + down + right], u - int(u)), v - int(v))


## Whether anything stands on the sand there.
func is_bare(x: float, z: float) -> bool:
	return top(x, z) < sand(x, z) + 0.09


## Moves something out of the rock by no more than `most`: up where the rock is
## low, and aside where it stands too tall.
func clear(at: Vector3, margin: float, most: float) -> Vector3:
	var short := top(at.x, at.z) + margin - at.y
	if short <= 0.0:
		return at
	if short < 0.7 and at.y + short < _roof - margin:
		at.y += minf(short, most)
		return at
	const STEP := CELL * 1.5
	var away := Vector3(top(at.x - STEP, at.z) - top(at.x + STEP, at.z), 0, top(at.x, at.z - STEP) - top(at.x, at.z + STEP))
	if away.length_squared() < 0.0001:
		at.y += minf(short, most)
		return at
	return at + away.normalized() * minf(short, most)
