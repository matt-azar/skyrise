class_name B13Hall
extends Prop
## The hall of the hoarders and the wasters: Fortune's wheel and the light that falls past it,
## the crowd with its weights, and the loose coins. tools/finale/land/b13.py says where
## everybody stands, and how much light reaches them there.

const STONE := preload("res://game/props/finale/inferno/b13_stone.gdshader")
const CHEST := preload("res://game/props/finale/inferno/b13_chest.gdshader")
const SHAFTS := preload("res://game/props/finale/inferno/b13_shafts.gdshader")
const OPENING := preload("res://game/props/finale/inferno/b13_opening.gdshader")
const THINGS := "res://art/models/finale_rock/b13_things.glb"
const PLACES := "res://data/finale/b13.json"
const ROCK := "res://art/textures/basement_rock/%s.jpg"
const BOARDS := "res://art/textures/moby_timber/%s.jpg"
const CENTER := Vector3(0, 18, 0)
const LIGHT := Vector3(0, 44, -16) # As in the land.
const ROUND := 210.0 ## Seconds for the wheel to go round once.
const FIGURE := 2.1 # The kings are larger than life.
const RIM := 10.95
const SECTORS := 14

static var _things: Dictionary[String, ArrayMesh] = {}

## How fast the wheel turns, from 0 to 1.
var going := 1.0
var turn := -0.35
var places: Dictionary = {}

var _wheel: Node3D
var _lit: Array[ShaderMaterial] = []


static func of(node: Node) -> B13Hall:
	return node.get_tree().get_first_node_in_group(&"b13_hall") as B13Hall


## A mesh from tools/finale/b13_things.py.
static func thing(name: String) -> ArrayMesh:
	if _things.is_empty():
		var scene := (load(THINGS) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_things[String(node.name)] = (node as MeshInstance3D).mesh as ArrayMesh
		scene.free()
	return _things[name]


func _ready() -> void:
	add_to_group(&"b13_hall")
	places = Building.read_json(PLACES)
	var ground := FinaleGround.of(self)
	for model: String in ["b13", "b13_high"]:
		_follow(ground.material_of(model))
	_hang_wheel()
	_add_light()
	_add_crowd()
	_add_coins()
	_add_steps()
	_turn_to(turn)
	loop("loop_b13_hall", Vector3(0, 9, 0), -7.0, 70.0).play()


func _process(delta: float) -> void:
	_turn_to(turn + TAU / ROUND * going * delta)


## Stone that the wheel's shadow falls on. `rock` is how rough it is, `gilt` how much gold leaf it kept.
func stone(color: Color, rock := 0.0, gilt := 0.2, metal := 0.0, lit := Vector2(1, 0)) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = STONE
	material.set_shader_parameter(&"rock_color", load(ROCK % "color"))
	material.set_shader_parameter(&"rock_normal", load(ROCK % "normal"))
	material.set_shader_parameter(&"coin_color", load("res://art/textures/finale_coins/color.jpg"))
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"rock", rock)
	material.set_shader_parameter(&"gilt", gilt)
	material.set_shader_parameter(&"metal", metal)
	material.set_shader_parameter(&"seen", lit)
	_follow(material)
	return material


## For the chests: oak and iron.
func oak(lit := Vector2(1, 0)) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = CHEST
	material.set_shader_parameter(&"board_color", load(BOARDS % "color"))
	material.set_shader_parameter(&"board_normal", load(BOARDS % "normal"))
	material.set_shader_parameter(&"seen", lit)
	_follow(material)
	return material


## For people: chiseled, rubbed bright where they are raised, and dusty with gold.
func flesh(color: Color, gilt := 0.2, lit := Vector2(1, 0)) -> ShaderMaterial:
	var material := stone(color, 0.0, gilt, 0.0, lit)
	FinaleFigures.carve(material, {&"carved": 1.0, &"marks": 0.75, &"pits": 0.65, &"wear": 0.7, &"grime": 0.85, &"dust": Color(0.42, 0.33, 0.19, 0.45)})
	return material


