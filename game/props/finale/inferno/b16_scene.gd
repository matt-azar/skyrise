class_name B16Scene
extends Prop
## Everything on B16 that has no part in the act: the fire that falls, the river and the brook,
## the wood, the beasts, the people, the smoke above and the lights far below.
##
## Crowds have a finer and a plainer model. Those near the player get the finer one.

const FOLDER := "res://game/props/finale/inferno/b16_%s.gdshader"
const STONE := preload("res://game/props/finale/inferno/b16_stone.gdshader")
const MIST := preload("res://game/props/finale/inferno/b16_mist.gdshader")
const NEAR := 15.0 ## Within this, the finer model.
const AGAIN := 0.25 # Seconds between two looks at who is near.
const RINGS_AT := Vector3(0, -236, -108)
const FLAKES := 3
const LIP := -61.75 # Where the brook goes over the edge.
const CELL := 5.0 # As in b16_fire.gdshaderinc.
## Kinds: color, second color, roughness, bark, grain.
const LOOKS := {
	"tree": [Color("#4d443d"), Color("#4d443d"), 0.9, 1.0, 0.55], "harpy": [Color("#8a7566"), Color("#3d312a"), 0.85, 0.35, 0.35], "centaur": [Color("#6b5a4e"), Color("#2a211d"), 0.7, 0.0, 0.25],
	"minotaur": [Color("#54382c"), Color("#32261f"), 0.75, 0.0, 0.3], "boil": [Color("#86695c"), Color.BLACK, 0.6, 0.0, 0.25], "guide": [Color("#544b45"), Color.BLACK, 0.8, 0.0, 0.2], "": [Color("#8f8074"), Color.BLACK, 0.75, 0.0, 0.25]}


class Crowd:
	var near: MultiMeshInstance3D
	var far: MultiMeshInstance3D # Or null, for those that have only one model.
	var places: Array[Transform3D] = []
	var lit: Array[Color] = []
	var was: Array[bool] = []


var _crowds: Array[Crowd] = []
var _paints: Array[ShaderMaterial] = []
var _heights: ImageTexture
var _rect: Vector4
var _since := 1.0
var _vault := ShaderMaterial.new()
var _rings := ShaderMaterial.new()
var _mist: Array[ShaderMaterial] = []
var _harpies: Array[Node3D] = []
var _brunetto: Node3D
var _ground: Image


static func of(node: Node) -> B16Scene:
	return node.get_tree().get_first_node_in_group(&"b16_scene") as B16Scene


func _ready() -> void:
	add_to_group(&"b16_scene")
	var data := B16Plan.data()
	_read_ground(data.ground)
	var ground := FinaleGround.of(self)
	for model: String in ["b16_deep", "b16_shelf"]:
		ground.material_of(model).set_shader_parameter(&"beds", 1.0)
		ground.material_of(model).set_shader_parameter(&"foot", 0.76)
	for model: String in ["b16_west", "b16_east", "b16_far"]:
		ground.material_of(model).set_shader_parameter(&"beds", 0.9)
	for model: String in ["b16", "b16_west", "b16_east", "b16_far", "b16_deep", "b16_shelf"]:
		fire(ground.material_of(model))
	await FloorManager.breathe(self)
	_people(data.crowds)
	await FloorManager.breathe(self)
	_pour()
	_fall_flakes()
	_smoke()
	var crackle := loop("loop_b16_fire", Vector3(-6, 2, -40), -13.0, 70.0)
	crackle.play()
	var river := loop("loop_b16_river", Vector3(-3, 0, 19), -6.0, 42.0)
	river.play()
	var sighs := loop("loop_b10_sighs", Vector3(-3, 3, 0), -13.0, 26.0)
	sighs.pitch_scale = 0.86
	sighs.play()


## Gives a material what it needs to know of the falling fire.
func fire(material: ShaderMaterial) -> ShaderMaterial:
	material.set_shader_parameter(&"high", _heights)
	material.set_shader_parameter(&"high_rect", _rect)
	material.set_shader_parameter(&"base", global_position.y)
	return material


