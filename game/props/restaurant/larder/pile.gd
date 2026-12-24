class_name RestLarderPile
extends Prop
## Shut oysters heaped in seaweed. The crate they are in is the prop's boxes.

@export var width := 0.4
@export var depth := 0.26
@export var height := 0.0
@export var count := 16
@export var seed_number := 1

var _mesh: ArrayMesh


func prepare() -> void: # On the reading thread.
	_mesh = heap(width, depth, count, seed_number)


func _ready() -> void:
	if _mesh == null:
		prepare()
	part(_mesh, Vector3(0, height, 0)).visibility_range_end = 16.0
	Blocks.light_from_probes(self)


static func heap(wide: float, deep: float, number: int, from: int) -> ArrayMesh:
	var mold := RestLarderMold.new()
	var chance := RandomNumberGenerator.new()
	chance.seed = from
	for i: int in number:
		var layer := float(i) / number
		var at := Vector3((fposmod(i * 0.618, 1.0) - 0.5) * (wide - 0.1) * (1.0 - layer * 0.35), 0.02 + layer * 0.062, (fposmod(i * 0.381 + 0.2, 1.0) - 0.5) * (deep - 0.08) * (1.0 - layer * 0.35))
		var place := Transform3D(Basis.from_euler(Vector3(chance.randf_range(-0.2, 0.2), chance.randf() * TAU, chance.randf_range(-0.2, 0.2))), at)
		RestLarderOyster.cup(mold, from * 31 + i, place, 13)
		RestLarderOyster.lid(mold, from * 31 + i, place, 13)
	for i: int in number: # Seaweed between them.
		var path := PackedVector3Array()
		var at := Vector3((chance.randf() - 0.5) * wide * 0.92, 0.03 + 0.045 * chance.randf(), (chance.randf() - 0.5) * deep * 0.9)
		var way := chance.randf() * TAU
		for k: int in 6:
			var next := at + Vector3(cos(way), 0, sin(way)) * 0.028 * k
			path.append(Vector3(clampf(next.x, -wide * 0.49, wide * 0.49), at.y + 0.012 * sin(k * 1.9 + i) - 0.003 * k, clampf(next.z, -deep * 0.48, deep * 0.48)))
			way += chance.randf_range(-0.5, 0.5)
		var green := Color("3f4c24").lerp(Color("5d4a22"), chance.randf())
		mold.add(Shapes.tube(path, 0.0045, null, 4), Transform3D.IDENTITY, green)
		for k: int in [2, 4]:
			mold.add(Shapes.sphere(Vector3(0.016, 0.011, 0.012), null, 6), Transform3D(Basis.IDENTITY, path[k]), green.lightened(0.12))
	return mold.mesh(RestLarderMold.paint(0.5))
