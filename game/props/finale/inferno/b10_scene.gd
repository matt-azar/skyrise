class_name B10Scene
extends Prop
## Everything in Limbo that stands still: the crowns of the stone trees, the words over the
## gate, those who wait, the fog on the river, the stream, the lawn and the light above it.
##
## The ferry (B10Ferry) shows one side of the river at a time: `show_side`.

const TWIG := preload("res://game/props/finale/inferno/b10_twig.gdshader")
const WORDS := preload("res://game/props/finale/inferno/b10_words.gdshader")
const WATER := preload("res://game/props/finale/inferno/b10_water.gdshader")
const MIST := preload("res://game/props/finale/inferno/b10_mist.gdshader")
const GRASS := preload("res://game/props/finale/inferno/b10_grass.gdshader")
const HEAVEN := preload("res://game/props/finale/inferno/b10_heaven.gdshader")
const BANNER := preload("res://game/props/finale/inferno/b10_banner.gdshader")
const DATA := "res://data/finale/b10.json"
const CUT := "res://art/pictures/finale/b10_words.png"
const CARVED := "res://art/models/finale_rock/%s.glb"
const PATCH := 12.0 # Many small things are drawn by the patch, so that those behind the player cost nothing.
const BEHIND_THE_GATE := Vector2(0.0, 1.0) # The light in the wood doesn't reach the shore.
const STACKS: Array[Vector4] = [Vector4(9.5, 73, 0.4, 1.0), Vector4(-6, 78, 2.1, 1.35), Vector4(12.5, 82, 3.6, 1.7), Vector4(-11, 85, 5.0, 1.0), Vector4(7.5, 89, 1.2, 0.75), Vector4(-5, 93.5, 4.1, 1.1),
	Vector4(11, 97, 2.7, 1.5), Vector4(-9, 101, 0.9, 1.7), Vector4(8, 106, 5.6, 0.9), Vector4(-12, 109, 3.0, 1.3)] # x, z, turn, size.
const STEP := 0.55 # Meters between two rings on the stream.

var river := ShaderMaterial.new()
var stream := ShaderMaterial.new()
var mist: Array[ShaderMaterial] = []
var heaven := ShaderMaterial.new()
var gloom := ShaderMaterial.new() # The same over the wood and the river, with no light in it.

var _data: Dictionary
var _near: Node3D
var _far: Node3D
var _rings: Array[Vector4] = []
var _last_ring := Vector2.INF
var _leaves: Array[Node3D] = []
var _swinging: Array[bool] = [false, false]


static func data() -> Dictionary:
	return Building.read_json(DATA)


static func of(node: Node) -> B10Scene:
	return node.get_tree().get_first_node_in_group(&"b10_scene") as B10Scene


func _ready() -> void:
	add_to_group(&"b10_scene")
	_data = data()
	_near = pivot(Vector3.ZERO)
	_far = pivot(Vector3.ZERO)
	_grow_crowns()
	_build_jetties()
	_cut_words()
	_hang_doors()
	await FloorManager.breathe(self)
	var ash := FinaleFigures.stone(Color("#4d524c"), 0.85, 0.0, 0.1)
	ash.set_shader_parameter(&"seen", BEHIND_THE_GATE)
	_stand(_data.waiting, ["b10_wait_a", "b10_wait_b", "b10_wait_c"], ash, _near)
	_stand(_data.running, ["b10_runner_a", "b10_runner_b"], ash, _near)
	_raise_banner()
	var pale := FinaleFigures.stone(Color("#5a6257"), 0.8, 0.0, 0.12)
	_stand(_data.ghosts, ["b10_wait_a", "b10_wait_b", "b10_wait_c"], pale, _far)
	await FloorManager.breathe(self)
	_pour_water()
	_blow_mist()
	await FloorManager.breathe(self)
	_grow_lawn()
	for over: Array in [[heaven, Vector3(6, -6, 200), _far], [gloom, Vector3(0, -6, 45), _near]]:
		var sky := part(_dome(), over[1], over[2])
		(over[0] as ShaderMaterial).shader = HEAVEN
		sky.material_override = over[0]
		sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sky.sorting_offset = -100.0
	gloom.set_shader_parameter(&"high", Color("#060908"))


