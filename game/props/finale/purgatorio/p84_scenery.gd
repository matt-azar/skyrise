class_name P84Scenery
extends Prop
## What stands and grows on 84, and the materials that everything there shares. `embers` is how brightly
## the windows in the dust burn, whose light falls on all of it. It must come right after the ground.

const THINGS := "res://art/models/finale_rock/p84_things.glb"
const SHADERS := "res://game/props/finale/purgatorio/p84_%s.gdshader"
const GLOW := preload("res://game/props/finale/purgatorio/purgatorio_glow.gdshader")
## Where the angel's boat is on the sea, bringing others to the shore: the way to it, and how far.
const BOAT := Vector3(0.2, -0.105, 0.97)
const BOAT_FAR := 2150.0
const BOAT_COLOR := Color(1.0, 0.8, 0.52)
const MARBLE := Color("#ece4d6")
## Lamps on the curbs of the stair, lit one after another, and the great one over the gate.
const LAMPS: Array[Vector3] = [Vector3(21.6, 0.9, -4.35), Vector3(21.6, 0.9, -8.85), Vector3(24.4, 2.45, -4.35), Vector3(24.4, 2.45, -8.85), Vector3(27.2, 3.98, -4.35), Vector3(27.2, 3.98, -8.85)]
const GREAT := Vector3(31.9, 9.05, -6.6)
const PANELS := {"relief_nicholas": 2.4, "relief_midas": 8.6, "relief_crassus": 14.8}
const PANEL_Z := -11.62
const TOUCHES := {"relief_midas": Vector3(-0.35, 1.62, 0.2), "relief_crassus": Vector3(0.12, 1.42, 0.2)} ## Where gold begins: at his apple, and at his mouth.
const SPREAD := 2.3
const CHUNK := 14.0
const SHEET_PARTS := 20
const ON_LOW := 0.25 ## How soon the land, the reliefs and the people are drawn with fewer points on Low. 1 is as on High.

var embers := 1.0:
	set(to):
		embers = to
		_tell(&"embers", to)
var gloria := 0.0:
	set(to):
		gloria = to
		_tell(&"gloria", to)

var flames: Array[MeshInstance3D] = []
var great: MeshInstance3D
var gate_light: OmniLight3D

var _materials: Array[ShaderMaterial] = []
var _meshes: Dictionary[String, Mesh] = {}
var _reliefs: Array[MeshInstance3D] = []
var _golds: Dictionary[String, Tween] = {}


static func of(node: Node) -> P84Scenery:
	return node.get_tree().get_first_node_in_group(&"p84_scenery") as P84Scenery


## Runs on the thread that reads the floor.
func prepare() -> void:
	P84Ground.of()


func _ready() -> void:
	add_to_group(&"p84_scenery")
	for land: String in ["p84", "p84_dust", "p84_near", "p84_far"]:
		keep(FinaleGround.of(self).material_of(land))
	FinaleGround.of(self).material_of("p84_dust").set_shader_parameter(&"drawn", 1.0)
	var stones := FinaleGround.of(self).material_of("p84_near")
	stones.set_shader_parameter(&"heights", ImageTexture.create_from_image(P84Ground.of().picture))
	stones.set_shader_parameter(&"heights_at", P84Ground.of().corner)
	stones.set_shader_parameter(&"settles", 1.0)
	var scene := (load(THINGS) as PackedScene).instantiate()
	for node: Node in scene.get_children():
		_meshes[String(node.name)] = (node as MeshInstance3D).mesh
	scene.free()
	FloorManager.when_complete(_shade_gates)
	FloorManager.when_complete(_light_sea)
	_hang_reliefs()
	_simplify()
	Settings.graphics_changed.connect(_simplify)
	_lay_steps("steps_down", Vector3(-5.6, 0, -8.35), true, 13.0, 6.5, 2.9)
	_lay_steps("steps_up", Vector3(20.4, 0, -6.6), false, 8.6, 4.7, 4.1)
	_stand_lamps()
	_grow()
	_blow()
	add_child(P84Prints.new())
	var bed := loop("loop_finale_purgatorio", Vector3(4, 6, 0), -17.0, 200.0)
	bed.unit_size = 40.0
	bed.play()
	var wind := loop("loop_p84_dust", Vector3(4, 2, 4), -9.0, 200.0)
	wind.unit_size = 30.0
	wind.play()


