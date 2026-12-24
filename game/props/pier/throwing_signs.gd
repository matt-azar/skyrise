extends Prop
## The painted boards on the block of stalls, all in one mesh. Its origin is under the middle of the
## wall between the shooting gallery and the three stalls, which face +Z.

const GALLERY_FRONT := -3.4
const STALL_FRONT := 2.9
const PITCH := 2.3


func _ready() -> void:
	var made := PierThrowingMesh.new()
	var north := Basis(Vector3.UP, PI)
	var frames: Array[Array] = []
	frames.append(["gallery", Vector2(4.3, 0.672), Transform3D(north, Vector3(0, 3.39, GALLERY_FRONT + 0.31))])
	for i: int in 3:
		var tilt := Basis(Vector3.BACK, [0.0, 0.012, -0.03][i] as float)
		frames.append([["bottles", "rings", "darts"][i], Vector2(2.05, 0.56), Transform3D(tilt, Vector3((i - 1) * PITCH, 3.33, STALL_FRONT - 0.32))])
	frames.append(["leo", Vector2(2.35, 0.78), Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-2.635, 1.95, -1.75))])
	frames.append(["more", Vector2(0.8, 0.22), Transform3D(north * Basis(Vector3.BACK, 0.05), Vector3(-3.03, 1.95, -0.06))])
	# Rules on the posts and walls inside
	frames.append(["bottle_rules", Vector2(0.27, 0.36), Transform3D(Basis(Vector3.UP, 0.5 * PI), Vector3(-PITCH * 1.5 + 0.04, 1.62, STALL_FRONT - 0.62))])
	frames.append(["ring_rules", Vector2(0.27, 0.36), Transform3D(Basis(Vector3.UP, 0.5 * PI), Vector3(-PITCH * 0.5 + 0.04, 1.62, STALL_FRONT - 0.62))])
	frames.append(["dart_rules", Vector2(0.27, 0.36), Transform3D(Basis(Vector3.UP, 0.5 * PI), Vector3(PITCH * 0.5 + 0.04, 1.62, STALL_FRONT - 0.62))])
	frames.append(["duck_rules", Vector2(0.33, 0.44), Transform3D(north * Basis(Vector3.UP, 0.5 * PI), Vector3(2.565, 1.62, GALLERY_FRONT + 0.42))])
	frames.append(["scores", Vector2(0.42, 0.42), Transform3D(north * Basis(Vector3.UP, -0.5 * PI), Vector3(-2.565, 1.62, GALLERY_FRONT + 0.42))])
	frames.append(["tally", Vector2(0.72, 0.321), Transform3D(north, Vector3(-2.0, 2.5, GALLERY_FRONT + 2.99))])
	for i: int in 3:
		frames.append(["slate", Vector2(0.36, 0.16), Transform3D(Basis(Vector3.RIGHT, -0.314), Vector3((i - 1) * PITCH + [-0.33, -0.33, -0.18][i] as float, 1.03, STALL_FRONT - 0.27))])
		frames.append(["rifle_%d" % (i + 1), Vector2(0.075, 0.055), Transform3D(north * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(1.15 - i * 1.15 - 0.2, 0.9525, GALLERY_FRONT + 0.1))])
	frames.append(["slate", Vector2(0.36, 0.16), Transform3D(north * Basis(Vector3.RIGHT, -0.314), Vector3(-0.87, 1.03, GALLERY_FRONT + 0.108))])
	for frame: Array in frames:
		made.picture(frame[0] as String, frame[1] as Vector2, frame[2] as Transform3D)
	var boards := MeshInstance3D.new()
	boards.mesh = made.painted(PierThrowingMesh.sheet())
	boards.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(boards)
	# Wood behind the ones that stand up on the roof, and their bulbs
	var backs := PierThrowingMesh.new()
	var places := PackedVector3Array()
	for frame: Array in frames.slice(0, 6):
		var size := frame[1] as Vector2
		var at := frame[2] as Transform3D
		var euler := at.basis.get_euler() * (180.0 / PI)
		backs.box(Vector3(size.x + 0.05, size.y + 0.04, 0.03), "#6f6353", at * Vector3(0, 0, -0.018), euler)
		if frame[0] in ["gallery", "bottles", "rings", "darts"]:
			for side: float in [-1.0, 1.0]:
				backs.box(Vector3(0.05, 0.45, 0.05), "#6f6353", at * Vector3(side * size.x * 0.36, -size.y * 0.35, -0.05), euler)
		if frame[0] != "more":
			var count := roundi(size.x / 0.16)
			for i: int in count + 1:
				places.append(at * Vector3((float(i) / count - 0.5) * size.x, -size.y / 2.0 - 0.005, 0.012))
				places.append(at * Vector3((float(i) / count - 0.5) * size.x, size.y / 2.0 + 0.005, 0.012))
	part(backs.done(0.9), Vector3.ZERO)
	PierBulbs.at(self, places, Color("ffb860"), 1.6, 0.019)
