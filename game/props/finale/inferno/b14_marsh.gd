class_name B14Marsh
extends Prop
## The Styx of B14: its water, whoever stands in it and under it, trees, reeds, mist, the city of Dis and all the fires.
##
## The water mirrors without a second camera. Everything that stands in it is there twice, the second time
## upside down under `likeness`, and the water's shader shows that through its ripples. So whatever is added here
## goes through `carved`, `person` or `follow`, which make both.
##
## tools/finale/land/b14.py says where everything is.

const FILE := "res://data/finale/b14.json"
const WATER := preload("res://art/textures/finale_b14/water.png")
const SCUM := "res://art/textures/greenhouse_moss/color.jpg"
const SHADERS := "res://game/props/finale/inferno/b14_%s.gdshader"
const FIELD := Vector4(-64, -80, 128, 110) # As in the land's MAP.
const PATCH := 26.0 # Meters. Crowds are cut up, so that what is behind the player isn't drawn.
const RINGS := 8
const HEADS: Array[Vector3] = [Vector3(-0.03, 0.43, -0.80), Vector3(-0.07, 0.59, -0.75), Vector3(0.09, 0.44, -0.79)] ## Of those under the water, as they were sculpted.
const BEACON := Vector3(7.2, 26.0, -75.6) ## On the gatehouse of the city.
const BASKETS: Array[Vector3] = [Vector3(-10.9, 9.45, 16.9), Vector3(-7.4, 9.45, 16.6)]
const BETWEEN := Vector3(-9.0, 11.0, 17.4)

const FOOT := Vector3(-8.35, 0, 25.0) ## A lamp at the foot of the stair.
const NEAR := 27.0 ## Meters to where reeds get plainer.

enum { TOWER, ANSWER, LAMP, STAIR }

var way: PackedVector2Array ## Points along the boat's way, evenly in number, not in meters.
var likeness: Node3D
var calm := 0.0 ## How long somebody has stood still, from 0 to 1.
var parted := 0.0
var kindled := 0.0
var flames: Array[Vector4] = [Vector4(-9, 11, 17.4, 0), Vector4(7.2, 27.0, -75.0, 0), Vector4(0, 1.6, -40, 0), Vector4(FOOT.x + 0.42, 2.75, FOOT.z, 0.8)]
var river: ShaderMaterial

var _paints: Array[ShaderMaterial] = []
var _rings: Array[Vector4] = []
var _next := 0
var _fires: Array[Array] = [[], [], [], []] # Materials of the flames that are drawn.
var _follows: Array[Array] = [] # [thing, its likeness]
var _basket_flames: Array[Array] = [[], []]
var _reeds: ShaderMaterial
var _shy: Array[MeshInstance3D] = [] # Likenesses that only somebody at the water sees.
var _time := 0.0
var _sky: ShaderMaterial


static func of(node: Node) -> B14Marsh:
	return node.get_tree().get_first_node_in_group(&"b14_marsh") as B14Marsh


func _ready() -> void:
	add_to_group(&"b14_marsh")
	var data := Building.read_json(FILE)
	for spot: Array in data.way:
		way.append(Vector2(spot[0], spot[1]))
	for i: int in RINGS:
		_rings.append(Vector4(0, 0, 99, 0))
	likeness = pivot(Vector3.ZERO)
	likeness.scale = Vector3(1, -1, 1)
	_double_land()
	_pour()
	await FloorManager.breathe(self)
	_build_city()
	_people(data.crowds)
	await FloorManager.breathe(self)
	_grow(data.trees, data.reeds)
	_sink(data.sullen)
	_lay_mist()
	for i: int in BASKETS.size():
		var stand := BASKETS[i] - Vector3.UP * 1.42
		carved("b14_basket", iron(), stand, 0.4 * i)
		_basket_flames[i] = _flame(TOWER, BASKETS[i] - Vector3.UP * 0.25, 1.5, i * 3.7)
	_flame(ANSWER, BEACON - Vector3.UP * 0.4, 6.5, 9.0, 1.4)
	_light_stair()
	_tell_all()


