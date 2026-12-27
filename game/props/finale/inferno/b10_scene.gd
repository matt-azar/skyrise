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
const CROWD := preload("res://game/props/finale/inferno/b10_crowd.gdshader")
const LEAF := preload("res://game/props/finale/inferno/b10_leaf.gdshader")
const CYPRESS := preload("res://game/props/finale/inferno/b10_cypress.gdshader")
const BANNER := preload("res://game/props/finale/inferno/b10_banner.gdshader")
const DATA := "res://data/finale/b10.json"
const CUT := "res://art/pictures/finale/b10_words.png"
const CARVED := "res://art/models/finale_rock/%s.glb"
const PATCH := 12.0 # Many small things are drawn by the patch, so that those behind the player cost nothing.
const BEHIND_THE_GATE := Vector2(0.0, 1.0) # The light in the wood doesn't reach the shore.
const STACKS: Array[Vector4] = [Vector4(9.5, 73, 0.4, 1.0), Vector4(-6, 78, 2.1, 1.35), Vector4(12.5, 82, 3.6, 1.7), Vector4(-11, 85, 5.0, 1.0), Vector4(7.5, 89, 1.2, 0.75), Vector4(-5, 93.5, 4.1, 1.1),
	Vector4(12, 97, 2.7, 1.5), Vector4(-13, 101, 0.9, 1.7), Vector4(9, 108, 5.6, 0.9), Vector4(-15, 109, 3.0, 1.3), Vector4(-24, 99, 1.7, 2.6), Vector4(25, 104, 4.4, 2.9), Vector4(-32, 111, 3.3, 2.4), Vector4(35, 93, 0.2, 2.7)] # x, z, turn, size.
const FINE := 24.0 # Within this, a cypress is drawn with all its sprays.
const STEP := 0.55 # Meters between two rings on the stream.

var river := ShaderMaterial.new()
var stream := ShaderMaterial.new()
var mist: Array[ShaderMaterial] = []
var heaven := ShaderMaterial.new()
var veils: Array[ShaderMaterial] = [] ## The mist between the walls, which is only there from the river.
var crowd := ShaderMaterial.new()

var _data: Dictionary
var _near: Node3D
var _far: Node3D
var _middle: Node3D # On the river itself.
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
	_middle = pivot(Vector3.ZERO)
	_grow_crowns()
	_build_jetties()
	_cut_words()
	_hang_doors()
	await FloorManager.breathe(self)
	crowd.shader = CROWD
	FinaleFigures.carve(crowd)
	crowd.set_shader_parameter(&"dust", Color(0.5, 0.5, 0.45, 0.1))
	_stand(_data.waiting, crowd, _near)
	_stand(_data.running, crowd, _near)
	_raise_banner()
	var pale := crowd.duplicate() as ShaderMaterial
	pale.set_shader_parameter(&"color", Color("#59645a"))
	pale.set_shader_parameter(&"rim", 0.7)
	_stand(_data.ghosts, pale, _far)
	_stand_in_river()
	_drop_leaves()
	await FloorManager.breathe(self)
	_pour_water()
	_blow_mist()
	await FloorManager.breathe(self)
	_grow_lawn()
	_plant_cypresses()
	await FloorManager.breathe(self)
	_grow_ivy()
	heaven.shader = HEAVEN
	var sky := part(_dome(), Vector3(0, 0, 100))
	sky.material_override = heaven
	sky.custom_aabb = AABB(Vector3(-900, -900, -900), Vector3(1800, 1800, 1800)) # It is wherever the camera looks.
	sky.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sky.sorting_offset = -100.0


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
	_middle.visible = near and far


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
	paint.set_shader_parameter(&"bark", load(FinaleGround.TEXTURES % ["museum_bark", "color"]))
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
		var stone := FinaleFigures.stone(Color("#4a4e48") if far else Color("#383d39"), 0.6, 0.0, 0.2)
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


func _stand(rows: Array, material: Material, under: Node3D) -> void:
	var kinds: Dictionary[String, Array] = {}
	for row: Array in rows:
		(kinds.get_or_add(String(row[0]), []) as Array).append(row)
	for kind: String in kinds:
		var places: Array[Transform3D] = []
		var light: Array[Color] = []
		for row: Array in kinds[kind]:
			places.append(_place(row))
			light.append(Color(row[6], row[7], row[8], row[9]))
		_scatter(FinaleFigures.mesh(kind), places, material, under, 0.0, light)


