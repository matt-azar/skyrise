class_name D89Hall
extends Prop
## The rose of Venus from within: rings of petals, the shells of the two gates, and lovers and
## troubadours in low relief. It opens when the act is done. `sing(color)` sends a wave of light
## out from the instrument over the floor and up the petals.

const PETAL := preload("res://game/props/finale/paradiso/d89_petal.gdshader")
const METAL := preload("res://game/props/finale/paradiso/d89_metal.gdshader")
const FIELD := preload("res://game/finale/finale_lapis.gdshader")
const GRAIN := "res://art/textures/hotel_marble_white/color.jpg"
const MODEL := "res://art/models/finale_rock/%s.glb"
const WAVES := 6
const DOOR := Vector3(0, 0, -23.7) ## Before the way on.
const EDGE := 26.3 ## Meters from the middle to the wall that nobody sees.
## The rings of petals: where the first stands (degrees from north), the size of what is engraved,
## where the next one covers it, how far it opens, half its width, its height, and its colors from
## the root up. The innermost are the deepest, as in a real rose.
const TIERS: Array[Array] = [
	["tier_1", 0.0, 0.85, 0.80, 0.9, 7.7, 8.4, "#3c0720", "#98162f", "#dc5a52", "#ffb48e"],
	["tier_2", 15.0, 1.15, 0.74, 2.2, 8.8, 15.0, "#560e2c", "#bd3a48", "#e87a6c", "#ffc6a4"],
	["tier_3", 0.0, 1.5, 0.69, 4.0, 9.9, 22.0, "#55123c", "#c95a62", "#f2a894", "#ffe0c6"],
	["tier_4", 15.0, 1.9, 0.62, 6.5, 11.2, 30.0, "#5c2050", "#d4808a", "#f7cdbb", "#fff0de"],
]
const PETALS := 12 ## In each ring.
const RELIEFS: Array[Array] = [["d89_lutist"], ["d89_he", "d89_she"], ["d89_cunizza"], ["d89_harper"], ["d89_folco"], ["d89_rahab"], ["d89_harper"], ["d89_she", "d89_he"], ["d89_lutist"], ["d89_cunizza"]]

var opened := 0.0 ## 0 closed, 1 the rose and the way on stand open.

var _waves: Array[Vector4] = []
var _next := 0
var _own: Array[Vector4] = []
var _painted: Array[ShaderMaterial] = []
var _petals: Array[ShaderMaterial] = []
var _doors: Array[Node3D] = []
var _door_solid: CollisionShape3D
var _fan: ShaderMaterial # Of the shell round the way on.


static func of(node: Node) -> D89Hall:
	return node.get_tree().get_first_node_in_group(&"d89_hall") as D89Hall


## The mesh of a part of a model made by tools/finale/land/d89.py.
static func mesh(model: String, part_name: String) -> Mesh:
	var scene := (load(MODEL % model) as PackedScene).instantiate()
	var found := (scene.get_node(part_name) as MeshInstance3D).mesh
	scene.free()
	return found


func _ready() -> void:
	add_to_group(&"d89_hall")
	for i: int in WAVES:
		_waves.append(Vector4(0, 0, 0, -1))
	for i: int in PETALS:
		_own.append(Vector4.ZERO)
	hear(FinaleGround.of(self).material_of("d89_floor"))
	_grow()
	_add_doors()
	_add_shells()
	_add_reliefs()
	_add_edge()
	set_process(false)


## A material that takes part in the waves.
func hear(material: ShaderMaterial) -> ShaderMaterial:
	material.set_shader_parameter(&"stone_grain", load(GRAIN))
	material.set_shader_parameter(&"waves", _waves)
	_painted.append(material)
	return material


## Copper and gold for the things of this level.
func metal(copper := Color.TRANSPARENT) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = METAL
	if copper.a > 0.0:
		material.set_shader_parameter(&"copper", copper)
	return hear(material)


