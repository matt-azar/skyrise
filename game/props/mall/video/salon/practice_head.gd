extends "res://game/props/mall/video/shop.gd"
## Debra, a practice head. Cut, grow, color and curl her hair, then ring the
## bell and hear what people think. Every lock is one of one mesh's copies.

const LOCKS := 430
const TURN := 2.2
const TOOLS: Array[String] = ["Scissors", "Clippers", "Tonic", "Color", "Curler"]
const PAINTS: Array[String] = ["5a3420", "f0c050", "181420", "e8482c", "ff70c0", "1f8a86", "f4f0e6", "5638a8"]
const HEAD := Vector3(0, 0.36, 0)
const REACH := 0.05

var tool := 0
var paint := 1
var cut := 0

var _station: PropStation
var _turn_table: Node3D
var _hair: MultiMesh
var _lengths: PackedFloat32Array = []
var _colors: PackedInt32Array = []
var _curls: PackedFloat32Array = []
var _roots: Array[Vector3] = []
var _cursor := Vector2(0, 0.1)
var _tools: Array[Node3D] = []
var _hand: Node3D
var _buzz: AudioStreamPlayer3D
var _voice: Voice
var _falling: GPUParticles3D
var _snip := 0.0
var _dirty := false


func _ready() -> void:
	remember()
	_turn_table = pivot(Vector3.ZERO)
	_build_head()
	var lock := _lock_mesh()
	_hair = MultiMesh.new()
	_hair.transform_format = MultiMesh.TRANSFORM_3D
	_hair.use_colors = true
	_hair.mesh = lock
	_hair.instance_count = LOCKS
	var node := MultiMeshInstance3D.new()
	node.multimesh = _hair
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_turn_table.add_child(node)
	for i: int in LOCKS: # Spread evenly over the scalp, but not the face.
		var y := 1.0 - 1.45 * (i + 0.5) / LOCKS
		var way := i * 2.399963
		var root := Vector3(cos(way) * sqrt(1.0 - y * y), y, sin(way) * sqrt(1.0 - y * y))
		if root.z > 0.35 and root.y < 0.5 - absf(root.x) * 0.5:
			root = Vector3(root.x, root.y, -root.z * 0.8).normalized()
		_roots.append(root)
		_lengths.append(0.8 + 0.2 * sin(i * 3.7))
		_colors.append(0)
		_curls.append(0.0)
	_comb()
	_make_tools()
	_buzz = loop("loop_mall_v_clippers", HEAD, -12.0, 7.0)
	_voice = Voice.add_to(self, Vector3(0, 0.5, 0), -2.0)
	_falling = _make_falling()
	_station = station("Do Debra's hair", _hint(), Vector3(0.44, 0.5, 0.2), Vector3(0, 0.32, 0.14), HEAD + Vector3(0, 0.08, 0.66), HEAD + Vector3(0, 0.03, 0))
	_station.field_of_view = 52.0
	_station.pressed.connect(_pressed)
	_station.began.connect(func() -> void: _hold(tool))
	_station.finished.connect(func() -> void:
		_hold(-1)
		_buzz.stop()
		_falling.emitting = false)


func capture() -> Variant:
	return {"long": Array(_lengths).map(func(one: float) -> float: return snappedf(one, 0.01)), "color": Array(_colors), "curl": Array(_curls).map(func(one: float) -> float: return snappedf(one, 0.01))}


func restore(state: Variant) -> void:
	if not state is Dictionary or (state.get("long", []) as Array).size() != LOCKS:
		return
	for i: int in LOCKS:
		_lengths[i] = float(state.long[i])
		_colors[i] = int(state.color[i])
		_curls[i] = float(state.curl[i])
	_comb()


func _hint() -> String:
	return "[1-5]  %s      [Mouse]  Move      [Space]  Use      [A] [D]  Turn her      [W] [S]  Next color      [Q]  Ask for an opinion" % ", ".join(TOOLS)


