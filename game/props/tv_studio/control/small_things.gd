extends Prop
## Small things on the desks that do one thing: a mug, an ashtray, a stopwatch,
## a headset and a stack of labeled tapes. `thing` says which this is.

@export var thing := "mug"

## What the tapes in the stack are called.
const TAPES: Array[String] = ["TUES. SHOW", "WED. SHOW", "TOMORROW", "DO NOT AIR", "IVY  2/2"]

var _handle: Interactable
var _hand: Node3D
var _voice: Voice
var _started := -1.0
var _shown := 0.0
var _smoke: CPUParticles3D
var _ember: MeshInstance3D
var _count := 0


func _ready() -> void:
	match thing:
		"mug":
			make_mug(self)
			_handle = handle("Take the coffee", Vector3(0.12, 0.13, 0.12), Vector3(0, 0.06, 0), _take_mug)
		"ashtray":
			_make_ashtray()
		"stopwatch":
			_make_stopwatch()
		"headset":
			_voice = Voice.add_to(self, Vector3(0, 0.1, 0), -8.0)
			_voice.earshot = 3.0
			_handle = handle("Listen to the headset", Vector3(0.24, 0.16, 0.24), Vector3(0, 0.06, 0), func(_player: Player) -> void:
				if not _voice.is_speaking():
					_voice.speak("tv_control/headset_%d" % (_count % 3))
					_count += 1)
		"tapes":
			for i: int in TAPES.size():
				var label := words(TAPES[i], 0.021, Vector3(0.0, 0.017 + i * 0.034, 0.0715), Color("#25356b"), "hand")
				label.visibility_range_end = 5.0


static func make_mug(parent: Node3D) -> void:
	var paint := Blocks.material("#c9652a r0.3")
	var cup := MeshInstance3D.new()
	cup.mesh = Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.04, 0.006), Vector2(0.041, 0.092),
			Vector2(0.037, 0.092), Vector2(0.036, 0.01), Vector2(0, 0.01)]), paint)
	parent.add_child(cup)
	var band := MeshInstance3D.new()
	band.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.0415, 0.05), Vector2(0.0417, 0.066)]), Blocks.material("#e2d8c2 r0.3"))
	parent.add_child(band)
	var ear := MeshInstance3D.new()
	ear.mesh = Shapes.tube(PackedVector3Array([Vector3(0.039, 0.075, 0), Vector3(0.062, 0.072, 0), Vector3(0.068, 0.05, 0), Vector3(0.06, 0.028, 0), Vector3(0.039, 0.022, 0)]), 0.0055, paint)
	parent.add_child(ear)
	var coffee := MeshInstance3D.new()
	coffee.name = "Coffee"
	coffee.mesh = Blocks.cylinder_mesh(Vector3(0.072, 0.002, 0.072), "#2a1509 r0.1")
	coffee.position.y = 0.078
	parent.add_child(coffee)
	Blocks.light_from_probes(parent)


func _take_mug(player: Player) -> void:
	var mug := Held.new(&"mug", "Station mug", Vector3(0.09, 0.095, 0.09))
	make_mug(mug)
	mug.verb = "Drink"
	mug.data = {"left": 3}
	mug.pose = Transform3D(Basis.from_euler(Vector3(0.1, -0.6, 0)), Vector3(0.2, -0.27, -0.45))
	mug.on_use = func(_by: Player) -> void:
		mug.data.left -= 1
		if mug.data.left < 0:
			Captions.say(mug, "Empty.")
			return
		Sounds.play(mug, "slurp", Vector3.ZERO, -12.0, 0.8)
		Captions.say(mug, ["The last of it. Still hot.", "It is exactly how you take it.", "Hot. Poured a minute ago."][mug.data.left])
		(mug.get_node(^"Coffee") as Node3D).position.y -= 0.022
		(mug.get_node(^"Coffee") as Node3D).visible = mug.data.left > 0
	Hands.of(player).take(mug)
	for child: Node in get_children():
		if child is MeshInstance3D:
			(child as MeshInstance3D).hide()
	_handle.enabled = false


