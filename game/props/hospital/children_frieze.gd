extends HospitalChildrenProp
## The painted parade round the top of the walls: patients on the way in, and well again
## on the way home. The origin is the floor's own, so the walls below are in plan
## coordinates, each from its left end to its right as you look at it.

const FROM_Y := 2.84
const TALL := 0.43
const STRIP := TALL * 4.0 # Each of the four strips is four times as wide as it is tall.
const WALLS: Array[Array] = [
	[Vector2(4.11, -9.11), Vector2(4.11, -14.85)],
	[Vector2(4.11, -14.84), Vector2(19.85, -14.84)],
	[Vector2(19.84, -14.85), Vector2(19.84, -9.11)],
	[Vector2(19.85, -9.11), Vector2(4.11, -9.11)]]


func _ready() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var marks := PackedVector2Array()
	var indices := PackedInt32Array()
	var gone := 0.0
	for wall: Array in WALLS:
		var from: Vector2 = wall[0]
		var to: Vector2 = wall[1]
		var long := from.distance_to(to)
		var along := (to - from) / long
		var out := Vector3(-along.y, 0, along.x)
		var here := 0.0
		while here < long - 0.001:
			var strip := int(gone / STRIP + 0.0001)
			var into := gone - strip * STRIP
			var step := minf(STRIP - into, long - here)
			if step < 0.002:
				gone += step
				here += step
				continue
			var base := points.size()
			for corner: Vector2 in [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]:
				var flat := from + along * (here + corner.x * step)
				points.append(Vector3(flat.x, FROM_Y + corner.y * TALL, flat.y) + out * 0.004)
				normals.append(out)
				marks.append(Vector2((into + corner.x * step) / STRIP, (strip % 4 + (1.0 - corner.y) * 0.996 + 0.002) / 4.0))
			indices.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))
			gone += step
			here += step
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_TEX_UV] = marks
	surface[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, picture("frieze.png", 0.85, 0.05))
	part(mesh, Vector3.ZERO)