## A paint of this level's own, which knows its water, fires and air.
func paint(shader: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load(SHADERS % shader) as Shader
	_know(made)
	return made


func stone(color: Color, seen := Vector3.ONE) -> ShaderMaterial:
	var made := paint("soul")
	made.set_shader_parameter(&"color", color)
	made.set_shader_parameter(&"seen", seen)
	FinaleFigures.carve(made)
	made.set_shader_parameter(&"dust", Color(0.1, 0.1, 0.08, 0.0))
	return made


func iron() -> ShaderMaterial:
	var made := stone(Color("#2b2624"), Vector3(0.6, 0.8, 1.0))
	made.set_shader_parameter(&"slimy", 0.05)
	made.set_shader_parameter(&"clipped", 0.0)
	return made


## Puts a carved model here, and its likeness in the water.
func carved(model: String, material: Material, at := Vector3.ZERO, yaw := 0.0, mirrored := true) -> Node3D:
	var made := pivot(at)
	made.rotation.y = yaw
	add_carved(model, material, made)
	if mirrored:
		var copy := made.duplicate() as Node3D
		likeness.add_child(copy)
	return made


## The parts of a carved model, under a node.
func add_carved(model: String, material: Material, under: Node3D) -> void:
	var land := (load(FinaleGround.LAND % model) as PackedScene).instantiate()
	for piece: Node in land.find_children("part_*", "MeshInstance3D", true, false):
		var copy := MeshInstance3D.new()
		copy.mesh = (piece as MeshInstance3D).mesh
		copy.material_override = material
		copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		under.add_child(copy)
	land.free()


func person(figure: String, material: Material, at: Vector3, yaw: float, size := 1.0) -> Node3D:
	var made := pivot(at)
	made.transform = Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	var body := FinaleFigures.one(figure, material)
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.add_child(body)
	return made


## Gives something that moves a likeness, which moves with it.
func follow(thing: Node3D) -> Node3D:
	var copy := thing.duplicate(0) as Node3D
	likeness.add_child(copy)
	_follows.append([thing, copy])
	return copy


func forget(thing: Node3D) -> void:
	for i: int in range(_follows.size() - 1, -1, -1):
		if _follows[i][0] == thing:
			_follows.remove_at(i)


## Rings that spread on the water from a place.
func ring(at: Vector3, strength := 1.0) -> void:
	var there := to_global(at)
	_rings[_next] = Vector4(there.x, there.z, 0.0, strength)
	_next = (_next + 1) % RINGS


## How strong one of the fires burns, from 0 to 1.
func burn(which: int, strength: float) -> void:
	flames[which].w = strength


## With only one of the two lit, the other isn't seen.
func show_basket(which: int, shown: bool) -> void:
	for node: Node3D in _basket_flames[which]:
		node.visible = shown


func light_of(which: int) -> float:
	return flames[which].w


## Where a fire is. Only the boat's lamp moves.
func carry_lamp(at: Vector3) -> void:
	flames[LAMP] = Vector4(at.x, at.y, at.z, flames[LAMP].w)


## Where the boat lies, which way it goes, how fast, and how strong its wake is. Without a boat, `there` is false.
func boat(at: Vector3, heading: Vector2, wake: float, there := true) -> void:
	var spot := to_global(at)
	river.set_shader_parameter(&"boat", Vector4(spot.x, spot.z, 0.0 if there else -1.0, wake))
	river.set_shader_parameter(&"heading", heading)


func add_flame(which: int, under: Node3D, at: Vector3, tall: float, seed_ := 0.0) -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.72, 1.0) * tall
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.position = at + Vector3.UP * tall * 0.5
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -tall, Vector3.ONE * tall * 2.0)
	var look := ShaderMaterial.new()
	look.shader = load(SHADERS % "flame") as Shader
	look.set_shader_parameter(&"seed", seed_)
	node.material_override = look
	under.add_child(node)
	(_fires[which] as Array).append(look)


func _process(delta: float) -> void:
	_time += delta
	for i: int in RINGS:
		_rings[i].z += delta
	_tell_all()
	for pair: Array in _follows:
		var thing := pair[0] as Node3D
		var copy := pair[1] as Node3D
		copy.transform = thing.transform
		copy.visible = thing.visible
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null:
		_reeds.set_shader_parameter(&"walker", player.global_position)
		var inland := to_local(player.global_position).z > 18.0
		for copy: MeshInstance3D in _shy:
			copy.visible = not inland


