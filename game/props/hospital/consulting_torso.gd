class_name HospitalConsultingTorso
extends HospitalConsultingProp
## A painted plaster man who comes apart. Each piece lies under others, so they come out
## and go back in order. Something that isn't his is behind the liver.

## Name, what must be out first, where it lies on the shelf, and how it is turned there.
const PIECES: Array[Array] = [
	["the front", [], Vector3(-0.44, 0.0, -0.01), Vector3.ZERO],
	["the lungs", [0], Vector3(0.33, 0.0, -0.05), Vector3.ZERO],
	["the heart", [0, 1], Vector3(0.36, 0.0, 0.11), Vector3(0, 0, 0)],
	["the liver", [0], Vector3(0.58, 0.0, -0.05), Vector3.ZERO],
	["the stomach", [0, 3], Vector3(0.6, 0.0, 0.1), Vector3.ZERO],
	["the long coil", [0], Vector3(0.82, 0.0, -0.04), Vector3.ZERO],
	["the kidneys", [0, 4, 5], Vector3(0.82, 0.0, 0.12), Vector3.ZERO],
]
const HOMES: Array[Vector3] = [Vector3(0, 0.03, 0.0), Vector3(0, 0.355, 0.012), Vector3(0.016, 0.345, 0.044), Vector3(-0.034, 0.262, 0.02), Vector3(0.05, 0.235, 0.014), Vector3(0, 0.08, 0.02), Vector3(0, 0.2, -0.004)]
const FLESH := "#dcb491 r0.7"
const SHELL: Array[Vector2] = [Vector2(0, 0), Vector2(0.14, 0.0), Vector2(0.15, 0.05), Vector2(0.136, 0.14), Vector2(0.131, 0.2), Vector2(0.15, 0.3), Vector2(0.17, 0.38), Vector2(0.175, 0.44), Vector2(0.15, 0.5), Vector2(0.09, 0.535), Vector2(0.056, 0.56), Vector2(0.053, 0.61), Vector2(0, 0.612)]
const GLASSES_AT := Vector3(-0.03, 0.3, 0.004)

var chosen := 0
var is_out: Array[bool] = [false, false, false, false, false, false, false]
var glasses_gone := false

var _station: PropStation
var _nodes: Array[Node3D] = []
var _glasses: MeshInstance3D
var _bob := 0.0


func _ready() -> void:
	remember()
	_station = station("Take him apart", "", Vector3(0.46, 0.64, 0.12), Vector3(0, 0.34, 0.12), Vector3(0.18, 0.52, 0.98), Vector3(0.18, 0.27, 0))
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void:
		_hint()
		set_process(true))
	_station.finished.connect(func() -> void:
		set_process(false)
		for i: int in _nodes.size():
			_nodes[i].position = _place(i))
	_station.pressed.connect(_pressed)
	set_process(false)
	_build()
	Hospital.listen_to(self, "loop_hospital_consulting_heard_hollow", "Plaster, and a slight rattle behind the liver.")
	FloorManager.when_complete(func() -> void: # Glasses that were lost again are where they were.
		if glasses_gone and recall("glasses", "") != "back" and not Hands.has(self, String(HospitalConsultingGlasses.ID)):
			glasses_gone = false
			_show_inside(is_out[0]))


func _build() -> void:
	var tray := BowlingAssembly.new()
	var outline := _outline(1.0)
	tray.prism(outline, 0.045, Vector3(0, 0.03, -0.045), PLASTER)
	tray.prism(_outline(0.86), 0.004, Vector3(0, 0.06, -0.021), "#c98f7e r0.75")
	var rim: Array[Vector3] = []
	for point: Vector2 in outline:
		rim.append(Vector3(point.x * 0.96, point.y * 0.98 + 0.036, -0.022))
	rim.append(rim[0])
	tray.tube(rim, 0.014, PLASTER, 8)
	for i: int in 9: # The spine, in low relief
		tray.rounded(Vector3(0.03, 0.026, 0.012), 0.005, Vector3(0, 0.14 + i * 0.042, -0.016), "#efe6cc r0.75")
	tray.text("DR. FARROW'S PATIENT MAN", 0.0125, Vector3(0, 0.015, 0.1335), INK, "sign")
	part(tray.build(), Vector3.ZERO)
	for i: int in PIECES.size():
		var node := pivot(HOMES[i])
		_nodes.append(node)
		var made := BowlingAssembly.new()
		_shape(i, made)
		part(made.build(), Vector3.ZERO, node)
	_glasses = part(HospitalConsultingGlasses.shape(), GLASSES_AT)
	_glasses.rotation = Vector3(0.1, 0, 0.35)
	_glasses.scale = Vector3(0.9, 0.9, 0.25) # Folded.
	_show_inside(false)


