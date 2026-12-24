class_name MobyHoldCoffin
extends Node3D
## Queequeg's coffin, 2.05 m long and 0.45 m high, and the life-buoy it becomes.
##
##   var buoy := MobyHoldCoffin.make()      # Sealed, pitched and hung with its thirty lines
##   var coffin := MobyHoldCoffin.make(false)   # Open work: no oakum, pitch or lines
##
## It lies along X with the head toward -X, its origin under the middle of the bottom.
## Afloat, about 0.2 m of it is under water. Nothing in it is solid.

const LINES := 30
const PIECES := 34 ## Lumps of oakum or pitch along one seam, on each side.
const SEAMS := 3
const HIGH := 0.41
const HEAD_CUT := -0.42 ## The lid folds here, on a leather hinge.
## Half the outline, from the head to the foot: x and how far out.
const SHAPE: Array[Vector2] = [Vector2(-1.02, 0.2), Vector2(-0.42, 0.325), Vector2(1.02, 0.19)]

var lid: Node3D ## Sits at the top edge. Move or turn it to open the coffin.
var flap: Node3D ## The head part of the lid, folding back over the rest when it turns by z.

var _oakum: MultiMesh
var _pitch: MultiMesh
var _lines: MultiMesh
var _hinge: MeshInstance3D


static func make(finished := true) -> MobyHoldCoffin:
	var made := new()
	made.name = "Coffin"
	made._build()
	if finished:
		made.show_work(SEAMS * PIECES, SEAMS * PIECES, LINES)
	else:
		made.show_work(0, 0, 0)
	return made


## How much is done: oakum and pitch count to SEAMS * PIECES, lines to LINES.
func show_work(oakum: int, pitch: int, lines: int) -> void:
	_oakum.visible_instance_count = 0 if pitch >= SEAMS * PIECES else oakum * 2 # It ends up under the pitch.
	_pitch.visible_instance_count = pitch * 2
	_lines.visible_instance_count = lines


## A place along a seam on the side facing +Z, from the head (0) to the foot (1).
## Seam 0 is under the lid, 1 between the planks and 2 along the bottom.
static func seam_point(seam: int, along: float, side := 1.0) -> Vector3:
	var height: float = [HIGH - 0.005, 0.2, 0.03][seam]
	var x := lerpf(SHAPE[0].x + 0.01, SHAPE[2].x - 0.01, along)
	return Vector3(x, height, side * (_out(x) + 0.002))


static func _out(x: float) -> float:
	if x < SHAPE[1].x:
		return remap(x, SHAPE[0].x, SHAPE[1].x, SHAPE[0].y, SHAPE[1].y)
	return remap(x, SHAPE[1].x, SHAPE[2].x, SHAPE[1].y, SHAPE[2].y)


static func _outline(from: float, to: float, grow := 0.0) -> Array[Vector2]:
	var xs: Array[float] = [from]
	if from < SHAPE[1].x - 0.001 and to > SHAPE[1].x + 0.001:
		xs.append(SHAPE[1].x)
	xs.append(to)
	var points: Array[Vector2] = []
	for x: float in xs:
		points.append(Vector2(x, _out(x) + grow))
	xs.reverse()
	for x: float in xs:
		points.append(Vector2(x, -_out(x) - grow))
	return points


