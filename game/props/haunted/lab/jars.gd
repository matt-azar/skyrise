class_name HauntedSpecimens
extends HauntedProp
## A shelf of specimen jars. Some of them look back.

const GAP := 0.3
const ROW := 5

var _eyes: Array[Node3D] = [] # Each has a lid that comes down over it.
var _moth: Array[Node3D] = []
var _star: MeshInstance3D
var _windows: Array[MeshInstance3D] = []
var _glove: Node3D
var _next_blink := 2.0
var _things: Dictionary[String, Node3D] = {}


func _ready() -> void:
	var jars: Array = HauntedLab.data().jars
	for i: int in jars.size():
		var about: Dictionary = jars[i]
		var at := Vector3((i % ROW - (ROW - 1) / 2.0) * GAP, 0.03 + 0.44 * (i / ROW), 0)
		var jar := pivot(at)
		lathe([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.105, 0.01), Vector2(0.105, 0.24), Vector2(0.09, 0.265), Vector2(0.09, 0.28)], Vector3.ZERO, "#c4d8cc r0.04 a0.2", jar)
		lathe([Vector2(0, 0.28), Vector2(0.1, 0.28), Vector2(0.1, 0.3), Vector2(0.03, 0.308), Vector2(0.016, 0.32), Vector2(0.022, 0.335), Vector2(0, 0.342)], Vector3.ZERO, "haunted_wood", jar)
		if about.kind not in ["house", "empty", "star", "hand"]:
			lathe([Vector2(0, 0.004), Vector2(0.1, 0.004), Vector2(0.1, 0.225), Vector2(0, 0.225)], Vector3.ZERO, "#b8b060 r0.1 a0.2", jar)
		rounded(Vector3(0.07, 0.034, 0.002), 0.0009, Vector3(0, 0.035, 0.106), "#e4d8b4 r0.9", jar)
		words(String(about.label).get_slice(".", 1).strip_edges(), 0.026, Vector3(0, 0.035, 0.108), Color("2a1c10"), "serif_bold", jar)
		_fill(String(about.kind), jar)
		handle("Tap the jar", Vector3(0.22, 0.34, 0.22), Vector3(0, 0.17, 0), _tap.bind(about), jar)