## `much` is how bright, 1 for a note of the great instrument.
func sing(color: Color, much := 1.0) -> void:
	var linear := color.srgb_to_linear() * much
	_waves[_next] = Vector4(linear.r, linear.g, linear.b, 0.0)
	_next = (_next + 1) % WAVES
	set_process(true)


## Gives the petals of one hour of the ring the color of a note, for good.
func dye(hour: int, color: Color, now := false) -> void:
	var linear := color.srgb_to_linear()
	var to := func(much: float) -> void:
		_own[hour] = Vector4(linear.r, linear.g, linear.b, much)
		for petal: ShaderMaterial in _petals:
			petal.set_shader_parameter(&"own", _own)
	if now:
		to.call(1.0)
	else:
		create_tween().tween_method(to, 0.0, 1.0, 2.0)


func open(amount: float) -> void:
	opened = amount
	for i: int in _petals.size():
		_petals[i].set_shader_parameter(&"bloom", amount)
		_petals[i].set_shader_parameter(&"inner", lerpf(0.8, 1.35, amount))
	var way := smoothstep(0.0, 1.0, amount)
	for side: int in 2:
		var turn := -1.0 if side == 0 else 1.0
		_doors[side].rotation = Vector3(-0.12 * way, 0.0, -turn * way * 0.7) # Their feet stay below the floor.
		_doors[side].position = DOOR + Vector3(turn * (2.5 + 2.8 * way), D89Strings.bowl(23.7) - 1.6 * way, side * 0.28 + 1.0 * way)
	if _fan != null:
		_fan.set_shader_parameter(&"fold", 1.0 - smoothstep(0.30, 1.0, amount)) # Once the petals have made room.
	_door_solid.disabled = amount > 0.55


func _process(delta: float) -> void:
	var any := false
	for i: int in WAVES:
		if _waves[i].w >= 0.0:
			_waves[i].w += delta
			any = true
			if _waves[i].w > 9.0:
				_waves[i].w = -1.0
	for material: ShaderMaterial in _painted:
		material.set_shader_parameter(&"waves", _waves)
	set_process(any)


func _petal(tier: Array) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PETAL
	for i: int in 5:
		material.set_shader_parameter([&"ornament", &"lap", &"swing", &"wide", &"tall"][i] as StringName, tier[2 + i])
	for i: int in 4:
		material.set_shader_parameter([&"deep", &"rose", &"blush", &"pale"][i] as StringName, Color(tier[7 + i] as String))
	material.set_shader_parameter(&"own", _own)
	_petals.append(material)
	return hear(material)


func _grow() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 89
	for tier: Array in TIERS:
		var places: Array[Transform3D] = []
		var hours: Array[int] = []
		for i: int in PETALS:
			var turn := deg_to_rad(float(tier[1]) + i * 360.0 / PETALS)
			if tier[0] == "tier_1" and i % 6 == 0: # The two gates stand there.
				continue
			places.append(Transform3D(Basis(Vector3.UP, -turn), Vector3.ZERO))
			hours.append(i)
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.use_custom_data = true
		many.mesh = mesh("d89_petals", tier[0] as String)
		many.instance_count = places.size()
		for i: int in places.size():
			many.set_instance_transform(i, places[i])
			many.set_instance_custom_data(i, Color(dice.randf(), hours[i] / float(PETALS), 0))
		var node := MultiMeshInstance3D.new()
		node.multimesh = many
		node.material_override = _petal(tier)
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.custom_aabb = AABB(Vector3(-46, -6, -46), Vector3(92, 46, 92))
		add_child(node)


func _add_doors() -> void:
	var paint := _petal(["door", 0.0, 0.62, 2.0, 0.0, 4.3, 8.6, "#560e2c", "#bd3a48", "#e87a6c", "#ffc6a4"])
	for side: int in 2:
		var door := pivot(DOOR)
		var leaf := part(mesh("d89_petals", "door"), Vector3.ZERO, door)
		leaf.material_override = paint
		leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_doors.append(door)
	_door_solid = _solid(Vector3(9.0, 7.0, 0.7), DOOR + Vector3(0, 4.5, -0.2))
	open(0.0)


