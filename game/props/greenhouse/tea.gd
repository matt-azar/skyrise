class_name GreenhouseTea
## The teas, and the cup they are drunk from. Shared by the bushes and the cart.

const LEAVES := &"greenhouse_tea"
const CUP := &"greenhouse_cup"
const SIPS := 5
const RIM := 0.058

const KINDS: Dictionary[String, Dictionary] = {
	"mint": {"leaves": "Mint leaves", "tea": "mint tea", "color": "#a9a34a r0.05", "leaf": "5f9a55", "smell": "Cold and green. It clears your head.",
		"lines": ["Hot, and then cold.", "It tastes like opening a window.", "You can feel your own teeth.", "Somewhere below, water runs. Or it did."]},
	"black": {"leaves": "Black tea leaves", "tea": "black tea", "color": "#6e2c10 r0.05", "leaf": "2f5a34", "smell": "Grass, and a little smoke.",
		"lines": ["Strong. It tastes like four in the afternoon.", "Good. The kind an office runs on.", "It wants milk. There is no cow.", "Awake. Very awake."]},
	"chamomile": {"leaves": "Chamomile flowers", "tea": "chamomile tea", "color": "#d6a83a r0.05", "leaf": "f3efe2", "smell": "Apples and hay.",
		"lines": ["Apples, honey, hay.", "Your shoulders come down an inch.", "You could sleep here. People have.", "The leaves seem to lean in a little."]},
	"blend": {"leaves": "House blend", "tea": "the house blend", "color": "#4d2a5e r0.05", "leaf": "8f86ab", "smell": "It smells like your grandmother's hallway.",
		"lines": ["You know this taste. You can't think from where.", "It is a little different with every sip.", "For a moment the building is full of people.", "You set the cup level without looking. Like you always did."]},
}
const DREGS: Array[String] = [
	"The leaves at the bottom look like a staircase.",
	"The leaves at the bottom look like a key.",
	"The leaves at the bottom look like a tall building.",
	"The leaves at the bottom look like someone waving.",
	"The leaves at the bottom look like leaves.",
]

static var _steam: StandardMaterial3D
static var _cup: ArrayMesh


static func is_tea(held: Held) -> bool:
	return held != null and String(held.id).begins_with(String(LEAVES) + ":")


static func is_cup(held: Held) -> bool:
	return held != null and held.id == CUP


## A pinch of leaves to carry.
static func leaves(kind: String) -> Held:
	var held := Held.new(StringName("%s:%s" % [LEAVES, kind]), KINDS[kind].leaves, Vector3(0.1, 0.05, 0.1))
	held.verb = "Smell"
	held.on_use = func(player: Player) -> void: Captions.say(player, KINDS[kind].smell)
	var kit := Flora.new(kind.hash())
	var green := Color(String(KINDS[kind].leaf))
	for i: int in 9:
		var at := Vector3(kit.vary(0.0, 0.02), 0.008 + i * 0.002, kit.vary(0.0, 0.02))
		if kind == "chamomile" and i > 3:
			kit.flower(Flora.aim(at + Vector3(0, 0.012, 0), i * 50.0, kit.vary(0.0, 25.0)), 9, 0.013, 0.007, 0.95, green)
			kit.stem([at, at + Vector3(0, 0.012, 0)], 0.001, 0.001, Color("7b9a55"), 3)
		else:
			kit.leaf(Flora.aim(at, i * 137.0, kit.vary(15.0, 20.0)), 0.045, 0.022, 40.0, kit.shade(Color("7b9a55") if kind == "chamomile" else green))
	var mesh := MeshInstance3D.new()
	mesh.mesh = kit.mesh()
	held.add_child(mesh)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.15, -0.19, -0.4))
	held.mass = 0.05
	return held


## A cup in the hand. `kind` is empty for an empty cup.
static func cup(kind := "", sips := 0, weak := false) -> Held:
	var held := Held.new(CUP, "Teacup", Vector3(0.1, 0.07, 0.1))
	held.pose = Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.RIGHT, 0.12), Vector3(0.17, -0.2, -0.4))
	fill(held, kind, sips, weak)
	return held


static func fill(held: Held, kind: String, sips: int, weak: bool) -> void:
	held.data = {"kind": kind, "sips": sips, "weak": weak}
	for old: Node in held.get_children():
		held.remove_child(old)
		old.queue_free()
	held.add_child(cup_model(kind, sips))
	if kind.is_empty():
		held.title = "Teacup"
		held.verb = ""
		held.on_use = Callable()
	else:
		held.title = "Cup of " + String(KINDS[kind].tea)
		held.verb = "Sip"
		held.on_use = sip.bind(held)