func _fill(kind: String, jar: Node3D) -> void:
	_things[kind] = jar
	match kind:
		"eye":
			_eye(0.045, Vector3(0, 0.12, 0), jar)
		"eyes":
			for spot: Vector4 in [Vector4(-0.035, 0.09, 0.02, 0.026), Vector4(0.03, 0.07, 0.03, 0.022), Vector4(0.0, 0.14, 0.01, 0.03), Vector4(0.045, 0.15, 0.0, 0.02), Vector4(-0.045, 0.17, 0.02, 0.018)]:
				_eye(spot.w, Vector3(spot.x, spot.y, spot.z), jar)
		"house":
			box(Vector3(0.085, 0.075, 0.06), Vector3(0, 0.05, 0), "#8a8478 r0.9", jar)
			var roof := part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0, 0.045)]), 0.07, Blocks.material("#2c2a30 r0.8")), Vector3(0, 0.0875, 0), jar)
			roof.name = "Roof"
			box(Vector3(0.012, 0.04, 0.012), Vector3(0.026, 0.12, 0), "#6a3a2a r0.9", jar)
			for i: int in 5:
				_windows.append(box(Vector3(0.013, 0.018, 0.002), Vector3(-0.028 + 0.028 * (i % 3), 0.066 - 0.03 * (i / 3), 0.031), "#ffc870 g1.8", jar))
			for i: int in 5:
				lathe([Vector2(0.012, 0), Vector2(0.004, 0.024), Vector2(0, 0.034)], Vector3(-0.07 + 0.035 * i, 0.004, 0.055 - 0.016 * absf(i - 2.0)), "#23382a r0.9", jar)
		"moth":
			for side: float in [-1.0, 1.0]:
				var wing := pivot(Vector3(0, 0.13, 0), jar)
				var fore := part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0.012), Vector2(0.062, 0.055), Vector2(0.078, 0.036), Vector2(0.056, -0.006), Vector2(0, -0.006)]), 0.0015, Blocks.material("#b8a684 r0.9")), Vector3.ZERO, wing)
				fore.scale.x = side
				var hind := part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.056, -0.004), Vector2(0.046, -0.042), Vector2(0.018, -0.046)]), 0.0015, Blocks.material("#93805e r0.9")), Vector3(0, 0, -0.002), wing)
				hind.scale.x = side
				ball(0.0085, Vector3(side * 0.045, 0.022, 0.002), "#3a2a1c r0.9", wing).scale.z = 0.2
				_moth.append(wing)
			part(HauntedShapes.sphere(Vector3(0.018, 0.075, 0.018), Blocks.material("#6a5a42 r1")), Vector3(0, 0.125, 0.003), jar)
		"hand":
			_glove = pivot(Vector3(0, 0.02, 0), jar)
			lathe([Vector2(0.034, 0), Vector2(0.024, 0.05), Vector2(0.034, 0.08), Vector2(0.032, 0.115), Vector2(0, 0.12)], Vector3.ZERO, "#e8e2d4 r0.8", _glove).scale.z = 0.5
			for i: int in 5:
				var out := (i - 2) * 0.0145
				tube([Vector3(out, 0.1 if i > 0 else 0.07, 0), Vector3(out * 1.5, 0.15 - 0.012 * absf(i - 2.4) if i > 0 else 0.1, 0.006), Vector3(out * 1.7, 0.186 - 0.012 * absf(i - 2.4) if i > 0 else 0.12, 0.012)] as Array[Vector3], 0.0085, "#e8e2d4 r0.8", _glove)
		"root":
			tube([Vector3(0, 0.21, 0), Vector3(0.004, 0.16, 0), Vector3(-0.006, 0.1, 0), Vector3(-0.02, 0.05, 0), Vector3(-0.036, 0.014, 0.01)] as Array[Vector3], 0.015, "#8a6a44 r0.95", jar)
			tube([Vector3(-0.004, 0.1, 0), Vector3(0.018, 0.055, 0.004), Vector3(0.034, 0.012, 0)] as Array[Vector3], 0.012, "#8a6a44 r0.95", jar)
			tube([Vector3(-0.055, 0.1, 0.02), Vector3(-0.03, 0.14, 0.01), Vector3(0, 0.155, 0), Vector3(0.034, 0.135, 0.01), Vector3(0.05, 0.165, 0.02)] as Array[Vector3], 0.009, "#8a6a44 r0.95", jar)
			ball(0.024, Vector3(0, 0.186, 0.004), "#8a6a44 r0.95", jar)
			for side: float in [-1.0, 1.0]: # Cross about it.
				box(Vector3(0.011, 0.0025, 0.002), Vector3(side * 0.009, 0.192, 0.027), "#22160c", jar).rotation.z = side * -0.4
			tube([Vector3(-0.007, 0.177, 0.026), Vector3(0, 0.18, 0.028), Vector3(0.007, 0.177, 0.026)] as Array[Vector3], 0.0012, "#22160c", jar)
		"fog":
			for i: int in 6:
				ball(0.05 + 0.008 * (i % 3), Vector3(0.03 * sin(i * 2.0), 0.05 + 0.03 * i, 0.03 * cos(i * 2.0)), "#c8c4b0 r1 a0.18", jar)
		"tooth":
			lathe([Vector2(0, 0.0), Vector2(0.03, 0.01), Vector2(0.036, 0.04), Vector2(0.03, 0.055), Vector2(0, 0.05)], Vector3(0, 0.09, 0), "#f4ead0 r0.2", jar)
			for side: float in [-1.0, 1.0]:
				lathe([Vector2(0, 0), Vector2(0.007, 0.006), Vector2(0.014, 0.045), Vector2(0, 0.05)], Vector3(side * 0.014, 0.052, 0), "#f4ead0 r0.2", jar)
			ball(0.006, Vector3(0.012, 0.13, 0.03), "#d04060 r0.3", jar)
		"star":
			_star = part(HauntedShapes.prism(_star_shape(0.05, 0.021), 0.016, Blocks.material("#ffe9a0 g1.6")), Vector3(0, 0.12, 0), jar)


