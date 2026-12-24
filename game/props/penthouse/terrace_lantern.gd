extends PenthouseTerraceProp
## A box of paper lanterns. Light one, let it go, and watch it join the sky.

const ALOFT := 8
## Where they may be let go: the terrace, from this prop's origin.
@export var open_air := Rect2(-9, -9, 18, 18)

var released := 0


func _ready() -> void:
	remember()
	handle("Take a paper lantern", Vector3(0.5, 0.34, 0.4), Vector3(0, 0.42, 0), func(player: Player) -> void:
		Hands.of(player).take(_lantern())
		sound("page", Vector3(0, 0.4, 0), -6.0, 0.7))


func capture() -> Variant:
	return released


func restore(state: Variant) -> void:
	released = int(state)


func _lantern() -> Held:
	var held := Held.new(&"paper_lantern", "Paper lantern", Vector3(0.24, 0.34, 0.24))
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.42, -0.72))
	held.mass = 0.1
	held.verb = "Light it"
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.86, 0.78, 0.62)
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	paper.roughness = 0.9
	paper.emission = Color(1.0, 0.5, 0.18)
	var shell := part(Shapes.lathe(PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.1, 0.09), Vector2(0.125, 0.2), Vector2(0.12, 0.28), Vector2(0.08, 0.335), Vector2(0, 0.35)]), paper, 12), Vector3.ZERO, held)
	shell.name = "Paper"
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.073
	hoop.outer_radius = 0.079
	hoop.material = Blocks.material("pent_brass")
	part(hoop, Vector3.ZERO, held)
	tube([Vector3(-0.075, 0, 0), Vector3(0.075, 0, 0)], 0.0012, "pent_brass", held)
	cylinder(0.016, 0.014, Vector3(0, 0.006, 0), "pent_cream", held)
	held.on_use = func(player: Player) -> void: _use(player, held, paper)
	return held


func _use(player: Player, held: Held, paper: StandardMaterial3D) -> void:
	if not held.data.has("lit"):
		held.data["lit"] = true
		held.verb = "Let it go"
		paper.emission_enabled = true
		paper.emission_energy_multiplier = 0.0
		held.create_tween().tween_property(paper, "emission_energy_multiplier", 1.5, 1.2)
		var glow := lamp(Vector3(0, 0.12, 0), Color("ff9a48"), 0.7, 3.5, held)
		glow.name = "Glow"
		var card := QuadMesh.new()
		card.size = Vector2(0.05, 0.08)
		card.center_offset = Vector3(0, 0.035, 0)
		card.material = shaded("flame", {&"strength": 1.0})
		part(card, Vector3(0, 0.01, 0), held)
		Sounds.play(player.camera, "penthouse_terrace_match", Vector3(0, -0.2, -0.4), -10.0, 1.2)
		Hands.of(player).describe()
		return
	var at := to_local(player.global_position)
	if not open_air.has_point(Vector2(at.x, at.z)):
		Captions.say(self, "Better outside.")
		return
	Hands.of(player).give()
	_let_go(held, player)


func _let_go(held: Held, player: Player) -> void:
	var old := get_children().filter(func(node: Node) -> bool: return node is Held)
	if old.size() >= ALOFT:
		old[0].queue_free()
	add_child(held)
	held.global_transform = Transform3D(Basis.IDENTITY, player.camera.global_transform * held.pose.origin)
	released += 1
	fact("terrace_lantern")
	if released == 1:
		Captions.say(self, "One more light.", 4.0)
	# It hangs a moment, then climbs, and the wind has it past the edge.
	var start := held.global_position
	var edge := (to_global(Vector3(-5.0, 0, 9.0)) - start) * Vector3(1, 0, 1)
	var sway := randf() * TAU
	var tween := held.create_tween()
	tween.tween_method(func(time: float) -> void:
		var gone := time * time / (time + 5.0) # Slow at first.
		held.global_position = start + Vector3.UP * gone * 0.75 + edge.normalized() * maxf(gone - 2.5, 0.0) * 0.55 \
				+ Vector3(sin(time * 0.7 + sway), 0, cos(time * 0.5 + sway)) * minf(gone * 0.08, 1.5)
		held.rotation = Vector3(sin(time * 0.9) * 0.08, time * 0.15, cos(time * 1.1) * 0.08)
		held.scale = Vector3.ONE * clampf(gone / 40.0, 1.0, 5.0), 0.0, 420.0, 420.0)
	tween.tween_callback(held.queue_free)
	var glow := held.get_node_or_null(^"Glow") as OmniLight3D
	if glow != null:
		glow.create_tween().tween_property(glow, "light_energy", 0.0, 14.0)