## Puts a small thing carved by tools/finale/rock.py under a node.
static func carved(model: String, material: Material, under: Node3D) -> void:
	var land := (load(CARVED % model) as PackedScene).instantiate()
	for piece: Node in land.find_children("part_*", "MeshInstance3D", true, false):
		var copy := MeshInstance3D.new()
		copy.mesh = (piece as MeshInstance3D).mesh
		copy.material_override = material
		under.add_child(copy)
	land.free()


func show_side(near: bool, far: bool) -> void:
	_near.visible = near
	_far.visible = far


## Rings on the stream, from the feet of whoever walks over it.
func _physics_process(delta: float) -> void:
	for i: int in _rings.size():
		_rings[i].z += delta
	while not _rings.is_empty() and _rings[0].z > 5.0:
		_rings.pop_front()
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	if absf(at.z - float(_data.stream)) < 2.8 and absf(at.y + 2.85) < 0.25:
		var here := Vector2(at.x, at.z)
		if here.distance_to(_last_ring) > STEP:
			_last_ring = here
			_rings.append(Vector4(global_position.x + at.x, global_position.z + at.z, 0.0, 0.5))
			if _rings.size() > 6:
				_rings.pop_front()
			sound("b10_step_%d" % (randi() % 3), at, -14.0, randf_range(0.9, 1.1))
	if not _rings.is_empty():
		var sent := PackedVector4Array(_rings)
		sent.resize(6)
		stream.set_shader_parameter(&"rings", sent)


func _grow_crowns() -> void:
	var sample := Node3D.new()
	carved("b10_twigs", null, sample)
	var mesh := (sample.get_child(0) as MeshInstance3D).mesh
	sample.free()
	var paint := ShaderMaterial.new()
	paint.shader = TWIG
	paint.set_shader_parameter(&"color", Color("#24262a"))
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var places: Array[Transform3D] = []
	for end: Array in _data.twigs:
		var way := Vector3(end[3], end[4], end[5]).normalized()
		var turned := Basis.looking_at(-way, Vector3.RIGHT if absf(way.y) > 0.9 else Vector3.UP).rotated(way, dice.randf() * TAU)
		places.append(Transform3D(turned.scaled(Vector3.ONE * dice.randf_range(0.75, 1.35)), Vector3(end[0], end[1], end[2]) - way * 0.12))
	_scatter(mesh, places, paint, _near, 0.0)


func _build_jetties() -> void:
	for far: bool in [false, true]:
		var jetty := pivot(Vector3(0, 0, _data.far_landing if far else _data.landing), _far if far else _near)
		jetty.rotation.y = PI if far else 0.0
		var stone := FinaleFigures.stone(Color("#4a4e48") if far else Color("#454a45"), 0.6, 0.0, 0.2)
		stone.set_shader_parameter(&"seen", Vector2(0.5, 0.5) if far else BEHIND_THE_GATE)
		stone.set_shader_parameter(&"shine", 0.25)
		carved("b10_pier", stone, jetty)
		var top := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.9, 0.4, 9.9)
		top.shape = shape
		top.position = jetty.position + Vector3(0, float(_data.jetty) - 0.2, 5.0 if far else -5.0)
		add_child(top)


func _cut_words() -> void:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(9.96, 4.62)
	var stone := part(sheet, Vector3(0, 9.55, float(_data.gate) - 0.16), _near)
	stone.rotation.y = PI
	var paint := ShaderMaterial.new()
	paint.shader = WORDS
	paint.set_shader_parameter(&"depth", load(CUT))
	paint.set_shader_parameter(&"rock_color", load("res://art/textures/moby_rock/color.jpg"))
	paint.set_shader_parameter(&"tint", Color("#f4faf8"))
	stone.material_override = paint


## The leaves of the gate stand open. They can be pushed, but they don't close.
func _hang_doors() -> void:
	var iron := FinaleFigures.stone(Color("#4d4a43"), 0.6, 0.35, 0.0)
	iron.set_shader_parameter(&"seen", Vector2(0.15, 0.9))
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var leaf := pivot(Vector3(side * 1.92, float(_data.gate_floor) + 0.02, 46.6), _near)
		leaf.rotation.y = -PI / 2.0 + side * 0.09
		carved("b10_leaf", iron, leaf)
		_leaves.append(leaf)
		handle("Push the door", Vector3(0.5, 2.2, 1.5), Vector3(side * 1.85, float(_data.gate_floor) + 1.2, 47.5), func(_player: Player) -> void: _push(i))


