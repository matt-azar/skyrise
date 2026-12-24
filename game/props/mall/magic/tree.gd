extends Prop
## The grotto's tree, half trimmed. Take ornaments from the box and hang them.
## The last thing up is the star.

const Kit := preload("res://game/props/mall/magic/kit.gd")
const Ornaments := preload("res://game/props/mall/magic/ornaments.gd")
const TALL := 2.35
const SLOTS := Ornaments.SLOTS
const TWINKLE := preload("res://game/props/mall/magic/garland.gd").TWINKLE

## Each ornament's color, in the order they went up. The star comes after.
var hung: Array[int] = [0, 3, 1, 4, 0, 2, 5, 1, 0, 3]
var starred := false

var _balls: MultiMesh
var _star: MeshInstance3D
var _bulbs: ShaderMaterial
var _glow: OmniLight3D
var _handle: Interactable
var _is_lit := false


func _ready() -> void:
	remember()
	add_to_group(Kit.FESTIVE)
	var needles := MultiMesh.new()
	needles.transform_format = MultiMesh.TRANSFORM_3D
	needles.use_colors = true
	needles.mesh = _branch()
	var spots: Array[Transform3D] = []
	for tier: int in 15:
		var up := tier / 14.0
		var count := roundi(lerpf(17.0, 4.0, up))
		var long := lerpf(0.86, 0.16, pow(up, 0.85))
		for i: int in count:
			var angle := TAU * i / count + tier * 0.7
			var basis := Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, 0.34 - up * 0.75)
			spots.append(Transform3D(basis * Basis.from_scale(Vector3(long * 1.15, 1, long)), Vector3(0, 0.42 + up * (TALL - 0.62), 0)))
	needles.instance_count = spots.size()
	for i: int in spots.size():
		needles.set_instance_transform(i, spots[i])
		var shade := 0.8 + 0.35 * fmod(i * 0.618, 1.0)
		needles.set_instance_color(i, Color(shade, shade, shade))
	var foliage := MultiMeshInstance3D.new()
	foliage.multimesh = needles
	add_child(foliage)
	var trunk := Kit.Join.new()
	trunk.cylinder(0.035, TALL - 0.3, Vector3(0, TALL / 2.0 - 0.1, 0), "#4a3020 r0.9")
	trunk.lathe([Vector2(0.24, 0.0), Vector2(0.27, 0.24), Vector2(0.25, 0.25), Vector2(0.0, 0.22)], Vector3.ZERO, "#a8282c r0.6")
	trunk.lathe([Vector2(0.253, 0.09), Vector2(0.262, 0.15)], Vector3.ZERO, "brass")
	part(trunk.done(), Vector3.ZERO)
	_balls = MultiMesh.new()
	_balls.transform_format = MultiMesh.TRANSFORM_3D
	_balls.use_colors = true
	var bauble := Shapes.sphere(Vector3.ONE * 0.085, _bauble_paint(), 14)
	_balls.mesh = bauble
	_balls.instance_count = SLOTS
	for i: int in SLOTS:
		_balls.set_instance_transform(i, Transform3D(Basis.IDENTITY, _slot(i)))
	var balls := MultiMeshInstance3D.new()
	balls.multimesh = _balls
	add_child(balls)
	_bulbs = ShaderMaterial.new()
	_bulbs.shader = Shader.new()
	_bulbs.shader.code = TWINKLE
	var fairy := MultiMesh.new()
	fairy.transform_format = MultiMesh.TRANSFORM_3D
	fairy.use_colors = true
	fairy.use_custom_data = true
	fairy.mesh = Shapes.sphere(Vector3(0.017, 0.026, 0.017), _bulbs, 6)
	fairy.instance_count = 110
	for i: int in 110:
		var up := i / 109.0
		var angle := up * TAU * 7.0
		var wide := lerpf(0.86, 0.12, pow(up, 0.85))
		fairy.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(sin(angle) * wide, 0.36 + up * (TALL - 0.6) - 0.05, cos(angle) * wide)))
		fairy.set_instance_color(i, Color("#ffd890").srgb_to_linear())
		fairy.set_instance_custom_data(i, Color(fmod(i * 0.618, 1.0), 0, 0))
	var strands := MultiMeshInstance3D.new()
	strands.multimesh = fairy
	add_child(strands)
	var points := PackedVector2Array()
	for i: int in 10:
		points.append(Vector2(sin(TAU * i / 10.0), cos(TAU * i / 10.0)) * (0.17 if i % 2 == 0 else 0.07))
	_star = part(Shapes.prism(points, 0.03, Blocks.material("#f0c050 r0.25 m0.6")), Vector3(0, TALL + 0.08, 0))
	_glow = lamp(Vector3(0, 1.5, 0.9), Color("ffc880"), 0.0, 3.6)
	_handle = handle("", Vector3(1.3, 2.0, 1.3), Vector3(0, 1.25, 0), _use)
	_show_tree()