## One of the things, standing in the hall.
func put(name: String, material: Material, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	var node := part(thing(name), at, parent)
	node.material_override = material
	return node


## How much light reaches the groove at an angle, in degrees from the south.
func light_on_groove(degrees: float) -> float:
	var row: Array = places.groove
	var at := clampf((degrees + 180.0) / 3.0, 0.0, row.size() - 1.001)
	return lerpf(row[int(at)], row[int(at) + 1], fposmod(at, 1.0))


func _follow(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"wheel_at", to_global(CENTER))
	material.set_shader_parameter(&"wheel_turn", turn)
	if material.shader != SHAFTS:
		material.set_shader_parameter(&"noise", FinaleNoise.block())
	_lit.append(material)


func _turn_to(angle: float) -> void:
	turn = fposmod(angle, TAU)
	_wheel.rotation.z = -turn
	for material: ShaderMaterial in _lit:
		material.set_shader_parameter(&"wheel_turn", turn)


func _hang_wheel() -> void:
	_wheel = pivot(CENTER)
	var gold := stone(Color("#2a221a"), 0.0, 0.62)
	var kings := flesh(Color("#8d7f69"), 0.55)
	kings.set_shader_parameter(&"cut_size", 0.3)
	for material: ShaderMaterial in [gold, kings]:
		material.set_shader_parameter(&"below_wheel", false)
		material.set_shader_parameter(&"rim", 1.5)
		material.set_shader_parameter(&"bounce", 0.35 if material == gold else 1.9)
	put("wheel", gold, Vector3.ZERO, _wheel)
	var who: Array[String] = ["king", "climber", "climber", "hanging", "hanging", "clinging", "climber", "climber"]
	for i: int in who.size():
		var a := i * TAU / 8.0
		var out := Vector3(sin(a), cos(a), 0)
		var ahead := Vector3(cos(a), -sin(a), 0) # The way the rim goes.
		var up := ahead
		var front := -out
		var at := out * (RIM + 0.42 * FIGURE)
		match who[i]:
			"king":
				up = out
				front = Vector3.BACK
				at = out * (RIM + 0.05)
			"hanging":
				up = -out
				front = Vector3.BACK
				at = out * (RIM + 2.06 * FIGURE)
			"clinging":
				up = out
				front = Vector3.FORWARD
				at = out * 5.65 + Vector3(0, 0, 0.42 * FIGURE) # From the inner ring to just below the rim.
		var figure := FinaleFigures.one("b13_" + who[i], kings)
		figure.transform = Transform3D(Basis(up.cross(front), up, front).scaled(Vector3.ONE * FIGURE), at)
		_wheel.add_child(figure)
	# Fortune stands before the hub. The wheel hangs in the shaft by its axle.
	var fortune := FinaleFigures.one("b13_fortune", kings)
	fortune.position = CENTER + Vector3(0, -4.7, 3.5)
	fortune.scale = Vector3.ONE * 5.0
	add_child(fortune)
	var foot := stone(Color("#2a221a"), 0.0, 0.62, 0.0, Vector2(0.12, 0)) # It stands in her shade.
	foot.set_shader_parameter(&"below_wheel", false)
	foot.set_shader_parameter(&"rim", 1.0)
	foot.set_shader_parameter(&"bounce", 0.6)
	put("corbel", foot, CENTER + Vector3(0, -4.68, 3.55)).scale = Vector3(2.15, 0.6, 2.15) # As wide as her cloak, which is only a shell from below.
	put("hanger", gold, CENTER + Vector3(0, 0, -2.6)).scale = Vector3(1, 1.8, 1)
	var bars := put("hanger", gold, CENTER + Vector3(0, -4.9, 2.7))
	bars.scale = Vector3(1, 0.42, 0.7)
	var axle := CylinderMesh.new()
	axle.top_radius = 0.42
	axle.bottom_radius = 0.42
	axle.height = 6.2
	var through := part(axle, CENTER)
	through.rotation.x = PI / 2.0
	through.material_override = gold


func _add_light() -> void:
	var opening := QuadMesh.new()
	opening.size = Vector2(27, 27)
	opening.orientation = PlaneMesh.FACE_Y
	var sky := part(opening, Vector3(0, 43.5, -9))
	var bright := ShaderMaterial.new()
	bright.shader = OPENING
	sky.material_override = bright
	var air := BoxMesh.new()
	air.size = Vector3(58, 44, 58)
	var shafts := part(air, Vector3(0, 21, 0))
	var material := ShaderMaterial.new()
	material.shader = SHAFTS
	for pair: Array in [[&"light", LIGHT], [&"hole", Vector3(0, 33, -12)], [&"low", Vector3(-29, -1, -29)], [&"high", Vector3(29, 43, 29)]]:
		material.set_shader_parameter(pair[0], to_global(pair[1]))
	shafts.material_override = material
	for node: MeshInstance3D in [sky, shafts]:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_follow(material)


func _add_crowd() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 7
	var people := flesh(Color("#857a6b"), 0.0)
	var weights := stone(Color("#6a625a"), 1.0, 0.0)
	var purses := stone(Color("#6b5a42"), 0.35, 0.0)
	var chests := oak()
	for material: ShaderMaterial in [people, weights, purses, chests]:
		material.set_shader_parameter(&"many", true)
	var crowds: Dictionary = places.crowds
	for kind: String in crowds:
		var quarters: Array[Array] = [[], [], [], []]
		for row: Array in crowds[kind]:
			quarters[(1 if row[0] > 0 else 0) + (2 if row[2] > 0 else 0)].append(row)
			_stand_in_the_way(kind, row)
		var person := kind.begins_with("b13")
		for rows: Array in quarters:
			if rows.is_empty():
				continue
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.use_custom_data = true
			many.mesh = FinaleFigures.mesh(kind) if person else thing(kind)
			many.instance_count = rows.size()
			for i: int in rows.size():
				var row: Array = rows[i]
				many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])).scaled(Vector3.ONE * float(row[4])), Vector3(row[0], row[1], row[2])))
				# Clerks kept more of their gold than the rest.
				var gilt := 0.42 if kind in ["b13_clerk", "b13_push_clerk", "b13_keeper"] else 0.12 if person else 0.25
				many.set_instance_custom_data(i, Color(row[5], row[6], dice.randf(), gilt * dice.randf_range(0.6, 1.2)))
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			node.material_override = people if person else purses if kind == "sack" else chests if kind == "chest" else weights
			add_child(node)