## A material for something carved. `kind` is one of LOOKS.
func stone(kind: String, two := false) -> ShaderMaterial:
	var look: Array = LOOKS[kind] if LOOKS.has(kind) else LOOKS[""]
	var material := fire(ShaderMaterial.new())
	material.shader = STONE
	material.set_shader_parameter(&"color", look[0])
	material.set_shader_parameter(&"second", look[1])
	material.set_shader_parameter(&"roughness", look[2])
	material.set_shader_parameter(&"bark", look[3])
	material.set_shader_parameter(&"grainy", look[4])
	material.set_shader_parameter(&"two", 1.0 if two else 0.0)
	if kind != "tree": # Blistered, with ash on whatever is level.
		FinaleFigures.carve(material, {&"carved": 1.0, &"marks": 0.8, &"pits": 1.0, &"wear": 0.8, &"grime": 0.85, &"dust": Color(0.4, 0.36, 0.33, 0.45)})
	if kind == "boil":
		material.set_shader_parameter(&"dust", Color(0.2, 0.03, 0.02, 0.5))
	return material


## How far down the eye is changes the air: see B16Ledge.
func air(haze: Color, bright: float, deep: float, rings: float) -> void:
	_vault.set_shader_parameter(&"haze", haze)
	_vault.set_shader_parameter(&"haze_bright", bright)
	_vault.set_shader_parameter(&"deep", deep)
	_rings.set_shader_parameter(&"strength", rings)
	for paint: ShaderMaterial in _mist:
		paint.set_shader_parameter(&"color", haze)
		paint.set_shader_parameter(&"bright", bright * 1.3)


func _process(delta: float) -> void:
	_since += delta
	if _since < AGAIN:
		return
	_since = 0.0
	var eye := to_local(get_viewport().get_camera_3d().global_position)
	for crowd: Crowd in _crowds:
		if crowd.far != null:
			_sort(crowd, eye)
	# The harpies look at whoever comes, but nobody sees them turn.
	var camera := get_viewport().get_camera_3d()
	for harpy: Node3D in _harpies:
		var to := eye - harpy.position
		if to.length() < 26.0 and not camera.is_position_in_frustum(harpy.global_position):
			harpy.rotation.y = atan2(to.x, to.z)
	_walk_beside(eye, camera)


func _sort(crowd: Crowd, eye: Vector3) -> void:
	var changed := false
	for i: int in crowd.places.size():
		var is_near := crowd.places[i].origin.distance_squared_to(eye) < NEAR * NEAR
		if is_near != crowd.was[i]:
			crowd.was[i] = is_near
			changed = true
	if not changed:
		return
	var close := 0
	var plain := 0
	for i: int in crowd.places.size():
		var many := crowd.near.multimesh if crowd.was[i] else crowd.far.multimesh
		var at := close if crowd.was[i] else plain
		many.set_instance_transform(at, crowd.places[i])
		many.set_instance_custom_data(at, crowd.lit[i])
		if crowd.was[i]:
			close += 1
		else:
			plain += 1
	crowd.near.multimesh.visible_instance_count = close
	crowd.far.multimesh.visible_instance_count = plain
	crowd.near.visible = close > 0
	crowd.far.visible = plain > 0


func _read_ground(from: Dictionary) -> void:
	var raw := Marshalls.base64_to_raw(String(from.heights))
	var floats := PackedFloat32Array()
	floats.resize(raw.size() / 2)
	for i: int in floats.size():
		floats[i] = raw.decode_u16(i * 2) / 6000.0 - 4.0
	_ground = Image.create_from_data(int(from.size[0]), int(from.size[1]), false, Image.FORMAT_RF, floats.to_byte_array())
	_heights = ImageTexture.create_from_image(_ground)
	_rect = Vector4(from.from[0], from.from[1], from.size[0], from.size[1])


