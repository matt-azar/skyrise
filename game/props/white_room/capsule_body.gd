class_name WhiteRoomCapsuleBody
extends Node3D
## What the capsule looks like: its hull, hatch, lamps, feet and padded inside.
## Both copies share one set of meshes.

const FLOOR := 0.55
const WINDOW := {"from": -35.0, "to": 35.0, "low": 1.27, "high": 1.97, "round": 3.4}
const HATCH := {"from": 62.5, "to": 117.5, "low": 0.64, "high": 1.98, "round": 4.5}
const OUTER: Array[Vector2] = [Vector2(0.92, 0.46), Vector2(0.885, 2.0), Vector2(0.868, 2.12), Vector2(0.815, 2.24), Vector2(0.72, 2.34), Vector2(0.57, 2.41), Vector2(0.34, 2.45), Vector2(0.005, 2.465)]
const INNER: Array[Vector2] = [Vector2(0.85, 0.46), Vector2(0.815, 2.0), Vector2(0.79, 2.1), Vector2(0.73, 2.2), Vector2(0.62, 2.28), Vector2(0.45, 2.335), Vector2(0.25, 2.36), Vector2(0.005, 2.37)]
const HINGE := 116.0 # Degrees.
const SWING := 118.0
const DARK := "#2b2f2e r0.6"
const STEEL := "#a3a69f r0.45 m0.25"
const OCHRE := "#b8762a r0.5"
const BLACK := "#191b1a r0.7"
const LAMPS: Array[float] = [-21.0, 21.0]

var door: Node3D
var lenses: Array[MeshInstance3D] = []
var spots: Array[SpotLight3D] = []

static var _outside: ArrayMesh
static var _inside: ArrayMesh
static var _leaf: ArrayMesh
static var _glass: ArrayMesh


func _ready() -> void:
	if _outside == null:
		_outside = _build_outside()
		_inside = _build_inside()
		_leaf = _build_door()
		var kit := WhiteRoomCapsuleKit.new()
		kit.lid(OUTER, WINDOW, Blocks.material("#cfe4da r0.04 a0.1"))
		_glass = kit.finish()
	_show(_outside, self)
	_show(_inside, self).visibility_range_end = 12.0
	_show(_glass, self)
	door = Node3D.new()
	door.position = hinge()
	add_child(door)
	_show(_leaf, door)
	for angle: float in LAMPS:
		var place := WhiteRoomCapsuleKit.facing(angle, 0.99, 2.2)
		var lens := MeshInstance3D.new()
		lens.mesh = Shapes.sphere(Vector3(0.13, 0.13, 0.04), Blocks.material("#c9d2cc r0.15"))
		lens.transform = place
		add_child(lens)
		lenses.append(lens)
		var spot := SpotLight3D.new()
		spot.transform = place * Transform3D(Basis.from_euler(Vector3(deg_to_rad(-20), PI, 0)), Vector3(0, 0, 0.05))
		spot.light_color = Color(1.0, 0.93, 0.78)
		spot.light_energy = 5.0
		spot.spot_range = 9.0
		spot.spot_angle = 30.0
		spot.light_bake_mode = Light3D.BAKE_DISABLED
		spot.distance_fade_enabled = true
		spot.distance_fade_begin = 18.0
		add_child(spot)
		spots.append(spot)
	_letters()


static func hinge() -> Vector3:
	return WhiteRoomCapsuleKit.around(HINGE, WhiteRoomCapsuleKit.radius_at(OUTER, 1.3), 0.0)


func flood(on: bool) -> void:
	for i: int in lenses.size():
		lenses[i].material_override = Blocks.material("#fff0cc g5") if on else null
		spots[i].visible = on


## 0 is shut and 1 wide open.
func swing(share: float) -> void:
	door.rotation.y = deg_to_rad(SWING) * share


## Words painted on the hull, one letter at a time so that they follow it.
func stencil(text: String, height: float, degrees: float, level: float, color := Color(0.12, 0.13, 0.12), out := 0.004) -> void:
	var radius := WhiteRoomCapsuleKit.radius_at(OUTER, level)
	var font := Lettering.font("sign")
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * height / 64.0
	var along := -wide / 2.0
	for letter: String in text:
		var width := font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x * height / 64.0
		if letter != " ":
			var label := Label3D.new()
			label.text = letter
			label.font = font
			label.font_size = 64
			label.outline_size = 0
			label.pixel_size = height / 64.0
			label.modulate = color
			label.shaded = true
			label.visibility_range_end = 16.0
			label.transform = WhiteRoomCapsuleKit.facing(degrees + rad_to_deg((along + width / 2.0) / radius), radius + out, level)
			add_child(label)
		along += width


