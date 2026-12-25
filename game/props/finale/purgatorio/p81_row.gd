class_name P81Row
extends Prop
## The people on 81, who sit against the cliff and hold each other up. Wire is sewn through their lids until the sun
## comes through. With the eyes shut a small flame is seen in each. One of them holds out a hand that can be
## taken. The thin grass is here too.

const PEOPLE := preload("res://game/props/finale/purgatorio/p81_people.gdshader")
const WIRE := preload("res://game/props/finale/purgatorio/p81_wire.gdshader")
const SOUL := preload("res://game/props/finale/purgatorio/p81_soul.gdshader")
const GRASS := preload("res://game/props/finale/purgatorio/p81_grass.gdshader")
const PINE := preload("res://game/props/finale/purgatorio/p81_pine.gdshader")
const MOTE := preload("res://game/props/finale/purgatorio/p81_mote.gdshader")
const TREE := "res://art/models/finale_rock/p81_pine.glb"
const PINES: Array[Vector4] = [Vector4(8.9, 6.4, 12.0, 1.0), Vector4(4.6, 30.5, -25.0, 0.8), Vector4(3.7, -44.8, 30.0, 1.15)] # x, z, yaw, size.
const ROCK := "res://art/textures/deep_rock/%s.jpg"
const NEAR := 5.5 # Meters, for the finer figures.
const FAR := 120.0
const MOTES := 15
const WIRE_REACH := 11.0
const HAND_AT := Vector3(-0.33, 0.66, 0.44) # Of p81_reaches.

var _stone := ShaderMaterial.new()
var _wire := ShaderMaterial.new()
var _soul := ShaderMaterial.new()
var _mote := ShaderMaterial.new()
var _motes: MultiMeshInstance3D
var _palm_light := ShaderMaterial.new()
var _pine := ShaderMaterial.new()
var _grass := ShaderMaterial.new()
var _palm: MeshInstance3D
var _palm_stone := ShaderMaterial.new()
var _taken := false
var _held: Interactable


func _ready() -> void:
	add_to_group(&"p81_sunlit")
	remember()
	for material: ShaderMaterial in [_stone, _palm_stone]:
		material.shader = PEOPLE
		FinaleFigures.carve(material)
		material.set_shader_parameter(&"rock_color", load(ROCK % "color"))
		material.set_shader_parameter(&"rock_normal", load(ROCK % "normal"))
		material.set_shader_parameter(&"bright", FinaleGround.of(self).look.models[0].bright)
	_wire.shader = WIRE
	_soul.shader = SOUL
	_soul.render_priority = P81Eyes.THROUGH
	var plan := Building.read_json(P81Trust.PLAN)
	var flames: Array[Transform3D] = []
	var lids: Array[Transform3D] = []
	for entry: Array in plan.people:
		var name_ := "p81_" + String(entry[0])
		var spot := pivot(Vector3(entry[1], entry[2], entry[3]))
		spot.rotation.y = deg_to_rad(float(entry[4]))
		spot.scale = Vector3.ONE * float(entry[5])
		_sit(name_, spot)
		flames.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.62, 0.62, 0.62)), spot.transform * Vector3(0, 0.62, 0.02)))
		lids.append(spot.transform * Transform3D(Basis.IDENTITY, FinaleFigures.mesh(name_ + "_wire").get_aabb().get_center()))
		if name_ == "p81_reaches":
			_give_hand(spot)
	var flame := QuadMesh.new()
	flame.size = Vector2.ONE
	var many := _many(flame, flames, _soul)
	many.custom_aabb = AABB(Vector3(-20, -2, -60), Vector3(40, 10, 120))
	_mote.shader = MOTE
	_motes = _many(_swarm(), lids, _mote)
	_motes.custom_aabb = many.custom_aabb
	_motes.visible = false
	_grow(plan.tufts)
	_plant()


## After every prop is there, so that the eyes are too.
func _process(_delta: float) -> void:
	var eyes := P81Eyes.of(self)
	if eyes == null:
		return
	eyes.show_through(_soul)
	eyes.show_through(_palm_light, 1)
	get_tree().call_group(&"p81_sunlit", &"shine", (eyes.get_parent() as P81Trust).sunlit) # For those that came after the act.
	set_process(false)


func shine(amount: float) -> void:
	for material: ShaderMaterial in [_stone, _palm_stone]:
		material.set_shader_parameter(&"sunlit", amount)
		material.set_shader_parameter(&"rim", lerpf(0.12, 0.35, amount))
	_wire.set_shader_parameter(&"shine", clampf((amount - 0.35) / 0.6, 0.0, 1.0))
	_mote.set_shader_parameter(&"shine", clampf((amount - 0.30) / 0.7, 0.0, 1.0))
	_motes.visible = amount > 0.3 and amount < 1.0
	_grass.set_shader_parameter(&"sunlit", amount)
	_pine.set_shader_parameter(&"sunlit", amount)


func capture() -> Dictionary:
	return {"taken": _taken}


func restore(state: Dictionary) -> void:
	if state.get("taken", false):
		_close(true)


func hand() -> Interactable:
	return _held


func is_hand_closed() -> bool:
	return _taken


func _sit(name_: String, spot: Node3D) -> void:
	for fine: bool in [true, false]:
		var figure := FinaleFigures.one(name_ if fine else name_ + "_far", _stone)
		figure.visibility_range_end = NEAR if fine else FAR
		figure.visibility_range_begin = 0.0 if fine else NEAR
		figure.custom_aabb = FinaleFigures.mesh(name_).get_aabb() # The same for both, or there would be distances that show neither.
		figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		spot.add_child(figure)
	var wire := FinaleFigures.one(name_ + "_wire", _wire)
	wire.visibility_range_end = WIRE_REACH
	wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wire.custom_aabb = wire.mesh.get_aabb().grow(0.8)
	spot.add_child(wire)
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, 1.1, 0.8)
	solid.shape = shape
	solid.transform = Transform3D(spot.transform.basis.orthonormalized(), spot.transform * Vector3(0, 0.55, 0.05))
	add_child(solid)


