class_name RomeCampLute
extends Prop
## Lucius's instrument. Its twelve strings are played with the keys. The sleepy tune is his,
## and it puts him to sleep. After the ghost has been, "the strings, my lord, are false".

const KEYS: Array[int] = [KEY_Z, KEY_X, KEY_C, KEY_V, KEY_A, KEY_S, KEY_D, KEY_F, KEY_G, KEY_H, KEY_J, KEY_K]
const NAMES := "ZXCVASDFGHJK"
## String by string, in three, a bass note to begin each bar.
const TUNE: Array[int] = [0, 8, 6, 1, 10, 8, 2, 9, 7, 3, 8, 5, 0, 6, 8, 2, 11, 9, 3, 7, 5, 0, 4]
const HINT := "[A]–[K] and [Z]–[V]  Pluck the strings. Gold is the next.      [Esc]  Put it down"
const FALSE_HINT := "Red strings are false. Pluck one, then turn its peg with [↑] [↓]      [Esc]  Put it down"
const LONG := 0.7
const BRIDGE := 0.12
const TRUE_ENOUGH := 0.07 # Semitones.

var asleep := false
var step := 0
## How far each string is out of tune, in semitones.
var detuned: Array[float] = []
var last := -1

var _station: PropStation
var _lute: Node3D
var _strings: Array[MeshInstance3D] = []
var _labels: Array[Label3D] = []
var _ring: Array[float] = []
var _lying: Transform3D
var _breath: AudioStreamPlayer3D
var _boy: Voice
var _brutus: Voice
var _gold: Material
var _plain: Material
var _red: Material
var _greeted := false
var _clock := 0.0


func _ready() -> void:
	_gold = Blocks.material("#ffc25a r0.4 g1.4")
	_plain = Blocks.material("#c9b48a r0.5")
	_red = Blocks.material("#c43a28 r0.5 g0.5")
	_lying = Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.02, 0.475, -0.42))
	_build()
	for i: int in KEYS.size():
		detuned.append(0.0)
		_ring.append(0.0)
	_boy = Voice.add_to(self, Vector3(0.6, 0.6, 0.1))
	_brutus = Voice.add_to(self, Vector3(-1.2, 1.4, 1.6))
	_breath = loop("loop_rome_camp_breath", Vector3(0.6, 0.4, 0.0), -13.0, 7.0)
	_station = station("Take up the lute", HINT, Vector3(0.72, 0.3, 0.5), Vector3(0, 0.58, -0.4), Vector3(0, 1.22, -0.55), Vector3(0, 0.86, 0.35))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_put_down)
	set_process(false)
	remember()
	var rome := Rome.of(self)
	if rome != null:
		rome.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"ghost":
				make_false())
	_paint()


