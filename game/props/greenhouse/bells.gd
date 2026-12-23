class_name GreenhouseBells
extends GreenhouseLiving
## The Bellflower Carillon: thirteen flowers tuned from C4 to C5. Touch one, or
## play them from the music stand. One of the tunes has no ending, and if it is
## left there, the flowers see to that themselves.

const COUNT := 13
const NATURALS: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12]
const RADIUS := 1.6
const RAIL := 2.22
## The frame bends around this point, a little in front of the player's place.
const CENTER := Vector3(0, 0, 1.36)
const HINT := "[1] – [8]  Ring     [Shift]  Sharp     Mouse  Touch     [A] [D]  Turn pages"
const PATIENCE := 7.0
## Notes of a tune are numbered as on the keys. A # raises one.
const TUNES: Array[Dictionary] = [
	{"title": "First Watering", "mark": "Gently, before breakfast", "notes": "1 3 5 3 6 5 3 2 3 5 2 1", "bars": 4},
	{"title": "Moth Waltz", "mark": "In three, by lamplight", "notes": "3 5 8 7 5 3 4 6 5 4 2 3 1", "bars": 3},
	{"title": "Sixty Steps Down", "mark": "Walking. Do not look back", "notes": "8 7 6 5 4# 5 3 2 1# 2 5 3 1", "bars": 4},
	{"title": "For One Who Sleeps Late", "mark": "Unfinished", "notes": "5 6 5 3 5 6 5 2 3 5 4 2", "bars": 4, "ending": "3 2 1"},
]

static var _flowers: Array[ArrayMesh] = []

var page := 0
## The visit in which the unfinished tune got its ending, or 0.
var ended := 0

var _bells: Array[Node3D] = []
var _bodies: Array[MeshInstance3D] = []
var _swings: Array[float] = [] # Strength of each bell's swing, which dies away.
var _times: Array[float] = []
var _glows: Array[float] = []
var _played: Array[int] = []
var _night := 0.0
var _next := -1
var _station: PropStation
var _light: OmniLight3D
var _sheet: Node3D
var _waiting: Timer


func _ready() -> void:
	remember()
	if _flowers.is_empty():
		_flowers = [_flower(Color("8f8fd0"), Color("f0ecff"), 3), _flower(Color("4b3288"), Color("a487dd"), 5)]
	for note: int in COUNT:
		_hang(note)
	part(_vines(), Vector3.ZERO)
	_station = station("Play the bells", HINT, Vector3(0.52, 0.38, 0.2), Vector3(0, 1.12, 0.36), Vector3(0, 1.6, 1.62), Vector3(0, 1.5, 0))
	_station.wants_mouse = true
	_station.pressed.connect(_press)
	_station.began.connect(_guide)
	_station.finished.connect(_guide)
	_sheet = pivot(Vector3(0, 1.115, 0.352))
	_sheet.rotation.x = -0.42
	_waiting = Timer.new()
	_waiting.one_shot = true
	_waiting.timeout.connect(_finish_tune)
	add_child(_waiting)
	_light = lamp(Vector3(0.1, 1.55, 0.75), Color("9fc4ff"), 0.0, 2.6)
	_light.visible = false
	Garden.of(self).changed.connect(func(key: StringName) -> void:
		if key == &"night":
			_dusk())
	_dusk()
	_open(0)
	var plaque := pivot(CENTER + Vector3(sin(deg_to_rad(-13.714)), 0, -cos(deg_to_rad(-13.714))) * (RADIUS - 0.145) + Vector3.UP * 0.2)
	plaque.rotation.y = deg_to_rad(13.714)
	words("Bellflower Carillon", 0.031, Vector3(0, 0.014, 0.0), CREAM, "serif_bold", plaque)
	words("Thirteen voices. Quiet please.", 0.018, Vector3(0, -0.02, 0.0), CREAM, "serif", plaque)
	set_process(false)


func capture() -> Variant:
	return {"page": page, "ended": ended}


func restore(state: Variant) -> void:
	ended = int((state as Dictionary).get("ended", 0))
	_open(int((state as Dictionary).get("page", 0)))


## Rings one flower, from 0 (C4) to 12 (C5). `alone` is when nobody touched it.
func ring(note: int, alone := false) -> void:
	sound("greenhouse_bell", _bells[note].position, -3.0 if not alone else -8.0, pow(2.0, note / 12.0))
	_swings[note] = 0.3
	_times[note] = 0.0
	if not alone:
		_glows[note] = 1.0
		_played.append(note)
		if _played.size() > 24:
			_played.pop_front()
		_waiting.stop()
		if _just_played(notes_of(TUNES[3].notes)):
			_waiting.start(PATIENCE)
		elif page < 3 and _just_played(notes_of(TUNES[page].notes)):
			_applaud.call_deferred()
		_guide()
	set_process(true)


