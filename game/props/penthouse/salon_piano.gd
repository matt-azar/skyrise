extends Prop
## The grand piano: 88 keys that move, a lid to prop open, a music desk and
## pedals. The case, strings and legs are the prop's boxes. The player sits at +Z.
##
## Everything that plays goes through `press_key` and `press_pedal`, which move
## the parts and sound the strings. It can also play the rolls in data/music by itself.

signal key_moved(midi: int, down: bool)
signal pedal_moved(down: bool)

const FIRST := 21
const LAST := 108
const PITCH := 0.02355 # From one white key to the next.
const KEY_DIP := 0.055 # Radians.
const HINGE := Vector3(0, 0.722, 0.885) # The line the keys turn about.
const LID_OPEN := 0.68
## Where the front of the lid folds back over the rest.
const FOLD := 0.4
## The case seen from above, from the front left around the tail.
const OUTLINE: Array[Vector2] = [
	Vector2(-0.75, 0.86), Vector2(-0.75, -0.85), Vector2(-0.7381, -0.9275), Vector2(-0.7044, -0.9904), Vector2(-0.6525, -1.0388),
	Vector2(-0.5856, -1.073), Vector2(-0.5069, -1.0933), Vector2(-0.42, -1.1), Vector2(-0.2799, -1.091), Vector2(-0.1726, -1.0649),
	Vector2(-0.0915, -1.0229), Vector2(-0.0301, -0.9661), Vector2(0.0179, -0.8959), Vector2(0.0591, -0.8135), Vector2(0.1, -0.72),
	Vector2(0.1575, -0.6188), Vector2(0.2327, -0.5368), Vector2(0.3196, -0.4667), Vector2(0.4122, -0.401), Vector2(0.5045, -0.3323),
	Vector2(0.5904, -0.2533), Vector2(0.6639, -0.1565), Vector2(0.7191, -0.0346), Vector2(0.75, 0.12), Vector2(0.75, 0.86),
]

var is_open := true
var down: Dictionary[int, bool] = {}
## The place to sit and play.
var play: PropStation
var strings: PianoVoice
## The C that Z plays.
var bottom := 48
## The roll that is playing by itself, or null.
var roll: PianoRoll

var _white: MultiMesh
var _black: MultiMesh
var _dips: Dictionary[int, float] = {} # Only keys that are not at rest.
var _lid: Node3D
var _flap: Node3D
var _stick: Node3D
var _desk: Node3D
var _sheet: Document
var _pedal: Node3D
var _lid_handle: Interactable
var _tween: Tween
var _roll_switch: Interactable
var _typing: Dictionary[Key, int] = {} # The note each computer key started.
var _clock := 0.0
var _next := 0
var _picked := 1 # So the first is a quiet one.
var _next_pedal := 0
var _ends: Array[Array] = [] # [second, note], for keys the roll holds down.


static func is_black(midi: int) -> bool:
	return midi % 12 in [1, 3, 6, 8, 10]


func _ready() -> void:
	remember()
	_build_keys()
	_build_lid()
	_build_desk()
	for x: float in [-0.06, 0.0, 0.06]:
		var pedal := pivot(Vector3(x, 0.195, 0.7))
		rounded(Vector3(0.026, 0.008, 0.11), 0.004, Vector3(0, 0, 0.055), "pent_brass", pedal)
		rounded(Vector3(0.036, 0.01, 0.045), 0.005, Vector3(0, 0, 0.1), "pent_brass", pedal)
		_pedal = pedal # The last one, on the right, sustains.
	words("ALDINE", 0.036, Vector3(0, 0.86, 0.904), Color("d8a850"), "deco")
	play = station("Play the piano", "[Z] to [/] and [Q] to [P]  Play      [Left] [Right]  Octave      [Space]  Pedal",
			Vector3(1.24, 0.12, 0.2), Vector3(0, 0.8, 1.01), Vector3(0, 1.3, 1.62), Vector3(0, 0.86, 0.86))
	play.pressed.connect(_typed)
	play.began.connect(stop_roll)
	play.finished.connect(release_all)
	strings = PianoVoice.new()
	strings.kind = "grand"
	strings.position = Vector3(0, 1.0, 0)
	add_child(strings)
	_roll_switch = handle("Let it play", Vector3(0.16, 0.1, 0.1), Vector3(0.7, 0.8, 0.93), func(_player: Player) -> void:
		if roll == null:
			play_roll()
		else:
			stop_roll())
	cylinder(0.022, 0.018, Vector3(0.7, 0.79, 0.905), "pent_brass").rotation.x = PI / 2.0
	set_process(false)
	_show_lid()


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_show_lid()