func _add_shells() -> void:
	for south: bool in [false, true]:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://game/props/finale/paradiso/d89_shell.gdshader")
		hear(paint)
		if not south:
			_fan = paint
			_fan.set_shader_parameter(&"fold", 1.0)
		var shell := part(mesh("d89_shell", "shell"), Vector3.ZERO)
		shell.material_override = paint
		shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shell.position = Vector3(0, D89Strings.bowl(D89Strings.GATE), D89Strings.GATE * (1.0 if south else -1.0))
		shell.rotation.y = PI if south else 0.0
		for side: float in [-1.0, 1.0]: # Beside the gate's own posts.
			_solid(Vector3(3.6, 5.0, 0.8), shell.transform * Vector3(side * 3.75, 2.0, -0.1), shell.rotation.y)


func _add_reliefs() -> void:
	var frame := metal(Color("#d8785a"))
	var lapis := ShaderMaterial.new()
	lapis.shader = FIELD
	lapis.set_shader_parameter(&"fine", 0.5)
	lapis.set_shader_parameter(&"specks", 1.0)
	lapis.set_shader_parameter(&"pale", Color("#1c3f9c"))
	lapis.set_shader_parameter(&"deep", Color("#0c1c5c"))
	var marble := FinaleFigures.stone(Color("#f7cdb6"), 0.4, 0.0, 0.12, Color("#3a120f"))
	marble.set_shader_parameter(&"shine", 0.16)
	marble.set_shader_parameter(&"rim", 0.35)
	var frame_mesh := mesh("d89_things", "niche")
	var field_mesh := mesh("d89_things", "field")
	var skirt := CylinderMesh.new() # The floor is a bowl, so it falls away in front of a niche.
	skirt.top_radius = 1.66
	skirt.bottom_radius = 1.66
	skirt.height = 0.4
	var n := 0
	for i: int in 12:
		if i % 6 == 0:
			continue
		var turn := i * TAU / 12.0
		var niche := pivot(Vector3(sin(turn), 0, -cos(turn)) * 24.9 + Vector3.UP * (D89Strings.bowl(24.6) - 0.12))
		niche.rotation.y = -turn
		niche.scale = Vector3.ONE * 1.12
		part(frame_mesh, Vector3.ZERO, niche).material_override = frame
		part(skirt, Vector3.DOWN * skirt.height / 2.0, niche).material_override = frame
		part(field_mesh, Vector3.ZERO, niche).material_override = lapis
		var who: Array = RELIEFS[n]
		for k: int in who.size():
			var figure := FinaleFigures.one(who[k] as String, marble)
			figure.scale = Vector3(1.42, 1.42, 0.62)
			figure.position = Vector3(0.0, 0.16, -0.12)
			if who.size() == 2:
				var he: bool = who[k] == "d89_he"
				figure.position = Vector3(-0.36 if he else 0.34, 0.16, -0.16 if he else -0.02)
				figure.scale = Vector3(1.12, 1.35, 0.55)
			elif who[k] == "d89_cunizza":
				figure.position.x = 0.52
				figure.scale = Vector3(1.28, 1.28, 0.6)
			elif n > 4: # The other side of the hall mirrors it.
				figure.scale.x *= -1.0
			niche.add_child(figure)
		_solid(Vector3(3.4, 5.0, 1.6), niche.transform * Vector3(0, 2.0, 0.55), -turn)
		n += 1


func _add_edge() -> void:
	for i: int in 48:
		var turn := (i + 0.5) * TAU / 48.0
		var at := Vector3(sin(turn), 0, -cos(turn)) * (EDGE + 0.5)
		if absf(at.x) < 3.4: # The gates.
			continue
		_solid(Vector3(3.7, 14.0, 1.0), at + Vector3.UP * 7.0, -turn)


func _solid(size: Vector3, at: Vector3, turn := 0.0) -> CollisionShape3D:
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	solid.shape = shape
	solid.position = at
	solid.rotation.y = turn
	add_child(solid)
	return solid