func _push(i: int) -> void:
	if _swinging[i]:
		return
	_swinging[i] = true
	var side := -1.0 if i == 0 else 1.0
	var rest := -PI / 2.0 + side * 0.09
	sound("b10_door", _leaves[i].position + Vector3(0, 1.5, 0.8), -2.0)
	var tween := create_tween()
	tween.tween_property(_leaves[i], ^"rotation:y", rest - side * 0.62, 2.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_interval(0.5)
	tween.tween_property(_leaves[i], ^"rotation:y", rest, 4.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void: _swinging[i] = false)


func _stand(rows: Array, kinds: Array[String], material: Material, under: Node3D) -> void:
	for kind: int in kinds.size():
		var places: Array[Transform3D] = []
		for row: Array in rows:
			if int(row[0]) == kind:
				places.append(Transform3D(Basis(Vector3.UP, deg_to_rad(row[4])).scaled(Vector3.ONE * float(row[5])), Vector3(row[1], row[2], row[3])))
		_scatter(FinaleFigures.mesh(kinds[kind]), places, material, under, 0.0)


## The patches of those who wait on the near shore, and of the crowns in the wood.
func crowds() -> Array[Node]:
	return _near.find_children("*", "MultiMeshInstance3D", false, false)


## The patches of those before the castle.
func ghosts() -> Array[Node]:
	return _far.find_children("*", "MultiMeshInstance3D", false, false).filter(func(patch: Node3D) -> bool: return patch.position.z < 145.0)


func _raise_banner() -> void:
	var first: Array = _data.running[0]
	var at := Vector3(float(first[1]) + 2.4, float(first[2]), first[3])
	var pole := part(Blocks.cylinder_mesh(Vector3(0.07, 5.2, 0.07), "wood"), at + Vector3(0, 2.6, 0), _near)
	pole.material_override = FinaleFigures.stone(Color("#3a3832"), 0.8)
	pole.rotation.z = -0.14
	var cloth := PlaneMesh.new()
	cloth.size = Vector2(3.4, 1.5)
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.subdivide_width = 36
	cloth.subdivide_depth = 6
	var tool := SurfaceTool.new() # Hung from its edge.
	tool.append_from(cloth, 0, Transform3D(Basis.IDENTITY, Vector3(1.7, 0, 0)))
	var flag := part(tool.commit(), at + Vector3(0.32, 4.4, 0), _near)
	flag.rotation.y = PI
	var paint := ShaderMaterial.new()
	paint.shader = BANNER
	paint.set_shader_parameter(&"color", Color("#3b3d38"))
	flag.material_override = paint


func _pour_water() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(150, 84)
	river.shader = WATER
	var water := part(sheet, Vector3(0, _data.water, 92))
	water.material_override = river
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wet := FinaleFigures.stone(Color("#33383a"), 0.5, 0.0, 0.0)
	wet.set_shader_parameter(&"shine", 0.5)
	wet.set_shader_parameter(&"seen", Vector2(0.4, 1.0))
	for at: Vector4 in STACKS:
		var rock := pivot(Vector3(at.x, _data.water, at.y))
		rock.rotation.y = at.z
		rock.scale = Vector3.ONE * at.w
		carved("b10_stack", wet, rock)
	var brook := PlaneMesh.new()
	brook.size = Vector2(72, 6.4)
	brook.subdivide_width = 24
	stream.shader = WATER
	stream.set_shader_parameter(&"calm", 0.45)
	var narrow := part(brook, Vector3(0, -2.86, _data.stream), _far)
	narrow.material_override = stream
	# "This we passed over even as firm ground."
	var firm := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(72, 0.3, 6.0)
	firm.shape = shape
	firm.position = Vector3(0, -3.0, _data.stream)
	add_child(firm)


func _blow_mist() -> void:
	for i: int in 6:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(110, 8.0 + i % 3 * 2.0)
		var paint := ShaderMaterial.new()
		paint.shader = MIST
		paint.set_shader_parameter(&"seed", i * 7.7)
		paint.set_shader_parameter(&"thick", 0.5)
		paint.render_priority = 6 - i
		mist.append(paint)
		var bank := part(sheet, Vector3(0, float(_data.water) + sheet.size.y * 0.5 - 0.1, 72.0 + i * 8.5))
		bank.rotation.y = 0.05 * (i % 3 - 1)
		bank.material_override = paint
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _grow_lawn() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 8
	for kind: int in 2:
		var paint := ShaderMaterial.new()
		paint.shader = GRASS
		if kind == 1:
			paint.set_shader_parameter(&"tip", Color("#565e50"))
			paint.set_shader_parameter(&"tall", 0.55)
		var places: Array[Transform3D] = []
		for spot: Array in _data.grass if kind == 0 else _data.flowers:
			var size := dice.randf_range(0.7, 1.4)
			places.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3(size, size * dice.randf_range(0.7, 1.2), size)), Vector3(spot[0], float(spot[1]) - 0.02, spot[2])))
		_scatter(_tuft() if kind == 0 else _flower(), places, paint, _far, 42.0 if kind == 0 else 55.0)


