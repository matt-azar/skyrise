class_name PenthousePot
## The shape of a thrown pot, as rings from foot to rim. The wheel, the kiln and
## the shelf share it.

const RINGS := 11
const WALL := 0.009
const VOLUME := 0.0105 # Sum of squared radii times height, so clay is never lost.
const CLAY := "#7a6250 r0.35"
const GLAZES: Array[String] = ["#2c5a4a r0.12", "#a4552c r0.15", "#e6dcc4 r0.18", "#14181c r0.08", "#5a7488 r0.14"]


static func lump() -> Array[float]:
	var rings: Array[float] = []
	for i: int in RINGS:
		rings.append(0.086 - 0.0026 * i)
	return rings


static func height(rings: Array) -> float:
	var area := 0.0
	for ring: float in rings:
		area += ring * ring
	return clampf(VOLUME / area * rings.size() * 0.17, 0.07, 0.42)


static func mesh(rings: Array, material: Material, segments := 22) -> ArrayMesh:
	var tall := height(rings)
	var outline := PackedVector2Array([Vector2(0, 0)])
	for i: int in rings.size():
		outline.append(Vector2(rings[i], tall * i / (rings.size() - 1)))
	outline.append(Vector2(maxf(float(rings[-1]) - WALL * 0.6, 0.002), tall + 0.004))
	for i: int in range(rings.size() - 1, 0, -2):
		outline.append(Vector2(maxf(float(rings[i]) - WALL, 0.001), tall * i / (rings.size() - 1)))
	outline.append(Vector2(0, 0.012))
	return Shapes.lathe(outline, material, segments)


## `glaze` is a number from GLAZES, or -1 for wet clay.
static func held(rings: Array, glaze: int) -> Held:
	var wide: float = rings.max() * 2.0
	var result := Held.new(&"pot", "Wet pot" if glaze < 0 else "Glazed pot", Vector3(wide, height(rings), wide))
	result.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.24 - height(rings) * 0.4, -0.55))
	result.data = {"rings": rings.duplicate(), "glaze": glaze}
	result.add_child(piece(rings, glaze))
	return result


static func piece(rings: Array, glaze: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh(rings, Blocks.material(CLAY if glaze < 0 else GLAZES[glaze]))
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node
