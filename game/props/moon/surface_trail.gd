class_name MoonSurfaceTrail
extends Prop
## The ways people walk: boot prints between the porch and everything around the base, and up Supper Hill
## six sets of them with small orange flags.

## From the porch to behind the chairs, from the middle of the floor.
const WAY: Array[Vector2] = [Vector2(0.0, 16.5), Vector2(3.5, 30), Vector2(9, 48), Vector2(14, 66), Vector2(21, 84), Vector2(28, 99), Vector2(33, 110), Vector2(34, 115)]
const FLAG_EVERY := 9.0
## Between the porch and what stands around the base, from the middle of the floor. tools/moon/terrain.py
## paints the same ways as trodden ground.
const ROUNDS: Array[Array] = [
	[Vector2(0, 14.6), Vector2(-3.5, 17.2), Vector2(-7.6, 17.4), Vector2(-10.6, 18.6)],
	[Vector2(0.3, 14.8), Vector2(6, 16.6), Vector2(12, 16.5), Vector2(21, 16.5)],
	[Vector2(0.5, 15.2), Vector2(6, 19.5), Vector2(12.6, 21.6), Vector2(14.6, 22.2)],
	[Vector2(16, 22.4), Vector2(18.5, 23.4), Vector2(22, 24.4), Vector2(28, 22.6)],
	[Vector2(-3.5, 16.4), Vector2(-14, 11.8), Vector2(-20.4, 8.4), Vector2(-20.2, 5.8)],
	[Vector2(-20.6, 7.8), Vector2(-24.5, 0), Vector2(-28, -7.4), Vector2(-29.6, -8.8)],
	[Vector2(-24.4, -4), Vector2(-23.4, -15.6), Vector2(-14, -18.4), Vector2(6, -18.6), Vector2(14, -17.8)],
	[Vector2(14.6, -17.9), Vector2(21.6, -13), Vector2(22, 2), Vector2(20.6, 12.4)],
]

var _things: Dictionary[String, Mesh] = {}


## Runs on the reading thread.
func prepare() -> void:
	_things = MoonSurfaceKit.meshes("things")

func _ready() -> void:
	if _things.is_empty():
		prepare()
	var up: Array[Dictionary] = []
	for i: int in 6:
		up.append_array(MoonSurfacePrints.walk(_path(i), MoonSurfacePrints.BOOT, 0.82, 0.36, (i - 2.5) * 0.52, i + 2))
	for i: int in ROUNDS.size():
		var way := PackedVector2Array()
		for spot: Vector2 in ROUNDS[i]:
			way.append(spot + Vector2(MoonBase.middle.x, MoonBase.middle.z))
		var back := way.duplicate()
		back.reverse()
		for k: int in 4: # Out and back, by different people
			up.append_array(MoonSurfacePrints.walk(way if k % 2 == 0 else back, MoonSurfacePrints.BOOT, 0.74, 0.36, (k - 1.5) * 0.5, 20 + i * 4 + k))
	MoonSurfacePrints.show_in(self, up)
	_plant_flags()
	add_to_group(MoonBase.OUT_HERE)


func _path(who: int) -> PackedVector2Array:
	var result := PackedVector2Array()
	var middle := Vector2(MoonBase.middle.x, MoonBase.middle.z)
	for spot: Vector2 in WAY:
		result.append(middle + spot)
	var chair := MoonSurfaceHill.chair_at(who)
	var hill: Vector3 = MoonGround.place("chairs")
	# Round behind the row, then to the feet of the chair from its side.
	result.append(Vector2(hill.x + chair.x + 0.48, hill.z + chair.z - 1.1))
	result.append(Vector2(hill.x + chair.x + 0.48, hill.z + chair.z + 0.1))
	result.append(Vector2(hill.x + chair.x + 0.12, hill.z + chair.z + 0.62))
	return result


func _plant_flags() -> void:
	var curve := Curve2D.new()
	for spot: Vector2 in WAY:
		curve.add_point(spot)
	var count := int(curve.get_baked_length() / FLAG_EVERY)
	var spots: Array[Transform3D] = []
	for i: int in count:
		var gone := i * FLAG_EVERY + 1.5
		var here := curve.sample_baked(gone)
		var way := (curve.sample_baked(gone + 0.5) - here).normalized()
		here += Vector2(-way.y, way.x) * (-2.3 if i % 2 == 0 else 2.3)
		var at := MoonBase.middle + Vector3(here.x, 0, here.y)
		at.y = MoonGround.height(at)
		spots.append(Transform3D(Basis.from_euler(Vector3(0.05 * sin(i * 2.0), i * 0.7, 0.06 * cos(i * 3.0))), to_local(at)))
	MoonSurfaceKit.show_many(self, _things["Flag"], MoonSurfaceKit.paint(), spots, 140.0).name = "Flags"