## The soundboard faces +Z, the neck points to -X and the bass strings lie lowest.
func _build() -> void:
	_lute = pivot(Vector3.ZERO)
	var spruce := "#a58a62 r0.45"
	var walnut := "#4a2a18 r0.35"
	var pear := PackedVector2Array()
	for i: int in 36:
		var a := TAU * i / 36.0
		pear.append(Vector2(cos(a) * 0.24 - 0.005, sin(a) * 0.2 * (1.0 if cos(a) > 0.0 else 1.0 - 0.42 * cos(a) * cos(a))))
	var bowl := PackedVector2Array()
	for i: int in 9:
		var a := PI / 2.0 * i / 8.0
		bowl.append(Vector2(sin(a), -cos(a) * 0.145))
	var parts: Array = [
		[Shapes.prism(pear, 0.008, Blocks.material(spruce)), RomeCampKit.put(Vector3(0, 0, -0.004))],
		[Shapes.lathe(bowl, Blocks.material(walnut), 22, Vector2(0.23, 0.185)), RomeCampKit.put(Vector3(-0.01, 0, -0.004), Vector3(90, 0, 0))],
		[Blocks.box_mesh(Vector3(0.36, 0.1, 0.022), walnut), RomeCampKit.put(Vector3(-0.375, 0, -0.008))],
		[Blocks.box_mesh(Vector3(0.012, 0.104, 0.01), "#cfc2a0 r0.5"), RomeCampKit.put(Vector3(-0.545, 0, 0.006))],
		[Blocks.box_mesh(Vector3(0.17, 0.075, 0.02), walnut), RomeCampKit.put(Vector3(-0.58, 0, -0.085), Vector3(0, -68, 0))],
		[Blocks.box_mesh(Vector3(0.016, 0.222, 0.012), walnut), RomeCampKit.put(Vector3(BRIDGE + 0.01, 0, 0.004))]]
	var edge := PackedVector3Array()
	for i: int in 37:
		edge.append(Vector3(pear[i % 36].x, pear[i % 36].y, 0.001))
	parts.append([Shapes.tube(edge, 0.006, Blocks.material(walnut), 6), RomeCampKit.put(Vector3.ZERO)])
	# A dark line and a pale one inlaid inside the edge.
	for inlay: Array in [[0.92, "#2a170c r0.5", 0.0016], [0.89, "#e0d2ae r0.5", 0.0009]]:
		var line := PackedVector3Array()
		for point: Vector3 in edge:
			line.append(Vector3(-0.005 + (point.x + 0.005) * float(inlay[0]), point.y * float(inlay[0]), 0.0004))
		parts.append([Shapes.tube(line, inlay[2], Blocks.material(inlay[1]), 4), RomeCampKit.put(Vector3.ZERO)])
	for i: int in 15: # The pale strips between the staves of the back.
		var phi := PI * 2.0 * i / 15.0 + 0.1
		var stave := PackedVector3Array()
		for k: int in 9:
			var a := lerpf(0.12, PI / 2.0 - 0.02, k / 8.0)
			stave.append(Vector3(-0.01 + 0.231 * sin(a) * cos(phi), -0.186 * sin(a) * sin(phi), -0.004 - 0.146 * cos(a)))
		parts.append([Shapes.tube(stave, 0.0022, Blocks.material("#c9a870 r0.45"), 4), RomeCampKit.put(Vector3.ZERO)])
	for i: int in 12: # Each string is tied round the bridge.
		parts.append([Blocks.box_mesh(Vector3(0.022, 0.0042, 0.006), "#cdbd92 r0.6"), RomeCampKit.put(Vector3(BRIDGE + 0.01, (i - 5.5) * 0.0185, 0.0095))])
	for side: float in [-1.0, 1.0]: # Its ends curl into points.
		parts.append([Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0.004, side * 0.016, 0), Vector3(-0.008, side * 0.03, 0), Vector3(-0.02, side * 0.024, 0)]), 0.004, Blocks.material(walnut), 5), RomeCampKit.put(Vector3(BRIDGE + 0.01, side * 0.111, 0.004))])
	for i: int in 9: # The grain
		var y := (i - 4) * 0.036
		var half := 0.215 * sqrt(1.0 - pow(y / 0.185, 2.0)) - 0.012
		parts.append([Blocks.box_mesh(Vector3(half * 1.4, 0.0012, 0.001), "#8a7048 r0.5"), RomeCampKit.put(Vector3(half * 0.22, y, 0.0002))])
	for i: int in 6: # A rose cut in the wood: rings and spokes over the dark.
		var a := TAU * i / 6.0
		parts.append([Blocks.box_mesh(Vector3(0.05, 0.0035, 0.002), spruce), RomeCampKit.put(Vector3(-0.045, 0, 0.0022), Vector3(0, 0, rad_to_deg(a) / 2.0))])
	for radius: float in [0.014, 0.026, 0.037]:
		var ring := PackedVector3Array()
		for i: int in 21:
			ring.append(Vector3(-0.045 + cos(TAU * i / 20.0) * radius, sin(TAU * i / 20.0) * radius, 0.0015))
		parts.append([Shapes.tube(ring, 0.0022, Blocks.material(spruce), 4), RomeCampKit.put(Vector3.ZERO)])
	for x: float in [-0.23, -0.29, -0.345, -0.395, -0.44, -0.485]: # Gut frets
		parts.append([Blocks.box_mesh(Vector3(0.002, 0.102, 0.002), "#cdbd92 r0.6"), RomeCampKit.put(Vector3(x, 0, 0.0035))])
	for i: int in 12: # Pegs, along the bent head
		var side := 1.0 if i % 2 == 0 else -1.0
		parts.append([Blocks.box_mesh(Vector3(0.007, 0.045, 0.007), "#1c120c r0.4"), RomeCampKit.put(Vector3(-0.557 - i * 0.0045, side * 0.055, -0.03 - i * 0.0105))])
	var hole := part(Shapes.lathe(PackedVector2Array([Vector2(0.041, 0), Vector2(0, 0.001)]), Blocks.material("#0b0705 r1"), 20), Vector3(-0.045, 0, 0.0002), _lute)
	hole.rotation.x = PI / 2.0
	part(RomeCampKit.merge(parts), Vector3.ZERO, _lute)
	for i: int in 12:
		var low := (i - 5.5) * 0.0185
		var high := (i - 5.5) * 0.0082
		var from := Vector3(BRIDGE, low, 0.013)
		var to := Vector3(-0.545, high, 0.0125)
		var thick := 0.0021 if i < 4 else 0.0015
		var string := part(Blocks.box_mesh(Vector3(from.distance_to(to), thick, thick), "#c9b48a r0.5"), (from + to) / 2.0, _lute)
		string.rotation.z = atan2(from.y - to.y, from.x - to.x)
		string.visibility_range_end = SMALL_REACH
		_strings.append(string)
		var label := words(NAMES[i], 0.02, Vector3(BRIDGE + 0.03 + 0.021 * (i % 2), low, 0.006), Color("2a170c"), "bold", _lute)
		label.visible = false
		_labels.append(label)
	_lute.transform = _lying