## On Low the land and the reliefs are drawn with fewer points.
func _simplify() -> void:
	var bias := ON_LOW if is_low() else 1.0
	for piece: Node in FinaleGround.of(self).find_children("*", "MeshInstance3D", true, false):
		if (piece as MeshInstance3D).material_override in _materials:
			(piece as MeshInstance3D).lod_bias = bias
	for relief: MeshInstance3D in _reliefs:
		relief.lod_bias = bias


static func is_low() -> bool:
	return float(Settings.in_use().finale_detail) < 0.25


## The boat's light far below, and its road on the water.
func _light_sea() -> void:
	var heavens := PurgatorioHeavens.of(self)
	if heavens == null or heavens.sea == null:
		return
	heavens.sea.set_shader_parameter(&"sun_way", Vector3(BOAT.x, -BOAT.y, BOAT.z))
	heavens.sea.set_shader_parameter(&"sun_color", BOAT_COLOR)
	heavens.sea.set_shader_parameter(&"sun_bright", 0.5)
	heavens.sea.set_shader_parameter(&"steep", 1.7)
	for halo: Vector2 in [Vector2(330.0, 0.32), Vector2(60.0, 1.0)]:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var light := ShaderMaterial.new()
		light.shader = GLOW
		light.set_shader_parameter(&"color", BOAT_COLOR)
		light.set_shader_parameter(&"strength", halo.y)
		var node := part(quad, BOAT.normalized() * BOAT_FAR)
		node.visibility_range_end = 0.0
		node.custom_aabb = AABB(Vector3.ONE * -4.0, Vector3.ONE * 8.0)
		node.scale = Vector3.ONE * halo.x
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.material_override = light


## A material of one of the shaders beside this, which hears about the light of the windows.
func paint(shader: String, values: Dictionary = {}) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load(SHADERS % shader) as Shader
	if shader == "figure":
		FinaleFigures.carve(made)
		made.set_shader_parameter(&"dust", Color.TRANSPARENT) # Its own lies on them already.
		made.set_shader_parameter(&"grime", 0.5)
		made.set_shader_parameter(&"marks", 0.25)
	for id: String in values:
		made.set_shader_parameter(id, values[id])
	return keep(made)


func keep(material: ShaderMaterial) -> ShaderMaterial:
	_materials.append(material)
	material.set_shader_parameter(&"base", global_position.y)
	material.set_shader_parameter(&"embers", embers)
	material.set_shader_parameter(&"gloria", gloria)
	return material


func thing(id: String) -> Mesh:
	return _meshes[id]