## Moves a key, 21 (the lowest A) to 108 (the highest C). Every note comes through here.
func press_key(midi: int, now_down: bool, force := 0.62) -> void:
	if midi < FIRST or midi > LAST or down.get(midi, false) == now_down:
		return
	down[midi] = now_down
	if not _dips.has(midi):
		_dips[midi] = 0.0
	set_process(true)
	if now_down:
		strings.strike(midi, force)
	else:
		strings.let_go(midi)
	key_moved.emit(midi, now_down)


func press_pedal(now_down: bool) -> void:
	_pedal.rotation.x = 0.12 if now_down else 0.0
	strings.pedal = now_down
	pedal_moved.emit(now_down)


## Plays a roll by itself, or the next one along if none is named.
func play_roll(id := "") -> void:
	stop_roll()
	var ids := PianoRoll.ids()
	if ids.is_empty():
		return
	_picked = ids.find(id) if ids.has(id) else (_picked + 1) % ids.size()
	roll = PianoRoll.of(ids[_picked])
	_clock = -0.8
	_next = 0
	_next_pedal = 0
	_roll_switch.prompt = "Stop the piano"
	strings.warm_up()
	set_process(true)


func stop_roll() -> void:
	if roll == null:
		return
	roll = null
	_ends.clear()
	_roll_switch.prompt = "Let it play"
	release_all()


func _follow_roll(delta: float) -> void:
	_clock += delta
	for held: Array in _ends:
		if held[0] <= _clock:
			press_key(held[1], false)
	_ends = _ends.filter(func(held: Array) -> bool: return held[0] > _clock)
	if _next_pedal < roll.pedal.size():
		var stretch: Array = roll.pedal[_next_pedal]
		if float(stretch[1]) <= _clock:
			_next_pedal += 1
			press_pedal(false)
		elif float(stretch[0]) <= _clock and not strings.pedal:
			press_pedal(true)
	while _next < roll.notes.size() and float(roll.notes[_next][0]) <= _clock:
		var hole: Array = roll.notes[_next]
		_next += 1
		press_key(int(hole[2]), false)
		press_key(int(hole[2]), true, float(hole[3]))
		_ends = _ends.filter(func(held: Array) -> bool: return held[1] != int(hole[2]))
		_ends.append([float(hole[0]) + float(hole[1]), int(hole[2])])
	if _clock > roll.seconds + 1.0:
		stop_roll()


func release_all() -> void:
	_typing.clear()
	for midi: int in down.keys():
		press_key(midi, false)
	press_pedal(false)


## Where a key is, for tests and for anything that wants to show a note.
func key_place(midi: int) -> Vector3:
	var octave := midi / 12
	var name_index := midi % 12
	var white: int = [0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6][name_index]
	var number := octave * 7 + white - (1 * 7 + 5) # Counted from the low A.
	var x := (number - 25.5) * PITCH
	if is_black(midi):
		x += PITCH / 2.0 + {1: -0.0025, 3: 0.0025, 6: -0.003, 8: 0.0, 10: 0.003}[name_index]
	return Vector3(x, HINGE.y, HINGE.z)