func _begin() -> void:
	_move(_held(), 0.4)
	for label: Label3D in _labels:
		label.visible = true
	step = 0
	_paint()
	set_process(true)
	_station.say_hint(FALSE_HINT if is_false() else HINT)
	if not _greeted and not asleep:
		_greeted = true
		_brutus.speak("rome_camp/touch")
		await _brutus.said
		if _station.in_use() and step < 6:
			_boy.speak("rome_camp/ay")


func _held() -> Transform3D:
	return global_transform.affine_inverse() * _station.view.global_transform * Transform3D(Basis(Vector3.RIGHT, -0.18) * Basis(Vector3.UP, 0.08), Vector3(0.12, -0.02, -0.43))


func _move(to: Transform3D, seconds: float) -> void:
	var from := _lute.transform
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(done: float) -> void:
		_lute.transform = from.interpolate_with(to, done), 0.0, 1.0, seconds)


func _put_down() -> void:
	_move(_lying, 0.5)
	for label: Label3D in _labels:
		label.visible = false
	_station.hint = HINT
	for i: int in _strings.size():
		_ring[i] = 0.0
		_strings[i].position.z = 0.0128
	set_process(false)
	last = -1
	_paint(false)
	if asleep and step >= TUNE.size(): # "I'll take it from thee; and, good boy, good night."
		_brutus.speak("rome_camp/good_night")
	step = 0


func _on_pressed(event: InputEvent) -> void:
	var code := RomeCampKit.key(event)
	if KEYS.has(code):
		pluck(KEYS.find(code))
	elif code == KEY_UP or code == KEY_DOWN:
		turn_peg(0.1 if code == KEY_UP else -0.1)


func pluck(which: int) -> void:
	last = which
	_ring[which] = 1.0
	sound("rome_camp_lute_%d" % which, Vector3(0, 0.8, 0), -3.0, pow(2.0, detuned[which] / 12.0))
	if step < TUNE.size() and TUNE[step] == which:
		step += 1
		if step == 12 and not asleep:
			_boy.speak("rome_camp/slept")
		elif step == TUNE.size():
			_finish_tune()
	_paint()


func _finish_tune() -> void:
	var first := not asleep
	asleep = true
	_breathe()
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["lucius_asleep"] = true
		rome.tell(&"lullaby")
	_brutus.speak("rome_camp/tune")
	_station.say_hint("He has nodded off." + ("      [Esc]  Put it down, gently" if first else " Again.      [Esc]  Put it down"))


func _breathe() -> void:
	_breath.autoplay = true
	if not _breath.playing:
		_breath.play()


func is_false() -> bool:
	return detuned.any(func(by: float) -> bool: return by != 0.0)


## Something has been at the strings.
func make_false() -> void:
	for i: int in detuned.size():
		detuned[i] = snappedf(randf_range(0.3, 0.8) * [-1.0, 1.0].pick_random(), 0.1)
	_paint(_station.in_use())


func turn_peg(by: float) -> void:
	if last < 0 or detuned[last] == 0.0:
		return
	detuned[last] = clampf(detuned[last] + by, -1.5, 1.5)
	if absf(detuned[last]) < TRUE_ENOUGH:
		detuned[last] = 0.0
	sound("rome_camp_peg", Vector3(0, 0.8, 0), -14.0)
	var which := last
	var next := step # Listening is not playing.
	pluck(which)
	step = next
	_paint()
	if not is_false():
		_station.say_hint("Every string is true again. He slept through it.      [Esc]  Put it down")


func _paint(playing := true) -> void:
	for i: int in _strings.size():
		var next := playing and _labels[i].visible and step < TUNE.size() and TUNE[step] == i
		_strings[i].material_override = _gold if next else _red if detuned[i] != 0.0 and _labels[i].visible else _plain
		_labels[i].modulate = Color("8a1a08") if next else Color("2a170c")
		_labels[i].pixel_size = (0.028 if next else 0.02) / 64.0


func _process(delta: float) -> void:
	_clock += delta
	for i: int in _strings.size():
		if _ring[i] > 0.0:
			_ring[i] = maxf(_ring[i] - delta * 0.7, 0.0)
			_strings[i].position.z = 0.0128 + sin(_clock * (170.0 + i * 13.0)) * 0.0022 * _ring[i] * _ring[i]


func capture() -> Dictionary:
	return {"asleep": asleep, "detuned": detuned}


func restore(state: Dictionary) -> void:
	asleep = bool(state.get("asleep", false))
	var saved: Array = state.get("detuned", [])
	for i: int in mini(saved.size(), detuned.size()):
		detuned[i] = float(saved[i])
	if asleep:
		_breathe()
	_paint(false)