func _place(row: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(row[4])).scaled(Vector3.ONE * float(row[5])), Vector3(row[1], row[2], row[3]))


## Some have waded in after the boat, and stand there, all turned to the light.
func _stand_in_river() -> void:
	var dark := crowd.duplicate() as ShaderMaterial
	dark.set_shader_parameter(&"color", Color("#474c46"))
	dark.set_shader_parameter(&"rim", 1.6)
	var kinds: Dictionary[String, Array] = {}
	for row: Array in _data.river:
		(kinds.get_or_add(String(row[0]), []) as Array).append(row)
	for kind: String in kinds:
		var places: Array[Transform3D] = []
		var light: Array[Color] = []
		for row: Array in kinds[kind]:
			places.append(_place(row))
			light.append(Color(1.0, 0.7, 0.7, 0.8))
		_scatter(FinaleFigures.mesh(kind), places, dark, _middle, 0.0, light)


func _drop_leaves() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.13, 0.07)
	sheet.orientation = PlaneMesh.FACE_Y
	sheet.subdivide_width = 3
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = sheet
	many.instance_count = 260
	for i: int in many.instance_count:
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * dice.randf_range(0.7, 1.5)), Vector3(dice.randfn(2.7, 5.0), float(_data.water), dice.randf_range(67.0, 87.0))))
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	var leaves := MultiMeshInstance3D.new()
	leaves.multimesh = many
	leaves.custom_aabb = AABB(Vector3(-20, -5, 62), Vector3(45, 16, 30))
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := ShaderMaterial.new()
	paint.shader = LEAF
	leaves.material_override = paint
	_middle.add_child(leaves)


## The patches of those who wait on the near shore, and of the crowns in the wood.
func crowds() -> Array[Node]:
	return _near.find_children("*", "MultiMeshInstance3D", false, false)


## The patches of those before the castle.
func ghosts() -> Array[Node]:
	return _far.find_children("*", "MultiMeshInstance3D", false, false).filter(func(patch: Node3D) -> bool: return patch.position.z < 145.0)


## "Whirling round, ran on so rapidly": the one in front has the pole in both hands.
func _raise_banner() -> void:
	var at := Vector3(_data.train[0], _data.train[1], _data.train[2])
	var skin := crowd.duplicate() as ShaderMaterial
	var bearer := pivot(at, _near)
	bearer.rotation.y = PI / 2.0 + 0.12
	_scatter(FinaleFigures.mesh("b10_bearer"), [Transform3D.IDENTITY], skin, bearer, 0.0, [Color(0.0, 1.0, 1.0, 0.9)])
	var pole := pivot(Vector3(0.02, 1.05, 0.74), bearer)
	pole.rotation = Vector3(0.2, 0, 0.05)
	var shaft := part(Blocks.cylinder_mesh(Vector3(0.06, 6.6, 0.06), "wood"), Vector3(0, 2.0, 0), pole)
	var wood := FinaleFigures.stone(Color("#4a463d"), 0.8)
	wood.set_shader_parameter(&"seen", BEHIND_THE_GATE)
	shaft.material_override = wood
	var cloth := PlaneMesh.new()
	cloth.size = Vector2(5.2, 2.3)
	cloth.orientation = PlaneMesh.FACE_Z
	cloth.subdivide_width = 56
	cloth.subdivide_depth = 14
	var tool := SurfaceTool.new() # Hung from its edge.
	tool.append_from(Shapes.loose(cloth), 0, Transform3D(Basis.IDENTITY, Vector3(2.6, 0, 0)))
	var flag := part(tool.commit(), Vector3(0, 4.05, 0), pole)
	flag.rotation.y = PI / 2.0 # It streams back over those who follow.
	flag.custom_aabb = AABB(Vector3(-1, -4, -3), Vector3(8, 7, 6))
	var paint := ShaderMaterial.new()
	paint.shader = BANNER
	paint.set_shader_parameter(&"color", Color("#5d5c50"))
	flag.material_override = paint