## "4#" and the like as numbers from 0 to 12.
static func notes_of(tune: String) -> Array[int]:
	var found: Array[int] = []
	for word: String in tune.split(" "):
		found.append(NATURALS[word.to_int() - 1] + (1 if word.ends_with("#") else 0))
	return found


func _just_played(tune: Array[int]) -> bool:
	return _played.size() >= tune.size() and _played.slice(-tune.size()) == tune


func _process(delta: float) -> void:
	var busy := false
	for note: int in COUNT:
		if _swings[note] > 0.002 or _glows[note] > 0.01:
			busy = true
			_times[note] += delta
			_swings[note] *= exp(-delta * 1.1)
			_glows[note] *= exp(-delta * 1.5)
			_bells[note].rotation.x = _swings[note] * sin(_times[note] * (4.6 + note * 0.22))
			_shine(note)
	if not busy:
		set_process(false)


## The lowest flower hangs in the leaves and never lights up.
func _shine(note: int) -> void:
	var lit := 0.0 if note == 0 else _night * 0.7 + _glows[note] * 1.1 + (0.8 if note == _next else 0.0)
	_bodies[note].set_instance_shader_parameter(&"lit", lit)


func _dusk() -> void:
	_night = 1.0 if Garden.of(self).value(&"night", false) else 0.0
	_light.visible = _night > 0.0
	_light.light_energy = 0.9 * _night
	for note: int in COUNT:
		_shine(note)


