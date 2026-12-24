class_name RestSalonFountain
extends Prop
## The lily basin in the winter garden. Its tiles and its bronze stem are in the data.
## There is a goldfish in it, but only for as long as nobody looks straight at it.

const SURFACE := 0.42
const WIDE := 0.98
const JETS := 6
const SHY := 0.955 # How nearly straight a look has to be, as a cosine.
const NEAR := 6.0
const ORANGE := "#e0701c r0.3 m0.25 g0.12"

var running := true
var seen := false

var _fish: Node3D
var _tail: Node3D
var _spray: Node3D
var _splash: AudioStreamPlayer3D
var _tap: Interactable
var _rings: Array[MeshInstance3D] = []
var _round := 0.0
var _there := 1.0


func _ready() -> void:
	remember()
	_make_water()
	await FloorManager.breathe(self)
	_make_lilies()
	await FloorManager.breathe(self)
	_make_fish()
	_make_spray()
	_splash = loop("loop_penthouse_terrace_fountain", Vector3(0, SURFACE, 0), -15.0, 10.0)
	var wheel := pivot(Vector3(0.0, 0.3, 1.12))
	part(Shapes.tube(PackedVector3Array(GreenhouseParts.circle(0.036, 16)), 0.005, Blocks.material("#5d4a30 r0.45 m0.8"), 6), Vector3(0, 0, 0.03), wheel)
	for i: int in 3:
		var way := Vector3(cos(i * PI / 3.0), sin(i * PI / 3.0), 0) * 0.036
		tube([way + Vector3(0, 0, 0.03), -way + Vector3(0, 0, 0.03)], 0.0035, "#5d4a30 r0.45 m0.8", wheel)
	tube([Vector3(0, 0, -0.02), Vector3(0, 0, 0.036)], 0.007, "#5d4a30 r0.45 m0.8", wheel)
	_tap = handle("", Vector3(0.13, 0.13, 0.1), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		play(not running)
		sound("greenhouse_valve", wheel.position, -14.0, 1.4)
		create_tween().tween_property(wheel, ^"rotation:z", wheel.rotation.z + (2.4 if running else -2.4), 0.6), wheel)
	for side: float in [-1.0, 1.0]:
		handle("Touch the water", Vector3(0.7, 0.16, 1.3), Vector3(side * 0.6, SURFACE + 0.04, 0), func(player: Player) -> void: touch(to_local(player.global_position)))
	play(true)
	set_process(false)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(func() -> void: set_process(_player_is_near()))
	add_child(timer)
	Blocks.light_from_probes(self)


func _player_is_near() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	return player != null and player.global_position.distance_to(global_position) < NEAR


func _make_water() -> void:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/penthouse/terrace_water.gdshader") as Shader
	look.set_shader_parameter(&"clear", 0.7)
	look.set_shader_parameter(&"ripple", 0.22)
	look.set_shader_parameter(&"glow", 0.16)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(look)
	tool.set_normal(Vector3.UP)
	for ring: int in 8:
		for side: int in 36:
			for step: Vector2i in [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
				var angle := TAU * (side + step.x) / 36.0
				tool.add_vertex(Vector3(cos(angle), 0, sin(angle)) * WIDE * (ring + step.y) / 8.0)
	part(tool.commit(), Vector3(0, SURFACE, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 3: # Rings that spread where the water is touched.
		var ring := TorusMesh.new()
		ring.inner_radius = 0.095
		ring.outer_radius = 0.1
		ring.rings = 28
		ring.ring_segments = 4
		ring.material = Blocks.material("#dff0f0 r0.05 a0.35")
		var node := part(ring, Vector3(0, SURFACE + 0.004, 0))
		node.hide()
		_rings.append(node)


func _make_lilies() -> void:
	var b := GreenhouseFoliage.new(31)
	var green := Color("3f6f45")
	for spot: Array in [[0.55, 0.45, 0.17], [0.72, 0.2, 0.12], [-0.62, 0.42, 0.15], [-0.5, 0.66, 0.11], [-0.66, -0.38, 0.17], [0.5, -0.62, 0.14], [0.27, -0.74, 0.1]]:
		var at := Vector3(spot[0], SURFACE + 0.006, spot[1])
		var turn := float(spot[0]) * 7.0
		var sides := 14
		for i: int in sides - 1: # A round leaf with a notch, which is where it is joined.
			var one := turn + TAU * i / sides
			var two := turn + TAU * (i + 1) / sides
			var middle := (one + two) / 2.0
			b.leaf(Transform3D(Basis(Vector3.UP, middle), at), float(spot[2]), float(spot[2]) * TAU / sides * 1.25, 0.0, b.shade(green, 0.07), Color("5d8a4c"), [0.15, 0.55, 1.0, 0.9])
	part(b.finish(0.5), Vector3.ZERO)
	var flowers := Flora.new(12)
	for spot: Array in [[0.44, 0.3, "f4e6ea"], [-0.7, 0.2, "fbf6ec"], [0.36, -0.5, "e8b8c8"]]:
		for layer: int in 3:
			flowers.flower(Transform3D(Basis(Vector3.UP, layer * 0.35), Vector3(spot[0], SURFACE + 0.012 + layer * 0.004, spot[1])), 8 - layer, 0.075 - layer * 0.014, 0.034, 0.85 - layer * 0.27, Color(String(spot[2])).darkened(0.06 * layer))
	part(flowers.mesh(Flora.material(0.4, 0.0, 0.2)), Vector3.ZERO)


func _make_fish() -> void:
	_fish = pivot(Vector3.ZERO)
	part(Shapes.sphere(Vector3(0.042, 0.05, 0.12), Blocks.material(ORANGE), 16), Vector3.ZERO, _fish)
	for side: float in [-1.0, 1.0]:
		ball(0.005, Vector3(side * 0.017, 0.008, 0.044), "#0a0a0a r0.1", _fish)
		var fin := part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.035, -0.012), Vector2(0.03, -0.028), Vector2(0, -0.01)]), 0.002, Blocks.material(ORANGE)), Vector3(side * 0.018, -0.008, 0.012), _fish)
		fin.rotation = Vector3(PI / 2.0, 0.0 if side > 0.0 else PI, 0)
	_tail = pivot(Vector3(0, 0, -0.054), _fish)
	var veil := part(Shapes.prism(PackedVector2Array([Vector2(0.008, 0), Vector2(-0.05, 0.034), Vector2(-0.075, 0.03), Vector2(-0.05, 0), Vector2(-0.075, -0.03), Vector2(-0.05, -0.034)]), 0.002, Blocks.material(ORANGE)), Vector3.ZERO, _tail)
	veil.rotation.y = -PI / 2.0
	var back := part(Shapes.prism(PackedVector2Array([Vector2(-0.03, 0.018), Vector2(0.02, 0.02), Vector2(-0.01, 0.045), Vector2(-0.035, 0.04)]), 0.002, Blocks.material(ORANGE)), Vector3.ZERO, _fish)
	back.rotation.y = -PI / 2.0