func _many(mesh: Mesh, places: Array[Transform3D], material: Material) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = mesh
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## The open hand and the closed one have the same points, so one bends into the other.
func _give_hand(spot: Node3D) -> void:
	var open := FinaleFigures.mesh("p81_palm_open").surface_get_arrays(0)
	var shut := FinaleFigures.mesh("p81_palm_shut").surface_get_arrays(0)
	var mesh := ArrayMesh.new()
	mesh.blend_shape_mode = Mesh.BLEND_SHAPE_MODE_NORMALIZED
	mesh.add_blend_shape(&"shut")
	var bent := []
	bent.resize(Mesh.ARRAY_MAX)
	bent[Mesh.ARRAY_VERTEX] = shut[Mesh.ARRAY_VERTEX]
	bent[Mesh.ARRAY_NORMAL] = shut[Mesh.ARRAY_NORMAL]
	var plain := []
	plain.resize(Mesh.ARRAY_MAX)
	for kind: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_COLOR, Mesh.ARRAY_INDEX]:
		plain[kind] = open[kind]
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, plain, [bent])
	_palm = part(mesh, Vector3.ZERO, spot)
	_palm.visibility_range_end = 40.0
	_palm.material_override = _palm_stone
	_palm_light.shader = SOUL
	_palm_light.render_priority = P81Eyes.THROUGH + 1
	_palm_light.set_shader_parameter(&"bright", 0.0)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.5
	var light := part(quad, HAND_AT + Vector3(0, 0.04, 0.03), spot)
	light.material_override = _palm_light
	light.visibility_range_end = 40.0
	_held = handle("Take the hand", Vector3(0.24, 0.22, 0.26), HAND_AT, func(_player: Player) -> void: _close(false), spot)


func _close(at_once: bool) -> void:
	_taken = true
	_held.enabled = false
	_held.collision_layer = 0
	if at_once:
		_hold(1.0)
		return
	sound("finale_p81_hand", _palm.global_position - global_position + HAND_AT, -10.0, 1.4)
	create_tween().tween_method(_hold, 0.0, 1.0, 3.2).set_trans(Tween.TRANS_SINE)


func _hold(amount: float) -> void:
	_palm.set_blend_shape_value(0, amount)
	_palm_light.set_shader_parameter(&"bright", amount)
	_palm_stone.set_shader_parameter(&"glow", Color(1.0, 0.45, 0.16) * 0.8 * amount)


func _grow(tufts: Array) -> void:
	_grass.shader = GRASS
	var dice := RandomNumberGenerator.new()
	dice.seed = 81
	var spots: Dictionary[int, Array] = {}
	for at: Array in tufts:
		var turn := Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * dice.randf_range(0.5, 1.25))
		spots.get_or_add(floori(float(at[2]) / 12.0), []).append(Transform3D(turn, Vector3(at[0], at[1] - 0.02, at[2])))
	var mesh := _tuft()
	for key: int in spots:
		var places: Array[Transform3D] = []
		places.assign(spots[key])
		var node := _many(mesh, places, _grass)
		node.visibility_range_end = 24.0


func _plant() -> void:
	_pine.shader = PINE
	var bark := FinaleFigures.stone(Color("#6f665f"), 0.9)
	var model := (load(TREE) as PackedScene).instantiate()
	for place: Vector4 in PINES:
		var tree := pivot(Vector3(place.x, -0.05, place.y))
		tree.rotation.y = deg_to_rad(place.z)
		tree.scale = Vector3.ONE * place.w
		part((model.get_node(^"part_trunk") as MeshInstance3D).mesh, Vector3.ZERO, tree).material_override = bark
		part((model.get_node(^"part_needles") as MeshInstance3D).mesh, Vector3.ZERO, tree).material_override = _pine
		var solid := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.2
		shape.height = 2.0
		solid.shape = shape
		solid.position = tree.position + Vector3.UP
		add_child(solid)
	model.free()


## What the wire turns into: a glow on the lids, and sparks that fall from it and then rise. UV2.x tells them apart.
func _swarm() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in MOTES:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)] as Array[Vector2]:
			tool.set_uv(corner)
			tool.set_uv2(Vector2(i, 0))
			tool.add_vertex(Vector3.ZERO)
	return tool.commit()


## A few thin blades, some with a seed head.
func _tuft() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for i: int in 9:
		var a := dice.randf() * TAU
		var root := Vector3(cos(a), 0, sin(a)) * dice.randf_range(0.0, 0.06)
		var lean := Vector3(cos(a + 0.4), 0, sin(a + 0.4)) * dice.randf_range(0.04, 0.15)
		var tall := dice.randf_range(0.10, 0.27)
		var side := Vector3(-sin(a), 0, cos(a)) * 0.0042
		var tone := dice.randf()
		var last := root
		for step: int in 3:
			var t := (step + 1) / 3.0
			var next := root + lean * t * t + Vector3.UP * tall * t * (1.0 - 0.15 * t)
			var wide := side * (1.0 - step / 3.0)
			var thin := side * (1.0 - t)
			for corner: Array in [[last - wide, step / 3.0], [last + wide, step / 3.0], [next + thin, t], [last - wide, step / 3.0], [next + thin, t], [next - thin, t]]:
				tool.set_normal((Vector3.UP + lean * 3.0).normalized())
				tool.set_uv(Vector2(tone, corner[1]))
				tool.add_vertex(corner[0])
			last = next
	return tool.commit()