func _press(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0 and picked < NATURALS.size():
		var sharp := (event as InputEventKey).shift_pressed and picked not in [2, 6, 7]
		ring(NATURALS[picked] + (1 if sharp else 0))
	elif event.is_action_pressed(&"left"):
		_open(posmod(page - 1, TUNES.size()), true)
	elif event.is_action_pressed(&"right"):
		_open(posmod(page + 1, TUNES.size()), true)
	elif event is InputEventMouseButton and event.is_pressed() and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var touched := _under((event as InputEventMouseButton).position)
		if touched >= 0:
			ring(touched)


## The flower under the mouse, or -1.
func _under(mouse: Vector2) -> int:
	var camera := get_viewport().get_camera_3d()
	var from := camera.project_ray_origin(mouse)
	var way := camera.project_ray_normal(mouse)
	var best := -1
	var nearest := 99.0
	for note: int in COUNT:
		var size := _bodies[note].scale.x
		var middle := _bells[note].global_position - Vector3.UP * size * 0.6
		var along := (middle - from).dot(way)
		if (from + way * along).distance_to(middle) < size * 0.55 and along < nearest:
			nearest = along
			best = note
	return best


## Lights up the flower that comes next in the tune on the stand.
func _guide() -> void:
	var before := _next
	_next = -1
	if _station.in_use():
		var tune := notes_of(TUNES[page].notes)
		for length: int in range(mini(tune.size(), _played.size()), -1, -1):
			if length == 0 or _played.slice(-length) == tune.slice(0, length):
				_next = tune[length] if length < tune.size() else -1
				break
	for note: int in [before, _next]:
		if note >= 0:
			_shine(note)


## A ripple of light for a tune played to its end.
func _applaud() -> void:
	fact("greenhouse_carillon_" + str(page + 1))
	_played.clear()
	for i: int in COUNT:
		after(0.7 + i * 0.06, func() -> void:
			_glows[i] = 0.9
			_swings[i] = maxf(_swings[i], 0.08)
			set_process(true))


func _finish_tune() -> void:
	_played.clear()
	var ending := notes_of(TUNES[3].ending)
	for i: int in ending.size():
		after(i * 1.15 + (0.5 if i == ending.size() - 1 else 0.0), ring.bind(ending[i], true))
	if ended == 0:
		ended = Garden.of(self).visits
	fact("greenhouse_carillon_ended")


func _open(new_page: int, turned := false) -> void:
	page = new_page
	for old: Node in _sheet.get_children():
		old.queue_free()
	var tune := TUNES[page]
	var ink := Color("2a2622")
	box(Vector3(0.44, 0.29, 0.003), Vector3(0, 0, 0.002), "#efe8d2 r0.9", _sheet)
	words(tune.title, 0.028, Vector3(0, 0.113, 0.0045), ink, "serif_bold", _sheet)
	words(tune.mark, 0.016, Vector3(0, 0.085, 0.0045), ink.lightened(0.2), "serif", _sheet)
	var notes := String(tune.notes).split(" ")
	var bars: int = tune.bars
	for i: int in notes.size():
		var line := floori(float(i) / (bars * 2))
		var column := i % (bars * 2)
		var at := Vector3(-0.19 + 0.38 * (column + 0.5) / (bars * 2), 0.037 - line * 0.062, 0.0045)
		words(notes[i], 0.043, at, ink, "typed", _sheet)
		if column == bars - 1:
			box(Vector3(0.0012, 0.04, 0.001), at + Vector3(0.19 / (bars * 2), 0, -0.0005), "#6a6256 r0.9", _sheet)
	if page == 3:
		box(Vector3(0.15, 0.0012, 0.001), Vector3(0.1, -0.047, 0.004), "#6a6256 r0.9", _sheet)
		if ended > 0 and Garden.of(self).visits > ended:
			words(tune.ending, 0.047, Vector3(0.102, -0.025, 0.0048), Color("33508a"), "hand", _sheet).rotation.z = 0.05
	words("%d" % (page + 1), 0.011, Vector3(0.2, -0.13, 0.0045), ink, "serif", _sheet)
	words("# is a sharp" if String(tune.notes).contains("#") else "1 is the lowest flower", 0.0145, Vector3(0, -0.118, 0.0045), ink.lightened(0.2), "serif", _sheet)
	Blocks.light_from_probes(_sheet)
	if turned:
		sound("page", _sheet.position, -10.0)
	_guide()


## Naturals hang in front in the order of the keys, sharps higher up behind.
func _hang(note: int) -> void:
	var natural := NATURALS.find(note)
	var step := float(natural) if natural >= 0 else _between(note)
	var angle := deg_to_rad(-42.0 + step * 12.0)
	var way := Vector3(sin(angle), 0, -cos(angle))
	var size := lerpf(0.28, 0.175, note / 12.0) * (1.0 if natural >= 0 else 0.82)
	var top := (1.8 if natural >= 0 else 2.02) - (0.02 if note % 4 == 1 else 0.0)
	var at := CENTER + way * (RADIUS - (0.13 if natural >= 0 else -0.09)) + Vector3.UP * top
	var bell := pivot(at)
	bell.rotation.y = -angle
	var body := part(_flowers[0 if natural >= 0 else 1], Vector3.ZERO, bell)
	body.scale = Vector3.ONE * size
	_bells.append(bell)
	_bodies.append(body)
	_swings.append(0.0)
	_times.append(0.0)
	_glows.append(0.0)
	handle("Touch", Vector3(size * 0.95, size, size * 0.9), Vector3(0, -size * 0.55, 0), func(_player: Player) -> void: ring(note), bell)


static func _between(note: int) -> float:
	return {1: 0.5, 3: 1.5, 6: 3.5, 8: 4.5, 10: 5.5}[note]


## A flower one meter tall that hangs from its stem at the origin.
static func _flower(color: Color, rim: Color, seed_number: int) -> ArrayMesh:
	var kit := GreenhouseFlesh.new(seed_number)
	const OUTLINE: Array[Vector2] = [Vector2(0.02, -0.03), Vector2(0.13, -0.05), Vector2(0.22, -0.13), Vector2(0.265, -0.26),
			Vector2(0.275, -0.42), Vector2(0.285, -0.58), Vector2(0.33, -0.73), Vector2(0.42, -0.85), Vector2(0.53, -0.92), Vector2(0.6, -0.91)]
	var grid: Array[PackedVector3Array] = []
	var paints: Array[Color] = []
	var backs: Array[Color] = []
	for i: int in OUTLINE.size():
		var part := float(i) / (OUTLINE.size() - 1)
		var row := PackedVector3Array()
		for j: int in 21:
			var angle := TAU * (j % 20) / 20.0
			var lobe := cos(angle * 5.0)
			var flare := pow(part, 3.0)
			var radius := OUTLINE[i].x * (1.0 + 0.2 * flare * lobe + 0.045 * (1.0 - flare) * part * lobe)
			row.append(Vector3(sin(angle) * radius, OUTLINE[i].y - 0.07 * flare * lobe, cos(angle) * radius))
		grid.append(row)
		paints.append(Color(color.lerp(rim, pow(part, 1.6)), 0.0))
		backs.append(rim.lerp(color.darkened(0.25), pow(1.0 - part, 1.3)))
	kit.sheet(grid, paints, backs, 1.0)
	var green := Color("5d7f45")
	kit.stem([Vector3(0, 0.2, 0), Vector3(0, -0.04, 0)], 0.025, 0.05, green, 8)
	kit.blob(Vector3(0, -0.045, 0), Vector3(0.14, 0.055, 0.14), green, 5, 10)
	for i: int in 5:
		kit.leaf(Flora.aim(Vector3(0, -0.04, 0), i * 72.0 + 36.0, -18.0), 0.32, 0.12, 62.0, green, Color("86a65c"), [0.5, 1.0, 0.7, 0.0], 14.0, 0.0)
		var way := Vector3(sin(i * TAU / 5), 0, cos(i * TAU / 5))
		kit.stem([Vector3(0, -0.1, 0), way * 0.06 + Vector3(0, -0.5, 0), way * 0.1 + Vector3(0, -0.72, 0)], 0.012, 0.009, Color("f0e6b8"), 4)
		kit.blob(way * 0.1 + Vector3(0, -0.74, 0), Vector3(0.022, 0.035, 0.022), Color("e6b04a"), 4, 6)
	return kit.mesh()


## Everything green on the frame: hooks for the flowers, climbers from the
## trough, and thick leaves over the dark end.
func _vines() -> ArrayMesh:
	var kit := GreenhouseFlesh.new(21)
	var green := Color("3f6a3a")
	for bell: Node3D in _bells:
		var at := bell.position
		var out := (at - Vector3(CENTER.x, at.y, CENTER.z)).normalized()
		var rail := Vector3(CENTER.x, RAIL, CENTER.z) + out * RADIUS
		kit.stem([rail + out * 0.01, rail + Vector3(0, 0.05, 0), rail.lerp(at, 0.55) + Vector3(0, 0.1 + (RAIL - at.y) * 0.3, 0), Vector3(at.x, lerpf(at.y, RAIL, 0.35), at.z), at + Vector3(0, 0.03, 0)],
				0.009, 0.007, green.lightened(0.05), 6)
	for end: int in 2:
		for strand: int in 3:
			var path: Array[Vector3] = []
			var side := -1.0 if end == 0 else 1.0
			for i: int in 26:
				var climb := i / 14.0
				var angle := deg_to_rad(side * 48.0)
				var up := lerpf(0.36, RAIL, minf(climb, 1.0))
				if climb > 1.0:
					angle -= side * (climb - 1.0) * (0.75 if end == 0 else 0.5)
				var twist := i * 0.95 + strand * 2.1
				path.append(CENTER + Vector3(sin(angle), 0, -cos(angle)) * (RADIUS + 0.03 * cos(twist)) + Vector3(0.03 * sin(twist), up + (0.028 * sin(twist) if climb > 1.0 else 0.0), 0))
			kit.stem(path, 0.007, 0.002, green.darkened(0.2), 4)
			for i: int in range(1, path.size()):
				for leaf_number: int in 3 if end == 0 else 1 + i % 2:
					kit.leaf(Flora.aim(path[i], kit.random.randf_range(0, 360), kit.random.randf_range(-20, 35)), kit.vary(0.085, 0.02), 0.058, 45.0,
							kit.shade(green, 0.18), Color(0, 0, 0, 0), [0.45, 1.0, 0.0], 10.0, 0.8)
	# Leaves that hang around the lowest flower.
	for i: int in 34:
		var far := kit.random.randf_range(-47.0, -33.0)
		var way := Vector3(sin(deg_to_rad(far)), 0, -cos(deg_to_rad(far)))
		var from := CENTER + way * (RADIUS + kit.random.randf_range(-0.06, 0.14)) + Vector3(0, RAIL + 0.02, 0)
		var drop := kit.random.randf_range(0.1, 0.62)
		if i % 3 == 0:
			kit.stem([from, from + Vector3(0.02, -drop * 0.5, 0), from + Vector3(0, -drop, 0)], 0.003, 0.0015, green.darkened(0.2), 3)
		for j: int in 3:
			kit.leaf(Flora.aim(from + Vector3(0, -drop * (j + 1) / 3.0, 0), kit.random.randf_range(0, 360), -10.0), 0.09, 0.062, 50.0,
					kit.shade(green.darkened(0.12), 0.15), Color(0, 0, 0, 0), [0.45, 1.0, 0.0], 10.0, 0.8)
	# Low growth in the trough.
	for i: int in 66:
		var angle := deg_to_rad(kit.random.randf_range(-45.0, 45.0))
		var at := CENTER + Vector3(sin(angle), 0, -cos(angle)) * (RADIUS + kit.random.randf_range(-0.09, 0.09)) + Vector3(0, 0.33, 0)
		for j: int in 4:
			kit.leaf(Flora.aim(at, j * 90.0 + i * 37.0, kit.random.randf_range(30, 70)), kit.vary(0.15, 0.05), 0.04, 70.0, kit.shade(Color("4d7a48"), 0.2),
					Color(0, 0, 0, 0), [0.4, 1.0, 0.0], 12.0, 0.7)
		if i % 5 == 0:
			kit.flower(Flora.aim(at + Vector3(0, 0.14, 0), i * 20.0, 10.0), 5, 0.03, 0.022, 0.8, Color("dcd8f4"))
	return kit.mesh()