func _tell_all() -> void:
	var there: Array[Vector4] = []
	for i: int in 4:
		var at := to_global(Vector3(flames[i].x, flames[i].y, flames[i].z))
		var beat := 0.93 + 0.07 * sin(_time * (7.0 + i)) * sin(_time * 4.3 + i * 2.0)
		there.append(Vector4(at.x, at.y, at.z, flames[i].w * beat))
		for look: ShaderMaterial in _fires[i]:
			look.set_shader_parameter(&"strength", flames[i].w)
	for look: ShaderMaterial in _paints:
		look.set_shader_parameter(&"flames", there)
		look.set_shader_parameter(&"parted", parted)
		look.set_shader_parameter(&"kindled", kindled)
		look.set_shader_parameter(&"calm", calm)
	river.set_shader_parameter(&"rings", _rings)
	if _sky != null:
		_sky.set_shader_parameter(&"kindled", kindled)


func _light_stair() -> void:
	var post := stone(Color("#2e2a22"))
	post.set_shader_parameter(&"wood", 1.0)
	post.set_shader_parameter(&"slimy", 0.0)
	var bar := CylinderMesh.new()
	bar.top_radius = 0.045
	bar.bottom_radius = 0.07
	bar.height = 2.6
	part(bar, FOOT + Vector3.UP * 2.0).material_override = post
	var arm := CylinderMesh.new()
	arm.top_radius = 0.025
	arm.bottom_radius = 0.035
	arm.height = 0.6
	var across := part(arm, FOOT + Vector3(0.22, 3.2, 0))
	across.rotation.z = PI / 2.0
	across.material_override = post
	var lamp := pivot(FOOT + Vector3(0.42, 3.2, 0))
	add_carved("b14_lantern", iron(), lamp)
	add_flame(STAIR, lamp, Vector3(0, -0.5, 0), 0.27, 5.0)


func _know(look: ShaderMaterial) -> void:
	look.set_shader_parameter(&"base", global_position.y)
	_paints.append(look)


func _double_land() -> void:
	var ground := FinaleGround.of(self)
	if ground.air.sky != null:
		_sky = ground.air.sky.sky_material as ShaderMaterial
	for model: String in ["b14_shore", "b14_cliff", "b14_tower", "b14_quay"]:
		var look := ground.material_of(model)
		_know(look)
		for piece: Node in ground.find_children("part_*", "MeshInstance3D", true, false):
			var here := piece as MeshInstance3D
			if here.material_override != look:
				continue
			if model == "b14_shore" and here.get_aabb().position.z > 16.0 and absf(here.get_aabb().get_center().x) < 34.0:
				here.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				continue # Too far from the water to be seen in it.
			here.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var copy := MeshInstance3D.new()
			copy.mesh = here.mesh
			copy.material_override = look
			copy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			likeness.add_child(copy)
			if model == "b14_tower" or model == "b14_shore":
				_shy.append(copy)