func put(id: String, material: Material, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var node := part(_meshes[id], at, parent)
	node.material_override = material
	return node


## A flame of its own. `life` and `nervous` are values of its instance.
func flame(at: Vector3, size: float, parent: Node3D = self) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = _flame_material()
	node.position = at
	node.scale = Vector3.ONE * size
	node.extra_cull_margin = 1.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.set_instance_shader_parameter(&"own", fposmod(at.x * 0.37 + at.z * 0.71, 1.0))
	parent.add_child(node)
	return node


## Lights a lamp of the stair, or the great one after them.
func light_lamp(i: int, at_once := false) -> void:
	var one := flames[i] if i < flames.size() else great
	one.visible = true
	var light := one.get_child(0) as OmniLight3D
	var energy: float = light.get_meta(&"energy")
	if at_once:
		one.set_instance_shader_parameter(&"life", 1.0)
		light.light_energy = energy
		return
	sound("p84_catch", to_local(one.global_position), -6.0, 1.0 + i * 0.05)
	var rise := create_tween()
	rise.tween_method(func(life: float) -> void:
		one.set_instance_shader_parameter(&"life", life)
		light.light_energy = energy * life, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


var _fire: ShaderMaterial


func _flame_material() -> ShaderMaterial:
	if _fire == null:
		_fire = paint("flame")
	return _fire


func _tell(id: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(id, value)


## The last sun is above both gates.
func _shade_gates() -> void:
	for gate: Node in get_tree().get_nodes_in_group(&"finale_gates"):
		for piece: Node in gate.find_children("*", "MeshInstance3D", true, false):
			var stone := (piece as MeshInstance3D).material_override as ShaderMaterial
			if stone != null and stone.shader.resource_path.ends_with("figure_stone.gdshader"):
				stone.set_shader_parameter(&"seen", Vector2(0.06 if (gate as FinaleGate).is_way_on() else 0.0, 1.0))


func _hang_reliefs() -> void:
	for id: String in PANELS:
		var marble := paint("figure", {"color": MARBLE, "dusty": 0.45, "roughness": 0.55, "seen": Vector2(1.0, 0.75), "rim": 0.2})
		var panel := put(id, marble, Vector3(PANELS[id], 0.42, PANEL_Z))
		panel.name = id
		_reliefs.append(panel)
		if not TOUCHES.has(id):
			continue
		var from: Vector3 = TOUCHES[id]
		handle("Touch", Vector3(1.5, 1.6, 0.5), panel.position + Vector3(from.x, from.y - 0.3, 0.15), func(_who: Player) -> void: _gild(id, marble, from))


## Everything he touches turns to gold, and back again.
func _gild(id: String, marble: ShaderMaterial, from: Vector3) -> void:
	if _golds.has(id) and _golds[id].is_running():
		return
	sound("p84_gold", Vector3(PANELS[id], 1.9, PANEL_Z), -4.0, 1.0 if id == "relief_midas" else 0.84)
	var spread := func(far: float) -> void: marble.set_shader_parameter(&"gilded", Vector4(from.x, from.y, from.z, far))
	_golds[id] = create_tween()
	_golds[id].tween_method(spread, 0.0, SPREAD, 3.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_golds[id].tween_interval(5.0)
	_golds[id].tween_method(spread, SPREAD, -0.4, 6.0).set_trans(Tween.TRANS_SINE)


## The steps, and an unseen slope along their edges for the feet.
func _lay_steps(id: String, foot: Vector3, west: bool, run: float, high: float, wide: float) -> void:
	var marble := paint("figure", {"color": MARBLE.darkened(0.06), "dusty": 0.5, "roughness": 0.7, "seen": Vector2(0.35 if west else 1.0, 0.8), "rim": 0.0, "lies_low": 0.0})
	var steps := put(id, marble, foot)
	steps.rotation.y = PI if west else 0.0
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(Vector2(run, high).length() + 0.1, 0.4, wide)
	solid.shape = shape
	var lean := atan2(high, run)
	solid.transform = steps.transform * Transform3D(Basis(Vector3.BACK, lean), Vector3(run / 2.0, high / 2.0 + 0.09, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, -0.2, 0))
	add_child(solid)
	# The slope ends a little higher than the ground above, so it leads down to that too.
	var over := CollisionShape3D.new()
	var lip := BoxShape3D.new()
	var falls := atan2(0.17, 0.9)
	lip.size = Vector3(0.90, 0.3, wide)
	over.shape = lip
	over.transform = steps.transform * Transform3D(Basis(Vector3.BACK, -falls), Vector3(run + 0.475, high, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, -0.15, 0))
	add_child(over)


func _stand_lamps() -> void:
	var marble := paint("figure", {"color": MARBLE, "dusty": 0.3, "roughness": 0.5, "rim": 0.3})
	for i: int in LAMPS.size() + 1:
		var last := i == LAMPS.size()
		var at := GREAT if last else LAMPS[i]
		put("lamp_great" if last else "lamp", marble, at)
		var tongue := flame(at + Vector3.UP * (0.62 if last else 0.28), 1.7 if last else 0.6)
		tongue.set_instance_shader_parameter(&"life", 0.0)
		tongue.visible = false
		var light := lamp(Vector3(-0.25, 0.7, 0) if last else Vector3(0, 0.6, 0), Color("#ffb060"), 0.0, 15.0 if last else 5.0, tongue)
		light.top_level = false
		light.distance_fade_enabled = false
		light.set_meta(&"energy", 5.0 if last else 1.2)
		if last:
			great = tongue
		else:
			flames.append(tongue)


func _grow() -> void:
	var looks := {
		"grass": paint("plant", {"root": Color("#5a4a30"), "tip": Color("#cdb98a"), "sways": 0.10}),
		"thyme": paint("plant", {"root": Color("#6d7455"), "tip": Color("#a9ae8c"), "flower": Color("#b48bc4"), "sways": 0.01, "solid": 0.7}),
		"broom": paint("plant", {"root": Color("#4d5a2c"), "tip": Color("#98a25c"), "flower": Color("#f2c53d"), "sways": 0.09}),
		"cypress": paint("plant", {"root": Color("#1d281c"), "tip": Color("#4a5a38"), "sways": 0.05, "slow": 0.6, "solid": 0.85}),
	}
	var ground := P84Ground.of()
	for kind: String in ground.growing:
		var patches: Dictionary[int, Array] = {}
		for entry: Array in ground.growing[kind]:
			var patch := floori(float(entry[0]) / CHUNK)
			if not patches.has(patch):
				patches[patch] = []
			(patches[patch] as Array).append(entry)
		for patch: int in patches:
			var many := _crowd(_meshes[kind], patches[patch], looks[kind])
			many.visibility_range_end = {"grass": 34.0, "thyme": 38.0, "broom": 80.0}[kind]
	var trees: Array = []
	for entry: Array in ground.cypresses:
		trees.append([entry[0], entry[1], entry[2], entry[3], 0.75, 0.7])
		if float(entry[1]) < 3.0:
			var trunk := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = 0.35
			shape.height = 4.0
			trunk.shape = shape
			trunk.position = Vector3(entry[0], float(entry[1]) + 2.0, entry[2])
			add_child(trunk)
	_crowd(_meshes["cypress"], trees, looks["cypress"])


## Entries are [x, y, z, size, how much of each key light].
func _crowd(mesh: Mesh, entries: Array, material: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = entries.size()
	for i: int in entries.size():
		var e: Array = entries[i]
		var size: float = e[3]
		var turned := Basis(Vector3.UP, i * 2.4).scaled(Vector3(size, size * (0.85 + 0.3 * fposmod(i * 0.618, 1.0)), size))
		many.set_instance_transform(i, Transform3D(turned, Vector3(e[0], e[1], e[2])))
		many.set_instance_custom_data(i, Color(e[4], e[5], fposmod(i * 0.381, 1.0), 1.0))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Dust in low sheets across the shelf.
func _blow() -> void:
	var dust := paint("drift", {"thick": 0.34})
	for i: int in 13:
		var size := Vector2(17.0, 1.1 + 0.4 * (i % 3))
		var sheet := MeshInstance3D.new()
		sheet.material_override = dust
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sheet.position = Vector3(-10.0 + (i * 7) % 13 * 3.1, size.y * 0.5 - 0.1, -8.5 + i * 1.6)
		sheet.rotation.y = 0.62 + 0.12 * sin(i * 2.0)
		sheet.mesh = _sheet(size, sheet.transform)
		add_child(sheet)


## A sheet whose foot follows the ground, so that it fades before it meets it.
func _sheet(size: Vector2, stands: Transform3D) -> ArrayMesh:
	var points := PackedVector3Array()
	var places := PackedVector2Array()
	var corners := PackedInt32Array()
	for i: int in SHEET_PARTS + 1:
		var u := float(i) / SHEET_PARTS
		var top := Vector3((u - 0.5) * size.x, size.y / 2.0, 0.0)
		var foot := stands * top
		foot.y = minf(P84Ground.of().height(foot.x, foot.z), foot.y - 0.3)
		points.append_array([top, stands.affine_inverse() * foot])
		places.append_array([Vector2(u, 0.0), Vector2(u, 1.0)])
		if i < SHEET_PARTS:
			corners.append_array([i * 2, i * 2 + 2, i * 2 + 1, i * 2 + 1, i * 2 + 2, i * 2 + 3])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = places
	arrays[Mesh.ARRAY_INDEX] = corners
	var made := ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return made