func _make_ashtray() -> void:
	var paper := cylinder(0.004, 0.06, Vector3(0.035, 0.03, 0), "#f0eadc r0.9")
	paper.rotation.z = 1.25
	_ember = ball(0.0045, Vector3(0.006, 0.0215, 0), "#ff6a20 g2.5")
	_smoke = CPUParticles3D.new()
	_smoke.position = Vector3(0.006, 0.026, 0)
	_smoke.amount = 14
	_smoke.lifetime = 3.2
	_smoke.preprocess = 3.0
	_smoke.direction = Vector3.UP
	_smoke.spread = 4.0
	_smoke.gravity = Vector3(0.01, 0.03, 0)
	_smoke.initial_velocity_min = 0.07
	_smoke.initial_velocity_max = 0.1
	_smoke.scale_amount_min = 0.5
	_smoke.visibility_range_end = 7.0
	var puff := QuadMesh.new()
	puff.size = Vector2(0.03, 0.05)
	var gray := StandardMaterial3D.new()
	gray.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gray.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gray.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	gray.vertex_color_use_as_albedo = true
	var soft := GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	soft.gradient = Gradient.new()
	soft.gradient.set_color(0, Color.WHITE)
	soft.gradient.set_color(1, Color(1, 1, 1, 0))
	gray.albedo_texture = soft
	puff.material = gray
	_smoke.mesh = puff
	var fade := Gradient.new()
	fade.set_color(0, Color(0.8, 0.8, 0.85, 0.09))
	fade.set_color(1, Color(0.8, 0.8, 0.85, 0.0))
	_smoke.color_ramp = fade
	add_child(_smoke)
	_handle = handle("Stub it out", Vector3(0.15, 0.08, 0.15), Vector3(0, 0.03, 0), func(_player: Player) -> void:
		_ember.hide()
		_smoke.emitting = false
		_handle.enabled = false
		sound("tv_hiss", Vector3.ZERO, -20.0)
		_started = Time.get_ticks_msec() / 1000.0)


func _make_stopwatch() -> void:
	_hand = pivot(Vector3(0, 0.0205, 0))
	box(Vector3(0.0016, 0.001, 0.03), Vector3(0, 0, -0.012), "#c9341e r0.5", _hand)
	for i: int in 12:
		var mark := pivot(Vector3(0, 0.0195, 0))
		mark.rotation.y = i * TAU / 12.0
		box(Vector3(0.0015, 0.001, 0.005), Vector3(0, 0, -0.028), "#1a1712 r0.6", mark)
	_handle = handle("Start the stopwatch", Vector3(0.1, 0.06, 0.12), Vector3(0, 0.02, 0), func(_player: Player) -> void:
		sound("click", Vector3.ZERO, -12.0, 1.4)
		if _started >= 0.0:
			_shown = Time.get_ticks_msec() / 1000.0 - _started
			_started = -1.0
			Captions.say(self, "%d:%04.1f" % [int(_shown / 60.0), fmod(_shown, 60.0)])
		else:
			_started = Time.get_ticks_msec() / 1000.0
		_handle.prompt = "Stop the stopwatch" if _started >= 0.0 else "Start the stopwatch")


func _process(_delta: float) -> void:
	if _hand != null:
		var now := Time.get_ticks_msec() / 1000.0 - _started if _started >= 0.0 else _shown
		_hand.rotation.y = -floorf(now * 5.0) / 5.0 * TAU / 60.0
	elif _smoke != null and _started >= 0.0 and Time.get_ticks_msec() / 1000.0 - _started > 50.0:
		# Lit again, once nobody is near enough to see who did it.
		var player := get_tree().get_first_node_in_group(&"player") as Node3D
		if player == null or player.global_position.distance_to(global_position) > 5.0:
			_started = -1.0
			_ember.show()
			_smoke.emitting = true
			_handle.enabled = true