func _tuft() -> Mesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 2
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 9:
		var turn := Basis(Vector3.UP, i * 2.4)
		var from := turn * Vector3(0, 0, dice.randf_range(0.02, 0.17))
		var lean := turn * Vector3(0, 0, dice.randf_range(0.03, 0.12))
		var side := turn * Vector3(0.011, 0, 0)
		var high := dice.randf_range(0.13, 0.27)
		_blade(tool, from, from + lean + Vector3.UP * high, side, Color.WHITE)
	return tool.commit()


func _blade(tool: SurfaceTool, from: Vector3, to: Vector3, side: Vector3, color: Color) -> void:
	for corner: Vector3 in [from - side, from + side, to]:
		tool.set_color(color)
		tool.set_normal(Vector3.UP)
		tool.add_vertex(corner)


## An asphodel: a stalk with a head of small pale stars.
func _flower() -> Mesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_blade(tool, Vector3.ZERO, Vector3(0.02, 0.55, 0), Vector3(0.006, 0, 0), Color.WHITE)
	_blade(tool, Vector3.ZERO, Vector3(0.02, 0.55, 0), Vector3(0, 0, 0.006), Color.WHITE)
	for i: int in 9:
		var middle := Vector3(0.015, 0.36 + i * 0.022, 0) + Vector3(dice.randf_range(-0.03, 0.03), 0, dice.randf_range(-0.03, 0.03))
		var turned := Basis.from_euler(Vector3(dice.randf_range(-1, 1), dice.randf() * TAU, dice.randf_range(-1, 1)))
		for petal: int in 3:
			var out_ := turned * Vector3(cos(petal * 2.09), 0, sin(petal * 2.09)) * 0.034
			_blade(tool, middle - out_ * 0.6, middle + out_, turned * Vector3(-sin(petal * 2.09), 0, cos(petal * 2.09)) * 0.011, Color.BLACK)
	return tool.commit()


func _dome() -> Mesh:
	var dome := SphereMesh.new()
	dome.radius = 105.0
	dome.height = 170.0
	dome.radial_segments = 32
	dome.rings = 16
	return dome


func _scatter(mesh: Mesh, places: Array[Transform3D], material: Material, under: Node3D, until: float) -> void:
	var patches: Dictionary[Vector2i, Array] = {}
	for place: Transform3D in places:
		(patches.get_or_add(Vector2i((Vector2(place.origin.x, place.origin.z) / PATCH).floor()), []) as Array).append(place)
	for patch: Vector2i in patches:
		var some: Array = patches[patch]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = mesh
		many.instance_count = some.size()
		# Around the middle of the patch, or its distance can't be told.
		var middle := Vector3((patch.x + 0.5) * PATCH, 0, (patch.y + 0.5) * PATCH)
		for i: int in some.size():
			var place: Transform3D = some[i]
			place.origin -= middle
			many.set_instance_transform(i, place)
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.position = middle
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if until > 0.0:
			node.visibility_range_end = until
			node.visibility_range_end_margin = 6.0
			node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		under.add_child(node)