func _letters() -> void:
	stencil("THIMBLE", 0.17, 0.0, 1.06)
	stencil("14", 0.42, -58.0, 1.62)
	stencil("ONE PERSON", 0.055, 90.0, 0.53, Color(0.95, 0.93, 0.85), 0.05)
	stencil("THIS SIDE OUT", 0.045, -70.0, 1.3)
	stencil("LIFT HERE", 0.05, 180.0, 1.5)
	stencil("14", 0.3, 180.0, 1.75)
	stencil("NO STEP", 0.045, 45.0, 0.8)


func _show(mesh: ArrayMesh, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node


static func _padding(shift := Vector3.ZERO) -> Material:
	return WhiteRoomCapsuleKit.shader("capsule_quilt", {"cloth": Color("a9b7a4"), "diamonds": true, "puff": 0.008, "origin": shift})


static func _build_outside() -> ArrayMesh:
	var kit := WhiteRoomCapsuleKit.new()
	var hull := WhiteRoomCapsuleKit.shader("capsule_hull")
	var steel := Blocks.material(STEEL)
	var dark := Blocks.material(DARK)
	var black := Blocks.material(BLACK)
	var ochre := Blocks.material(OCHRE)
	kit.skin(OUTER, [WINDOW, HATCH], hull)
	for opening: Dictionary in [WINDOW, HATCH]:
		kit.reveal(OUTER, INNER, opening, dark)
		kit.tube(WhiteRoomCapsuleKit.frame(OUTER, opening, 1.0, 0.004), 0.024 if opening == WINDOW else 0.016, steel if opening == WINDOW else black)
	# Bolts around the window.
	for i: int in 16:
		var at := WhiteRoomCapsuleKit._center(WINDOW).lerp(WhiteRoomCapsuleKit.rim(WINDOW, i * 4 + 2), 1.115)
		kit.ball(Vector3.ONE * 0.024, WhiteRoomCapsuleKit.on(OUTER, at), steel)
	# The underside: a scorched bowl with one nozzle.
	kit.lathe([Vector2(0.0, 0.2), Vector2(0.42, 0.22), Vector2(0.72, 0.3), Vector2(0.93, 0.42), Vector2(0.95, 0.46), Vector2(0.95, 0.5), Vector2(0.9, 0.505)], Transform3D.IDENTITY, Blocks.material("#3a332c r0.85"), 48)
	kit.lathe([Vector2(0.19, 0.0), Vector2(0.13, 0.12), Vector2(0.08, 0.15)], Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0)), Blocks.material("#4d4a45 r0.5 m0.3"))
	# Four feet.
	for angle: float in [45.0, 135.0, 225.0, 315.0]:
		var foot := WhiteRoomCapsuleKit.around(angle, 1.0, 0.09)
		var top := WhiteRoomCapsuleKit.around(angle, 0.945, 0.62)
		kit.tube([top, foot], 0.035, ochre)
		kit.tube([top.lerp(foot, 0.42), foot], 0.043, steel)
		for side: float in [-17.0, 17.0]:
			kit.tube([WhiteRoomCapsuleKit.around(angle + side, 0.9, 0.45), foot + Vector3.UP * 0.06], 0.014, steel)
		kit.lathe([Vector2(0.13, 0.0), Vector2(0.135, 0.02), Vector2(0.11, 0.035), Vector2(0.05, 0.045), Vector2(0.045, 0.09), Vector2(0, 0.1)], Transform3D(Basis.IDENTITY, WhiteRoomCapsuleKit.around(angle, 1.0, 0.0)), steel)
		kit.ball(Vector3(0.13, 0.09, 0.13), top, steel)
	# Handrails: beside the hatch, and a hoop around the crown.
	for angle: float in [56.0, 124.0]:
		var rail: Array[Vector3] = [WhiteRoomCapsuleKit.around(angle, 0.9, 0.95), WhiteRoomCapsuleKit.around(angle, 0.955, 0.98), WhiteRoomCapsuleKit.around(angle, 0.96, 1.05), WhiteRoomCapsuleKit.around(angle, 0.945, 1.65), WhiteRoomCapsuleKit.around(angle, 0.94, 1.72), WhiteRoomCapsuleKit.around(angle, 0.88, 1.75)]
		kit.tube(rail, 0.014, ochre)
	var hoop: Array[Vector3] = []
	for i: int in 49:
		hoop.append(WhiteRoomCapsuleKit.around(i * 7.5, 0.56, 2.52))
	kit.tube(hoop, 0.014, ochre)
	for i: int in 6:
		kit.tube([WhiteRoomCapsuleKit.around(i * 60.0 + 30.0, 0.56, 2.52), WhiteRoomCapsuleKit.around(i * 60.0 + 30.0, 0.56, 2.4)], 0.01, ochre)
	# Lamp housings above the window.
	for angle: float in LAMPS:
		var housing := WhiteRoomCapsuleKit.facing(angle, 0.84, 2.2)
		var level := housing * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)
		kit.lathe([Vector2(0.0, 0.0), Vector2(0.05, 0.01), Vector2(0.075, 0.06), Vector2(0.08, 0.155), Vector2(0.07, 0.155), Vector2(0.066, 0.14), Vector2(0.0, 0.13)], level, dark)
	# Three small thruster blocks, each with nozzles up, down and to both sides.
	for angle: float in [-90.0, 150.0, 210.0]:
		var block := WhiteRoomCapsuleKit.facing(angle, 0.925, 1.88)
		kit.box(Vector3(0.12, 0.13, 0.09), block, "#d8d3c2 r0.6", 0.02)
		for turn: int in 4:
			var out := block * Transform3D(Basis(Vector3.BACK, turn * PI / 2.0), Vector3(0, 0, 0.012)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0))
			kit.lathe([Vector2(0.012, 0.0), Vector2(0.018, 0.03), Vector2(0.036, 0.075), Vector2(0.031, 0.075), Vector2(0.012, 0.03), Vector2(0.0, 0.03)], out, dark, 16)
	# Two flat tanks with straps on the far side, and a cable that has been mended.
	for angle: float in [166.0, 194.0]:
		var tank := WhiteRoomCapsuleKit.around(angle, 0.96, 0.78)
		kit.limb(tank, tank + Vector3.UP * 0.5, 0.075, 0.075, Blocks.material("#c9c6b6 r0.45"))
		for level: float in [0.12, 0.38]:
			kit.lathe([Vector2(0.079, 0), Vector2(0.079, 0.025)], Transform3D(Basis.IDENTITY, tank + Vector3.UP * level), dark)
	var cable: Array[Vector3] = []
	for i: int in 13:
		cable.append(WhiteRoomCapsuleKit.around(-100.0 + i * 1.6, 0.93, 0.75 + i * 0.085))
	kit.tube(cable, 0.011, black)
	kit.lathe([Vector2(0.017, 0), Vector2(0.017, 0.09)], Transform3D(Basis.IDENTITY, WhiteRoomCapsuleKit.around(-93.6, 0.925, 1.05)), ochre, 12)
	# A bent aerial.
	kit.tube([Vector3(-0.2, 2.4, -0.25), Vector3(-0.2, 2.62, -0.25), Vector3(-0.17, 2.7, -0.27), Vector3(-0.08, 2.74, -0.31)], 0.006, steel, 6)
	kit.ball(Vector3.ONE * 0.03, Vector3(-0.08, 2.74, -0.31), ochre)
	# A folding step under the hatch.
	var step := WhiteRoomCapsuleKit.facing(90.0, 1.02, 0.36)
	kit.box(Vector3(0.42, 0.025, 0.16), step, STEEL, 0.008)
	for side: float in [-0.17, 0.17]:
		kit.tube([step * Vector3(side, 0, 0.03), step * Vector3(side, 0.13, -0.1)], 0.01, steel)
	return kit.finish()


