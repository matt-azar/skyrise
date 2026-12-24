class_name MobyLibraryShapes
## Carved shapes for the whale library: whales, heads and hulls, and the words in
## data/moby_dick/library.json.

const WORDS := "res://data/moby_dick/library.json"

static var _words: Dictionary = {}


static func words() -> Dictionary:
	if _words.is_empty():
		_words = JSON.parse_string(FileAccess.get_file_as_string(WORDS))
	return _words


## A smooth skin over rings along +X. Each ring is [x, middle height, half height,
## half width, squareness], and 2 is round. `half` makes only the +Z side.
static func loft(rings: Array[Array], material: String, sides := 20, half := false) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material(material))
	tool.set_smooth_group(0)
	var all: Array[Array] = [_shrunk(rings[0])]
	all.append_array(rings)
	all.append(_shrunk(rings[-1]))
	var turn := PI if half else TAU
	for i: int in all.size() - 1:
		for j: int in sides:
			var a := _on_ring(all[i], turn * j / sides)
			var b := _on_ring(all[i + 1], turn * j / sides)
			var c := _on_ring(all[i + 1], turn * (j + 1) / sides)
			var d := _on_ring(all[i], turn * (j + 1) / sides)
			for corner: Vector3 in [a, b, c, a, c, d] as Array[Vector3]:
				tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


static func _shrunk(ring: Array) -> Array:
	return [ring[0], ring[1], 0.0001, 0.0001, 2.0]


static func _on_ring(ring: Array, angle: float) -> Vector3:
	var power: float = 2.0 / (float(ring[4]) if ring.size() > 4 else 2.0)
	var up := cos(angle)
	var out := sin(angle)
	return Vector3(ring[0], float(ring[1]) + signf(up) * pow(absf(up), power) * float(ring[2]), signf(out) * pow(absf(out), power) * float(ring[3]))


## A whale carved from one piece of wood, its middle at the origin and its nose
## toward +X. `sort` is "sperm", "right" or "slim".
static func whale(long: float, sort: String, material: String) -> ArrayMesh:
	var rings: Array[Array] = [[-0.5, 0.0, 0.01, 0.01], [-0.36, 0.0, 0.035, 0.028], [-0.1, 0.015, 0.085, 0.075], [0.12, 0.025, 0.1, 0.085], [0.32, 0.04, 0.095, 0.07, 3.0], [0.46, 0.045, 0.085, 0.055, 4.0], [0.5, 0.045, 0.06, 0.035, 4.0]]
	if sort == "right":
		rings = [[-0.5, 0.0, 0.01, 0.01], [-0.36, 0.0, 0.045, 0.04], [-0.12, 0.01, 0.125, 0.115], [0.1, 0.015, 0.14, 0.13], [0.28, 0.01, 0.125, 0.11], [0.42, 0.0, 0.08, 0.06], [0.5, -0.02, 0.03, 0.025]]
	elif sort == "slim":
		rings = [[-0.5, 0.0, 0.008, 0.008], [-0.36, 0.0, 0.025, 0.02], [-0.05, 0.0, 0.055, 0.05], [0.2, 0.0, 0.06, 0.055], [0.4, -0.005, 0.045, 0.045], [0.5, -0.02, 0.012, 0.02]]
	for ring: Array in rings:
		for i: int in 4:
			ring[i] = float(ring[i]) * long
	var pieces: Array[Array] = [[loft(rings, material, 14), Vector3.ZERO]]
	pieces.append([_flukes(long, material), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.49 * long, 0, 0))])
	for side: float in [-1.0, 1.0]:
		var fin := loft([[-0.08 * long, 0.0, 0.006 * long, 0.012 * long], [0.0, 0.0, 0.012 * long, 0.03 * long], [0.05 * long, 0.0, 0.01 * long, 0.02 * long]], material, 8)
		pieces.append([fin, Transform3D(Basis.from_euler(Vector3(side * 0.6, side * 0.7, 0.35)), Vector3(0.16, -0.05, side * 0.085) * long)])
	return Ironwork.join(pieces)


static func _flukes(long: float, material: String) -> Mesh:
	var outline := PackedVector2Array()
	for point: Vector2 in [Vector2(0.03, -0.012), Vector2(-0.01, -0.08), Vector2(-0.09, -0.15), Vector2(-0.075, -0.08), Vector2(-0.055, 0.0),
			Vector2(-0.075, 0.08), Vector2(-0.09, 0.15), Vector2(-0.01, 0.08), Vector2(0.03, 0.012)] as Array[Vector2]:
		outline.append(point * long)
	return Shapes.prism(outline, 0.014 * long, Blocks.material(material))


## A peg with a head and a hat, for Jonah.
static func peg(tall: float, coat: String) -> ArrayMesh:
	return Ironwork.join([
		[Ironwork.spun([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.17, 0.3), Vector2(0.12, 0.62), Vector2(0.05, 0.68), Vector2(0, 0.68)] as Array[Vector2], coat, 12), Transform3D(Basis.from_scale(Vector3.ONE * tall), Vector3.ZERO)],
		[Shapes.sphere(Vector3.ONE * 0.27 * tall, Blocks.material("#c79a70 r0.7"), 12), Vector3(0, 0.78 * tall, 0)],
		[Ironwork.spun([Vector2(0, 0.88), Vector2(0.18, 0.87), Vector2(0.18, 0.89), Vector2(0.1, 0.91), Vector2(0.08, 1.0), Vector2(0, 1.01)] as Array[Vector2], "#26282a r0.8", 12), Transform3D(Basis.from_scale(Vector3.ONE * tall), Vector3.ZERO)],
	])
