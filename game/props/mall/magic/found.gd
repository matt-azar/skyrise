extends Prop
## One thing from the lost and found: umbrella, globe, bear or radio.

const Kit := preload("res://game/props/mall/magic/kit.gd")

@export var what := "umbrella"

var _sample: Node3D


func _ready() -> void:
	var held := make()
	var size := held.size.max(Vector3.ONE * 0.12)
	_sample = held
	add_child(held)
	var use := handle("Take the " + held.title.to_lower(), size, Vector3(0, size.y / 2.0, 0), func(_player: Player) -> void: pass)
	use.used.connect(func(player: Player) -> void:
		if Hands.has(self, held.id): # Back where it was.
			Hands.of(player).discard()
			_sample.visible = true
		elif _sample.visible:
			_sample.visible = false
			Hands.of(player).take(make())
			sound("page", Vector3.ZERO, -14.0)
		else:
			Captions.say(self, "Found, and lost again."))


func make() -> Held:
	match what:
		"globe":
			return _globe()
		"bear":
			return _bear()
		"radio":
			return _radio()
	return _umbrella()


func _umbrella() -> Held:
	var held := Held.new(&"mall_umbrella", "Green umbrella", Vector3(0.1, 0.1, 0.8))
	var stick := Kit.Join.new()
	stick.cylinder(0.007, 0.74, Vector3(0, 0.03, 0), "#1d1f24 r0.4", Vector3(PI / 2.0, 0, 0))
	stick.tube([Vector3(0, 0.03, 0.36), Vector3(0, 0.03, 0.42), Vector3(0, 0.0, 0.44), Vector3(0, -0.03, 0.42)], 0.012, "walnut")
	part(stick.done(), Vector3.ZERO, held)
	var shut := part(Kit.Join.new().lathe([Vector2(0.008, 0.0), Vector2(0.034, 0.06), Vector2(0.026, 0.4), Vector2(0.01, 0.46)], Vector3(0, 0.03, 0.12), "#2c6a48 r0.8", 8, Vector3(-PI / 2.0, 0, 0)).done(), Vector3.ZERO, held)
	var wide := Kit.Join.new()
	wide.lathe([Vector2(0.46, 0.0), Vector2(0.34, 0.13), Vector2(0.18, 0.21), Vector2(0.0, 0.24)], Vector3(0, 0.03, -0.12), "#2c6a48 r0.8", 8, Vector3(-PI / 2.0, 0, 0))
	wide.lathe([Vector2(0.0, 0.236), Vector2(0.18, 0.206), Vector2(0.338, 0.126), Vector2(0.458, 0.0)], Vector3(0, 0.03, -0.12), "#1f4c34 r0.8", 8, Vector3(-PI / 2.0, 0, 0))
	var canopy := part(wide.done(), Vector3.ZERO, held)
	canopy.visible = false
	var closed := Transform3D(Basis.from_euler(Vector3(0.6, 0.5, 0)), Vector3(0.25, -0.3, -0.6))
	held.pose = closed
	held.verb = "Open"
	held.on_use = func(player: Player) -> void:
		var open := not canopy.visible
		canopy.visible = open
		shut.visible = not open
		held.verb = "Close" if open else "Open"
		held.pose = Transform3D(Basis.from_euler(Vector3(PI / 2.0 - 0.15, 0, 0)), Vector3(0.22, 0.06, -0.42)) if open else closed
		held.transform = held.pose
		Sounds.play(held, "museum_wings", Vector3.ZERO, -8.0, 0.8)
		Hands.of(player).describe()
		if open:
			Captions.say(held, "Indoors. That will be seven years of something.")
	return held