func _pour() -> void:
	river = paint("water")
	river.set_shader_parameter(&"known", WATER)
	river.set_shader_parameter(&"field", Vector4(FIELD.x + global_position.x, FIELD.y + global_position.z, FIELD.z, FIELD.w))
	river.set_shader_parameter(&"scum_color", load(SCUM))
	river.set_shader_parameter(&"boat", Vector4(0, 0, -1, 0))
	river.render_priority = -20
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(FIELD.z, FIELD.w)
	var node := part(sheet, Vector3(FIELD.x + FIELD.z / 2.0, 0, FIELD.y + FIELD.w / 2.0))
	node.material_override = river
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _build_city() -> void:
	add_carved("b14_dis", paint("iron"), self)
	var pale := paint("iron")
	pale.set_shader_parameter(&"likeness", 1.0)
	add_carved("b14_dis", pale, likeness)
	# Those on the walls, "more than a thousand". They look down.
	var dark := stone(Color("#241f20"), Vector3(0.9, 0.6, 0.0))
	dark.set_shader_parameter(&"slimy", 0.0)
	var dice := RandomNumberGenerator.new()
	dice.seed = 9
	for kind: String in ["b14_fallen_a_far", "b14_fallen_b_far"]:
		var places: Array[Transform3D] = []
		for i: int in 11:
			var x := dice.randf_range(12.0, 46.0) * (1.0 if i % 2 == 0 else -1.0)
			if kind.contains("_b"):
				x = dice.randf_range(-4.6, 4.6) if i < 5 else x
			var over := absf(x) < 5.0
			var size := dice.randf_range(1.35, 1.7)
			places.append(Transform3D(Basis(Vector3.UP, dice.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * size),
					Vector3(x, 16.0 if over else 13.2, -74.5 + (0.0 if over else 0.0042 * x * x + 0.3))))
		add_child(FinaleFigures.crowd(kind, places, dark))
		likeness.add_child(FinaleFigures.crowd(kind, places, dark))
	# The three on the tower, "girt with greenest hydras".
	for i: int in 3:
		var fury := person("b14_fury", dark, Vector3(-7.2 + (i - 1) * 1.9, 25.4 - 1.0, -73.4 - absf(i - 1) * 0.6), (i - 1) * 0.5, 1.7)
		fury.position.y = 24.0


func _people(crowds: Dictionary) -> void:
	var skin := stone(Color("#595b4a"))
	skin.set_shader_parameter(&"crowd", 1.0)
	skin.set_shader_parameter(&"glow_side", 1.6)
	for kind: String in crowds:
		var far := kind if kind.ends_with("_far") else kind + "_far"
		_scatter(crowds[kind], FinaleFigures.mesh(kind), FinaleFigures.mesh(far), skin, 0.1)


func _grow(trees: Array, reeds: Array) -> void:
	var bark := stone(Color("#39352b"))
	bark.set_shader_parameter(&"crowd", 1.0)
	bark.set_shader_parameter(&"bark", 1.0)
	bark.set_shader_parameter(&"slimy", 0.5)
	bark.set_shader_parameter(&"gloss", 0.45)
	for kind: int in 4:
		var mine := trees.filter(func(row: Array) -> bool: return int(row[8]) == kind)
		var mesh := _mesh_of("b14_tree_%d" % kind)
		_scatter(mine, mesh, mesh, bark, 0.0)
	_reeds = paint("reed")
	var blades := _mesh_of("b14_reed")
	_scatter(reeds, blades, _mesh_of("b14_reed_far"), _reeds, 0.0)


func _mesh_of(model: String) -> Mesh:
	var land := (load(FinaleGround.LAND % model) as PackedScene).instantiate()
	var mesh := (land.find_child("part_*", true, false) as MeshInstance3D).mesh
	land.free()
	return mesh


## Many of one thing, in patches, and as many again upside down. What is far off, or in the water, is plainer.
func _scatter(rows: Array, mesh: Mesh, plain: Mesh, material: Material, lean: float) -> void:
	var patches: Dictionary[Vector2i, Array] = {}
	for row: Array in rows:
		var spot := Vector2i(floori(float(row[0]) / PATCH), floori(float(row[2]) / PATCH))
		if not patches.has(spot):
			patches[spot] = []
		(patches[spot] as Array).append(row)
	for spot: Vector2i in patches:
		var mine: Array = patches[spot]
		var near := _patch(mine, mesh, material, lean)
		add_child(near)
		if plain != mesh:
			near.visibility_range_end = NEAR
			var further := _patch(mine, plain, material, lean)
			further.visibility_range_begin = NEAR
			add_child(further)
		mine = mine.filter(func(row: Array) -> bool: return float(row[1]) < 0.08) # Only what stands in the water.
		if not mine.is_empty():
			var below := _patch(mine, plain, material, lean)
			below.visibility_range_end = NEAR * (2.1 if plain == mesh else 1.6)
			likeness.add_child(below)