## The man from the front, from the hips up to the neck.
func _outline(size: float) -> PackedVector2Array:
	var half: Array[Vector2] = [Vector2(0.135, 0.0), Vector2(0.145, 0.05), Vector2(0.13, 0.14), Vector2(0.125, 0.2), Vector2(0.145, 0.3), Vector2(0.165, 0.38), Vector2(0.185, 0.44), Vector2(0.182, 0.485), Vector2(0.15, 0.515), Vector2(0.08, 0.535), Vector2(0.052, 0.555), Vector2(0.05, 0.61)]
	var made := PackedVector2Array()
	for point: Vector2 in half:
		made.append(point * size)
	half.reverse()
	for point: Vector2 in half:
		made.append(Vector2(-point.x, point.y) * size)
	return made


## What is inside, drawn on the outside in thin painted lines, as on a butcher's chart.
func _draw_insides(made: BowlingAssembly) -> void:
	var lines: Array[Array] = [["#9a3f30 r0.7", [Vector2(0.012, 0.47), Vector2(0.05, 0.488), Vector2(0.092, 0.45), Vector2(0.108, 0.36), Vector2(0.09, 0.325), Vector2(0.04, 0.345), Vector2(0.018, 0.4), Vector2(0.012, 0.47)]]]
	lines.append(["#9a3f30 r0.7", (lines[0][1] as Array).map(func(point: Vector2) -> Vector2: return Vector2(-point.x, point.y))])
	lines.append([COBALT, [Vector2(0, 0.575), Vector2(0, 0.5), Vector2(-0.006, 0.47)]])
	lines.append(["#b8483c r0.6", [Vector2(0.0, 0.42), Vector2(0.024, 0.428), Vector2(0.042, 0.408), Vector2(0.03, 0.375), Vector2(0.012, 0.358), Vector2(-0.008, 0.385), Vector2(0.0, 0.42)]])
	lines.append(["#7a4028 r0.7", [Vector2(-0.1, 0.27), Vector2(-0.09, 0.31), Vector2(-0.02, 0.312), Vector2(0.03, 0.296), Vector2(-0.03, 0.272), Vector2(-0.075, 0.25), Vector2(-0.1, 0.27)]])
	lines.append(["#b9782c r0.7", [Vector2(0.036, 0.295), Vector2(0.074, 0.29), Vector2(0.072, 0.25), Vector2(0.03, 0.232), Vector2(0.004, 0.24), Vector2(0.034, 0.26), Vector2(0.036, 0.295)]])
	var coil: Array[Vector2] = []
	for i: int in 41:
		var row := i / 8
		coil.append(Vector2((-0.06 if row % 2 == 0 else 0.06) * (1.0 - (i % 8) / 3.5), 0.208 - i * 0.0031))
	lines.append(["#c0705e r0.7", coil])
	for line: Array in lines:
		var path: Array[Vector3] = []
		var points: Array = line[1]
		var last := points.size() - 1
		var is_loop := (points[0] as Vector2).is_equal_approx(points[last])
		for i: int in last:
			var before: Vector2 = points[i - 1] if i > 0 else points[last - 1] if is_loop else points[0]
			var after: Vector2 = points[i + 2] if i + 2 <= last else points[1] if is_loop else points[last]
			for j: int in 5: # In short steps, to be round and follow the chest.
				path.append(_on_shell((points[i] as Vector2).cubic_interpolate(points[i + 1], before, after, j / 5.0)))
		path.append(_on_shell(points[last]))
		made.tube(path, 0.0016, line[0], 5)


## A point of the front, seen from before him.
func _on_shell(at: Vector2) -> Vector3:
	var above := 1
	while above < SHELL.size() - 2 and SHELL[above].y < at.y:
		above += 1
	var low := SHELL[above - 1]
	var high := SHELL[above]
	var half := lerpf(low.x, high.x, clampf((at.y - low.y) / maxf(high.y - low.y, 0.001), 0.0, 1.0))
	return Vector3(at.x, at.y, 0.62 * sqrt(maxf(half * half - at.x * at.x, 0.0)) + 0.0004)


