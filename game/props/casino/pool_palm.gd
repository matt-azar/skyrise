extends Prop
## A palm in a planter, with bulbs wound round its trunk. It is one mesh.

@export var size := 4.0

const FRONDS := 13
const LEAVES := 15

static var _kept: Dictionary[float, ArrayMesh] = {}


func _ready() -> void:
	if not _kept.has(size):
		_kept[size] = _grow(size)
	part(_kept[size], Vector3.ZERO)
	var wound := PackedVector3Array()
	for i: int in 160:
		var share := i / 159.0
		var y := 0.5 + share * (size - 0.95)
		wound.append(_bend(y, size) + Vector3(cos(share * 48.0), 0, sin(share * 48.0)) * (_wide(y, size) + 0.014))
	CasinoBulbs.along(self, wound, 0.13, CasinoBulbs.AMBER, 0.0, 0.013)
	Blocks.add_shape(self, "Trunk", Vector3(0.7, 1.6, 0.7), Vector3(0, 0.8, 0))


static func _bend(y: float, tall: float) -> Vector3:
	var share := y / tall
	return Vector3(share * share * 0.32, y, 0)


static func _wide(y: float, tall: float) -> float:
	return lerpf(0.125, 0.07, clampf(y / tall, 0.0, 1.0)) + 0.05 * exp(-y * 2.4)


static func _grow(tall: float) -> ArrayMesh:
	var luck := RandomNumberGenerator.new()
	luck.seed = int(tall * 100.0)
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	bark.set_material(Blocks.material("#8a6a48 r0.95"))
	var rings := 22 # Each ring of bark flares out over the next.
	for i: int in rings:
		var y := 0.3 + (tall - 0.3) * i / rings
		var next := 0.3 + (tall - 0.3) * (i + 1) / rings
		var cuff := Shapes.lathe(PackedVector2Array([Vector2(_wide(y, tall) * 0.86, 0), Vector2(_wide(next, tall) * 1.12, next - y), Vector2(_wide(next, tall) * 0.86, next - y + 0.004)]), null, 9)
		var middle := _bend(y, tall)
		bark.append_from(Shapes.loose(cuff), 0, Transform3D(Basis(Vector3.FORWARD, atan2(0.64 * y / tall / tall, 1.0)), middle))
	var mesh := bark.commit()
	var pot := SurfaceTool.new()
	pot.begin(Mesh.PRIMITIVE_TRIANGLES)
	pot.set_material(Blocks.material("#2fa39b r0.3"))
	pot.append_from(Shapes.loose(Shapes.lathe(PackedVector2Array([Vector2(0.28, 0), Vector2(0.38, 0.34), Vector2(0.4, 0.35), Vector2(0.4, 0.4), Vector2(0.35, 0.4), Vector2(0.34, 0.34), Vector2(0, 0.34)]), null, 20)), 0, Transform3D.IDENTITY)
	pot.commit(mesh)
	var green := SurfaceTool.new()
	green.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaf := StandardMaterial3D.new()
	leaf.albedo_color = Color("3f8a4e")
	leaf.roughness = 0.7
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	green.set_material(leaf)
	var crown := _bend(tall, tall)
	for i: int in FRONDS:
		var turn := Basis(Vector3.UP, TAU * i / FRONDS + luck.randf_range(-0.2, 0.2))
		var lift := luck.randf_range(0.15, 0.75) if i % 3 > 0 else luck.randf_range(-0.2, 0.2)
		var long := luck.randf_range(1.05, 1.4)
		var spine: Array[Vector3] = []
		for k: int in LEAVES + 1:
			var share := float(k) / LEAVES
			spine.append(crown + turn * Vector3(share * long * (1.0 - 0.18 * share), lift * share - (0.55 + lift * 0.7) * share * share * 1.15, 0))
		for k: int in LEAVES:
			var share := (k + 0.5) / LEAVES
			var blade := 0.34 * sin(PI * clampf(share * 0.9 + 0.12, 0.0, 1.0)) + 0.05
			var ahead := (spine[k + 1] - spine[k]).normalized()
			for side: float in [-1.0, 1.0]:
				var out := (turn * Vector3(0.42, -0.42, side)).normalized()
				var tip := spine[k] + out * blade
				var normal := (ahead.cross(tip - spine[k]) * side).normalized()
				if normal.y < 0.0:
					normal = -normal
				for corner: Vector3 in [spine[k], tip, spine[k + 1]]:
					green.set_normal(normal)
					green.add_vertex(corner)
	green.commit(mesh)
	return mesh