func _patch(rows: Array, mesh: Mesh, material: Material, lean: float) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = rows.size()
	for i: int in rows.size():
		var row: Array = rows[i]
		var some := fposmod(float(row[0]) * 7.13 + float(row[2]) * 3.77, 1.0)
		var turned := Basis.from_euler(Vector3((some - 0.5) * lean, deg_to_rad(float(row[3])), (fposmod(some * 7.0, 1.0) - 0.5) * lean))
		many.set_instance_transform(i, Transform3D(turned.scaled(Vector3.ONE * float(row[4])), Vector3(row[0], row[1], row[2])))
		many.set_instance_custom_data(i, Color(row[5], row[6], row[7], some))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _sink(sullen: Array) -> void:
	var kinds: Array[String] = ["b14_sullen_a", "b14_sullen_b", "b14_sullen_c"]
	for k: int in kinds.size():
		var pale := paint("under")
		pale.render_priority = -10
		pale.set_shader_parameter(&"head", HEADS[k])
		var mine: Array = []
		for i: int in sullen.size():
			if i % kinds.size() == k:
				mine.append(sullen[i])
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = FinaleFigures.mesh(kinds[k])
		var face := [0.70, 0.80, 0.58][k] as float # How high its face is, turned like this.
		many.instance_count = mine.size()
		for i: int in mine.size():
			var spot: Array = mine[i]
			var tilt := Basis.from_euler(Vector3(0.36, deg_to_rad(float(spot[2])), 0.0))
			many.set_instance_transform(i, Transform3D(tilt, Vector3(spot[0], -face, spot[1])))
			many.set_instance_custom_data(i, Color(fposmod(i * 0.618 + k * 0.31, 1.0), 0, 0, 0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = pale
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	# What they breathe out.
	var breath := paint("bubble")
	breath.render_priority = -5
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.13, 0.13)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = sullen.size() * 5
	var dice := RandomNumberGenerator.new()
	dice.seed = 4
	for i: int in many.instance_count:
		var spot: Array = sullen[i / 5]
		var size := dice.randf_range(0.5, 1.5)
		many.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(float(spot[0]) + dice.randfn(0.0, 0.35), 0.012 + 0.002 * (i % 5), float(spot[1]) + dice.randfn(0.0, 0.35))))
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), 0, 0))
	var bubbles := MultiMeshInstance3D.new()
	bubbles.multimesh = many
	bubbles.material_override = breath
	bubbles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bubbles)


func _lay_mist() -> void:
	# Sheets, one over the other.
	for i: int in 4:
		var look := paint("mist")
		look.set_shader_parameter(&"level", 1.0)
		look.set_shader_parameter(&"seed", i * 5.3)
		look.set_shader_parameter(&"thick", [0.36, 0.32, 0.28, 0.24][i])
		look.render_priority = i + 1
		var sheet := PlaneMesh.new()
		sheet.size = Vector2(120, 88)
		var node := part(sheet, Vector3(0, [0.28, 0.62, 1.05, 2.5][i], -30))
		node.material_override = look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Banks between the near and the far.
	var banks: Array[Vector4] = [Vector4(-16, 2.0, -24, 46), Vector4(20, 2.4, -38, 52), Vector4(-8, 2.8, -52, 70), Vector4(12, 3.4, -63, 80), Vector4(-26, 1.8, -8, 34), Vector4(30, 1.8, -14, 34)]
	for i: int in banks.size():
		var look := paint("mist")
		look.set_shader_parameter(&"seed", i * 3.1 + 1.0)
		look.set_shader_parameter(&"thick", 0.5)
		look.render_priority = 6
		var bank := QuadMesh.new()
		bank.size = Vector2(banks[i].w, banks[i].y * 2.6)
		var node := part(bank, Vector3(banks[i].x, banks[i].y, banks[i].z))
		node.rotation.y = -0.2 if i % 2 == 0 else 0.15
		node.material_override = look
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _flame(which: int, at: Vector3, tall: float, seed_: float, wide := 1.0) -> Array[Node3D]:
	var made: Array[Node3D] = []
	for under: Node3D in [self as Node3D, likeness]:
		var holder := pivot(at, under)
		holder.scale.x = wide
		holder.scale.z = wide
		add_flame(which, holder, Vector3.ZERO, tall, seed_)
		made.append(holder)
	return made