func capture() -> Variant:
	return {"hung": hung, "star": starred}


func restore(state: Variant) -> void:
	hung.clear()
	for tint: Variant in state.get("hung", []) as Array:
		hung.append(int(tint))
	starred = bool(state.get("star", false))
	_show_tree()


func set_lit(now: bool) -> void:
	_is_lit = now
	_bulbs.set_shader_parameter(&"power", 1.0 if now else 0.0)
	create_tween().tween_property(_glow, "light_energy", 1.2 if now else 0.0, 1.0)
	_show_tree()


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	if held != null and held.id == &"mall_ornament" and hung.size() < SLOTS:
		hung.append(int(held.data.color))
		Hands.of(player).discard()
		sound("museum_glass_tap", _slot(hung.size() - 1), -10.0, randf_range(0.9, 1.3))
		_show_tree()
		if hung.size() == SLOTS:
			Captions.say(self, "That is all of them. There should be a star in the box.")
	elif held != null and held.id == &"mall_star" and not starred:
		starred = true
		Hands.of(player).discard()
		_show_tree()
		sound("mall_magic_sparkle", Vector3(0, TALL, 0), -6.0)
		Kit.sparkle(self, Vector3(0, TALL + 0.1, 0.1), Color("ffe08a"), 50, 1.4)
		Captions.say(self, "It is a little crooked. They always are.")
		Facts.put("mall.tree_trimmed")
	else:
		sound("museum_small_rustle", Vector3(0, 1.2, 0.5), -12.0)
		Captions.say(self, "It smells of attic." if hung.size() < SLOTS or not starred else "It is a good tree.")


func _show_tree() -> void:
	_balls.visible_instance_count = hung.size()
	for i: int in mini(hung.size(), SLOTS):
		_balls.set_instance_color(i, Color(tint_of(hung[i])))
	_star.visible = starred
	_star.mesh.surface_set_material(0, Blocks.material("#f0c050 r0.25 m0.6 g1.8" if _is_lit else "#f0c050 r0.25 m0.6"))
	_handle.prompt = "The tree" if starred else "Trim the tree"


static func tint_of(number: int) -> String:
	return Ornaments.TINTS[number % 6]


static func _slot(i: int) -> Vector3:
	var up := fmod(0.06 + i * 0.382, 0.94)
	var angle := i * 2.39996
	return Vector3(sin(angle), 0, cos(angle)) * lerpf(0.95, 0.2, pow(up, 0.85)) + Vector3.UP * (0.3 + up * (TALL - 0.62))


static func _bauble_paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.18
	paint.metallic = 0.35
	return paint


## One branch of an artificial tree: green bristles on a wire, along +Z.
static func _branch() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 13:
		var z := 0.12 + i * 0.07
		var wide := 0.21 * (1.0 - pow(i / 13.0, 2.0) * 0.75)
		for side: float in [-1.0, 1.0]:
			for lift: float in [-0.35, 0.35]:
				var tip := Vector3(side * wide, lift * wide * 0.75, z + 0.11)
				var normal := Vector3(0, 1.0, 0.25).normalized() if lift > 0.0 else Vector3(side * 0.4, 0.5, 0.5).normalized()
				tool.set_color(Color("#1c5a38") if lift > 0.0 else Color("#123f28"))
				for corner: Vector3 in [Vector3(0, 0, z - 0.045), Vector3(0, 0, z + 0.03), tip]:
					tool.set_normal(normal)
					tool.add_vertex(corner)
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.vertex_color_is_srgb = true
	paint.roughness = 0.95
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paint)
	return tool.commit()