func _build() -> void:
	add_child(_named(MobyHoldKit.show(MobyHoldKit.shared("coffin body", _body)), "Body"))
	lid = Node3D.new()
	lid.name = "Lid"
	lid.position = Vector3(0, HIGH, 0)
	add_child(lid)
	lid.add_child(_named(MobyHoldKit.show(_lid_part("coffin lid", HEAD_CUT + 0.004, 1.045, Vector3.ZERO)), "Main"))
	flap = Node3D.new()
	flap.name = "Flap"
	flap.position = Vector3(HEAD_CUT, 0.03, 0)
	lid.add_child(flap)
	flap.add_child(_named(MobyHoldKit.show(_lid_part("coffin flap", -1.045, HEAD_CUT - 0.004, -flap.position)), "Head"))
	_hinge = MobyHoldKit.show(MobyHoldKit.shared("coffin hinge", func(kit: MobyHoldKit) -> void:
		for z: float in [-0.17, 0.17]:
			kit.box(Vector3(0.13, 0.006, 0.07), Vector3(HEAD_CUT, 0.036, z), "leather")
			for x: float in [-0.045, 0.045]:
				kit.ball(Vector3(0.012, 0.006, 0.012), Vector3(HEAD_CUT + x, 0.04, z), "brass", 8)))
	lid.add_child(_named(_hinge, "Hinge"))
	_oakum = _row("Oakum", MobyHoldKit.shared("oakum lump", func(kit: MobyHoldKit) -> void:
		kit.rod([Vector3(-0.034, 0, 0), Vector3(-0.012, 0.003, 0.002), Vector3(0.012, -0.003, 0.002), Vector3(0.034, 0, 0)], 0.0055, "oakum", 4)), 0.0)
	_pitch = _row("Pitch", MobyHoldKit.shared("pitch lump", func(kit: MobyHoldKit) -> void:
		kit.ball(Vector3(0.084, 0.03, 0.012), Vector3.ZERO, "pitch", 6)
		kit.ball(Vector3(0.016, 0.03, 0.01), Vector3(0.012, -0.018, 0), "pitch", 5)), 0.002)
	_lines = MultiMesh.new()
	_lines.transform_format = MultiMesh.TRANSFORM_3D
	_lines.mesh = MobyHoldKit.shared("life line", _life_line)
	_lines.instance_count = LINES
	for i: int in LINES:
		_lines.set_instance_transform(i, _line_place(i))
	var lines := MultiMeshInstance3D.new()
	lines.name = "Lines"
	lines.multimesh = _lines
	lines.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(lines)


static func _named(node: Node3D, id: String) -> Node3D:
	node.name = id
	return node


func _row(id: String, lump: Mesh, out: float) -> MultiMesh:
	var made := MultiMesh.new()
	made.transform_format = MultiMesh.TRANSFORM_3D
	made.mesh = lump
	made.instance_count = SEAMS * PIECES * 2
	for i: int in SEAMS * PIECES:
		for side: int in 2:
			var way := 1.0 if side == 0 else -1.0
			var along := (i % PIECES + 0.5) / PIECES
			var here := seam_point(i / PIECES, along, way)
			var next := seam_point(i / PIECES, along + 0.004, way)
			var x := (next - here).normalized()
			var basis := Basis(x, Vector3.UP, x.cross(Vector3.UP)).scaled_local(Vector3(1, 1.0 + 0.35 * sin(i * 2.4 + side), 1))
			made.set_instance_transform(i * 2 + side, Transform3D(basis, here + Vector3(0, 0, way * out)))
	var node := MultiMeshInstance3D.new()
	node.name = id
	node.multimesh = made
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return made


## Evenly around the whole coffin, starting on the side facing +Z.
static func _line_place(i: int) -> Transform3D:
	var corners: Array[Vector2] = [Vector2(-1.02, 0.2), Vector2(-0.42, 0.325), Vector2(1.02, 0.19), Vector2(1.02, -0.19), Vector2(-0.42, -0.325), Vector2(-1.02, -0.2)]
	var total := 0.0
	for j: int in corners.size():
		total += corners[j].distance_to(corners[(j + 1) % corners.size()])
	var left := total * (i + 0.5) / LINES
	for j: int in corners.size():
		var a := corners[j]
		var b := corners[(j + 1) % corners.size()]
		var long := a.distance_to(b)
		if left <= long:
			var at := a.lerp(b, left / long)
			var out := Vector2(-(b - a).y, (b - a).x).normalized()
			if out.dot(at) < 0.0:
				out = -out
			return Transform3D(Basis(Vector3.UP, atan2(out.x, out.y) + 0.12 * sin(i * 1.9)), Vector3(at.x, 0.31, at.y))
		left -= long
	return Transform3D.IDENTITY


## A staple, a doubled line and a Turk's head at the end. It hangs from its origin.
func _life_line(kit: MobyHoldKit) -> void:
	kit.rod([Vector3(-0.02, 0, 0), Vector3(-0.02, 0, 0.02), Vector3(0.02, 0, 0.02), Vector3(0.02, 0, 0)], 0.004, "iron", 5)
	kit.rod([Vector3(0, 0.01, 0.012), Vector3(0, 0.0, 0.03), Vector3(0.004, -0.06, 0.036), Vector3(-0.006, -0.18, 0.034),
			Vector3(0.006, -0.32, 0.036), Vector3(0.0, -0.42, 0.034)], 0.0075, "rope", 5)
	kit.turned([Vector2(0.007, 0), Vector2(0.02, 0.008), Vector2(0.024, 0.022), Vector2(0.02, 0.036), Vector2(0.008, 0.044)], Vector3(0, -0.445, 0.034), "rope", Vector3.UP, 8)
	for turn: float in [-0.5, 0.5]:
		kit.rod([Vector3(-0.024, -0.424 + turn * 0.02, 0.034), Vector3(0, -0.424 - turn * 0.02, 0.06), Vector3(0.024, -0.424 + turn * 0.02, 0.034)], 0.0045, "canvas", 4)
	kit.rod([Vector3(0, -0.44, 0.034), Vector3(0.002, -0.49, 0.036)], 0.009, "oakum", 5)