func _people(crowds: Dictionary) -> void:
	for kind: String in crowds:
		var family := kind.get_slice("_", 0)
		var beast := family in ["tree", "centaur", "minotaur", "harpy"]
		var fine: Mesh = B16Plan.model(kind) if beast else FinaleFigures.mesh("b16_" + kind)
		var plain: Mesh = null
		if family in ["tree", "centaur"]:
			plain = B16Plan.model(kind + "_far")
		elif family in ["boil", "lie", "sit", "run"]:
			plain = FinaleFigures.mesh("b16_%s_far" % kind)
		var paint := stone(family, beast and family != "tree")
		if family in ["lie", "sit", "run", "wheel", "capaneus", "usurer", "brunetto"]:
			paint.set_shader_parameter(&"burnt", 1.0)
		if family == "harpy":
			for row: Array in crowds[kind]:
				_harpies.append(_alone(row, fine, paint))
			continue
		if family == "brunetto":
			_brunetto = _alone(crowds[kind][0], fine, paint)
			_solid(family, [0, 0, 0, 0, 1], _brunetto)
			continue
		# By patches of the ring, so that those behind the player aren't drawn.
		var patches: Dictionary[int, Crowd] = {}
		for row: Array in crowds[kind]:
			var patch := 0 if plain == null else floori((float(row[0]) + 90.0) / 30.0) + (10 if float(row[2]) < -70.0 else 0)
			if not patches.has(patch):
				patches[patch] = Crowd.new()
			patches[patch].places.append(Transform3D(Basis(Vector3.UP, deg_to_rad(row[3])).scaled(Vector3.ONE * float(row[4])), Vector3(row[0], row[1], row[2])))
			patches[patch].lit.append(Color(row[5], row[6], 0, 0))
			_solid(family, row)
		for patch: int in patches:
			var crowd := patches[patch]
			crowd.near = _many(fine, crowd, paint)
			if plain != null:
				crowd.was.resize(crowd.places.size())
				crowd.was.fill(true) # So that the first look sorts them all.
				crowd.far = _many(plain, crowd, paint)
				crowd.far.multimesh.visible_instance_count = 0
			_crowds.append(crowd)


func _many(mesh: Mesh, crowd: Crowd, paint: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = crowd.places.size()
	var box := AABB(crowd.places[0].origin, Vector3.ZERO)
	for i: int in crowd.places.size():
		many.set_instance_transform(i, crowd.places[i])
		many.set_instance_custom_data(i, crowd.lit[i])
		box = box.merge(crowd.places[i] * mesh.get_aabb())
	many.custom_aabb = box
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## One that turns or goes somewhere.
func _alone(row: Array, mesh: Mesh, paint: ShaderMaterial) -> Node3D:
	var one := Crowd.new()
	one.places = [Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * float(row[4])), Vector3.ZERO)]
	one.lit = [Color(row[5], row[6], 0, 0)]
	var node := _many(mesh, one, paint)
	node.position = Vector3(row[0], row[1], row[2])
	node.rotation.y = deg_to_rad(row[3])
	return node


## "I will go at thy skirts": he keeps beside whoever walks on the dike, below it, while nobody looks.
func _walk_beside(eye: Vector3, camera: Camera3D) -> void:
	if _brunetto == null or eye.z > -23.0 or eye.z < -56.0 or absf(eye.z - _brunetto.position.z) < 3.5:
		return
	var z := clampf(eye.z - 0.8, -50.0, -25.0)
	if absf(z + 36.0) < 3.6: # There the dike has a way down.
		z = -32.4 if eye.z > -36.0 else -39.6
	var x := B16Plan.bend(z) - 1.5
	var to := Vector3(x, height_at(x, z), z)
	for at: Vector3 in [_brunetto.position, to] as Array[Vector3]:
		if camera.is_position_in_frustum(to_global(at + Vector3.UP * 1.6)) or camera.is_position_in_frustum(to_global(at + Vector3.UP * 0.3)):
			return
	_brunetto.position = to


## How high the ground is, as the flakes know it.
func height_at(x: float, z: float) -> float:
	var at := Vector2i(roundi(x - _rect.x), roundi(z - _rect.y)).clamp(Vector2i.ZERO, _ground.get_size() - Vector2i.ONE)
	return _ground.get_pixelv(at).r


