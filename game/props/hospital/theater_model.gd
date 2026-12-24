extends Prop
## A teaching model in the manner of the old French makers: painted paper and glue on a
## turned stand, which comes apart leaf by leaf. `what` is "eye", "flower" or "heart".

@export var what := "flower"

const WHITE := "#e8dcc0 r0.45"
const GOLD := "#c9973a r0.3 m0.8"
const TITLES: Dictionary[String, String] = {"eye": "the paper eye", "flower": "the paper poppy", "heart": "the paper heart"}
const STAND := 0.122

## How many leaves are open.
var opened := 0
var spin := 0.0

var _body: Node3D
var _leaves: Array[Node3D] = []
var _shut: Array[Transform3D] = []
var _wide: Array[Transform3D] = []
var _texts: Array[String] = []
var _station: PropStation
var _beat: AudioStreamPlayer3D
var _time := 0.0


func _ready() -> void:
	remember()
	_body = pivot(Vector3(0, STAND, 0))
	match what:
		"eye":
			_make_eye()
		"flower":
			_make_flower()
		"heart":
			_make_heart()
			_beat = loop("loop_hospital_theater_heart", Vector3(0, 0.3, 0), -14.0, 5.0)
			Hospital.listen_to(self, "loop_hospital_theater_heart", "It is only paper. It keeps very good time.")
	_station = station("Take apart " + TITLES[what], "", Vector3(0.4, 0.52, 0.36), Vector3(0, 0.3, 0), Vector3(0.0, 0.56, 0.98), Vector3(0, 0.31, 0))
	_station.field_of_view = 48.0
	_station.pressed.connect(_press)
	_station.began.connect(func() -> void:
		set_process(true)
		_hint())
	_station.finished.connect(func() -> void:
		set_process(false)
		if _beat != null:
			_beat.stop())
	set_process(false)
	_set_opened(0, true)


func _press(event: InputEvent) -> void:
	if event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		if opened < _leaves.size():
			_set_opened(opened + 1)
			Captions.say(self, _texts[opened - 1])
		else:
			while opened > 0 and _station.in_use():
				_set_opened(opened - 1)
				await get_tree().create_timer(0.28, false).timeout
	elif event.is_action_pressed(&"extra") and opened > 0:
		_set_opened(opened - 1)


