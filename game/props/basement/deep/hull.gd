class_name DeepHull
## Builds a wooden rowing boat: 3.6 m long, with its bow toward -Z. Heights count
## from the waterline.

const LONG := 3.6
const HALF := 0.68
const SHEER := 0.36
const KEEL := -0.2
const FLOOR := -0.09


## Half the boat's width at the rail, from 0 at the bow to 1 at the stern.
static func half_width(along: float) -> float:
	return HALF * (pow(sin(clampf(along * 1.25, 0.0, 1.0) * PI / 2.0), 0.8) if along < 0.8 else lerpf(1.0, 0.8, (along - 0.8) / 0.2))


static func rail_height(along: float) -> float:
	return SHEER + 0.22 * pow(1.0 - along, 2.4) + 0.05 * pow(along, 3.0)


## The planked skin, inside and out. `gap` leaves out planks for a boat under repair.
static func skin(outside: String, inside: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for layer: int in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(Blocks.material(outside if layer == 0 else inside))
		tool.set_smooth_group(0)
		var thick := 0.0 if layer == 0 else 0.03
		var steps := 18
		var around := 6 # Strakes on each side.
		for i: int in steps:
			for side: float in [-1.0, 1.0]:
				for j: int in around:
					var a := _point(float(i) / steps, float(j) / around, side, thick, 0.0)
					var b := _point(float(i + 1) / steps, float(j) / around, side, thick, 0.0)
					# Each plank laps a little over the one below it.
					var c := _point(float(i + 1) / steps, float(j + 1) / around, side, thick, 0.012)
					var d := _point(float(i) / steps, float(j + 1) / around, side, thick, 0.012)
					var flip := (side > 0.0) == (layer == 0)
					for corner: Vector3 in ([a, b, c, a, c, d] if flip else [a, c, b, a, d, c]):
						tool.add_vertex(corner)
		# The flat stern.
		var middle := Vector3(0, SHEER * 0.5, LONG / 2.0 - thick)
		for side: float in [-1.0, 1.0]:
			for j: int in around:
				var a := _point(1.0, float(j) / around, side, thick, 0.0)
				var b := _point(1.0, float(j + 1) / around, side, thick, 0.0)
				a.z = middle.z
				b.z = middle.z
				var flip := (side > 0.0) != (layer == 0)
				for corner: Vector3 in ([middle, a, b] if flip else [middle, b, a]):
					tool.add_vertex(corner)
			var top := _point(1.0, 1.0, side, thick, 0.0)
			top.z = middle.z
			var peak := Vector3(0, rail_height(1.0) + 0.04, middle.z)
			var flip := (side > 0.0) != (layer == 0)
			for corner: Vector3 in ([middle, top, peak] if flip else [middle, peak, top]):
				tool.add_vertex(corner)
		tool.generate_normals()
		tool.commit(mesh)
	return mesh


static func _point(along: float, up: float, side: float, inward: float, lap: float) -> Vector3:
	var wide := maxf(half_width(along) - inward, 0.0)
	var keel := lerpf(KEEL + inward, 0.12, pow(1.0 - along, 5.0))
	var out := pow(up, 0.55)
	return Vector3(side * (wide * out + lap * minf(wide * 4.0, 1.0)), lerpf(keel, rail_height(along), pow(up, 1.35)), lerpf(-LONG / 2.0, LONG / 2.0, along))


## A whole boat: skin, rails, ribs, floor boards and seats.
static func build(prop: Prop, parent: Node3D, paint: String, inside := "deep_wood_own", planks := "deep_wood_own") -> void:
	prop.part(skin(paint, inside), Vector3.ZERO, parent)
	for side: float in [-1.0, 1.0]:
		var rail: Array[Vector3] = []
		for i: int in 19:
			var along := i / 18.0
			rail.append(Vector3(side * half_width(along), rail_height(along), lerpf(-LONG / 2.0, LONG / 2.0, along)))
		prop.tube(rail, 0.024, planks, parent)
	var ribs := SurfaceTool.new()
	ribs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for along: float in [0.2, 0.34, 0.48, 0.62, 0.76, 0.9]:
		for side: float in [-1.0, 1.0]:
			var path := PackedVector3Array()
			for j: int in 6:
				path.append(_point(along, 0.12 + 0.16 * j, side, 0.035, 0.0))
			ribs.append_from(Shapes.loose(Shapes.tube(path, 0.015, Blocks.material(planks), 5)), 0, Transform3D.IDENTITY)
	ribs.set_material(Blocks.material(planks))
	prop.part(ribs.commit(), Vector3.ZERO, parent)
	for i: int in 4:
		var x := -0.3 + i * 0.2
		prop.box(Vector3(0.17, 0.02, 2.3 if i in [1, 2] else 1.7), Vector3(x, FLOOR, 0.25), planks, parent)
	for seat: Vector2 in [Vector2(-0.75, 0.42), Vector2(0.35, 0.36), Vector2(1.42, 0.42)]:
		var along := (seat.x + LONG / 2.0) / LONG
		prop.rounded(Vector3(half_width(along) * 2.0 - 0.08, 0.035, 0.27), 0.01, Vector3(0, 0.17, seat.x), planks, parent)
	prop.tube([Vector3(0, KEEL + 0.05, -1.7), Vector3(0, 0.3, -1.79), Vector3(0, 0.66, -1.84)] as Array[Vector3], 0.03, planks, parent)
