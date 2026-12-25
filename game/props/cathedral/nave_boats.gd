extends Prop
## Twelve small boats hung in the arches of the nave, each with a lamp at its bow. The last one's
## lamp is out. Three numbers for each, where its keel is.

const SCALE := 1.45
const CROWN := 4.62 ## The top of the arch, where the cord is fixed.

@export var spots: Array = []


func _ready() -> void:
	var made := BowlingAssembly.new()
	made.add(_hull(), Vector3.ZERO, "#6b4a30 r0.6")
	for side: float in [-1.0, 1.0]: # The rail, painted
		var edge: Array[Vector3] = []
		for i: int in 9:
			edge.append(_rib(i / 8.0, side))
		made.tube(edge, 0.006, "#27468f r0.6", 5)
	made.box(Vector3(0.012, 0.035, 0.36), Vector3(0, 0.004, 0), "#4a3120 r0.7") # The keel
	for z: float in [-0.12, 0.10]:
		made.box(Vector3(0.18, 0.008, 0.045), Vector3(0, 0.095, z), "#8a6a45 r0.7")
	made.cylinder(0.007, 0.42, Vector3(0, 0.28, -0.04), "#8a6a45 r0.7", Vector3.ZERO, 6)
	made.cylinder(0.005, 0.26, Vector3(0, 0.40, -0.04), "#8a6a45 r0.7", Vector3(62, 0, 0), 5)
	made.cylinder(0.018, 0.25, Vector3(0, 0.385, -0.04), "#cfc4a6 r0.95", Vector3(62, 0, 0), 7) # The sail, furled
	made.lathe([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.02, 0.006), Vector2(0, 0.006)], Vector3(0, 0.19, 0.31), "#a8843f r0.32 m0.9", Vector3.ZERO, 8)
	made.lathe([Vector2(0, 0.06), Vector2(0.022, 0.058), Vector2(0.008, 0.075), Vector2(0, 0.08)], Vector3(0, 0.19, 0.31), "#a8843f r0.32 m0.9", Vector3.ZERO, 8)
	for i: int in 3:
		made.cylinder(0.0018, 0.056, Vector3(sin(i * 2.1) * 0.018, 0.223, 0.31 + cos(i * 2.1) * 0.018), "#a8843f r0.32 m0.9", Vector3.ZERO, 4)
	made.tube([Vector3(0, 0.15, 0.27), Vector3(0, 0.172, 0.31), Vector3(0, 0.192, 0.31)], 0.004, "#a8843f r0.32 m0.9", 5)
	var top := (CROWN - float(spots[1])) / SCALE
	for z: float in [-0.24, 0.22]:
		made.tube([Vector3(0, 0.13, z), Vector3(0, 0.62, 0)], 0.0025, "#a5916a r1", 4)
	made.tube([Vector3(0, 0.62, 0), Vector3(0, top, 0)], 0.003, "#a5916a r1", 4)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = made.build()
	many.instance_count = spots.size() / 3
	var lamps := PackedVector3Array()
	for i: int in many.instance_count:
		# They sail east with the altar ahead, none quite in line.
		var place := Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.16 * sin(i * 2.7)).scaled(Vector3.ONE * SCALE), Vector3(spots[i * 3], spots[i * 3 + 1], spots[i * 3 + 2]))
		many.set_instance_transform(i, place)
		if i < many.instance_count - 1:
			lamps.append(place * Vector3(0, 0.198, 0.31))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	CathedralNaveFlames.add_to(self, lamps, 0.05)


## A point on the hull's edge, `along` from stern to bow.
static func _rib(along: float, side: float, down := 0.0) -> Vector3:
	var out := along * 2.0 - 1.0
	var wide := 0.125 * pow(1.0 - out * out, 0.7)
	var high := 0.115 + 0.085 * out * out
	var keel := 0.012 + 0.10 * out * out * out * out # It lifts toward the ends, which lean out.
	return Vector3(side * wide * pow(cos(down * PI / 2.0), 0.8), high - (high - keel) * sin(down * PI / 2.0), out * (0.34 - 0.10 * down * absf(out)))


## The planking, seen from both sides.
static func _hull() -> Mesh:
	const LONG := 10
	const ROUND := 4
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for side: float in [-1.0, 1.0]:
		for i: int in LONG:
			for j: int in ROUND:
				var a := _rib(float(i) / LONG, side, float(j) / ROUND)
				var b := _rib(float(i + 1) / LONG, side, float(j) / ROUND)
				var c := _rib(float(i + 1) / LONG, side, float(j + 1) / ROUND)
				var d := _rib(float(i) / LONG, side, float(j + 1) / ROUND)
				for corners: PackedVector3Array in [PackedVector3Array([a, b, c]), PackedVector3Array([a, c, d])]:
					var face := (corners[1] - corners[0]).cross(corners[2] - corners[0])
					if face.length_squared() < 1e-12:
						continue
					var outward := Vector3(side, -0.6, 0)
					for inside: bool in [false, true]:
						var way := outward * (-1.0 if inside else 1.0)
						var normal := face.normalized() * signf(face.dot(way))
						# Godot's front faces wind clockwise.
						var turned := PackedVector3Array([corners[0], corners[2], corners[1]]) if face.dot(way) > 0.0 else corners
						for corner: Vector3 in turned:
							points.append(corner)
							normals.append(normal)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	return LooseMesh.of(arrays)