func _build_head() -> void:
	var skin := "#e8c0a4 r0.45"
	lathe([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.095, 0.02), Vector2(0.06, 0.05), Vector2(0.048, 0.1), Vector2(0.047, 0.17), Vector2(0, 0.2)], Vector3(0, 0.06, -0.01), skin, _turn_table)
	part(Shapes.sphere(Vector3(0.17, 0.215, 0.195), Blocks.material(skin)), HEAD, _turn_table)
	part(Shapes.sphere(Vector3(0.13, 0.12, 0.13), Blocks.material(skin)), HEAD + Vector3(0, -0.075, 0.025), _turn_table)
	part(Shapes.sphere(Vector3(0.026, 0.05, 0.04), Blocks.material(skin)), HEAD + Vector3(0, -0.022, 0.1), _turn_table)
	for side: float in [-1.0, 1.0]:
		part(Shapes.sphere(Vector3(0.018, 0.045, 0.03), Blocks.material(skin)), HEAD + Vector3(side * 0.087, -0.02, 0.0), _turn_table)
		part(Shapes.sphere(Vector3(0.034, 0.016, 0.012), Blocks.material("#f8f4ec r0.2")), HEAD + Vector3(side * 0.035, 0.004, 0.089), _turn_table)
		ball(0.0065, HEAD + Vector3(side * 0.035, 0.004, 0.0925), "#2a4a5a r0.2", _turn_table)
		var brow := box(Vector3(0.036, 0.004, 0.006), HEAD + Vector3(side * 0.036, 0.024, 0.089), "#6a4a38 r0.8", _turn_table)
		brow.rotation.z = -side * 0.12
		ball(0.008, HEAD + Vector3(side * 0.091, -0.052, 0.0), "#f0b040 r0.2 m0.8", _turn_table)
	part(Shapes.sphere(Vector3(0.044, 0.014, 0.014), Blocks.material("#c83a54 r0.3")), HEAD + Vector3(0, -0.062, 0.089), _turn_table)
	cylinder(0.11, 0.06, Vector3(0, 0.03, 0), "#1d1f24 r0.4")
	words("DEBRA", 0.022, Vector3(0, 0.03, 0.112), Color("ffd8a0"), "sign")
	# The bell for opinions.
	lathe([Vector2(0.036, 0), Vector2(0.034, 0.012), Vector2(0.02, 0.026), Vector2(0, 0.03)], Vector3(0.24, 0.008, 0.12), "chrome")
	ball(0.006, Vector3(0.24, 0.042, 0.12), "chrome")
	handle("Ring for an opinion", Vector3(0.1, 0.09, 0.1), Vector3(0.24, 0.04, 0.12), func(_player: Player) -> void: _ask())


## A lock hangs from its root along +Y, thin at the end.
func _lock_mesh() -> Mesh:
	var made := Shapes.lathe(PackedVector2Array([Vector2(0.008, 0), Vector2(0.0098, 0.25), Vector2(0.0088, 0.65), Vector2(0.003, 0.95), Vector2(0, 1.0)]), null, 7)
	var strands := StandardMaterial3D.new()
	strands.vertex_color_use_as_albedo = true
	strands.vertex_color_is_srgb = true
	strands.roughness = 0.42
	(made as ArrayMesh).surface_set_material(0, strands)
	return made


## Lays every lock: up from the scalp, then over and down as it gets long.
func _comb() -> void:
	for i: int in LOCKS:
		var root := _roots[i]
		var from := HEAD + root * Vector3(0.082, 0.106, 0.094)
		var out := Vector3(root.x, root.y * 0.5, root.z).normalized()
		var long := maxf(_lengths[i], 0.02)
		var droop := clampf(long * 1.1, 0.0, 1.0) * (1.0 - _curls[i] * 0.75)
		var along := (out + Vector3(0, 0.55 * (1.0 - droop) - 1.6 * droop * (1.0 - maxf(root.y, 0.0) * 0.55), 0) + Vector3(root.x, 0, root.z) * _curls[i] * 1.2).normalized()
		if root.y > 0.75: # The crown parts to both sides.
			along = (along + Vector3(signf(root.x + 0.001) * 0.9, 0.1, -0.4)).normalized()
		var side := along.cross(Vector3.FORWARD if absf(along.z) < 0.9 else Vector3.RIGHT).normalized()
		var size := 0.02 + long * 0.15 * (1.0 - _curls[i] * 0.35)
		var thick := 1.0 + _curls[i] * 0.7
		_hair.set_instance_transform(i, Transform3D(Basis(side * thick, along * size, side.cross(along).normalized() * thick), from))
		_hair.set_instance_color(i, Color(PAINTS[_colors[i]]).darkened(0.16 * fposmod(i * 0.618, 1.0)))
	_dirty = false