func _pour_water() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(150, 84)
	river.shader = WATER
	var water := part(sheet, Vector3(0, _data.water, 92))
	water.material_override = river
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var wet := ShaderMaterial.new()
	wet.shader = FinaleGround.ROCK
	for id: String in ["color", "normal"]:
		wet.set_shader_parameter("rock_" + id, load(FinaleGround.TEXTURES % ["moby_rock", id]))
	wet.set_shader_parameter(&"second_color", load(FinaleGround.TEXTURES % ["moby_rock", "color"]))
	wet.set_shader_parameter(&"tint", Color("#8f9f9c"))
	wet.set_shader_parameter(&"meters", 2.6)
	wet.set_shader_parameter(&"depth", 1.6)
	wet.set_shader_parameter(&"shine", 0.4)
	wet.set_shader_parameter(&"seen", Vector2(0.22, 1.0))
	for at: Vector4 in STACKS:
		var rock := pivot(Vector3(at.x, _data.water, at.y))
		rock.rotation.y = at.z
		rock.scale = Vector3.ONE * at.w
		carved("b10_stack", wet, rock)
		rock.reparent(_middle)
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


## Low banks on the river, one behind another, and thin veils between the walls of the castle.
func _blow_mist() -> void:
	for i: int in 13:
		var veil := i >= 7
		var sheet := QuadMesh.new()
		sheet.size = Vector2(76, 6.0) if veil else Vector2(110, 3.4 + i % 3 * 1.1)
		var paint := ShaderMaterial.new()
		paint.shader = MIST
		paint.set_shader_parameter(&"seed", i * 7.7)
		paint.set_shader_parameter(&"thick", 0.5)
		paint.set_shader_parameter(&"wide", 6.0 if veil else 9.0)
		paint.render_priority = 13 - i
		var bank: MeshInstance3D
		if veil:
			veils.append(paint)
			var behind := float((_data.walls as Array)[i - 7]) + 2.9
			bank = part(sheet, Vector3(0, 3.0 + (i - 7) * 2.4, behind), _far)
		else:
			mist.append(paint)
			bank = part(sheet, Vector3(0, float(_data.water) + sheet.size.y * 0.5 - 0.1, 71.0 + i * 8.0))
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


## Black cypresses, and the mist that lies between them where the way goes on.
func _plant_cypresses() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = CYPRESS
	var places: Array[Transform3D] = []
	for i: int in (_data.cypresses as Array).size():
		var row: Array = _data.cypresses[i]
		var high := float(row[3])
		var wide := 0.75 + 0.35 * fposmod(i * 0.618, 1.0) + high * 0.035
		places.append(Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3(wide, high, wide)), Vector3(row[0], float(row[1]) - 0.1, row[2])))
		var trunk := CollisionShape3D.new()
		var round_ := CylinderShape3D.new()
		round_.radius = 0.45
		round_.height = 3.0
		trunk.shape = round_
		trunk.position = Vector3(row[0], float(row[1]) + 1.4, row[2])
		add_child(trunk)
	_scatter(_cypress(7000, 0.5), places, paint, _far, FINE)
	_scatter(_cypress(1500, 1.0), places, paint, _far, 170.0, [], FINE)
	for i: int in 3:
		var sheet := QuadMesh.new()
		sheet.size = Vector2(46, 2.6 + i * 0.5)
		var fog := ShaderMaterial.new()
		fog.shader = MIST
		fog.set_shader_parameter(&"seed", 31.0 + i * 5.3)
		fog.set_shader_parameter(&"thick", 0.42)
		fog.set_shader_parameter(&"wide", 5.0)
		fog.set_shader_parameter(&"color", Color("#a9c7a6"))
		fog.set_shader_parameter(&"bright", 0.42)
		fog.render_priority = i
		var bank := part(sheet, Vector3(6, sheet.size.y * 0.5 - 0.2, [235.5, 231.0, 181.0][i]), _far)
		bank.material_override = fog
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## One meter high and about one wide: a dark core, and sprays of leaf that lie along it.
func _cypress(sprays: int, size: float) -> Mesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 12
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in sprays:
		var up := pow(dice.randf(), 1.25)
		var turn := dice.randf() * TAU
		# A flame that swells low down, in a few long tongues.
		var tongue := 0.80 + 0.13 * sin(turn * 3.0 + up * 7.0) + 0.09 * sin(turn * 5.0 - up * 13.0)
		var wide := 0.62 * pow(maxf(sin(PI * pow(up * 0.93 + 0.045, 0.62)), 0.0), 0.8) * tongue
		var deep := dice.randf()
		var out_ := Vector3(cos(turn), 0, sin(turn))
		var from := out_ * wide * (1.0 - 0.45 * deep * deep) + Vector3.UP * (0.03 + up * 0.93)
		var side := out_.cross(Vector3.UP).rotated(out_, dice.randf_range(-0.5, 0.5)) * dice.randf_range(0.07, 0.13) * size
		var to := from + Vector3.UP * dice.randf_range(0.04, 0.085) * lerpf(1.0, size, 0.6) + out_ * dice.randf_range(-0.01, 0.09) + side * dice.randf_range(-0.6, 0.6)
		var facing := (out_ + Vector3.UP * dice.randf_range(-0.1, 0.5) + side * dice.randf_range(-3, 3)).normalized()
		var open := (1.0 - 0.75 * deep) * clampf((tongue - 0.58) * 2.6, 0.25, 1.0)
		for corner: Vector3 in [from - side, from + side, to]:
			tool.set_color(Color(open * (1.0 if corner == to else 0.55), 0, 0))
			tool.set_normal(facing)
			tool.add_vertex(corner)
	return tool.commit()