static func _build_inside() -> ArrayMesh:
	var kit := WhiteRoomCapsuleKit.new()
	var steel := Blocks.material(STEEL)
	var dark := Blocks.material(DARK)
	kit.skin(INNER, [WINDOW, HATCH], _padding(), true)
	kit.lathe([Vector2(0.86, 0.0), Vector2(0.0, 0.001)], Transform3D(Basis.IDENTITY, Vector3(0, FLOOR, 0)), Blocks.material("#7d857c r0.85"), 48)
	for opening: Dictionary in [WINDOW, HATCH]:
		kit.tube(WhiteRoomCapsuleKit.frame(INNER, opening, 1.02), 0.017, dark)
	# The seat.
	var cushion := WhiteRoomCapsuleKit.shader("capsule_quilt", {"cloth": Color("6f8f78"), "rolls": 12.0})
	kit.limb(Vector3(0, FLOOR, -0.3), Vector3(0, 0.72, -0.3), 0.07, 0.07, steel)
	kit.box(Vector3(0.5, 0.05, 0.46), Transform3D(Basis.IDENTITY, Vector3(0, 0.735, -0.28)), DARK, 0.02)
	kit.ball(Vector3(0.5, 0.11, 0.48), Vector3(0, 0.775, -0.27), cushion)
	kit.ball(Vector3(0.46, 0.68, 0.14), Vector3(0, 1.1, -0.53), cushion, Basis(Vector3.RIGHT, -0.1))
	kit.ball(Vector3(0.28, 0.18, 0.11), Vector3(0, 1.5, -0.58), cushion)
	for side: float in [-1.0, 1.0]: # Straps nobody has fastened.
		kit.tube([Vector3(side * 0.12, 1.42, -0.5), Vector3(side * 0.13, 1.15, -0.44), Vector3(side * 0.16, 0.9, -0.38), Vector3(side * 0.24, 0.8, -0.16), Vector3(side * 0.27, 0.68, -0.08)], 0.013, Blocks.material("#b8762a r0.9"), 6)
	# Two grab bars overhead.
	for angle: float in [-52.0, 52.0]:
		kit.tube([WhiteRoomCapsuleKit.around(angle - 14, 0.79, 2.04), WhiteRoomCapsuleKit.around(angle - 13, 0.72, 2.02), WhiteRoomCapsuleKit.around(angle, 0.71, 2.02), WhiteRoomCapsuleKit.around(angle + 13, 0.72, 2.02), WhiteRoomCapsuleKit.around(angle + 14, 0.79, 2.04)], 0.012, Blocks.material(OCHRE))
	# A locker behind the seat, a net and a flask.
	kit.box(Vector3(0.66, 0.34, 0.16), Transform3D(Basis.IDENTITY, Vector3(0, 0.74, -0.69)), "#b9bcaf r0.6", 0.02)
	kit.limb(WhiteRoomCapsuleKit.around(-128, 0.7, FLOOR + 0.02), WhiteRoomCapsuleKit.around(-128, 0.7, FLOOR + 0.24), 0.045, 0.045, Blocks.material("#6f8f78 r0.4"))
	kit.limb(WhiteRoomCapsuleKit.around(-128, 0.7, FLOOR + 0.27), WhiteRoomCapsuleKit.around(-128, 0.7, FLOOR + 0.31), 0.034, 0.03, steel)
	return kit.finish()