func _set_opened(count: int, instant := false) -> void:
	opened = clampi(count, 0, _leaves.size())
	for i: int in _leaves.size():
		var goal := _wide[i] if i < opened else _shut[i]
		if instant:
			_leaves[i].transform = goal
		elif not _leaves[i].transform.is_equal_approx(goal):
			var from := _leaves[i].transform
			var leaf := _leaves[i]
			create_tween().tween_method(func(t: float) -> void: leaf.transform = from.interpolate_with(goal, t), 0.0, 1.0, 0.75).set_trans(Tween.TRANS_BACK if i < opened else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if not instant:
		sound("hospital_theater_leaf", Vector3(0, 0.3, 0), -9.0, randf_range(0.9, 1.15))
	if _station != null:
		_hint()


func _hint() -> void:
	_station.say_hint("[A] [D]  Turn it      [E]  %s%s" % ["Next leaf" if opened < _leaves.size() else "Put it all back", "      [Q]  Last leaf back" if opened > 0 else ""])


func _process(delta: float) -> void:
	spin = wrapf(spin + _station.stick().x * delta * 1.8, -PI, PI)
	_body.rotation.y = spin
	if _beat == null:
		return
	var going := opened == _leaves.size()
	if going != _beat.playing:
		_time = 0.0
		if going:
			_beat.play()
		else:
			_beat.stop()
	if going: # Two knocks and a rest, 0.86 seconds, as in the sound.
		_time = fmod(_time + delta, 0.86)
		_body.scale = Vector3.ONE * (1.0 + 0.022 * exp(-pow((_time - 0.07) / 0.05, 2)) + 0.014 * exp(-pow((_time - 0.35) / 0.05, 2)))
	else:
		_body.scale = Vector3.ONE


## A leaf that turns round `at` when it opens. `way` is axis times angle.
func _leaf(at: Vector3, way: Vector3, slide: Vector3, text: String) -> Node3D:
	var node := pivot(at, _body)
	_leaves.append(node)
	_shut.append(Transform3D(Basis.IDENTITY, at))
	_wide.append(Transform3D(Basis(way.normalized(), way.length()) if way.length() > 0.001 else Basis.IDENTITY, at + slide))
	_texts.append(text)
	return node


## A bent sheet of painted paper with an outside and an inside. `shape` gives a point
## for u and v from 0 to 1.
func _sheet(us: int, vs: int, shape: Callable, outside: String, inside: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for face: int in 2:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i: int in us + 1:
			for j: int in vs + 1:
				tool.add_vertex(shape.call(float(i) / us, float(j) / vs))
		for i: int in us:
			for j: int in vs:
				var a := i * (vs + 1) + j
				var b := a + vs + 1
				for corner: int in ([a, b, a + 1, b, b + 1, a + 1] if face == 0 else [a, a + 1, b, b, a + 1, b + 1]):
					tool.add_index(corner)
		tool.generate_normals()
		tool.set_material(Blocks.material(outside if face == 0 else inside))
		tool.commit(mesh)
	return mesh


func _number(count: int, at: Vector3, parent: Node3D, dark := false) -> void:
	var label := words(str(count), 0.022, at, Color("2a1c08") if dark else Color("e8c060"), "serif_bold", parent)
	label.visibility_range_end = 4.0


# --- The eye: 30 cm across, looking along +Z


func _make_eye() -> void:
	const R := 0.15
	var middle := Vector3(0, 0.19, 0)
	tube([Vector3(0, -0.01, -0.02), Vector3(0, 0.05, -0.03)] as Array[Vector3], 0.012, GOLD, _body)
	var bowl := func(front: float, hole: float) -> Callable:
		return func(u: float, v: float) -> Vector3:
			var turn := u * TAU
			var tip := lerpf(hole, PI / 2.0, v)
			return Vector3(cos(turn) * sin(tip), sin(turn) * sin(tip), front * cos(tip)) * R
	# The back half stays: white outside, painted red and gold inside.
	part(_sheet(36, 12, bowl.call(-1.0, 0.0), "#c8553a r0.55", WHITE), middle, _body)
	for i: int in 7: # Its branching vessels, in gold and cobalt.
		var turn := i * TAU / 7.0 + 0.3
		var path: Array[Vector3] = []
		for step: int in 6:
			var tip := 0.12 + step * 0.25
			var bend := turn + 0.16 * sin(step * 1.9 + i)
			path.append(middle + Vector3(cos(bend) * sin(tip), sin(bend) * sin(tip), -cos(tip)) * (R - 0.003))
		tube(path, 0.0022, "#17307f r0.4" if i % 2 else GOLD, _body)
	tube([middle + Vector3(0, 0, -R + 0.01), middle + Vector3(0.01, -0.012, -R - 0.04), middle + Vector3(0.02, -0.03, -R - 0.09)] as Array[Vector3], 0.02, "#e0b860 r0.5", _body)
	for i: int in 4: # Its four straps
		var turn := i * PI / 2.0 + PI / 4.0
		var strap: Array[Vector3] = []
		for step: int in 6:
			var tip := 0.35 + step * 0.22
			strap.append(middle + Vector3(cos(turn) * sin(tip), sin(turn) * sin(tip), -cos(tip)) * (R + 0.004))
		tube(strap, 0.011, "#b8462e r0.55", _body)
	# The picture at the back, small and upside down.
	var picture := QuadMesh.new()
	picture.size = Vector2(0.062, 0.062)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/hospital_theater/poppy.webp") as Texture2D
	paint.roughness = 0.5
	picture.material = paint
	var tiny := part(picture, middle + Vector3(0, 0, -R + 0.018), _body)
	tiny.rotation.z = PI
	# The leaves, from the front.
	var window := _leaf(middle + Vector3(0, 0.062, 0.133), Vector3(-1.9, 0, 0), Vector3(0, 0.02, 0), "The window. Clear all through, with nothing in it, not even blood. It is fed by tears.")
	part(_sheet(28, 6, func(u: float, v: float) -> Vector3:
		return Vector3(cos(u * TAU) * sin(v * 0.95) * 0.079, sin(u * TAU) * sin(v * 0.95) * 0.079 - 0.062, cos(v * 0.95) * 0.079 - 0.045),
			"#dceaf4 r0.03 a0.28", "#dceaf4 r0.03 a0.2"), Vector3.ZERO, window)
	var curtain := _leaf(middle + Vector3(-0.064, 0, 0.128), Vector3(0, -2.0, 0), Vector3(-0.02, 0, 0.01), "The curtain. It opens in the dark and when we see somebody we like. Nobody does it on purpose.")
	part(_sheet(48, 2, func(u: float, v: float) -> Vector3:
		return Vector3(0.064 + cos(u * TAU) * lerpf(0.022, 0.063, v), sin(u * TAU) * lerpf(0.022, 0.063, v), -0.004 * v), "#2c5cc0 r0.35", "#241510 r0.8"), Vector3.ZERO, curtain)
	for i: int in 32:
		var turn := i * TAU / 32.0
		tube([Vector3(0.064 + cos(turn) * 0.025, sin(turn) * 0.025, 0.0012), Vector3(0.064 + cos(turn) * 0.058, sin(turn) * 0.058, -0.002)] as Array[Vector3], 0.0011, GOLD if i % 2 else "#9cc0f0 r0.4", curtain)
	var shell := _leaf(middle + Vector3(-R, 0, 0), Vector3(0, -1.75, 0), Vector3.ZERO, "The white. It is only the wall of the house.")
	part(_sheet(36, 10, bowl.call(1.0, 0.44), "#a83a28 r0.6", WHITE), Vector3(R, 0, 0), shell)
	_number(3, Vector3(R + 0.09, 0.062, 0.108), shell, true)
	var lens := _leaf(middle + Vector3(0, 0, 0.085), Vector3.ZERO, Vector3(0.13, 0.05, 0.12), "The lens. It leans in to look at something small, and leans back to look at the sea.")
	part(Shapes.sphere(Vector3(0.094, 0.094, 0.05), Blocks.material("#e8e4c8 r0.03 a0.55")), Vector3.ZERO, lens)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.046, -0.004), Vector2(0.051, 0), Vector2(0.046, 0.004)]), Blocks.material(GOLD)), Vector3.ZERO, lens).rotation.x = PI / 2.0
	var jelly := _leaf(middle + Vector3(0, 0, -0.015), Vector3.ZERO, Vector3(0.0, 0.0, 0.26), "And at the back, a very small picture, upside down. The rest is done by somebody else.")
	part(Shapes.sphere(Vector3(0.24, 0.24, 0.2), Blocks.material("#b8d8f0 r0.02 a0.16")), Vector3.ZERO, jelly)
	_wide[4] = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.55), middle + Vector3(-0.02, -0.2, 0.17))


