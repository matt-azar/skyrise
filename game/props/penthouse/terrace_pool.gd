extends PenthouseTerraceProp
## A round pool with a small fountain in the middle and five goldfish, who come
## up for food.

const SURFACE := 0.47
const RADIUS := 0.98
const TIN := Vector3(1.05, 0.54, 0.26)
const FISH := 5
const TINTS: Array[String] = ["#d8661c r0.35", "#e08a2c r0.35", "#c8501c r0.35", "#efe0c8 r0.35", "#d8661c r0.35"]

var fed := 0
var playing := true

var _fish: Array[Node3D] = []
var _tails: Array[Node3D] = []
var _goal: Array[Vector3] = []
var _pace: Array[float] = []
var _food: Array[Vector3] = [] # Where flakes still float.
var _flakes: Array[Node3D] = []
var _clock := 0.0
var _spray: GPUParticles3D
var _splash: AudioStreamPlayer3D
var _valve: Interactable
var _wheel: Node3D


func _ready() -> void:
	remember()
	water(RADIUS, Vector3(0, SURFACE, 0), shaded("water", {&"clear": 0.72, &"ripple": 0.3, &"glow": 0.22}))
	part(PenthouseGreens.grow("lily", 1, 0.0), Vector3(-0.52, SURFACE + 0.006, 0.42))
	part(PenthouseGreens.grow("lily", 2, 0.0), Vector3(0.3, SURFACE + 0.006, -0.66))
	for i: int in FISH:
		_add_fish(i)
	_spray = _make_spray()
	_splash = loop("loop_penthouse_terrace_fountain", Vector3(0, SURFACE, 0), -9.0, 14.0)
	_make_tin()
	_wheel = pivot(Vector3(-1.2, 0.3, 0.42))
	_wheel.rotation.y = deg_to_rad(-70)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.032
	rim.outer_radius = 0.044
	rim.material = Blocks.material("pent_brass")
	part(rim, Vector3(0, 0, 0.05), _wheel).rotation.x = PI / 2.0
	for i: int in 3:
		tube([Vector3(cos(i * PI / 3.0), sin(i * PI / 3.0), 0) * 0.036 + Vector3(0, 0, 0.05), Vector3(-cos(i * PI / 3.0), -sin(i * PI / 3.0), 0) * 0.036 + Vector3(0, 0, 0.05)], 0.004, "pent_brass", _wheel)
	tube([Vector3(0, 0, -0.12), Vector3(0, 0, 0.055)], 0.009, "pent_brass", _wheel)
	_valve = handle("", Vector3(0.13, 0.13, 0.1), Vector3(0, 0, 0.05), func(_player: Player) -> void:
		_play(not playing)
		sound("penthouse_terrace_creak", _wheel.position, -14.0, 1.9)
		create_tween().tween_property(_wheel, "rotation:z", _wheel.rotation.z + (2.4 if playing else -2.4), 0.6), _wheel)
	_play(true)


func capture() -> Variant:
	return {"playing": playing, "fed": fed}


func restore(state: Variant) -> void:
	fed = int(state.fed)
	_play(bool(state.playing))


func _play(now: bool) -> void:
	playing = now
	_valve.prompt = "Stop the fountain" if now else "Start the fountain"
	_spray.emitting = now
	if now:
		_splash.play()
	else:
		_splash.stop()


func _make_tin() -> void:
	var tin := pivot(TIN)
	cylinder(0.036, 0.09, Vector3(0, 0.045, 0), "#20433a r0.4", tin)
	cylinder(0.0375, 0.02, Vector3(0, 0.094, 0), "pent_brass", tin)
	words("FISH\nFOOD", 0.016, Vector3(-0.01, 0.045, 0.0385), Color("e6d2a0"), "deco", tin)
	handle("Feed the fish", Vector3(0.13, 0.16, 0.13), TIN + Vector3(0, 0.05, 0), func(_player: Player) -> void:
		if _food.size() > 12:
			Captions.say(self, "They have plenty.")
			return
		fed += 1
		fact("terrace_fish")
		sound("page", TIN, -14.0, 2.0)
		var shake := create_tween()
		for i: int in 4:
			shake.tween_property(tin, "rotation:z", 0.5 if i % 2 == 0 else 0.2, 0.09)
		shake.tween_property(tin, "rotation:z", 0.0, 0.15)
		var middle := Vector3(0.52, SURFACE + 0.004, 0.3)
		for i: int in 7:
			var at := middle + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2))
			var flake := box(Vector3(0.012, 0.002, 0.009), at + Vector3.UP * 0.35, "#b8642c r0.9")
			flake.rotation.y = randf() * TAU
			flake.create_tween().tween_property(flake, "position", at, randf_range(0.3, 0.7)).set_trans(Tween.TRANS_SINE)
			_food.append(at)
			_flakes.append(flake))