## Thin arcs of water from the lily in the middle.
func _make_spray() -> void:
	_spray = pivot(Vector3.ZERO)
	var pieces: Array[Array] = []
	for i: int in JETS:
		var turn := TAU * i / JETS + 0.3
		var path := PackedVector3Array()
		for step: int in 13:
			var t := step / 12.0
			var out := 0.05 + 0.44 * t
			path.append(Vector3(cos(turn) * out, 1.0 + 0.62 * t - 1.2 * t * t, sin(turn) * out))
		pieces.append([Shapes.tube(path, 0.0036, Blocks.material("#e4f4f4 r0.05 a0.45"), 5), Vector3.ZERO])
	part(Ironwork.join(pieces, "rest_salon_spray"), Vector3.ZERO, _spray).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func play(now: bool) -> void:
	running = now
	_spray.visible = now
	_tap.prompt = "Stop the fountain" if now else "Start the fountain"
	if now:
		_splash.play()
	else:
		_splash.stop()


## Rings spread from the edge nearest the player, and the fish comes to see.
func touch(from: Vector3) -> void:
	var at := Vector3(from.x, 0, from.z).normalized() * 0.7
	sound("greenhouse_ripple", at + Vector3.UP * SURFACE, -10.0)
	for i: int in _rings.size():
		var ring := _rings[i]
		ring.position = Vector3(at.x, SURFACE + 0.004, at.z)
		ring.scale = Vector3.ONE * 0.1
		var spread := create_tween()
		spread.tween_interval(i * 0.28)
		spread.tween_callback(ring.show)
		spread.tween_property(ring, ^"scale", Vector3.ONE * 2.6, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		spread.tween_callback(ring.hide)
	_round = atan2(at.x, at.z) - 0.6
	Captions.say(self, "Cold, and very clear. There is no fish in it." if not seen else "Something orange, at the edge of things. There is no fish in it.")


func fish_is_there() -> bool:
	return _fish.visible


func _process(delta: float) -> void:
	_round += delta * 0.42
	var way := 0.74 + 0.07 * sin(_round * 3.0)
	var at := Vector3(sin(_round) * way, SURFACE - 0.05, cos(_round) * way)
	_fish.position = at
	_fish.rotation.y = _round + PI / 2.0 + 0.12 * sin(_round * 9.0)
	_tail.rotation.y = 0.55 * sin(_round * 24.0)
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var look := (-camera.global_basis.z).dot((_fish.global_position - camera.global_position).normalized())
	var shy := look > SHY
	_there = move_toward(_there, 0.0 if shy else 1.0, delta * (9.0 if shy else 0.8))
	_fish.visible = _there > 0.05
	_fish.scale = Vector3.ONE * maxf(_there, 0.05)
	if _fish.visible and look > 0.75:
		seen = true


func capture() -> Variant:
	return {"running": running, "seen": seen}


func restore(state: Variant) -> void:
	seen = bool((state as Dictionary).get("seen", false))
	play(bool((state as Dictionary).get("running", true)))
