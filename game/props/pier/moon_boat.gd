class_name PierMoonBoat
extends Node3D
## A crescent moon that floats: horns at both ends and a bench for two. Its origin
## is on the water and it goes toward -Z.

const LONG := 0.78 ## Half its length.
const WIDE := 0.36
const SEAT := 0.21
const STATIONS := 20

static var _mesh: ArrayMesh


static func make(number: int) -> PierMoonBoat:
	var boat := PierMoonBoat.new()
	boat.name = "Boat%d" % number
	if _mesh == null:
		_mesh = _build()
	var shell := MeshInstance3D.new()
	shell.mesh = _mesh
	shell.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	boat.add_child(shell)
	var label := Label3D.new()
	label.text = str(number)
	label.font = Lettering.font("sign")
	label.font_size = 64
	label.pixel_size = 0.0019
	label.outline_size = 0
	label.modulate = Color("8c3b2f")
	label.position = Vector3(-WIDE - 0.004, 0.115, 0.0)
	label.rotation.y = -PI / 2.0
	label.visibility_range_end = 8.0
	boat.add_child(label)
	return boat


## Along the hull from -1, the bow, to 1: where a cross-section stands.
static func _along(t: float) -> float:
	return LONG * (t - 0.16 * signf(t) * pow(absf(t), 7.0))


static func _wide(t: float) -> float:
	return 0.012 + WIDE * pow(1.0 - pow(absf(t), 2.2), 0.75)


static func _keel(t: float) -> float:
	return -0.09 + 0.80 * pow(absf(t), 3.6)


static func _rim(t: float) -> float:
	return 0.20 + 0.56 * pow(absf(t), 3.0)


static func _build() -> ArrayMesh:
	var made := ArrayMesh.new()
	PierMoonFlats.join([[_skin(1.0, 0.0, false), Transform3D.IDENTITY]], Blocks.material("pier_car_cream"), made)
	var floor_ := PackedVector2Array()
	for i: int in 24:
		floor_.append(Vector2(cos(TAU * i / 24.0) * WIDE * 0.86, sin(TAU * i / 24.0) * LONG * 0.74))
	PierMoonFlats.join([
		[_skin(0.93, 0.012, true), Transform3D.IDENTITY],
		[Shapes.prism(floor_, 0.02, null), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.035, 0))],
		[Blocks.rounded_mesh(Vector3(WIDE * 1.72, 0.035, 0.27), 0.012, "pier_car_teal"), Transform3D(Basis.IDENTITY, Vector3(0, SEAT - 0.04, 0.22))],
	], Blocks.material("pier_car_teal"), made)
	var gold: Array[Array] = []
	for side: float in [-1.0, 1.0]:
		var line := PackedVector3Array()
		for i: int in STATIONS + 1:
			var t := -1.0 + 2.0 * i / STATIONS
			line.append(Vector3(side * _wide(t) * 0.975, _rim(t), _along(t)))
		gold.append([Shapes.tube(line, 0.014, null, 6), Transform3D.IDENTITY])
		gold.append([Shapes.tube(PackedVector3Array([Vector3(side * 0.27, 0.40, -0.12), Vector3(side * 0.31, 0.21, -0.14)]), 0.011, null, 6), Transform3D.IDENTITY])
	for end: float in [-1.0, 1.0]:
		gold.append([Shapes.sphere(Vector3.ONE * 0.05, null, 8), Transform3D(Basis.IDENTITY, Vector3(0, _rim(1.0) + 0.012, _along(end)))])
	gold.append([Shapes.tube(PackedVector3Array([Vector3(-0.27, 0.40, -0.12), Vector3(0.27, 0.40, -0.12)]), 0.014, null, 8), Transform3D.IDENTITY]) # Something to hold
	PierMoonFlats.join(gold, Blocks.material("#a8874a r0.55 m0.5"), made)
	var cloth := "#8a4437 r0.95"
	PierMoonFlats.join([
		[Blocks.rounded_mesh(Vector3(WIDE * 1.62, 0.055, 0.27), 0.025, cloth), Transform3D(Basis.IDENTITY, Vector3(0, SEAT, 0.22))],
		[Blocks.rounded_mesh(Vector3(WIDE * 1.42, 0.30, 0.05), 0.024, cloth), Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(0, SEAT + 0.17, 0.39))],
	], Blocks.material(cloth), made)
	return made


## The hull, or its lining seen from inside.
static func _skin(share: float, lift: float, inside: bool) -> ArrayMesh:
	const RIBS := 9
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in STATIONS + 1:
		var t := -1.0 + 2.0 * i / STATIONS
		for j: int in RIBS + 1:
			var turn := PI * j / RIBS
			var y := _rim(t) - (_rim(t) - _keel(t) - lift) * pow(sin(turn), 0.8)
			if inside:
				y = maxf(y, 0.03)
			tool.add_vertex(Vector3(cos(turn) * _wide(t) * share, y, _along(t) * (share if inside else 1.0)))
	for i: int in STATIONS:
		for j: int in RIBS:
			var a := i * (RIBS + 1) + j
			var b := a + RIBS + 1
			for k: int in ([a, b, a + 1, b, b + 1, a + 1] if inside else [a, a + 1, b, b, a + 1, b + 1]):
				tool.add_index(k)
	tool.generate_normals()
	return tool.commit()