func _solid(family: String, row: Array, parent: Node3D = null) -> void:
	if family == "boil" and absf(float(row[0])) > 14.0:
		return
	var size: Vector2 = {"tree": Vector2(0.36, 3.0), "centaur": Vector2(0.55, 2.2), "minotaur": Vector2(0.75, 2.4), "lie": Vector2(0.4, 0.5), "sit": Vector2(0.38, 0.9), "boil": Vector2(0.28, 1.8)}.get(family, Vector2(0.3, 1.6))
	var turned := Basis(Vector3.UP, deg_to_rad(row[3]))
	for along: float in ({"centaur": [-1.1, 0.1]} as Dictionary).get(family, [0.0]):
		var solid := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = size.x * float(row[4])
		shape.height = size.y * float(row[4])
		solid.shape = shape
		solid.position = Vector3(row[0], float(row[1]) + shape.height / 2.0, row[2]) + turned * Vector3(0, 0, along)
		if parent != null: # It moves with this.
			var body := AnimatableBody3D.new()
			body.sync_to_physics = false
			parent.add_child(body)
			body.add_child(solid)
			continue
		add_child(solid)


func _shader(name_: String) -> ShaderMaterial:
	var material := fire(ShaderMaterial.new())
	material.shader = load(FOLDER % name_) as Shader
	return material


func _show(mesh: Mesh, material: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var node := part(mesh, at)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _pour() -> void:
	# The river, a part of a ring, and the brook from it to the edge.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 60
	for i: int in steps:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
			var a := deg_to_rad(lerpf(-34.0, 34.0, (i + corner.x) / float(steps)))
			var r := 116.5 + 21.0 * corner.y
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(r, a * 127.0))
			tool.add_vertex(Vector3(sin(a) * r, B16Plan.WATER, B16Plan.MIDDLE.z + cos(a) * r))
	_show(tool.commit(), _shader("river"))
	tool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	steps = 82
	for i: int in steps:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
			var side := corner.y * 2.0 - 1.0
			var z := maxf(11.5 - (i + corner.x), LIP)
			var half := lerpf(1.75, 1.5, smoothstep(58.0, -LIP, -z))
			# Past the lip it bends down behind the fall, and gets narrower until that hides it.
			var over := maxf((i + corner.x - 74.0) / (steps - 74.0), 0.0)
			var down := 2.2 * pow(over, 1.6)
			tool.set_normal(Vector3.UP)
			tool.set_uv(Vector2(side * 1.6, -z + down * 1.1))
			tool.add_vertex(Vector3(B16Plan.bend(z) + B16Plan.BROOK + side * lerpf(half, 0.8, over), B16Plan.WATER - 0.01 - down, z - _forward(down, 0) + 0.06 * minf(over * 4.0, 1.0)))
	var brook := _shader("river")
	brook.set_shader_parameter(&"brook", 1.0)
	_show(tool.commit(), brook)
	for sheet: int in 3:
		var fall := _shader("fall")
		fall.set_shader_parameter(&"seed", sheet * 3.7)
		fall.set_shader_parameter(&"thin", 0.0 if sheet == 0 else 0.85)
		fall.render_priority = sheet
		_show(_fall_mesh(sheet), fall)
	loop("loop_b16_fall", Vector3(4.1, -8, -64), -4.0, 60.0).play()
	loop("loop_b16_fall", Vector3(4.1, -110, -68), -2.0, 80.0).play()


## How far from the lip the fall is when it has dropped so far.
static func _forward(down: float, sheet: int) -> float:
	return 1.15 * sqrt(down) * (0.42 + 0.10 * sheet) + sheet * 0.18 * smoothstep(0.0, 4.0, down)


## A curved sheet that leaves the edge and drops. UV.y is meters down.
func _fall_mesh(sheet: int) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := 40
	var across := 6
	for i: int in rows:
		for j: int in across:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var t := pow((i + corner.y) / float(rows), 1.8)
				var down := t * 150.0
				var side := (j + corner.x) / float(across) * 2.0 - 1.0
				var wide := lerpf(1.5, 2.9, smoothstep(0.0, 60.0, down)) * (1.0 + 0.28 * sheet)
				var bow := (1.0 - side * side) * 0.55 * smoothstep(0.0, 5.0, down)
				tool.set_uv(Vector2((side + 1.0) / 2.0, down))
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(Vector3(B16Plan.BROOK + side * wide + 2.6 * smoothstep(20.0, 110.0, down), B16Plan.WATER - down, LIP - _forward(down, sheet) - bow))
	return tool.commit()