func _make_tools() -> void:
	_hand = pivot(Vector3.ZERO)
	for i: int in TOOLS.size():
		var one := pivot(Vector3.ZERO, _hand)
		match i:
			0:
				for side: float in [-1.0, 1.0]:
					var blade := pivot(Vector3.ZERO, one)
					blade.name = "Blade%d" % (0 if side < 0 else 1)
					box(Vector3(0.007, 0.075, 0.002), Vector3(0, 0.035, side * 0.001), "chrome", blade)
					tube([Vector3(0, 0, 0), Vector3(-side * 0.014, -0.03, 0)], 0.003, "chrome", blade)
					var loop_ := TorusMesh.new()
					loop_.inner_radius = 0.01
					loop_.outer_radius = 0.014
					loop_.material = Blocks.material("#c84a78 r0.3")
					part(loop_, Vector3(-side * 0.02, -0.042, 0), blade).rotation.x = PI / 2.0
			1:
				rounded(Vector3(0.036, 0.11, 0.03), 0.01, Vector3(0, -0.05, 0), "#1f8a86 r0.3", one)
				box(Vector3(0.036, 0.012, 0.006), Vector3(0, 0.01, -0.008), "chrome", one)
			2:
				cylinder(0.018, 0.08, Vector3(0, -0.05, 0), "#d8a020 r0.15 a0.85", one)
				cylinder(0.008, 0.025, Vector3(0, 0.0, 0), "#1d1f24 r0.4", one)
			3:
				cylinder(0.02, 0.1, Vector3(0, -0.055, 0), "#f4ecd8 r0.3", one)
				cylinder(0.009, 0.014, Vector3(0, 0.002, 0), "#ff70c0 r0.3", one).name = "Cap"
			4:
				cylinder(0.009, 0.09, Vector3(0, 0.02, 0), "chrome", one)
				cylinder(0.013, 0.07, Vector3(0, -0.055, 0), "#5638a8 r0.4", one)
		one.rotation = Vector3(-0.5, 0, 0.5)
		one.hide()
		_tools.append(one)


func _hold(which: int) -> void:
	for i: int in _tools.size():
		_tools[i].visible = i == which


func _make_falling() -> GPUParticles3D:
	var bits := GPUParticles3D.new()
	bits.amount = 26
	bits.lifetime = 0.8
	bits.emitting = false
	bits.local_coords = false
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3(0, 0, 1)
	way.spread = 60.0
	way.initial_velocity_min = 0.05
	way.initial_velocity_max = 0.3
	way.gravity = Vector3(0, -2.4, 0)
	way.angular_velocity_max = 300.0
	bits.process_material = way
	bits.draw_pass_1 = Blocks.box_mesh(Vector3(0.002, 0.014, 0.002), "#5a3420 r0.8")
	add_child(bits)
	return bits


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_cursor += (event as InputEventMouseMotion).screen_relative * Vector2(0.0005, -0.0005)
		_cursor = _cursor.clamp(Vector2(-0.17, -0.2), Vector2(0.17, 0.2))
		return
	var pick := Captions.picked(event)
	if pick >= 0 and pick < TOOLS.size():
		tool = pick
		_hold(tool)
		sound("click", HEAD, -12.0, 1.2)
		_station.say_hint(_hint())
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		paint = posmod(paint + (1 if event.is_action_pressed(&"forward") else -1), PAINTS.size())
		((_tools[3].get_node(^"Cap") as MeshInstance3D).mesh as CylinderMesh).material = Blocks.material("#%s r0.3" % PAINTS[paint])
		sound("click", HEAD, -14.0, 1.4)
	elif event.is_action_pressed(&"extra"):
		_ask()


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	var stick := _station.stick()
	_turn_table.rotation.y += stick.x * TURN * delta
	_hand.position = HEAD + Vector3(_cursor.x, _cursor.y, 0.135)
	var using := _station.is_held()
	if using:
		_use(delta)
	_falling.emitting = using and tool < 2 and _snip > 0.0
	if (using and tool == 1) != _buzz.playing:
		if _buzz.playing:
			_buzz.stop()
		else:
			_buzz.play()
	_snip = maxf(_snip - delta, 0.0)
	if tool == 0:
		var gape := 0.32 * absf(sin(Time.get_ticks_msec() * 0.012)) if using else 0.2
		(_tools[0].get_node(^"Blade0") as Node3D).rotation.z = gape
		(_tools[0].get_node(^"Blade1") as Node3D).rotation.z = -gape
	if _dirty:
		_comb()


