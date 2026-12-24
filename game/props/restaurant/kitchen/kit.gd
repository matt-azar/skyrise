class_name RestKitchen
## Paints, shapes and small helpers for the restaurant's kitchen.

const COPPER := "#b8663c r0.28 m0.85"
const TIN := "#c3c1b8 r0.4 m0.7"
const BRASS := "#c2994a r0.25 m0.9"
const IRON := "#1e1f21 r0.55 m0.5"
const SILVER := "#c9c8c2 r0.22 m0.95"
const STEEL := "#cfd2d2 r0.2 m0.9"
const OAK := "#a57f50 r0.62"
const DARK := "#3c2417 r0.5"
const CHINA := "#efeadd r0.22"
const CREAM := "#e4d8bb r0.7"
const PEACOCK := "#1f6468 r0.35"
const STEAM := preload("res://game/props/hotel/kitchen_food.gd")
const JOINER := preload("res://game/props/penthouse/kitchen_larder.gd")

static var _meshes: Dictionary[String, Mesh] = {}


## A mesh made once and shared.
static func kept(key: String, maker: Callable) -> Mesh:
	if not _meshes.has(key):
		_meshes[key] = maker.call()
	return _meshes[key]


## Joins [mesh, place] pairs, one surface for each paint.
static func join(parts: Array) -> ArrayMesh:
	return JOINER.gather(parts)


static func turned(outline: Array, paint: String, sides := 20) -> ArrayMesh:
	var points := PackedVector2Array()
	for i: int in range(0, outline.size(), 2):
		points.append(Vector2(outline[i], outline[i + 1]))
	return Shapes.lathe(points, Blocks.material(paint), sides)


static func bar(path: Array, radius: float, paint: String, sides := 6) -> ArrayMesh:
	return Shapes.tube(PackedVector3Array(path), radius, Blocks.material(paint), sides)


static func orb(size: Vector3, paint: String, sides := 10) -> ArrayMesh:
	return Shapes.sphere(size, Blocks.material(paint), sides)


## Rounds too small to see are left out, as a rounded box draws many times what a plain one does.
static func block(size: Vector3, paint: String, radius := 0.0) -> Mesh:
	return Blocks.rounded_mesh(size, radius, paint) if radius >= 0.009 else Blocks.box_mesh(size, paint)


static func turn(degrees: Vector3, at := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(degrees * (PI / 180.0)), at)


## A paint of its own, for something whose color changes.
static func wet(color: Color, roughness := 0.12) -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color
	paint.roughness = roughness
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if color.a < 1.0 else BaseMaterial3D.TRANSPARENCY_DISABLED
	return paint


static func steam(root: Node3D, at: Vector3, width := 0.05, amount := 10, rise := 0.22) -> CPUParticles3D:
	return STEAM.steam(root, at, width, amount, rise)


## A ring of gas flames, its middle at the origin.
static func flames() -> Mesh:
	return kept("flames", func() -> Mesh:
		var parts: Array = []
		for i: int in 16:
			var way := TAU * i / 16.0
			parts.append([turned([0.0, 0.0, 0.0075, 0.007, 0.005, 0.02, 0.0, 0.036], "#3a72ff r1 g2.4 a0.6", 6), Transform3D(Basis(Vector3.UP, -way) * Basis(Vector3.BACK, -0.6), Vector3(cos(way), 0, sin(way)) * 0.078)])
		return join(parts))


static func play(speaker: AudioStreamPlayer3D, wanted: bool) -> void:
	if wanted != speaker.playing:
		if wanted:
			speaker.play()
		else:
			speaker.stop()


## The mixed color of a list of paints or colors.
static func blend(colors: Array[Color]) -> Color:
	var all := Color(0, 0, 0)
	for color: Color in colors:
		all += color / float(colors.size())
	all.a = 1.0
	return all


## Lets a prop's _process run only while the player is about.
static func rest_when_far(prop: Node3D, reach := 9.0) -> void:
	STEAM.rest_when_far(prop, reach)