func _body(kit: MobyHoldKit) -> void:
	# The bottom, then two planks high on each side with a seam between them.
	kit.add(Shapes.prism(PackedVector2Array(_outline(-1.03, 1.03, 0.0)), 0.026, null), "war_wood", Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.013, 0)))
	var ring: Array[Vector2] = [SHAPE[0], SHAPE[1], SHAPE[2], SHAPE[2] * Vector2(1, -1), SHAPE[1] * Vector2(1, -1), SHAPE[0] * Vector2(1, -1)]
	for i: int in 6:
		var a := ring[i]
		var b := ring[(i + 1) % 6]
		var middle := (a + b) / 2.0
		var out := Vector2(-(b - a).y, (b - a).x).normalized()
		if out.dot(middle) < 0.0:
			out = -out
		middle -= out * 0.013
		var turn := Vector3(0, -rad_to_deg((b - a).angle()), 0)
		for board: int in 2:
			var high := 0.17 if board == 0 else 0.205
			kit.box(Vector3(a.distance_to(b) + 0.012, high - 0.006, 0.026), Vector3(middle.x, 0.028 + high / 2.0 + board * 0.172, middle.y), "war_wood", 0.0, turn)
	# Nail heads at the corners, and battens under the bottom.
	for corner: Vector2 in ring:
		for y: float in [0.06, 0.15, 0.24, 0.35]:
			kit.ball(Vector3(0.014, 0.014, 0.014), Vector3(corner.x * 0.995, y, corner.y * 1.0), "iron", 6)
	for x: float in [-0.7, 0.0, 0.7]:
		kit.box(Vector3(0.07, 0.02, _out(x) * 1.9), Vector3(x, 0.036, 0), "dark_oak")


func _lid_part(id: String, from: float, to: float, moved: Vector3) -> ArrayMesh:
	var made := MobyHoldKit.shared(id, func(kit: MobyHoldKit) -> void:
		var outline := _outline(from, to, 0.02)
		kit.add(Shapes.prism(PackedVector2Array(outline), 0.028, null), "war_wood", Transform3D(Basis(Vector3.RIGHT, PI / 2.0), moved + Vector3(0, 0.016, 0)))
		for i: int in outline.size(): # Nails around the edge.
			var a := outline[i]
			var b := outline[(i + 1) % outline.size()]
			if absf(a.x - b.x) < 0.01 and absf(a.x - HEAD_CUT) < 0.02:
				continue
			var many := maxi(2, roundi(a.distance_to(b) / 0.2))
			for j: int in many:
				var at := a.lerp(b, (j + 0.5) / many) * 0.965
				kit.ball(Vector3(0.013, 0.006, 0.013), moved + Vector3(at.x, 0.032, at.y), "iron", 6))
	if made.get_surface_count() > 1:
		return made
	# The carved face, a hair above the wood.
	var outline := _outline(from + 0.006, to - 0.006, 0.012)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var triangles := Geometry2D.triangulate_polygon(PackedVector2Array(outline))
	for i: int in range(0, triangles.size(), 3):
		var corners: Array[Vector2] = [outline[triangles[i]], outline[triangles[i + 1]], outline[triangles[i + 2]]]
		if (corners[1] - corners[0]).cross(corners[2] - corners[0]) < 0.0:
			corners.reverse()
		for corner: Vector2 in corners:
			tool.set_normal(Vector3.UP)
			tool.set_tangent(Plane(1, 0, 0, -1))
			tool.set_uv(Vector2((corner.x + 1.05) / 2.1, (corner.y + 0.345) / 0.69))
			tool.add_vertex(moved + Vector3(corner.x, 0.0312, corner.y))
	tool.set_material(_carved())
	tool.commit(made)
	return made


static var _carving: ShaderMaterial


static func _carved() -> ShaderMaterial:
	if _carving == null:
		_carving = ShaderMaterial.new()
		_carving.shader = preload("res://game/props/moby/hold_lid.gdshader")
		_carving.set_shader_parameter(&"carving", load("res://art/textures/moby_hold/lid.png"))
		_carving.set_shader_parameter(&"planks", load("res://art/textures/moby_timber/color.jpg"))
	return _carving
