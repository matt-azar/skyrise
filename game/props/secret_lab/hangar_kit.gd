class_name LabHangarKit
## Small things the hangar's props share: printed faces from the sheets that
## tools/assets/lab_hangar.py draws, needles, pilot lamps and paint.

const SHEETS := "res://data/secret_lab/hangar_sheets.json"
const FOLDER := "res://art/textures/lab_hangar/"
const MODELS := "res://art/models/lab_hangar/lab_hangar_moving.glb" # By tools/secret_lab/hangar_models.py
const IVORY := "lab_ivory"
const SAND := "#b7a27c r0.45"
const STONE := "#8d8b80 r0.55"
const ALUMINUM := "lab_aluminum"
const STEEL := "lab_steel"
const DARK := "lab_black"
const RUBBER := "#1a1a1b r0.9"
const BAKELITE := "#17130f r0.35"
const MAGENTA := "#a81f6b r0.5"
const YELLOW := "#e0b01c r0.5"
const WOOD := "#8a6a45 r0.8"
const CANVAS := "#8a8468 r0.95"
const HAZARD := "lab_hangar_hazard"
const LAMP_OFF := "#4a3412 r0.3"
const LAMP_AMBER := "#ffb347 g2"
const LAMP_GREEN := "#7dffa0 g2"
const LAMP_RED := "#ff4a3a g2"

static var _places: Dictionary = {}
static var _models: Dictionary[String, Array] = {} # The meshes of each named model
static var _papers: Dictionary[String, StandardMaterial3D] = {}


## Hangs a sculpted model on something that moves. Gives its meshes, one for each finish.
static func model(parent: Node3D, thing: String, at := Vector3.ZERO, turn := Vector3.ZERO) -> Array[MeshInstance3D]:
	if _models.is_empty():
		var found: Dictionary[String, Array] = {} # Given over whole, because floors are also read on other threads
		var scene := (load(MODELS) as PackedScene).instantiate()
		for child: Node in scene.get_children():
			var id := String(child.name).get_slice("__", 0)
			if not found.has(id):
				found[id] = []
			found[id].append((child as MeshInstance3D).mesh)
		scene.free()
		_models = found
	var made: Array[MeshInstance3D] = []
	for mesh: Mesh in _models[thing]:
		var one := MeshInstance3D.new()
		one.mesh = mesh
		one.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		one.position = at
		one.rotation_degrees = turn
		parent.add_child(one)
		made.append(one)
	return made


## Printed faces as one mesh for each sheet. Each is [name, size, at, turn in degrees, whether to cut it round].
static func faces(parent: Node3D, list: Array) -> Array[MeshInstance3D]:
	var tools: Dictionary[String, SurfaceTool] = {}
	for one: Array in list:
		var place := _place(one[0])
		var sheet: String = place[0]
		if not tools.has(sheet):
			tools[sheet] = SurfaceTool.new()
			tools[sheet].begin(Mesh.PRIMITIVE_TRIANGLES)
		var turn: Vector3 = one[3] if one.size() > 3 else Vector3.ZERO
		_quad(tools[sheet], Rect2(place[1], place[2], place[3], place[4]), one[1], Transform3D(Basis.from_euler(turn * PI / 180.0), one[2]), one.size() > 4 and one[4])
	var made: Array[MeshInstance3D] = []
	for sheet: String in tools:
		var mesh := MeshInstance3D.new()
		tools[sheet].set_material(paper(sheet))
		mesh.mesh = tools[sheet].commit()
		mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mesh)
		made.append(mesh)
	return made


## One digit of the counters.
static func digit(number: int, size: Vector2) -> ArrayMesh:
	var place := _place("digits")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide: float = float(place[3]) / 10.0
	_quad(tool, Rect2(float(place[1]) + wide * number + wide * 0.06, place[2], wide * 0.88, place[4]), size, Transform3D.IDENTITY)
	tool.set_material(paper(place[0]))
	return tool.commit()


static func paper(sheet: String) -> StandardMaterial3D:
	if not _papers.has(sheet):
		var material := StandardMaterial3D.new()
		material.albedo_texture = load(FOLDER + sheet + ".png") as Texture2D
		material.roughness = 0.6
		material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_papers[sheet] = material
	return _papers[sheet]


## A meter's needle on a face that looks along +Z. Turn its z to point it.
static func needle(parent: Node3D, dial: Vector2, radius: float, drop := 0.35) -> Node3D:
	var pin := Node3D.new()
	pin.position = Vector3(dial.x, dial.y - radius * drop, 0.004)
	parent.add_child(pin)
	var hand := MeshInstance3D.new()
	hand.mesh = Blocks.box_mesh(Vector3(radius * 0.035, radius * (0.92 if drop > 0.0 else 0.85), 0.0015), "#2a1512 r0.5")
	hand.position.y = radius * 0.4
	hand.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	hand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hand.visibility_range_end = 14.0
	pin.add_child(hand)
	point(pin, 0.0)
	return pin


## Points a needle at a part of its scale, from 0 to 1.
static func point(pin: Node3D, part: float, sweep := 60.0) -> void:
	pin.rotation.z = -deg_to_rad(lerpf(-sweep, sweep, clampf(part, -0.03, 1.04)))


## A pilot lamp that `light` can switch.
static func pilot(prop: Prop, parent: Node3D, at: Vector2, radius := 0.011) -> MeshInstance3D:
	var rim := BowlingAssembly.new()
	rim.cylinder(radius * 1.35, 0.006, Vector3(at.x, at.y, 0.003), ALUMINUM, Vector3(90, 0, 0), 12)
	prop.part(rim.build(), Vector3.ZERO, parent)
	return bead(prop, parent, Vector3(at.x, at.y, 0.007), radius)


## A small lamp without a rim, plain enough to use by the dozen.
static func bead(prop: Prop, parent: Node3D, at: Vector3, radius: float) -> MeshInstance3D:
	return prop.part(Shapes.sphere(Vector3.ONE * radius * 2.0, Blocks.material(LAMP_OFF), 8), at, parent)


static func light(lamp: MeshInstance3D, on: bool, color := LAMP_AMBER) -> void:
	var paint := Blocks.material(color if on else LAMP_OFF)
	if lamp.material_override != paint:
		lamp.material_override = paint


## True if the player is within some meters of a prop, so it is worth moving things.
static func is_near(node: Node3D, reach: float) -> bool:
	var camera := node.get_viewport().get_camera_3d()
	return camera != null and camera.global_position.distance_squared_to(node.global_position) < reach * reach


static func _place(id: String) -> Array:
	if _places.is_empty():
		_places = Building.read_json(SHEETS)
	return _places[id]


static func _quad(tool: SurfaceTool, area: Rect2, size: Vector2, where: Transform3D, is_round := false) -> void:
	var half := size / 2.0
	var corners: Array[Vector2] = [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]
	if is_round:
		corners.clear()
		for i: int in 32:
			corners.append_array([Vector2.ZERO, Vector2.from_angle(-TAU * i / 32.0), Vector2.from_angle(-TAU * (i + 1) / 32.0)])
	for corner: Vector2 in corners:
		tool.set_normal(where.basis.z)
		tool.set_uv(area.position + area.size * Vector2((corner.x + 1.0) / 2.0, (1.0 - corner.y) / 2.0))
		tool.add_vertex(where * Vector3(corner.x * half.x, corner.y * half.y, 0))