func _shape(which: int, made: BowlingAssembly) -> void:
	match which:
		0: # A chest and belly in one shell, with a number painted on it.
			var shell := Shapes.lathe(PackedVector2Array(SHELL), null, 36, Vector2(1.0, 0.62))
			made.add(shell, Vector3.ZERO, FLESH)
			_draw_insides(made)
			for side: float in [-1.0, 1.0]:
				made.ball(Vector3(0.09, 0.1, 0.1), Vector3(side * 0.158, 0.462, -0.004), FLESH)
				made.tube([Vector3(side * 0.02, 0.527, 0.05), Vector3(side * 0.09, 0.522, 0.05), Vector3(side * 0.15, 0.505, 0.02)], 0.0075, FLESH, 7)
			made.ball(Vector3(0.012, 0.016, 0.006), Vector3(0, 0.13, 0.0855), "#b98a72 r0.8")
			_number(made, "1", Vector3(0.1, 0.06, 0.0745))
		1:
			for side: float in [-1.0, 1.0]:
				made.ball(Vector3(0.1, 0.165, 0.072), Vector3(side * 0.068, 0.085, 0), "#dba29a r0.55", Vector3(0, 0, side * 9))
				made.ball(Vector3(0.085, 0.09, 0.066), Vector3(side * 0.08, 0.038, 0.002), "#cf8f88 r0.55")
				for i: int in 3:
					made.tube([Vector3(side * 0.012, 0.13, 0.01), Vector3(side * 0.04, 0.115 - i * 0.03, 0.036), Vector3(side * 0.08, 0.1 - i * 0.034, 0.034)], 0.0028, "#efe6cc r0.7", 5)
			made.tube([Vector3(0, 0.215, 0.0), Vector3(0, 0.13, 0.006)], 0.011, "#efe6cc r0.7", 10)
			for i: int in 6:
				made.tube([Vector3(-0.011, 0.14 + i * 0.012, 0.008), Vector3(0, 0.14 + i * 0.012, 0.0135), Vector3(0.011, 0.14 + i * 0.012, 0.008)], 0.0022, "#d9c8a4 r0.7", 5)
			_number(made, "2", Vector3(-0.07, 0.11, 0.0375))
		2:
			made.ball(Vector3(0.07, 0.088, 0.055), Vector3(0, 0.044, 0), "#b8483c r0.45", Vector3(0, 0, 24))
			made.ball(Vector3(0.05, 0.045, 0.045), Vector3(-0.014, 0.07, 0.002), "#c75a4c r0.45")
			made.tube([Vector3(0.0, 0.07, 0), Vector3(0.0, 0.1, 0.002), Vector3(0.018, 0.112, 0), Vector3(0.032, 0.1, -0.004)], 0.0085, "#c9503f r0.45", 9)
			made.tube([Vector3(-0.022, 0.075, 0), Vector3(-0.022, 0.108, 0)], 0.007, COBALT, 9)
			made.tube([Vector3(0.012, 0.066, 0.024), Vector3(0.016, 0.045, 0.0275), Vector3(0.008, 0.02, 0.025)], 0.0022, "#e8c060 r0.6", 5)
			_number(made, "3", Vector3(-0.006, 0.042, 0.0295))
		3:
			made.ball(Vector3(0.17, 0.085, 0.066), Vector3(-0.005, 0.042, 0), "#96533a r0.4", Vector3(0, 0, 10))
			made.ball(Vector3(0.095, 0.08, 0.07), Vector3(-0.045, 0.042, 0), "#96533a r0.4")
			made.ball(Vector3(0.022, 0.04, 0.022), Vector3(-0.02, 0.012, 0.024), "#7f9a48 r0.4")
			_number(made, "4", Vector3(-0.045, 0.046, 0.0355))
		4:
			made.tube([Vector3(0.0, 0.092, 0), Vector3(0.004, 0.075, 0.002)], 0.012, "#e3b083 r0.5", 9)
			made.ball(Vector3(0.062, 0.088, 0.05), Vector3(0.012, 0.042, 0), "#e3b083 r0.5", Vector3(0, 0, -18))
			made.tube([Vector3(0.0, 0.016, 0.002), Vector3(-0.024, 0.008, 0.002), Vector3(-0.044, 0.02, 0)], 0.0135, "#e3b083 r0.5", 9)
			_number(made, "5", Vector3(0.014, 0.04, 0.026))
		5:
			var coil: Array[Vector3] = []
			for i: int in 73:
				var row := i / 12
				var along := (i % 12) / 11.0
				var side := 1.0 if row % 2 == 0 else -1.0
				coil.append(Vector3(side * lerpf(-0.062, 0.062, along), 0.112 - row * 0.0175 - 0.0175 * smoothstep(0.8, 1.0, along), 0.004 * sin(i * 1.3)))
			made.tube(coil, 0.0105, "#e6b9a4 r0.5", 8)
			made.tube([Vector3(-0.082, 0.012, 0), Vector3(-0.088, 0.07, 0.004), Vector3(-0.08, 0.128, 0.006), Vector3(0, 0.14, 0.008), Vector3(0.08, 0.128, 0.006), Vector3(0.088, 0.07, 0.004), Vector3(0.08, 0.012, 0)], 0.0155, "#c98f7e r0.5", 9)
			_number(made, "6", Vector3(0, 0.139, 0.0245))
		6:
			for side: float in [-1.0, 1.0]:
				made.ball(Vector3(0.036, 0.066, 0.026), Vector3(side * 0.05, 0.034, 0), "#8f4a3c r0.45", Vector3(0, 0, side * -12))
				made.tube([Vector3(side * 0.036, 0.034, 0.004), Vector3(side * 0.018, 0.026, 0.004), Vector3(side * 0.013, 0.004, 0.004)], 0.003, "#e8c060 r0.6", 6)
			made.box(Vector3(0.03, 0.006, 0.004), Vector3(0, 0.03, -0.002), PLASTER)
			_number(made, "7", Vector3(0.05, 0.036, 0.0138))


