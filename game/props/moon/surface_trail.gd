class_name MoonSurfaceTrail
extends Prop
## The way up Supper Hill: six sets of boot prints and small orange flags.

## From the porch to behind the chairs, from the middle of the floor.
const WAY: Array[Vector2] = [Vector2(0.0, 16.5), Vector2(3.5, 30), Vector2(9, 48), Vector2(14, 66), Vector2(21, 84), Vector2(28, 99), Vector2(33, 110), Vector2(34, 115)]
const FLAG_EVERY := 9.0


func _ready() -> void:
	var up: Array[Dictionary] = []
	for i: int in 6:
		up.append_array(MoonSurfacePrints.walk(_path(i), MoonSurfacePrints.BOOT, 0.82, 0.36, (i - 2.5) * 0.52, i + 2))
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
	var one := MoonSurfaceShape.new()
	one.tube([Vector3(0, -0.15, 0), Vector3(0, 0.82, 0), Vector3(0.24, 0.82, 0)], 0.006, "#d8dcdc r0.4 m0.5", 5)
	one.box(Vector3(0.23, 0.16, 0.006), Vector3(0.12, 0.735, 0), "#ff6a24 r0.7 g0.10")
	var curve := Curve2D.new()
	for spot: Vector2 in WAY:
		curve.add_point(spot)
	var count := int(curve.get_baked_length() / FLAG_EVERY)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = one.finish(MoonSurfaceKit.paint())
	many.instance_count = count
	for i: int in count:
		var gone := i * FLAG_EVERY + 1.5
		var here := curve.sample_baked(gone)
		var way := (curve.sample_baked(gone + 0.5) - here).normalized()
		here += Vector2(-way.y, way.x) * (-2.3 if i % 2 == 0 else 2.3)
		var at := MoonBase.middle + Vector3(here.x, 0, here.y)
		at.y = MoonGround.height(at)
		many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0.05 * sin(i * 2.0), i * 0.7, 0.06 * cos(i * 3.0))), to_local(at)))
	var shown := MultiMeshInstance3D.new()
	shown.name = "Flags"
	shown.multimesh = many
	shown.layers = City.OUTDOORS
	add_child(shown)
