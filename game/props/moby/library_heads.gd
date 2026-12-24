extends Prop
## A sperm whale's head and a right whale's, carved in oak and set nose to nose on
## one bench, with pins at the parts that the seventy-fourth chapter and the next
## two speak of.

const BENCH := 0.72
const DARK := "#43362b r0.55"
const PALE := "#c9b993 r0.6"
const PIN := "#c9a04a r0.3 m0.8"
## Where each part is on a head whose nose is toward +X.
const SPERM: Array[Vector3] = [Vector3(-0.05, 0.78, 0.18), Vector3(-0.36, 0.3, 0.265), Vector3(-0.52, 0.32, 0.27), Vector3(0.32, 0.07, 0.04), Vector3(0.86, 0.48, 0.06)]
const RIGHT: Array[Vector3] = [Vector3(-0.55, 0.72, 0.17), Vector3(0.6, 0.67, 0.03), Vector3(-0.35, 0.83, 0.05), Vector3(0.0, 0.53, 0.2), Vector3(0.62, 0.26, 0.23)]


func _ready() -> void:
	var said: Dictionary = MobyLibraryShapes.words().heads
	var sperm := pivot(Vector3(-0.93, BENCH, 0))
	part(_sperm(), Vector3.ZERO, sperm)
	var right := pivot(Vector3(0.93, BENCH, 0))
	right.scale.x = 1.0
	part(_right(), Vector3.ZERO, right)
	_pins(sperm, SPERM, said.sperm, 1.0)
	_pins(right, RIGHT, said.right, -1.0)


func _pins(head: Node3D, at: Array[Vector3], said: Array, way: float) -> void:
	for i: int in at.size():
		var here := at[i] * Vector3(way, 1, 1)
		if i > 0:
			part(Shapes.sphere(Vector3.ONE * 0.022, Blocks.material(PIN), 8), here, head)
		var quote: String = said[i][1]
		var size := Vector3(0.4, 0.2, 0.3) if i == 0 else Vector3.ONE * 0.15
		handle("Look at " + ("the whole head" if i == 0 else "the " + String(said[i][0])), size, here, func(_player: Player) -> void:
			sound("moby_library_tick", here + head.position, -14.0, 0.8)
			Captions.say(self, "“%s”" % quote, 7.0), head)


static func _sperm() -> ArrayMesh:
	if Ironwork.has("moby_library_sperm_head"):
		return Ironwork.kept("moby_library_sperm_head")
	var pieces: Array[Array] = [[MobyLibraryShapes.loft([[-0.85, 0.37, 0.33, 0.27, 2.3], [-0.6, 0.39, 0.335, 0.28, 2.4], [-0.35, 0.42, 0.31, 0.26, 2.6], [0.0, 0.46, 0.28, 0.225, 3.0], [0.4, 0.48, 0.262, 0.2, 3.6], [0.7, 0.49, 0.25, 0.18, 4.0], [0.82, 0.485, 0.225, 0.155, 4.0], [0.865, 0.48, 0.17, 0.11, 3.4]], DARK, 28), Vector3.ZERO]]
	# The lower jaw hangs open a little, like the lid of a snuff-box.
	var jaw := Transform3D(Basis(Vector3.BACK, -0.1), Vector3(-0.62, 0.14, 0))
	pieces.append([MobyLibraryShapes.loft([[0.0, 0.0, 0.06, 0.2, 2.6], [0.15, 0.0, 0.05, 0.13, 2.6], [0.35, 0.0, 0.04, 0.06, 2.6], [0.8, 0.005, 0.034, 0.045, 2.6], [1.14, 0.02, 0.03, 0.045, 2.4], [1.18, 0.025, 0.015, 0.025]], PALE, 16), jaw])
	for i: int in 11:
		for side: float in [-1.0, 1.0]:
			var tooth := Ironwork.spun([Vector2(0.0, 0), Vector2(0.011, 0), Vector2(0.008, 0.028), Vector2(0.0, 0.045)] as Array[Vector2], "#ece2c8 r0.35", 8)
			pieces.append([tooth, jaw * Transform3D(Basis(Vector3.RIGHT, side * 0.2), Vector3(0.42 + i * 0.067, 0.03, side * 0.028))])
	for side: float in [-1.0, 1.0]:
		pieces.append([Shapes.sphere(Vector3(0.06, 0.04, 0.02), Blocks.material("#15130f r0.2"), 12), Vector3(-0.36, 0.27, side * 0.263)])
		pieces.append([Shapes.sphere(Vector3(0.012, 0.012, 0.01), Blocks.material("#15130f r0.2"), 8), Vector3(-0.52, 0.28, side * 0.276)])
	pieces.append([Shapes.sphere(Vector3(0.1, 0.012, 0.025), Blocks.material("#15130f r0.2"), 12), Transform3D(Basis(Vector3.BACK, 0.0), Vector3(0.72, 0.73, -0.07))])
	pieces.append([Ironwork.box(Vector3(0.5, 0.1, 0.3), 0.02, "#5b3f28 r0.6"), Vector3(-0.55, -0.015, 0)])
	return Ironwork.join(pieces, "moby_library_sperm_head")