func _stand_in_the_way(kind: String, row: Array) -> void:
	var size: float = row[4]
	var at := Vector3(row[0], row[1], row[2])
	var solid := CollisionShape3D.new()
	if kind.begins_with("b13"):
		var bar := CylinderShape3D.new()
		bar.radius = 0.45 if kind == "b13_keeper" else 0.27
		bar.height = 1.7 * size
		solid.shape = bar
		solid.position = at + Vector3.UP * 0.85 * size
	elif kind == "chest":
		var block := BoxShape3D.new()
		block.size = Vector3(1.12, 0.78, 0.68) * size
		solid.shape = block
		solid.position = at + Vector3.UP * 0.39 * size
		solid.rotation.y = deg_to_rad(row[3])
	else:
		var ball := SphereShape3D.new()
		ball.radius = 0.95 * size
		solid.shape = ball
		solid.position = at + Vector3.UP * 0.8 * size
	add_child(solid)


func _add_coins() -> void:
	var material := stone(Color("#5a4426"), 0.0, 0.6, 0.0, Vector2(0.6, 0.3))
	var plain := _plain_coin()
	var sectors: Array[Array] = []
	for i: int in SECTORS:
		sectors.append([])
	for row: Array in places.coins:
		sectors[int(fposmod(atan2(row[0], row[2]), TAU) / TAU * SECTORS) % SECTORS].append(row)
	for rows: Array in sectors:
		# Farther off they are flat.
		for far: bool in [false, true]:
			var many := MultiMesh.new()
			many.transform_format = MultiMesh.TRANSFORM_3D
			many.mesh = plain if far else thing("coin")
			many.instance_count = rows.size()
			for i: int in rows.size():
				var row: Array = rows[i]
				var size := 1.15 + 0.5 * fposmod(row[3] * 7.0, 1.0)
				many.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(row[4], row[3], 0)).scaled(Vector3.ONE * size), Vector3(row[0], row[1] + 0.012 * row[4], row[2])))
			var node := MultiMeshInstance3D.new()
			node.multimesh = many
			node.material_override = material
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_begin = 14.0 if far else 0.0
			node.visibility_range_end = 30.0 if far else 14.0
			add_child(node)


## A coin of ten sides with the outline of the real one.
func _plain_coin() -> ArrayMesh:
	var box := thing("coin").get_aabb()
	var middle := box.get_center()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_color(Color.WHITE)
	for i: int in 10:
		var ring: Array[Vector3] = []
		for k: int in 2:
			var a := (i + k) * TAU / 10.0
			ring.append(Vector3(cos(a), 0, sin(a)) * box.size.x * 0.49)
		var up := Vector3.UP * box.end.y
		var down := Vector3.UP * box.position.y
		for corner: Vector3 in [middle + up - Vector3.UP * middle.y, ring[1] + up, ring[0] + up]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner)
		for corner: Vector3 in [ring[0] + up, ring[1] + up, ring[1] + down, ring[0] + up, ring[1] + down, ring[0] + down]:
			tool.set_normal(((ring[0] + ring[1]) * 0.5).normalized())
			tool.add_vertex(corner)
	return tool.commit()


## The steps from the ledge at the entrance. The land has a ramp under them.
func _add_steps() -> void:
	var material := stone(Color("#191612"), 1.0, 0.1)
	material.set_shader_parameter(&"seen", Vector2(0.9, 0))
	for i: int in 11:
		put("step_" + "abc"[i % 3], material, Vector3(0.05 * sin(i * 2.1), 0.2 * (i + 1) - 0.02, 23.8 + 0.355 * i)).scale.x = 1.32