func _number(made: BowlingAssembly, which: String, at: Vector3) -> void:
	made.cylinder(0.0085, 0.0016, at, "#f6f0e0 r0.6", Vector3(90, 0, 0), 16)
	made.text(which, 0.0115, at + Vector3(0, 0, 0.0012), INK, "serif_bold")


func _place(which: int) -> Vector3:
	return PIECES[which][2] if is_out[which] else HOMES[which]


func _pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		choose(chosen + 1)
	elif event.is_action_pressed(&"left"):
		choose(chosen - 1)
	elif event.is_action_pressed(&"fire"):
		move_chosen()
	elif Captions.picked(event) >= 0 and Captions.picked(event) < PIECES.size():
		choose(Captions.picked(event))


## The glasses can be chosen too, once they can be seen.
func _can_see_glasses() -> bool:
	return is_out[3] and not glasses_gone


func choose(which: int) -> void:
	if chosen < PIECES.size():
		_nodes[chosen].position = _place(chosen)
	chosen = posmod(which, PIECES.size() + (1 if _can_see_glasses() else 0))
	_bob = 0.0
	sound("hospital_consulting_poise", Vector3(0, 0.3, 0), -24.0)
	_hint()


func _hint() -> void:
	var what := "Take the glasses" if chosen >= PIECES.size() else ("Put back " if is_out[chosen] else "Lift out ") + String(PIECES[chosen][0])
	_station.say_hint("[A] [D]  Choose     [Space]  %s     [Esc]  Leave him" % what)


## Takes out the chosen piece or puts it back, if nothing is in its way.
func move_chosen() -> bool:
	if chosen >= PIECES.size():
		take_glasses()
		return true
	if is_out[chosen]:
		for other: int in PIECES.size():
			if is_out[other] and chosen in (PIECES[other][1] as Array):
				Captions.say(self, "First %s." % PIECES[other][0])
				sound("hospital_consulting_plaster_off", _nodes[chosen].position, -14.0, 0.7)
				return false
	else:
		for other: int in PIECES[chosen][1]:
			if not is_out[other]:
				Captions.say(self, "Not before %s." % PIECES[other][0])
				sound("hospital_consulting_plaster_off", _nodes[chosen].position, -14.0, 0.7)
				return false
	var goes_out := not is_out[chosen]
	is_out[chosen] = goes_out
	var node := _nodes[chosen]
	var to := _place(chosen)
	sound("hospital_consulting_plaster_off" if goes_out else "hospital_consulting_plaster_on", node.position, -6.0, randf_range(0.92, 1.08))
	var from := node.position
	_show_inside(true)
	var tween := create_tween()
	tween.tween_method(func(done: float) -> void:
		node.position = from.lerp(to, done) + Vector3(0, 0.05, 0.16) * sin(done * PI), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void: _show_inside(is_out[0]))
	_bob = -0.6
	if chosen == 3 and goes_out and not glasses_gone:
		tween.tween_callback(func() -> void:
			Captions.say(self, "Behind the liver: a pair of spectacles.")
			choose(PIECES.size()))
	elif not true in is_out:
		say("torso_whole")
	_hint()
	return true


## With the front on, nothing behind it needs drawing.
func _show_inside(is_seen: bool) -> void:
	for i: int in range(1, _nodes.size()):
		_nodes[i].visible = is_seen or is_out[i]
	_glasses.visible = is_seen and not glasses_gone


func take_glasses() -> void:
	glasses_gone = true
	_glasses.hide()
	chosen = 3
	var player := _station.player
	_station.leave()
	if player != null:
		sound("hospital_consulting_poise", GLASSES_AT, -8.0)
		Hands.of(player).take(HospitalConsultingGlasses.new())
		say("glasses_found")


func _process(delta: float) -> void:
	_bob += delta
	if chosen < PIECES.size() and _bob > 0.0:
		_nodes[chosen].position = _place(chosen) + Vector3(0, 0, 0.008 + 0.006 * sin(_bob * 5.0))


func capture() -> Variant:
	return {"out": is_out, "glasses": glasses_gone}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	var out: Array = saved.get("out", [])
	for i: int in mini(out.size(), is_out.size()):
		is_out[i] = bool(out[i])
		_nodes[i].position = _place(i)
	glasses_gone = bool(saved.get("glasses", false))
	_show_inside(is_out[0])
