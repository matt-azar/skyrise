class_name MobyMastheadCorpusants
extends Prop
## The links of the mainmast's lightning rod, brought to the gallery, and the corpusants
## that come to the yardarms and mastheads when somebody holds them. Once in a great
## while they come by themselves, and then without thunder or voices.

## The yards: which mast, height above the deck, half their length and how far ahead of the mast
## they hang. They follow YARDS in tools/assets/moby_ship_meshes.py, as do the masts.
const YARDS: Array[Array] = [[7.0, 3.98, 4.75, 0.42], [7.0, 6.55, 3.7, 0.62], [7.0, 8.45, 2.5, 0.5], [0.0, 3.98, 4.95, 0.44], [0.0, 6.45, 3.9, 0.72], [-11.8, 3.98, 4.1, 0.38], [-11.8, 6.55, 3.1, 0.55], [-11.8, 8.45, 2.1, 0.45]]
const BRACE := 9.0
const MASTHEADS: Array[Vector3] = [Vector3(-11.47, 8.52, 0), Vector3(0.33, 8.52, 0), Vector3(7.33, 8.52, 0)]
const MAST := Vector3(0.6, -4.2, 9.4) # The mainmast at the deck, from this storey's plan.
const COLD := Color("bcd0ff")
const TAKES := 3.2 # Seconds of holding on.
const BURNS := 16.0
const LINKS := 13

## From 0 to 1.
var burning := 0.0
var held := 0.0

var _station: PropStation
var _flames: MultiMeshInstance3D
var _glow: ShaderMaterial
var _lamp: OmniLight3D
var _hum: AudioStreamPlayer3D
var _left := 0.0
var _voice: Voice
var _far: Voice
var _next := 900.0
var _lines := 0
var _chain: Node3D
var _was_burning := false


func _ready() -> void:
	_chain = pivot(Vector3(0, 0, 0))
	var art := BowlingAssembly.new()
	var iron := "#33363a r0.45 m0.75"
	for i: int in LINKS:
		var a := 0.0 if i % 2 == 0 else 90.0
		var at := Vector3(0, 1.62 - i * 0.088, 0)
		var ring: Array[Vector3] = []
		for k: int in 11:
			var t := TAU * k / 10.0
			ring.append(at + Basis(Vector3.UP, deg_to_rad(a)) * Vector3(cos(t) * 0.022, sin(t) * 0.055, 0))
		art.tube(ring, 0.0065, iron, 6)
	art.tube([Vector3(0, 1.67, 0), Vector3(0.0, 3.2, 0.25), Vector3(0.6, 4.75, 1.6)], 0.006, iron, 5)
	part(art.build(), Vector3.ZERO, _chain)
	_station = station("Take hold of the lightning rod's links", "[Space]  Hold on      [Esc]  Let go", Vector3(0.24, 1.0, 0.24), Vector3(0, 1.2, 0), Vector3(-0.35, 1.6, -0.75), Vector3(1.6, 2.6, 5.0))
	MobyMastheadKit.turn_front(_station)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var by := (event as InputEventMouseMotion).screen_relative * -0.0016 * Settings.mouse_sensitivity
			_station.view.rotation = Vector3(clampf(_station.view.rotation.x + by.y, -0.7, 0.9), clampf(_station.view.rotation.y + by.x, -1.4, 1.4), 0))
	_station.began.connect(func() -> void: _station.view.rotation = Vector3(0.2, 0.25, 0))
	_station.finished.connect(func() -> void: held = 0.0)
	_hum = loop("loop_moby_masthead_corpusants", Vector3(2, 2.5, 3), -60.0, 34.0)
	_voice = Voice.add_to(self, Vector3(3, -2, 5), 0.0)
	_far = Voice.add_to(self, Vector3(-4, -3, 6), -2.0)
	_voice.earshot = 24.0
	_far.earshot = 24.0
	_make_flames()