# --- The poppy: a bud that opens


func _make_flower() -> void:
	tube([Vector3(0, -0.01, 0), Vector3(0.004, 0.05, 0.004), Vector3(-0.002, 0.12, 0)] as Array[Vector3], 0.009, "#4a7a3a r0.5", _body)
	for i: int in 9: # Hairs on the stem
		var turn := i * 2.4
		tube([Vector3(0, 0.02 + i * 0.01, 0), Vector3(cos(turn) * 0.024, 0.026 + i * 0.01, sin(turn) * 0.024)] as Array[Vector3], 0.0008, "#8aa860 r0.6", _body)
	lathe([Vector2(0.0, 0.1), Vector2(0.022, 0.112), Vector2(0.032, 0.126), Vector2(0.018, 0.134), Vector2(0, 0.136)] as Array[Vector2], Vector3.ZERO, "#5a8a44 r0.5", _body)
	var says := [
		"One. It was folded in there like a handkerchief in a pocket, and never ironed.",
		"Two. A day or so is all it gets, so it is red.",
		"Three. The black at the foot is a landing place, for guests.",
		"Four. Doctors draw it at the top of a page and mean: let them sleep.",
	]
	for i: int in 4:
		var turn := i * PI / 2.0 + 0.4
		var way := Vector3(sin(turn), 0, cos(turn))
		var axis := Vector3.UP.cross(way)
		var foot := Vector3(0, 0.13, 0) + way * 0.012
		var petal := _leaf(foot, axis * (1.05 if i % 2 else 1.22), Vector3(0, -0.002 * i, 0), says[i])
		var big := 1.0 if i % 2 else 1.1
		var shape := func(u: float, v: float) -> Vector3:
			var spread := (u - 0.5) * 2.0
			var a := spread * lerpf(0.5, 1.02, sin(v * PI * 0.62)) + turn
			var out := (0.012 + 0.098 * sin(v * PI * 0.60)) * big
			var ripple := 0.007 * v * v * sin(spread * 9.0 + i * 2.0) + 0.003 * v * sin(spread * 23.0)
			var rim := 1.0 - 0.17 * spread * spread * v
			return Vector3(sin(a) * (out + ripple), 0.215 * big * v * rim, cos(a) * (out + ripple)) - way * 0.012
		part(_sheet(22, 14, shape, "#d83a24 r0.42", "#c22a1a r0.42"), Vector3.ZERO, petal)
		var blot := func(u: float, v: float) -> Vector3:
			var at: Vector3 = shape.call(0.5 + (u - 0.5) * 0.62 * (1.0 - 0.5 * v * v), 0.03 + v * 0.3)
			return at - (at + way * 0.012).slide(Vector3.UP).normalized() * 0.0016
		part(_sheet(8, 5, blot, "#1a1020 r0.4", "#1a1020 r0.4"), Vector3.ZERO, petal)
		_number(i + 1, foot * 0.0 + way * 0.123 * big + Vector3(0, 0.13, 0), petal)
		(petal.get_child(petal.get_child_count() - 1) as Node3D).rotation.y = turn
	var fringe := _leaf(Vector3(0, 0.14, 0), Vector3.ZERO, Vector3(0, 0.13, 0), "Five. A ring of dust, dark blue. It gets on everything, which is the idea.")
	for i: int in 34:
		var turn := i * 2.39996
		var far := 0.036 + 0.016 * fmod(i * 0.618, 1.0)
		var tip := Vector3(cos(turn) * far, 0.05 + 0.018 * fmod(i * 0.37, 1.0), sin(turn) * far)
		tube([Vector3(cos(turn) * 0.022, 0.0, sin(turn) * 0.022), Vector3(cos(turn) * far * 0.8, tip.y * 0.6, sin(turn) * far * 0.8), tip] as Array[Vector3], 0.0011, "#3a2a50 r0.5", fringe)
		part(Shapes.sphere(Vector3(0.007, 0.011, 0.007), Blocks.material("#2a2c60 r0.6"), 8), tip, fringe)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.021, -0.003), Vector2(0.024, 0), Vector2(0.021, 0.003)]), Blocks.material(GOLD)), Vector3.ZERO, fringe)
	# The pod: the back half stays, with its seeds, and the front half opens like a cupboard.
	var half := func(side: float) -> Callable:
		return func(u: float, v: float) -> Vector3:
			var a := (u - 0.5) * PI
			var out := 0.029 * sin(PI * (0.1 + 0.8 * v)) * (1.0 + 0.045 * cos(a * 18.0))
			return Vector3(sin(a) * out, 0.068 * v, side * cos(a) * out)
	part(_sheet(20, 12, half.call(-1.0), "#e8d8a0 r0.6", "#7a9a5a r0.45"), Vector3(0, 0.138, 0), _body)
	lathe([Vector2(0.0, 0.2), Vector2(0.03, 0.203), Vector2(0.034, 0.207), Vector2(0.028, 0.212), Vector2(0, 0.214)] as Array[Vector2], Vector3.ZERO, "#c8a850 r0.5", _body)
	for i: int in 5: # Shelves of seeds
		box(Vector3(0.0016, 0.05, 0.018), Vector3((i - 2) * 0.0095, 0.172, -0.011), "#d8c480 r0.6", _body)
		for j: int in 5:
			part(Shapes.sphere(Vector3(0.0048, 0.0048, 0.0048), Blocks.material("#20242c r0.5"), 6), Vector3((i - 2) * 0.0095 + 0.003, 0.152 + j * 0.0098, -0.003), _body)
	var door := _leaf(Vector3(-0.029, 0.138, 0), Vector3(0, -2.1, 0), Vector3.ZERO, "Six. The seed box. It shakes them out through small windows under the roof, a few at a time, like a night nurse with the peppermints.")
	part(_sheet(20, 12, half.call(1.0), "#7a9a5a r0.45", "#e8d8a0 r0.6"), Vector3(0.029, 0, 0), door)


