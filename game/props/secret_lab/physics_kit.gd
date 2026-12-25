class_name LabPhysicsKit
## What the physics rooms share: dials, printed things, and who is near.
##
## Everything printed is on one sheet, drawn by tools/assets/lab_physics.py.

const SHEET := "res://art/textures/lab_physics/sheet.png"
const PLACES := "res://data/secret_lab/physics_sheet.json"
const SIDE := 2048.0
const SWEEP := 120.0 # Degrees a needle turns each way.

static var _places: Dictionary = {}
static var _paper: StandardMaterial3D
static var _light: StandardMaterial3D


## True if the player's eyes are within some meters of a node.
static func is_near(node: Node3D, reach: float) -> bool:
	var camera := node.get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_squared_to(node.global_position) < reach * reach


## A piece of the sheet as a flat panel that faces +Z. `lit` ones glow by themselves.
static func panel(to: Prop, id: String, width: float, at: Vector3, parent: Node3D = null, lit := false) -> MeshInstance3D:
	var spot := _spot(id)
	var size := Vector2(width, width * spot.size.y / spot.size.x)
	var corners := PackedVector2Array([Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)])
	var made := to.part(_flat(corners, spot, size, lit), at, parent if parent != null else to)
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.visibility_range_end = maxf(8.0, width * 40.0)
	return made


## A round instrument that faces +Z. Returns the needle, for `point`.
static func dial(to: Prop, id: String, radius: float, at: Vector3, parent: Node3D = null, lit := false) -> Node3D:
	var home := to.pivot(at, parent if parent != null else to)
	var rim := to.lathe([Vector2(radius * 1.02, 0), Vector2(radius * 1.12, 0), Vector2(radius * 1.12, radius * 0.16), Vector2(radius * 1.0, radius * 0.2), Vector2(radius * 0.97, radius * 0.06)] as Array[Vector2],
			Vector3.ZERO, "#26282a r0.4 m0.3", home)
	rim.rotation.x = PI / 2.0
	var round_edge := PackedVector2Array()
	for i: int in 28:
		round_edge.append(Vector2(0.5, 0.5) + Vector2.from_angle(TAU * i / 28.0) * 0.49)
	var spot := _spot(id)
	var face := to.part(_flat(round_edge, spot, Vector2.ONE * radius * 2.0, lit), Vector3(0, 0, radius * 0.05), home)
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var needle := to.pivot(Vector3(0, 0, radius * 0.09), home)
	var ink := "#c8402c r0.5" if id not in ["volts", "amps", "hours"] else "#e9e4d2 r0.5"
	var hand := to.part(Shapes.prism(PackedVector2Array([Vector2(-0.028, -0.16), Vector2(0.028, -0.16), Vector2(0.008, 0.76), Vector2(-0.008, 0.76)]), 0.012, Blocks.material(ink)), Vector3.ZERO, needle)
	hand.scale = Vector3(radius, radius, 0.12)
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hub := to.cylinder(radius * 0.09, radius * 0.05, Vector3.ZERO, "#26282a r0.4", needle)
	hub.rotation.x = PI / 2.0
	point(needle, 0.0)
	return needle


## Turns a needle to a part of its scale, from 0 to 1.
static func point(needle: Node3D, part: float) -> void:
	needle.rotation.z = deg_to_rad(SWEEP * (1.0 - 2.0 * clampf(part, -0.02, 1.02)))


## Raised letters on a small plate, seen only from near.
static func label(to: Prop, text: String, height: float, at: Vector3, parent: Node3D = null, color := Color("23211d"), font := "sign") -> Label3D:
	var made := to.words(text, height, at, color, font, parent if parent != null else to)
	made.visibility_range_end = maxf(5.0, height * 220.0)
	return made


## A generated prop's look, to be moved by a script.
static func piece(to: Node3D, kind: String, at := Vector3.ZERO) -> Node3D:
	var made := (load("res://game/props/generated/%s.tscn" % kind) as PackedScene).instantiate() as Node3D
	made.position = at
	Blocks.light_from_probes(made)
	to.add_child(made)
	return made


static func _spot(id: String) -> Rect2:
	if _places.is_empty():
		_places = Building.read_json(PLACES)
	var at: Array = _places[id]
	return Rect2(at[0], at[1], at[2], at[3])


static func _flat(corners: PackedVector2Array, spot: Rect2, size: Vector2, lit: bool) -> ArrayMesh:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var places := PackedVector2Array()
	var order := PackedInt32Array()
	for corner: Vector2 in corners:
		points.append(Vector3((corner.x - 0.5) * size.x, (0.5 - corner.y) * size.y, 0))
		normals.append(Vector3.BACK)
		places.append((spot.position + Vector2.ONE + corner * (spot.size - Vector2.ONE * 2.0)) / SIDE)
	var turns := signf((corners[1] - corners[0]).cross(corners[2] - corners[0]))
	for i: int in range(1, corners.size() - 1):
		order.append_array(PackedInt32Array([0, i, i + 1] if turns > 0.0 else [0, i + 1, i]))
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_NORMAL] = normals
	surface[Mesh.ARRAY_TEX_UV] = places
	surface[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	mesh.surface_set_material(0, _material(lit))
	return mesh


static func _material(lit: bool) -> StandardMaterial3D:
	if _paper == null:
		var sheet := load(SHEET) as Texture2D
		_paper = StandardMaterial3D.new()
		_paper.albedo_texture = sheet
		_paper.roughness = 0.55
		_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_light = _paper.duplicate() as StandardMaterial3D
		_light.emission_enabled = true
		_light.emission_texture = sheet
		_light.emission_energy_multiplier = 0.55
	return _light if lit else _paper