static func sip(player: Player, held: Held) -> void:
	var kind: String = held.data.kind
	var left := int(held.data.sips) - 1
	var lines: Array = KINDS[kind].lines
	Sounds.play(player.camera, "greenhouse_sip", Vector3(0, -0.1, -0.2), -10.0, randf_range(0.95, 1.05))
	if left <= 0:
		Captions.say(player, DREGS[(Garden.of(player).visits + kind.length()) % DREGS.size()])
	elif bool(held.data.weak) and left == SIPS - 1:
		Captions.say(player, "Weak. It wanted another minute.")
	else:
		Captions.say(player, lines[clampi(SIPS - 1 - left, 0, lines.size() - 1)])
	fill(held, kind if left > 0 else "", left, bool(held.data.weak))
	Blocks.light_from_probes(held)
	var hands := Hands.of(player)
	hands.describe()
	# Up to the lips and back.
	var home := held.pose
	var model := held.get_child(0) as Node3D
	var tween := held.create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(model, "position", home.basis.inverse() * Vector3(-0.14, 0.07, 0.12), 0.2)
	tween.parallel().tween_property(model, "rotation:x", 0.5, 0.2)
	tween.tween_property(model, "position", Vector3.ZERO, 0.45).set_delay(0.15)
	tween.parallel().tween_property(model, "rotation:x", 0.0, 0.45).set_delay(0.15)


## A porcelain cup with tea up to a level, and steam over it.
static func cup_model(kind: String, sips: int) -> Node3D:
	var root := Node3D.new()
	if _cup == null:
		_cup = Shapes.lathe(PackedVector2Array([Vector2(0, 0.004), Vector2(0.018, 0.004), Vector2(0.019, 0), Vector2(0.023, 0), Vector2(0.022, 0.008), Vector2(0.034, 0.02),
				Vector2(0.041, 0.038), Vector2(0.045, RIM), Vector2(0.043, RIM), Vector2(0.039, 0.038), Vector2(0.031, 0.021), Vector2(0.018, 0.012), Vector2(0, 0.011)]),
				Blocks.material("#f1ece0 r0.2"))
	_add(root, _cup, Vector3.ZERO)
	_add(root, Shapes.lathe(PackedVector2Array([Vector2(0.0421, 0.045), Vector2(0.0452, 0.045), Vector2(0.0459, 0.05), Vector2(0.0425, 0.05)]), Blocks.material("#3f6b5c r0.3")), Vector3.ZERO)
	_add(root, Shapes.tube(PackedVector3Array([Vector3(0.04, 0.045, 0), Vector3(0.056, 0.049, 0), Vector3(0.064, 0.038, 0), Vector3(0.056, 0.025, 0), Vector3(0.036, 0.021, 0)]), 0.003,
			Blocks.material("#f1ece0 r0.2"), 6), Vector3.ZERO)
	if not kind.is_empty():
		var level := lerpf(0.016, 0.047, clampf(float(sips) / SIPS, 0.0, 1.0))
		var width := lerpf(0.026, 0.041, clampf(float(sips) / SIPS, 0.0, 1.0))
		_add(root, Blocks.cylinder_mesh(Vector3(width * 2, 0.002, width * 2), KINDS[kind].color), Vector3(0, level, 0))
		root.add_child(steam(6, 0.05, Vector3(0, level + 0.02, 0)))
	return root


static func _add(root: Node3D, mesh: Mesh, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	root.add_child(node)


## A few soft wisps.
static func steam(amount: int, size: float, at: Vector3, speed := 0.09) -> GPUParticles3D:
	if _steam == null:
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0.5))
		fade.set_color(1, Color(1, 1, 1, 0))
		var puff := GradientTexture2D.new()
		puff.gradient = fade
		puff.fill = GradientTexture2D.FILL_RADIAL
		puff.fill_from = Vector2(0.5, 0.5)
		puff.fill_to = Vector2(0.5, 0.0)
		puff.width = 64
		puff.height = 64
		_steam = StandardMaterial3D.new()
		_steam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_steam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_steam.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		_steam.vertex_color_use_as_albedo = true
		_steam.albedo_texture = puff
		_steam.albedo_color = Color(0.82, 0.88, 0.92, 0.28)
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3.UP
	process.spread = 12.0
	process.initial_velocity_min = speed * 0.7
	process.initial_velocity_max = speed * 1.3
	process.gravity = Vector3.ZERO
	process.scale_min = 0.6
	process.scale_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.35))
	grow.add_point(Vector2(1, 1.6))
	var growing := CurveTexture.new()
	growing.curve = grow
	process.scale_curve = growing
	var fading := Gradient.new()
	fading.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	fading.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var fade_map := GradientTexture1D.new()
	fade_map.gradient = fading
	process.color_ramp = fade_map
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	quad.material = _steam
	var made := GPUParticles3D.new()
	made.amount = amount
	made.lifetime = 1.8
	made.preprocess = 1.5
	made.process_material = process
	made.draw_pass_1 = quad
	made.position = at
	made.visibility_aabb = AABB(Vector3(-0.2, -0.1, -0.2), Vector3(0.4, 0.6, 0.4))
	return made