# --- The heart: a house with four rooms


func _heart_edge(turn: float) -> Vector2:
	var y := sin(turn)
	return Vector2(cos(turn) * 0.145 * (0.70 + 0.30 * y) - 0.03 * (1.0 - y) * 0.5 - 0.0, 0.165 * y * (1.0 if y < 0.0 else 0.86))


func _make_heart() -> void:
	const CORAL := "#c8432c r0.42"
	const COBALT := "#2448a8 r0.4"
	var middle := Vector3(0, 0.2, 0)
	tube([Vector3(0, -0.01, 0), Vector3(-0.01, 0.05, 0)] as Array[Vector3], 0.013, GOLD, _body)
	var dome := func(side: float, deep: float) -> Callable:
		return func(u: float, v: float) -> Vector3:
			var edge := _heart_edge(u * TAU)
			return Vector3(edge.x * v, edge.y * v, side * deep * sqrt(maxf(1.0 - v * v, 0.0)))
	part(_sheet(44, 12, dome.call(-1.0, 0.085), "#e8c8a0 r0.6", CORAL), middle, _body)
	# The great pipes on top.
	tube([middle + Vector3(0.02, 0.10, -0.01), middle + Vector3(0.02, 0.185, -0.012), middle + Vector3(-0.012, 0.225, -0.018), middle + Vector3(-0.055, 0.215, -0.03), middle + Vector3(-0.075, 0.165, -0.045)] as Array[Vector3], 0.023, CORAL, _body)
	for i: int in 3:
		tube([middle + Vector3(0.012 - i * 0.025, 0.215, -0.016), middle + Vector3(0.014 - i * 0.029, 0.262, -0.014)] as Array[Vector3], 0.0085, CORAL, _body)
	tube([middle + Vector3(-0.035, 0.10, 0.015), middle + Vector3(-0.02, 0.155, 0.012), middle + Vector3(0.02, 0.18, -0.03), middle + Vector3(0.075, 0.185, -0.04)] as Array[Vector3], 0.02, COBALT, _body)
	tube([middle + Vector3(-0.085, 0.08, -0.01), middle + Vector3(-0.088, 0.2, -0.012)] as Array[Vector3], 0.017, COBALT, _body)
	# Inside: a cream wall with four painted rooms.
	var wall := PackedVector2Array()
	for i: int in 44:
		wall.append(_heart_edge(i * TAU / 44.0) * 0.965)
	part(Shapes.prism(wall, 0.006, Blocks.material("#efe0bc r0.7")), middle + Vector3(0, 0, 0.0), _body)
	var papers := ["#8fa6d8 r0.8", "#e0a088 r0.8", "#5a78c0 r0.8", "#d0705a r0.8"]
	var spots: Array[Vector2] = [Vector2(-0.062, 0.062), Vector2(0.056, 0.062), Vector2(-0.058, -0.04), Vector2(0.03, -0.045)]
	for i: int in 4:
		var wide := 0.088 if i < 2 else 0.078
		var tall := 0.082 if i < 2 else 0.09
		var room := middle + Vector3(spots[i].x, spots[i].y, 0.004)
		rounded(Vector3(wide, tall, 0.003), 0.001, room, papers[i], _body)
		box(Vector3(wide, 0.006, 0.02), room + Vector3(0, -tall / 2.0, 0.009), "#6a3d1e r0.5", _body)
		box(Vector3(wide - 0.012, 0.0015, 0.013), room + Vector3(0, -tall / 2.0 + 0.004, 0.009), ["#17307f r0.9", "#7a2418 r0.9", "#17307f r0.9", "#7a2418 r0.9"][i], _body)
		_number(i + 1, room + Vector3(-wide / 2.0 + 0.014, tall / 2.0 - 0.016, 0.003), _body, i < 2)
	# What stands in them: a coat stand, a chair, a stair and a lit window.
	tube([middle + Vector3(-0.076, 0.024, 0.014), middle + Vector3(-0.076, 0.07, 0.014)] as Array[Vector3], 0.0013, "#3a2418 r0.5", _body)
	tube([middle + Vector3(-0.084, 0.072, 0.014), middle + Vector3(-0.076, 0.066, 0.014), middle + Vector3(-0.068, 0.072, 0.014)] as Array[Vector3], 0.0013, "#3a2418 r0.5", _body)
	ball(0.006, middle + Vector3(-0.084, 0.076, 0.014), "#14100e r0.6", _body)
	rounded(Vector3(0.022, 0.004, 0.012), 0.001, middle + Vector3(0.07, 0.038, 0.014), "#6a3d1e r0.5", _body)
	rounded(Vector3(0.022, 0.026, 0.003), 0.001, middle + Vector3(0.07, 0.05, 0.008), "#6a3d1e r0.5", _body)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.002, 0.014, 0.01), middle + Vector3(0.07 + side * 0.009, 0.03, 0.014), "#6a3d1e r0.5", _body)
	for i: int in 6:
		box(Vector3(0.012, 0.007 * (i + 1), 0.014), middle + Vector3(-0.09 + i * 0.012, -0.082 + 0.0035 * (i + 1), 0.012), "#8a5a34 r0.6", _body)
	box(Vector3(0.026, 0.034, 0.002), middle + Vector3(0.044, -0.034, 0.0065), "#ffd880 r0.5 g1.5", _body)
	box(Vector3(0.0018, 0.034, 0.003), middle + Vector3(0.044, -0.034, 0.0075), "#6a3d1e r0.5", _body)
	box(Vector3(0.026, 0.0018, 0.003), middle + Vector3(0.044, -0.034, 0.0075), "#6a3d1e r0.5", _body)
	# The front of the house.
	var front := _leaf(middle + Vector3(-0.15, 0, 0.0), Vector3(0, -2.0, 0), Vector3.ZERO, "The front of the house. Everybody draws it as a valentine. It is more of a boarding house.")
	part(_sheet(44, 12, dome.call(1.0, 0.1), "#c85038 r0.4", "#f0d8b0 r0.7"), Vector3(0.15, 0, 0), front)
	for i: int in 5: # Vessels painted on the front, in relief.
		var path: Array[Vector3] = []
		for step: int in 7:
			var v := 0.94 - step * 0.13
			var turn := 1.75 - i * 0.1 + (i - 2) * step * 0.17 + 0.18 * sin(step + i)
			var edge := _heart_edge(turn) * v
			path.append(Vector3(0.15 + edge.x, edge.y - step * 0.019 * (1.0 - v), 0.1 * sqrt(1.0 - v * v) + 0.001))
		tube(path, 0.0032 - 0.0003 * absf(i - 2), COBALT if i % 2 else GOLD, front)
	var doors_text := "Four rooms, and a door on each that opens only outward. Nobody has to be told which way to go."
	var latch := _leaf(middle, Vector3.ZERO, Vector3(0, 0, 0.001), doors_text)
	for place: Array in [[Vector3(-0.03, 0.045, 0.012), 1.0], [Vector3(0.024, 0.045, 0.012), -1.0], [Vector3(-0.028, -0.055, 0.012), 1.0], [Vector3(0.0, -0.06, 0.012), -1.0]]:
		var gate := pivot(place[0], latch)
		rounded(Vector3(0.018, 0.036, 0.0025), 0.001, Vector3(0.009 * float(place[1]), 0, 0), "#f0e4c4 r0.5", gate)
		ball(0.0018, Vector3(0.015 * float(place[1]), 0, 0.002), GOLD, gate)
	var key := _leaf(middle + Vector3(-0.004, 0.004, 0.012), Vector3(0, 0, 4.5), Vector3(0, 0, 0.004), "And a key in the hall. Seventy to the minute, day and night, and nobody has ever seen who winds it.")
	cylinder(0.0035, 0.022, Vector3(0, 0, 0.006), GOLD, key).rotation.x = PI / 2.0
	for side: float in [-1.0, 1.0]:
		part(Shapes.lathe(PackedVector2Array([Vector2(0.005, -0.0015), Vector2(0.0085, 0), Vector2(0.005, 0.0015)]), Blocks.material(GOLD)), Vector3(side * 0.008, 0, 0.017), key).rotation.x = PI / 2.0


func capture() -> Variant:
	return opened


func restore(state: Variant) -> void:
	_set_opened(int(state), true)