## Works on the locks whose tips or roots are under the tool, on the near side.
func _use(delta: float) -> void:
	var touched := 0
	for i: int in LOCKS:
		var place := _hair.get_instance_transform(i)
		var root := _turn_table.transform * place.origin
		var tip := _turn_table.transform * (place.origin + place.basis.y)
		var middle := (root + tip) / 2.0
		if maxf(root.z, tip.z) < -0.01:
			continue
		var spot := Vector2(_cursor.x, _cursor.y + HEAD.y)
		var close := minf(minf(Vector2(root.x, root.y).distance_to(spot), Vector2(tip.x, tip.y).distance_to(spot)), Vector2(middle.x, middle.y).distance_to(spot))
		if close > REACH:
			continue
		touched += 1
		match tool:
			0:
				if _lengths[i] > 0.12:
					_lengths[i] = maxf(_lengths[i] - delta * 0.9, 0.12)
					_snip = 0.12
			1:
				if _lengths[i] > 0.0:
					_lengths[i] = maxf(_lengths[i] - delta * 5.0, 0.0)
					_curls[i] = 0.0
					_snip = 0.12
			2:
				_lengths[i] = minf(_lengths[i] + delta * 0.8, 1.7)
			3:
				_colors[i] = paint
			4:
				_curls[i] = minf(_curls[i] + delta * 1.6, 1.0)
	_dirty = _dirty or touched > 0
	_falling.global_position = to_global(_hand.position)
	if _snip > 0.0:
		cut += 1
	if fmod(Time.get_ticks_msec() / 1000.0, 0.28) < delta and touched > 0:
		match tool:
			0:
				sound("mall_v_snip", _hand.position, -10.0, randf_range(0.9, 1.15))
			2, 3:
				sound("mall_v_spray", _hand.position, -14.0, randf_range(0.95, 1.1))
			4:
				sound("mall_v_sizzle", _hand.position, -16.0)


## What people would say, going by length, evenness, colors and curl.
func opinion() -> String:
	var total := 0.0
	var curly := 0.0
	var left := 0.0
	var right := 0.0
	var used := {}
	for i: int in LOCKS:
		total += _lengths[i]
		curly += _curls[i]
		used[_colors[i]] = int(used.get(_colors[i], 0)) + 1
		if _roots[i].x < 0.0:
			left += _lengths[i]
		else:
			right += _lengths[i]
	var many := used.values().filter(func(count: int) -> bool: return count > 12).size()
	var mean := total / LOCKS
	if mean < 0.06:
		return "bald"
	if many >= 4:
		return "many"
	if absf(left - right) / maxf(total, 0.1) > 0.22:
		return "uneven"
	if curly / LOCKS > 0.55:
		return "curly"
	if mean > 1.35:
		return "long"
	if mean < 0.35:
		return "short"
	if many >= 2:
		return "two_tone"
	if used.get(0, 0) == LOCKS:
		return "same"
	return "nice"


func _ask() -> void:
	sound("order_bell", Vector3(0.24, 0.04, 0.12), -6.0, 1.2)
	if _voice.is_speaking():
		return
	await wait(0.7)
	_voice.speak("mall_video/hair_" + opinion())
	fact("debra:" + opinion())