## A tiny mall under glass.
func _globe() -> Held:
	var held := Held.new(&"mall_snow_globe", "Snow globe", Vector3(0.12, 0.15, 0.12))
	var join := Kit.Join.new()
	join.lathe([Vector2(0.056, 0.0), Vector2(0.058, 0.012), Vector2(0.046, 0.035), Vector2(0.0, 0.035)], Vector3.ZERO, "walnut")
	join.cylinder(0.044, 0.008, Vector3(0, 0.039, 0), "#f6f6fa r0.9")
	for i: int in 5: # Five floors. The mall has four.
		join.box(Vector3(0.05 - i * 0.003, 0.008, 0.034), Vector3(0, 0.05 + i * 0.011, 0), ["#d86c9c r0.5", "#eaa888 r0.5"][i % 2])
		join.box(Vector3(0.046 - i * 0.003, 0.004, 0.03), Vector3(0, 0.056 + i * 0.011, 0), "#ffd27a g1.2")
	part(join.done(), Vector3.ZERO, held)
	ball(0.052, Vector3(0, 0.08, 0), "#dff2ff r0.02 a0.16", held)
	var snow := CPUParticles3D.new()
	var flake := SphereMesh.new()
	flake.radius = 0.0011
	flake.height = 0.0022
	flake.radial_segments = 4
	flake.rings = 2
	flake.material = Blocks.material("#ffffff g0.6")
	snow.mesh = flake
	snow.amount = 90
	snow.lifetime = 5.0
	snow.one_shot = true
	snow.explosiveness = 0.7
	snow.emitting = false
	snow.local_coords = true
	snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	snow.emission_sphere_radius = 0.03
	snow.gravity = Vector3(0, -0.006, 0)
	snow.initial_velocity_max = 0.006
	snow.spread = 180.0
	snow.position = Vector3(0, 0.1, 0)
	held.add_child(snow)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0.3, 0)), Vector3(0.06, -0.15, -0.3))
	held.verb = "Shake"
	held.data.shakes = 0
	held.on_use = func(_player: Player) -> void:
		held.data.shakes = int(held.data.shakes) + 1
		snow.restart()
		snow.emitting = true
		Sounds.play(held, "museum_small_rustle", Vector3.ZERO, -16.0, 1.3)
		var tween := held.create_tween()
		for i: int in 6:
			tween.tween_property(held, "rotation:z", 0.2 if i % 2 == 0 else -0.2, 0.06)
		tween.tween_property(held, "rotation:z", 0.0, 0.08)
		if int(held.data.shakes) == 2:
			Captions.say(held, "A tiny Perpetua Galleria. Whoever made it got the number of floors wrong.")
	return held


func _bear() -> Held:
	var held := Held.new(&"mall_bear", "Bear", Vector3(0.18, 0.26, 0.16))
	var fur := "#a8703c r1"
	var join := Kit.Join.new()
	join.ball(Vector3(0.15, 0.17, 0.13), Vector3(0, 0.09, 0), fur)
	join.ball(Vector3(0.13, 0.12, 0.12), Vector3(0, 0.2, 0.01), fur)
	join.ball(Vector3(0.06, 0.045, 0.05), Vector3(0, 0.185, 0.062), "#dcb078 r1")
	join.ball(Vector3(0.02, 0.014, 0.012), Vector3(0, 0.196, 0.086), "#1d1410 r0.4")
	for side: float in [-1.0, 1.0]:
		join.ball(Vector3(0.05, 0.05, 0.025), Vector3(side * 0.05, 0.255, 0.0), fur)
		join.ball(Vector3.ONE * 0.013, Vector3(side * 0.028, 0.215, 0.064), "#1d1410 r0.1")
		join.ball(Vector3(0.05, 0.11, 0.055), Vector3(side * 0.085, 0.12, 0.02), fur, Vector3(0, 0, side * 0.5))
		join.ball(Vector3(0.06, 0.055, 0.12), Vector3(side * 0.05, 0.03, 0.07), fur)
	join.box(Vector3(0.05, 0.028, 0.003), Vector3(0.045, 0.1, 0.066), "#f6ead0 r0.9")
	part(join.done(), Vector3.ZERO, held)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, -0.35, 0)), Vector3(0.17, -0.36, -0.48))
	held.verb = "Squeeze"
	held.on_use = func(_player: Player) -> void:
		Sounds.play(held, "mall_magic_squeak", Vector3.ZERO, -12.0, 0.75)
		var tween := held.create_tween()
		tween.tween_property(held, "scale", Vector3(0.85, 1.05, 0.85), 0.12)
		tween.tween_property(held, "scale", Vector3.ONE, 0.25)
		Captions.say(held, ["The tag says HOLD UNTIL CLAIMED.", "It squeaks. It means it."].pick_random())
	return held


func _radio() -> Held:
	var held := Held.new(&"mall_radio", "Two-way radio", Vector3(0.07, 0.05, 0.2))
	var join := Kit.Join.new()
	join.rounded(Vector3(0.062, 0.034, 0.15), 0.008, Vector3(0, 0.018, 0), "#1d1f24 r0.6")
	join.cylinder(0.006, 0.11, Vector3(0.02, 0.02, -0.12), "#141416 r0.6", Vector3(PI / 2.0, 0, 0))
	for i: int in 5:
		join.box(Vector3(0.042, 0.002, 0.004), Vector3(0, 0.0355, 0.01 + i * 0.009), "#6a6c74 r0.4")
	join.box(Vector3(0.04, 0.002, 0.026), Vector3(0, 0.0355, -0.035), "#8ae070 g0.5")
	part(join.done(), Vector3.ZERO, held)
	held.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.25, 0)), Vector3(0.17, -0.2, -0.42))
	held.verb = "Talk"
	held.data.calls = 0
	var voice := Voice.add_to(held, Vector3.ZERO, -4.0)
	held.on_use = func(_player: Player) -> void:
		if voice.is_speaking():
			return
		Sounds.play(held, "mall_magic_static", Vector3.ZERO, -16.0)
		voice.speak("mall_magic/radio_%d" % (int(held.data.calls) % 4))
		held.data.calls = int(held.data.calls) + 1
	return held