## Its nose is toward -X, to face the other.
static func _right() -> ArrayMesh:
	if Ironwork.has("moby_library_right_head"):
		return Ironwork.kept("moby_library_right_head")
	var about := Basis(Vector3.UP, PI)
	var pieces: Array[Array] = [
		[MobyLibraryShapes.loft([[-0.85, 0.42, 0.33, 0.29, 2.2], [-0.62, 0.45, 0.33, 0.28, 2.2], [-0.4, 0.62, 0.17, 0.19], [-0.15, 0.71, 0.09, 0.115], [0.2, 0.715, 0.065, 0.085], [0.5, 0.63, 0.055, 0.075], [0.75, 0.48, 0.05, 0.065], [0.86, 0.38, 0.03, 0.04]], DARK, 22), Transform3D(about, Vector3.ZERO)],
		# The great lips below, which hold the whalebone between them.
		[MobyLibraryShapes.loft([[-0.85, 0.28, 0.25, 0.3, 2.4], [-0.5, 0.25, 0.22, 0.32, 2.6], [-0.1, 0.24, 0.215, 0.31, 2.8], [0.3, 0.23, 0.2, 0.27, 2.8], [0.65, 0.22, 0.16, 0.19, 2.4], [0.85, 0.22, 0.1, 0.1], [0.92, 0.23, 0.04, 0.04]], DARK, 24), Transform3D(about, Vector3.ZERO)],
	]
	for i: int in 44:
		var along := -0.42 + i * 0.026
		var top := 0.72 - 0.9 * pow(maxf(along - 0.12, 0.0), 1.7) * 0.8 - 0.35 * pow(maxf(-along - 0.1, 0.0), 1.4)
		var low := 0.4
		if top - low < 0.04:
			continue
		var wide := 0.2 * (1.0 - 0.75 * pow(clampf((along + 0.42) / 1.15, 0.0, 1.0), 2.0))
		for side: float in [-1.0, 1.0]:
			pieces.append([Ironwork.box(Vector3(0.006, top - low + 0.05, 0.05), 0.0, "#6b5d45 r0.5"), Transform3D(about) * Transform3D(Basis(Vector3.RIGHT, side * -0.35), Vector3(along, (top + low) / 2.0, side * wide * 0.72))])
	var dice := RandomNumberGenerator.new()
	dice.seed = 75
	for i: int in 16: # The bonnet, and tufts along the jaw.
		var at := Vector3(0.6 + dice.randf_range(-0.09, 0.09), 0.625 + dice.randf_range(-0.02, 0.02), dice.randf_range(-0.05, 0.05)) if i < 9 else Vector3(0.5 + dice.randf_range(0, 0.3), 0.27, (1.0 if i % 2 == 0 else -1.0) * dice.randf_range(0.18, 0.22))
		pieces.append([Shapes.sphere(Vector3(0.07, 0.05, 0.055) * dice.randf_range(0.5, 1.0), Blocks.material(PALE), 8), Transform3D(about, about * at)])
	for side: float in [-1.0, 1.0]:
		pieces.append([Shapes.sphere(Vector3(0.09, 0.014, 0.018), Blocks.material("#15130f r0.2"), 10), Transform3D(Basis(Vector3.UP, side * 0.4), Vector3(0.35, 0.79, side * 0.045))])
		pieces.append([Shapes.sphere(Vector3(0.04, 0.03, 0.02), Blocks.material("#15130f r0.2"), 10), Vector3(0.58, 0.33, side * 0.318)])
	pieces.append([Ironwork.box(Vector3(0.5, 0.1, 0.36), 0.02, "#5b3f28 r0.6"), Vector3(0.45, 0.0, 0)])
	return Ironwork.join(pieces, "moby_library_right_head")