func _add_fish(i: int) -> void:
	var fish := pivot(Vector3(cos(i * 1.3), 0, sin(i * 1.3)) * 0.6 + Vector3.UP * (SURFACE - 0.12 - 0.03 * i))
	var size := 1.0 - i * 0.09
	var body := part(Shapes.sphere(Vector3(0.036, 0.05, 0.12), Blocks.material(TINTS[i]), 12), Vector3.ZERO, fish)
	body.name = "Body"
	part(Shapes.prism(PackedVector2Array([Vector2(-0.03, 0.02), Vector2(0.02, 0.022), Vector2(-0.035, 0.05)]), 0.002, Blocks.material(TINTS[i])), Vector3.ZERO, fish).rotation.y = PI / 2.0
	var tail := pivot(Vector3(0, 0, 0.055), fish)
	var fork := part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.055, 0.035), Vector2(0.04, 0), Vector2(0.055, -0.035)]), 0.002, Blocks.material(TINTS[i])), Vector3.ZERO, tail)
	fork.rotation.y = -PI / 2.0
	for side: float in [-1.0, 1.0]:
		ball(0.005, Vector3(side * 0.013, 0.008, -0.046), "#0a0a0a r0.2", fish)
	fish.scale = Vector3.ONE * size
	_fish.append(fish)
	_tails.append(tail)
	_goal.append(_somewhere())
	_pace.append(0.12)


func _somewhere() -> Vector3:
	var angle := randf() * TAU
	return Vector3(cos(angle), 0, sin(angle)) * randf_range(0.42, 0.82) + Vector3.UP * (SURFACE - randf_range(0.08, 0.22))


func _process(delta: float) -> void:
	if not near(12.0):
		return
	_clock += delta
	for i: int in FISH:
		var fish := _fish[i]
		var hungry := not _food.is_empty()
		if hungry:
			_goal[i] = _food[i % _food.size()] + Vector3.DOWN * 0.018
		_pace[i] = lerpf(_pace[i], 0.42 if hungry else 0.09 + 0.05 * sin(_clock * 0.4 + i * 2.0), 1.0 - exp(-2.0 * delta))
		var way := _goal[i] - fish.position
		if way.length() < 0.05:
			if hungry:
				_eat(i % _food.size())
			_goal[i] = _somewhere()
			continue
		way = way.normalized()
		var flat := Vector3(fish.position.x, 0, fish.position.z)
		if flat.length() < 0.36: # Around the fountain's foot, not through it.
			way = (way + flat.normalized() * 1.4).normalized()
		var goal := Basis.looking_at(way * Vector3(1, 0.5, 1))
		fish.basis = Basis(fish.basis.orthonormalized().get_rotation_quaternion().slerp(goal.get_rotation_quaternion(), 1.0 - exp(-(5.0 if hungry else 1.6) * delta))).scaled(Vector3.ONE * (1.0 - i * 0.09))
		fish.position += -fish.basis.z.normalized() * _pace[i] * delta
		fish.position.y = lerpf(fish.position.y, _goal[i].y, 1.0 - exp(-2.0 * delta))
		var out := Vector2(fish.position.x, fish.position.z)
		if out.length() > 0.9:
			out = out.normalized() * 0.9
			fish.position = Vector3(out.x, fish.position.y, out.y)
		_tails[i].rotation.y = sin(_clock * (5.0 + _pace[i] * 40.0) + i) * 0.5


func _eat(which: int) -> void:
	_food.remove_at(which)
	_flakes[which].queue_free()
	_flakes.remove_at(which)
	sound("penthouse_terrace_plop", Vector3(0.5, SURFACE, 0.3), -16.0, randf_range(1.2, 1.7))


func _make_spray() -> GPUParticles3D:
	var spray := GPUParticles3D.new()
	spray.amount = 90
	spray.lifetime = 0.62
	spray.preprocess = 0.62
	spray.position = Vector3(0, 0.99, 0)
	spray.visibility_range_end = 18.0
	var motion := ParticleProcessMaterial.new()
	motion.direction = Vector3.UP
	motion.spread = 26.0
	motion.initial_velocity_min = 1.35
	motion.initial_velocity_max = 1.6
	motion.gravity = Vector3(0, -9.8, 0)
	spray.process_material = motion
	var drop := SphereMesh.new()
	drop.radius = 0.0045
	drop.height = 0.011
	drop.radial_segments = 6
	drop.rings = 3
	drop.material = Blocks.material("#cfe4ea r0.05 a0.55")
	spray.draw_pass_1 = drop
	spray.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(spray)
	return spray