func _fall_flakes() -> void:
	var places: Array[Color] = []
	for x: int in range(-14, 14):
		for y: int in range(-33, -1):
			var middle := Vector2(x + 0.5, y + 0.5) * CELL
			var inside := pow(middle.x / 66.0, 2.0) + pow((middle.y + 46.0) / 114.0, 2.0) < 1.0
			if inside and middle.distance_to(Vector2(0, -108)) < 101.0:
				for k: int in FLAKES:
					places.append(Color(x, y, k, 0))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	many.mesh = quad
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, Transform3D.IDENTITY)
		many.set_instance_custom_data(i, places[i])
	many.custom_aabb = AABB(Vector3(-70, -40, -170), Vector3(140, 70, 180))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _shader("flake")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _smoke() -> void:
	var ball := SphereMesh.new()
	ball.radius = 420.0
	ball.height = 840.0
	ball.radial_segments = 32
	ball.rings = 16
	_vault.shader = load(FOLDER % "vault") as Shader
	_show(ball, _vault, Vector3(0, 0, -60)).sorting_offset = -200.0
	_rings.shader = load(FOLDER % "rings") as Shader
	_show(B16Plan.model("rings"), _rings, RINGS_AT)
	# What parts one ring from the next: steam from the river, dust in the light over the sand, and what comes up out of the abyss.
	for row: Array in [[Vector3(0, 1.6, 7.0), Vector2(116, 7.5), Color(0.60, 0.10, 0.035), 0.42, 0.42], [Vector3(0, 2.6, -9.5), Vector2(124, 11), Color(1.0, 0.50, 0.21), 0.42, 0.50], [Vector3(0, 9.0, -70), Vector2(136, 34), Color(1.0, 0.42, 0.13), 0.50, 0.40]]:
		var sheet := QuadMesh.new()
		sheet.size = row[1]
		var dust := ShaderMaterial.new()
		dust.shader = MIST
		dust.set_shader_parameter(&"color", row[2])
		dust.set_shader_parameter(&"bright", row[3])
		dust.set_shader_parameter(&"thick", row[4])
		dust.set_shader_parameter(&"seed", float(row[0].z))
		_show(sheet, dust, row[0])
	# The wall round the way down is lit along its face, so that its columns stand out.
	for x: float in [-11.0, 11.0]:
		var glow := OmniLight3D.new()
		glow.position = Vector3(B16Plan.SHELF_X + x, B16Plan.SHELF + 2.2, B16Plan.GATE_Z - 6.5)
		glow.light_color = Color("#ff6a2c")
		glow.light_energy = 7.0
		glow.omni_range = 22.0
		glow.omni_attenuation = 0.8
		glow.light_specular = 0.2
		add_child(glow)
	# So that he can be seen who sits by the way down.
	var beside := OmniLight3D.new()
	beside.position = Vector3(1.2, 19.6, 55.6)
	beside.light_color = Color("#ff8a4a")
	beside.light_energy = 2.6
	beside.omni_range = 7.5
	beside.light_specular = 0.3
	add_child(beside)
	# Over the far sand, and where the water comes down.
	for row: Array in [[Vector3(-34, 1.5, -58), Vector2(60, 9), 0.4, 0.35], [Vector3(36, 1.5, -66), Vector2(60, 9), -0.4, 0.35], [Vector3(0, 0, -150), Vector2(110, 16), 0.0, 0.5], [Vector3(7, -96, -74), Vector2(26, 60), 0.0, 0.3]]:
		var quad := QuadMesh.new()
		quad.size = row[1]
		var paint := ShaderMaterial.new()
		paint.shader = MIST
		paint.set_shader_parameter(&"thick", row[3])
		paint.set_shader_parameter(&"seed", float(row[0].x))
		_show(quad, paint, row[0]).rotation.y = row[2]
		_mist.append(paint)