static func _build_door() -> ArrayMesh:
	var kit := WhiteRoomCapsuleKit.new()
	var origin := hinge()
	kit.lid(OUTER, HATCH, WhiteRoomCapsuleKit.shader("capsule_hull", {"origin": origin}), false, 0.975, origin)
	kit.lid(INNER, HATCH, _padding(origin), true, 0.975, origin)
	kit.reveal(OUTER, INNER, HATCH, Blocks.material(DARK), true, 0.975, origin)
	var steel := Blocks.material(STEEL)
	for side: float in [1.0, -1.0]: # A wheel on each side.
		var radius := 0.935 if side > 0.0 else 0.78
		var place := WhiteRoomCapsuleKit.facing(90.0, radius, 1.32)
		place.origin -= origin
		var ring: Array[Vector3] = []
		for i: int in 25:
			ring.append(place * Vector3(cos(TAU * i / 24.0) * 0.1, sin(TAU * i / 24.0) * 0.1, 0.0))
		kit.tube(ring, 0.011, Blocks.material(OCHRE))
		for i: int in 3:
			kit.tube([place.origin, place * Vector3(cos(TAU * i / 3.0) * 0.1, sin(TAU * i / 3.0) * 0.1, 0.0)], 0.008, steel, 6)
		kit.tube([place.origin, place * Vector3(0, 0, -side * 0.05)], 0.02, steel)
	for level: float in [0.95, 1.65]:
		var pin := WhiteRoomCapsuleKit.around(HINGE + 1.0, 0.925, level) - origin
		kit.limb(pin, pin + Vector3.UP * 0.11, 0.02, 0.02, steel)
	return kit.finish()