func _build_keys() -> void:
	var white_mesh := _key_mesh(Vector3(PITCH - 0.0012, 0.02, 0.165), Vector3(0, 0.01, 0.1), "#f2ead6 r0.18")
	var black_mesh := _key_mesh(Vector3(0.0115, 0.02, 0.105), Vector3(0, 0.026, 0.07), "#0c0b0c r0.15")
	var counts := [0, 0]
	for midi: int in range(FIRST, LAST + 1):
		counts[1 if is_black(midi) else 0] += 1
	_white = _row(white_mesh, counts[0])
	_black = _row(black_mesh, counts[1])
	for midi: int in range(FIRST, LAST + 1):
		_place_key(midi, 0.0)


## One key with its origin on the hinge line.
func _key_mesh(size: Vector3, at: Vector3, paint: String) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.append_from(Shapes.loose(Blocks.rounded_mesh(size, 0.0018, paint)), 0, Transform3D(Basis.IDENTITY, at))
	var mesh := tool.commit()
	mesh.surface_set_material(0, Blocks.material(paint))
	return mesh


func _row(mesh: Mesh, count: int) -> MultiMesh:
	var row := MultiMesh.new()
	row.transform_format = MultiMesh.TRANSFORM_3D
	row.mesh = mesh
	row.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.multimesh = row
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	return row


func _place_key(midi: int, dip: float) -> void:
	var before := 0 # Keys of the same color to the left.
	for other: int in range(FIRST, midi):
		if is_black(other) == is_black(midi):
			before += 1
	(_black if is_black(midi) else _white).set_instance_transform(before,
			Transform3D(Basis(Vector3.RIGHT, dip * KEY_DIP), key_place(midi)))


func _process(delta: float) -> void:
	if roll != null:
		_follow_roll(delta)
	for midi: int in _dips.keys():
		var goal := 1.0 if down.get(midi, false) else 0.0
		_dips[midi] = move_toward(_dips[midi], goal, delta * (22.0 if goal > 0.0 else 12.0))
		_place_key(midi, _dips[midi])
		if goal == 0.0 and _dips[midi] == 0.0:
			_dips.erase(midi)
	if _dips.is_empty() and roll == null:
		set_process(false)


func _build_lid() -> void:
	_lid = pivot(Vector3(-0.765, 0.985, 0))
	_flap = pivot(Vector3(0, 0.012, FOLD), _lid)
	var back := PackedVector2Array()
	for point: Vector2 in OUTLINE:
		if point.y < FOLD:
			back.append(Vector2(point.x * 1.02 + 0.765, point.y * 1.015))
	back.append(Vector2(1.53, FOLD))
	back.append(Vector2(0, FOLD))
	_lid_board(back, _lid, 0.0)
	_lid_board(PackedVector2Array([Vector2(0, 0.003), Vector2(1.53, 0.003), Vector2(1.53, 0.9 - FOLD), Vector2(0, 0.9 - FOLD)]), _flap, -0.012)
	tube([Vector3(0.05, -0.004, -0.8), Vector3(0.05, -0.004, FOLD - 0.05)], 0.003, "pent_brass", _lid)
	for z: float in [-0.6, 0.1]:
		rounded(Vector3(0.05, 0.03, 0.1), 0.005, Vector3(-0.006, 0.0, z), "pent_brass", _lid)
	# Reached from the side the lid opens to.
	_lid_handle = handle("", Vector3(0.3, 0.12, 1.0), Vector3(1.4, 0.0, -0.1), func(_player: Player) -> void: move_lid(not is_open), _lid)
	_stick = pivot(Vector3(0.66, 0.955, 0.16))
	rounded(Vector3(0.018, 0.93, 0.018), 0.004, Vector3(0, 0.465, 0), "pent_walnut", _stick)
	ball(0.014, Vector3(0, 0.93, 0), "pent_brass", _stick)


func _lid_board(outline: PackedVector2Array, parent: Node3D, y: float) -> void:
	var board := part(Shapes.prism(outline, 0.02, Blocks.material("pent_walnut")), Vector3(0, y + 0.012, 0), parent)
	board.rotation.x = PI / 2.0