static func _star_shape(large: float, small: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i: int in 10:
		var angle := TAU * i / 10.0
		points.append(Vector2(sin(angle), cos(angle)) * (large if i % 2 == 0 else small))
	return points


func _eye(radius: float, at: Vector3, jar: Node3D) -> void:
	var eye := pivot(at, jar)
	ball(radius, Vector3.ZERO, "#efe8da r0.12", eye)
	var iris: String = ["#4a7a5a r0.1", "#6a4a24 r0.1", "#3a5a8a r0.1"][_eyes.size() % 3]
	part(HauntedShapes.sphere(Vector3(1.05, 1.05, 0.3) * radius, Blocks.material(iris)), Vector3(0, 0, radius * 0.87), eye)
	part(HauntedShapes.sphere(Vector3(0.5, 0.5, 0.2) * radius, Blocks.material("#080606 r0.05")), Vector3(0, 0, radius * 0.97), eye)
	var lid := pivot(Vector3.ZERO, eye)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(radius * 1.07, 0), Vector2(radius * 0.99, radius * 0.42), Vector2(radius * 0.74, radius * 0.77), Vector2(radius * 0.38, radius), Vector2(0, radius * 1.07)]), Blocks.material("#c89a84 r0.6"), 14), Vector3.ZERO, lid)
	lid.rotation.x = -1.25
	eye.set_meta(&"lid", lid)
	_eyes.append(eye)


func _tap(_by: Player, about: Dictionary) -> void:
	sound("museum_glass_tap", _things[String(about.kind)].position + Vector3(0, 0.15, 0), -12.0)
	Captions.say(self, String(about.label))
	match String(about.kind):
		"eye", "eyes":
			for eye: Node3D in _eyes:
				if eye.get_parent() == _things[String(about.kind)]:
					_blink(eye)
		"house":
			for window: MeshInstance3D in _windows:
				window.visible = false
				get_tree().create_timer(randf_range(1.5, 4.0)).timeout.connect(func() -> void: window.visible = true)
		"hand":
			var wave := create_tween()
			for i: int in 4:
				wave.tween_property(_glove, ^"rotation:z", 0.3 if i % 2 == 0 else -0.3, 0.2)
			wave.tween_property(_glove, ^"rotation:z", 0.0, 0.2)
		"moth":
			_flap()
		"star":
			sound("haunted_lab_glass_note", _star.get_parent_node_3d().position, -16.0, 1.5)


func _blink(eye: Node3D) -> void:
	var lid: Node3D = eye.get_meta(&"lid")
	var shut := create_tween()
	shut.tween_property(lid, ^"rotation:x", 1.35, 0.07)
	shut.tween_interval(0.06)
	shut.tween_property(lid, ^"rotation:x", -1.25, 0.12)


func _flap() -> void:
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var beat := create_tween()
		for k: int in 3:
			beat.tween_property(_moth[i], ^"rotation:y", -side * 0.9, 0.09)
			beat.tween_property(_moth[i], ^"rotation:y", 0.0, 0.12)


func _process(delta: float) -> void:
	if not HauntedLab.is_near(self, 6.0):
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	for eye: Node3D in _eyes: # They follow whoever is there.
		var way := to_local(camera.global_position) - to_local(eye.global_position)
		eye.rotation.y = lerp_angle(eye.rotation.y, clampf(atan2(way.x, way.z), -1.1, 1.1), delta * 3.0)
		eye.rotation.x = lerp_angle(eye.rotation.x, clampf(-atan2(way.y, Vector2(way.x, way.z).length()), -0.6, 0.6), delta * 3.0)
	_star.rotation.y += delta * 0.5
	_next_blink -= delta
	if _next_blink < 0.0:
		_next_blink = randf_range(1.2, 4.5)
		_blink(_eyes.pick_random())