func _make_flames() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1, 1)
	quad.center_offset = Vector3(0, 0.5, 0)
	_glow = ShaderMaterial.new()
	_glow.shader = load("res://game/props/moby/masthead_flame.gdshader") as Shader
	_glow.set_shader_parameter(&"sheet", load(MobyMastheadKit.FOLDER + "mist.png"))
	quad.material = _glow
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = YARDS.size() * 2 + MASTHEADS.size() * 3
	var from := MAST - _plan_place()
	var n := 0
	for yard: Array in YARDS:
		for side: float in [-1.0, 1.0]:
			var tip := Vector3(float(yard[0]) + float(yard[3]), float(yard[1]) + 0.03, 0) + Basis(Vector3.UP, deg_to_rad(BRACE)) * Vector3(0, 0, side * float(yard[2]))
			many.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(0.26, 0.78, 1)), from + tip))
			many.set_instance_custom_data(n, Color(float(n) * 0.37, 0, 0))
			n += 1
	for head: Vector3 in MASTHEADS:
		for k: int in 3:
			var lean := (k - 1) * 0.16
			many.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3(0.2, 0.5 if k != 1 else 0.7, 1)), from + head + Vector3(0.0 if k != 1 else -0.13, -absf(lean) * 0.3, lean)))
			many.set_instance_custom_data(n, Color(float(n) * 0.37, 0, 0))
			n += 1
	_flames = MultiMeshInstance3D.new()
	_flames.multimesh = many
	_flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flames.custom_aabb = AABB(from + Vector3(-13, 3.5, -5.5), Vector3(22, 7, 11))
	_flames.hide()
	add_child(_flames)
	_lamp = lamp(from + Vector3(0, 7.4, 0), COLD, 0.0, 13.0)
	_lamp.visible = false


## Where this prop stands on the plan, which is its place in the building without the height.
func _plan_place() -> Vector3:
	return Vector3(position.x, 0, position.z)


## Lights them. They burn for a while and go out by themselves.
func call_down(seconds := BURNS, thunder := true) -> void:
	_left = maxf(_left, seconds)
	if burning > 0.0:
		return
	burning = 0.001
	_flames.show()
	_lamp.visible = true
	_hum.play()
	if thunder:
		sound("moby_masthead_thunder", Vector3(4, 4, 12), -8.0)
	fact("moby_corpusants")


func _process(delta: float) -> void:
	if _station.is_held():
		if held <= 0.0:
			sound("moby_masthead_chain", Vector3(0, 1.3, 0), -8.0)
		held += delta
		_chain.position = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.004 * minf(held, 2.0)
		if held > TAKES:
			_left = maxf(_left, 6.0)
			if burning <= 0.0:
				call_down()
				_speak()
	elif held > 0.0:
		held = 0.0
		_chain.position = Vector3.ZERO
	if burning > 0.0:
		_left -= delta
		var leaping := held > TAKES + 5.0
		burning = move_toward(burning, 1.0 if _left > 0.0 else 0.0, delta * (0.5 if _left > 0.0 else 0.35))
		var tall := (2.6 if leaping else 1.0) * burning
		_glow.set_shader_parameter(&"burning", burning)
		var now := float(_glow.get_shader_parameter(&"tall")) if _glow.get_shader_parameter(&"tall") != null else 0.0
		_glow.set_shader_parameter(&"tall", lerpf(now, tall, 1.0 - exp(-4.0 * delta)))
		_lamp.light_energy = burning * (1.5 if leaping else 0.9) * (0.88 + 0.12 * sin(Time.get_ticks_msec() * 0.013))
		_hum.volume_db = linear_to_db(maxf(0.001, burning)) - 7.0
		if burning <= 0.0:
			_flames.hide()
			_lamp.visible = false
			_hum.stop()
	else:
		_next -= delta
		if _next <= 0.0:
			_next = randf_range(900.0, 1800.0)
			var player := get_viewport().get_camera_3d()
			# By themselves, only for somebody up here or on the deck.
			if player != null and player.global_position.distance_to(global_position) < 22.0 and player.global_position.z > 1.0 and player.global_position.y > global_position.y - 6.0:
				call_down(BURNS, false)


func _speak() -> void:
	_lines += 1
	if _lines % 2 == 1:
		_far.speak("moby_masthead/corpusants")
		await get_tree().create_timer(6.0, false).timeout
		if is_inside_tree() and burning > 0.0:
			_voice.speak("moby_masthead/white_flame")
	else:
		_far.speak("moby_masthead/mercy")