## Ivy on the walls. tools/finale/land/b10.py lets it climb.
func _grow_ivy() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = CYPRESS
	paint.set_shader_parameter(&"color", Color("#36452d"))
	paint.set_shader_parameter(&"sways", 0.0)
	var places: Array[Transform3D] = []
	var rows: Array = Building.read_json("res://data/finale/b10_ivy.json").leaves
	for i: int in rows.size():
		var row: Array = rows[i]
		var out_ := Vector3(row[3], row[4], row[5]).normalized()
		var side := Vector3.UP.cross(out_).normalized() if absf(out_.y) < 0.95 else Vector3.RIGHT
		var size := float(row[6])
		var facing := Basis(side, out_.cross(side), out_).rotated(out_, sin(i * 12.9) * 0.9).scaled(Vector3.ONE * size)
		places.append(Transform3D(facing, Vector3(row[0], row[1], row[2])))
	_scatter(_ivy_leaves(), places, paint, _far, 60.0)


## Four leaves of five points, a little apart. They face +Z.
func _ivy_leaves() -> Mesh:
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 4:
		var turned := Basis.from_euler(Vector3(dice.randf_range(-0.8, 0.2), dice.randf_range(-0.6, 0.6), dice.randf_range(-0.9, 0.9)))
		var middle := Vector3(cos(i * 1.6 + 0.4) * 0.085, sin(i * 1.6 + 0.4) * 0.085, 0.03 + 0.02 * i)
		var open := dice.randf_range(0.45, 1.0)
		for point: int in 5: # The longest hangs down.
			var way := -PI * 0.5 + (point - 2) * 0.95
			var long := 0.095 - 0.017 * absi(point - 2)
			var tip := Vector3(cos(way), sin(way), 0) * long
			var across := Vector3(-sin(way), cos(way), 0) * 0.03
			for corner: Vector3 in [tip * 0.35 - across - tip * 0.3, tip * 0.35 + across - tip * 0.3, tip]:
				tool.set_color(Color(open * (1.0 if corner == tip else 0.5), 0, 0))
				tool.set_normal(turned.z)
				tool.add_vertex(middle + turned * corner)
	return tool.commit()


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
	dome.radius = 1.0
	dome.height = 2.0
	dome.radial_segments = 32
	dome.rings = 16
	return dome


func _scatter(mesh: Mesh, places: Array[Transform3D], material: Material, under: Node3D, until: float, light: Array[Color] = [], from := 0.0) -> void:
	var patches: Dictionary[Vector2i, Array] = {}
	for i: int in places.size():
		var at := places[i].origin
		(patches.get_or_add(Vector2i((Vector2(at.x, at.z) / PATCH).floor()), []) as Array).append(i)
	for patch: Vector2i in patches:
		var some: Array = patches[patch]
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = not light.is_empty()
		many.mesh = mesh
		many.instance_count = some.size()
		# Around the middle of the patch, or its distance can't be told.
		var middle := Vector3((patch.x + 0.5) * PATCH, 0, (patch.y + 0.5) * PATCH)
		for i: int in some.size():
			var place := places[some[i]]
			place.origin -= middle
			many.set_instance_transform(i, place)
			if many.use_custom_data:
				many.set_instance_custom_data(i, light[some[i]])
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.position = middle
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if until > 0.0:
			node.visibility_range_begin = from
			node.visibility_range_end = until
			node.visibility_range_end_margin = 0.0 if until == FINE else 6.0
			node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		under.add_child(node)