func _build_desk() -> void:
	_desk = pivot(Vector3(0, 0.99, 0.62))
	var outline := PackedVector2Array([Vector2(-0.42, 0), Vector2(0.42, 0), Vector2(0.42, 0.13), Vector2(0.33, 0.13), Vector2(0.33, 0.18),
			Vector2(0.24, 0.18), Vector2(0.24, 0.23), Vector2(-0.24, 0.23), Vector2(-0.24, 0.18), Vector2(-0.33, 0.18), Vector2(-0.33, 0.13), Vector2(-0.42, 0.13)])
	part(Shapes.prism(outline, 0.014, Blocks.material("pent_walnut")), Vector3.ZERO, _desk)
	rounded(Vector3(0.86, 0.012, 0.045), 0.004, Vector3(0, 0.003, 0.022), "pent_walnut", _desk)
	box(Vector3(0.86, 0.004, 0.004), Vector3(0, 0.012, 0.045), "pent_brass", _desk)
	for side: float in [-1.0, 1.0]:
		for i: int in 4:
			var ray := box(Vector3(0.004, 0.15 - i * 0.02, 0.003), Vector3(side * (0.27 + i * 0.035), 0.075 - i * 0.008, 0.008), "pent_brass", _desk)
			ray.rotation.z = -side * i * 0.12
	_sheet = Document.new()
	_sheet.name = "Sheet"
	_sheet.text = "penthouse_salon/sheet"
	_sheet.lying = false
	_sheet.position = Vector3(0.02, 0.15, 0.014)
	_desk.add_child(_sheet)


## Props the lid open, or folds everything away under it.
func move_lid(now_open: bool) -> void:
	is_open = now_open
	_lid_handle.prompt = "Close the lid" if now_open else "Open the lid"
	_sheet.enabled = now_open
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	if now_open:
		sound("door_open", Vector3(0.3, 1.0, 0), -16.0, 0.8)
		_tween.tween_property(_flap, ^"rotation:x", -PI + 0.02, 0.8)
		_tween.tween_property(_lid, ^"rotation:z", LID_OPEN, 1.1)
		_tween.parallel().tween_property(_desk, ^"rotation:x", -0.28, 0.9).set_delay(0.5)
		_tween.parallel().tween_property(_stick, ^"rotation:z", _stick_angle(), 1.0).set_delay(0.1)
	else:
		_tween.tween_property(_desk, ^"rotation:x", -PI / 2.0 + 0.03, 0.4)
		_tween.parallel().tween_property(_lid, ^"rotation:z", 0.0, 1.2).set_delay(0.25)
		_tween.parallel().tween_property(_stick, ^"rotation:z", PI / 2.0, 1.1).set_delay(0.25)
		_tween.tween_callback(sound.bind("penthouse_piano_lid", Vector3(0.2, 0.9, 0), -6.0))
		_tween.tween_property(_flap, ^"rotation:x", 0.0, 0.7)


## How far the stick leans to meet the underside of the lid.
func _stick_angle() -> float:
	return 0.36


func _show_lid() -> void:
	_lid_handle.prompt = "Close the lid" if is_open else "Open the lid"
	_sheet.enabled = is_open
	_lid.rotation.z = LID_OPEN if is_open else 0.0
	_flap.rotation.x = -PI + 0.02 if is_open else 0.0
	_stick.rotation.z = _stick_angle() if is_open else PI / 2.0
	_desk.rotation.x = -0.28 if is_open else -PI / 2.0 + 0.03


func _typed(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or key.is_echo():
		return
	var code := key.physical_keycode
	if not key.pressed and _typing.has(code):
		press_key(_typing[code], false)
		_typing.erase(code)
	elif code == KEY_SPACE:
		press_pedal(key.pressed)
	elif key.pressed and code in [KEY_LEFT, KEY_RIGHT]:
		bottom = clampi(bottom + (12 if code == KEY_RIGHT else -12), 24, 72)
	elif key.pressed:
		var note := -1
		if code in PianoStation.LOWER:
			note = bottom + PianoStation.LOWER.find(code)
		elif code in PianoStation.UPPER:
			note = bottom + 12 + PianoStation.UPPER.find(code)
		if note >= 0:
			_typing[code] = note
			press_key(note, true, randf_range(0.56, 0.68))
