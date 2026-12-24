class_name HauntedQuartet
extends HauntedProp
## Two violins, a viola and a cello, left on four chairs. They play Quill's
## quartet for whoever turns their back, and stop when looked at. Once Odile is
## at rest they no longer mind being watched. The players face +Z.

const GROUP := &"haunted_quartet"
## Where each player sits, and which way they turn.
const SEATS: Array[Vector3] = [Vector3(-1.45, 0, 0.35), Vector3(-0.52, 0, -0.05), Vector3(0.52, 0, -0.05), Vector3(1.45, 0, 0.35)]
const TURNS: Array[float] = [0.6, 0.2, -0.2, -0.6]
const SIZES: Array[float] = [1.0, 1.0, 1.14, 2.05]
const NAMES: Array[String] = ["violin", "violin", "viola", "cello"]
## The first violin's tune, for trying them out: MIDI note and beats.
const TUNE: Array[Vector2] = [Vector2(81, 2), Vector2(79, 1), Vector2(82, 2), Vector2(81, 1), Vector2(79, 1), Vector2(76, 2), Vector2(77, 2), Vector2(74, 1), Vector2(77, 1), Vector2(82, 2), Vector2(81, 1),
	Vector2(79, 1), Vector2(76, 1), Vector2(73, 1), Vector2(74, 3)]
const NATURAL: Array[float] = [69, 69, 60, 45]

var playing := false

var _music: AudioStreamPlayer3D
var _bodies: Array[Node3D] = []
var _bows: Array[Node3D] = []
var _rest_at: Array[Transform3D] = []
var _bow_rest: Array[Transform3D] = []
var _held := 0.0 # How far they have risen into playing position.
var _alone := 0.0
var _seen := 0.0
var _pause := 6.0
var _played := 0.0
var _look := 0.0
var _note := 0
var _busy := false


static func nearest(node: Node) -> HauntedQuartet:
	return node.get_tree().get_first_node_in_group(GROUP) as HauntedQuartet


func _ready() -> void:
	add_to_group(GROUP)
	_music = loop("loop_haunted_parlor_quartet", Vector3(0, 1.0, 0.2), -3.0, 26.0)
	for i: int in 4:
		var place := pivot(SEATS[i])
		place.rotation.y = TURNS[i]
		var body := pivot(Vector3.ZERO, place)
		_build_body(body, SIZES[i], i == 3)
		if i == 3: # The cello leans on its chair.
			body.transform = Transform3D(Basis.from_euler(Vector3(-0.3, 0.25, 0.1)), Vector3(0.05, 0.1, 0.5))
		else:
			body.transform = Transform3D(Basis.from_euler(Vector3(-1.32, 0.5, 0.0)), Vector3(-0.04, 0.545, 0.1))
		var bow := pivot(Vector3.ZERO, place)
		_build_bow(bow)
		bow.transform = Transform3D(Basis.from_euler(Vector3(0, 0.3 + i * 0.1, 0)), Vector3(0.05, 0.54, 0.0)) if i < 3 else Transform3D(Basis.from_euler(Vector3(0, 0.2, 0)), Vector3(-0.02, 0.5, -0.02))
		if i < 3:
			bow.position.y = 0.625
			bow.rotation.z = 0.06
		_bodies.append(body)
		_bows.append(bow)
		_rest_at.append(body.transform)
		_bow_rest.append(bow.transform)
		var grip := handle("Play the " + NAMES[i], Vector3(0.36, 0.22, 0.36) if i < 3 else Vector3(0.46, 1.15, 0.34), Vector3(0, 0.6, 0.02) if i < 3 else Vector3(0.05, 0.62, 0.4), func(_by: Player) -> void: play_a_little(i), place)
		grip.name = "Grip%d" % i
	Blocks.light_from_probes(self)


## A few notes of the tune, going on from wherever the last instrument left it.
func play_a_little(which: int) -> void:
	if playing:
		_stop()
	if _busy:
		return
	_busy = true
	fact("haunted_quartet")
	var beats := 0.0
	while beats < 5.0:
		var note := TUNE[_note]
		_note = (_note + 1) % TUNE.size()
		beats += note.y
		var pitch := note.x - (0.0 if which < 2 else (12.0 if which == 2 else 24.0))
		sound("haunted_parlor_" + NAMES[which], SEATS[which] + Vector3.UP * 0.8, -5.0, pow(2.0, (pitch - NATURAL[which]) / 12.0))
		await get_tree().create_timer(note.y * 0.62, false).timeout
		if _note == 0:
			break
	_busy = false


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0:
		_look = 0.2
		_decide()
	var brave := playing and _is_brave()
	var wanted := 1.0 if brave else 0.0
	if _held != wanted or brave:
		_held = move_toward(_held, wanted, delta * 0.5)
		_pose()


## Somebody unseen is braver once the waltz has been finished.
func _is_brave() -> bool:
	var house := HauntedHouse.of(self)
	return house != null and house.is_rested("odile")


func _decide() -> void:
	const STEP := 0.2
	var house := HauntedHouse.of(self)
	if house == null:
		return
	var watched := false
	for seat_at: Vector3 in SEATS:
		watched = watched or house.is_watched(to_global(seat_at + Vector3.UP * 0.75))
	if playing:
		_played += STEP
		_seen = _seen + STEP if watched and not _is_brave() else 0.0
		if _seen > 0.35:
			_stop()
			sound("haunted_parlor_scrape", Vector3(0, 1, 0.2), -8.0)
			_let_swing()
		elif _played > 92.0 or house.distance(global_position) > 24.0:
			_stop()
		return
	_pause -= STEP
	var piano := HauntedWaltzPiano.nearest(self)
	var quiet := piano == null or (piano.mode == HauntedWaltzPiano.Mode.QUIET and piano.seat.player == null)
	var here := house.player_place() == "music"
	_alone = _alone + STEP if quiet and here and not _busy and (not watched or _is_brave()) else 0.0
	# With the piano in sight it is their turn. Otherwise she goes first.
	if _alone > (6.0 if piano != null and piano._watched else 9.0) and _pause <= 0.0:
		play()


func play() -> void:
	playing = true
	_seen = 0.0
	_played = 0.0
	_music.volume_db = -3.0
	_music.play()


func _stop() -> void:
	playing = false
	_alone = 0.0
	_pause = 7.0
	var tween := create_tween()
	tween.tween_property(_music, ^"volume_db", -50.0, 0.25)
	tween.tween_callback(func() -> void:
		if not playing:
			_music.stop())


## Bows that were moving a moment ago.
func _let_swing() -> void:
	for i: int in 4:
		var rest := _bow_rest[i].basis.get_euler()
		_bows[i].rotation.y = rest.y + randf_range(0.1, 0.22) * (1.0 if i % 2 else -1.0)
		var tween := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tween.tween_property(_bows[i], ^"rotation:y", rest.y, 1.6)


func _pose() -> void:
	var clock := Time.get_ticks_msec() / 1000.0
	var ease_in := smoothstep(0.0, 1.0, _held)
	for i: int in 4:
		var saw := sin(clock * (2.1 + 0.23 * i) + i * 1.3)
		var body: Transform3D
		var bow: Transform3D
		if i == 3:
			body = Transform3D(Basis.from_euler(Vector3(-0.22, 0.0, -0.08)), Vector3(0.0, 0.2, 0.42))
			bow = Transform3D(Basis.from_euler(Vector3(0.0, 0.0, 0.08 + 0.05 * saw)), Vector3(0.0 + saw * 0.2, 0.62, 0.62))
		else:
			body = Transform3D(Basis.from_euler(Vector3(1.32, 0.55, 0.0)), Vector3(-0.06, 1.13, 0.12))
			bow = Transform3D(Basis.from_euler(Vector3(0.1, -0.95, 0.35 + 0.08 * saw)), Vector3(0.03, 1.2, 0.33) + Vector3(0.5, 0.3, 0.7) * saw * 0.2)
		_bodies[i].transform = _rest_at[i].interpolate_with(body, ease_in)
		_bows[i].transform = _bow_rest[i].interpolate_with(bow, ease_in)


# --- Building


## Stands upright on its end, strings toward +Z, 0.6 m tall at size 1.
func _build_body(at: Node3D, big: float, pin: bool) -> void:
	const WOOD := "#7a3315 r0.22"
	const DARK := "#120c0a r0.3"
	var shell := pivot(Vector3.ZERO, at)
	shell.scale = Vector3.ONE * big
	var half := PackedVector2Array()
	for p: Vector2 in [Vector2(0.0, 0.0), Vector2(0.05, 0.004), Vector2(0.088, 0.03), Vector2(0.103, 0.075), Vector2(0.094, 0.115), Vector2(0.076, 0.138), Vector2(0.084, 0.145), Vector2(0.062, 0.17), Vector2(0.056, 0.195), Vector2(0.063, 0.218), Vector2(0.077, 0.226), Vector2(0.07, 0.238), Vector2(0.083, 0.265), Vector2(0.082, 0.305), Vector2(0.062, 0.338), Vector2(0.03, 0.354), Vector2(0.0, 0.356)]:
		half.append(p)
	var plate := half.duplicate()
	var rib := PackedVector2Array()
	for i: int in half.size():
		rib.append(half[i] * 0.965 + Vector2(0, 0.006))
	for i: int in range(half.size() - 2, 0, -1):
		plate.append(Vector2(-half[i].x, half[i].y))
		rib.append(Vector2(-half[i].x * 0.965, half[i].y * 0.965 + 0.006))
	var deep := 0.034 if not pin else 0.05
	for side: float in [-1.0, 1.0]:
		part(HauntedShapes.prism(plate, 0.0045, Blocks.material(WOOD)), Vector3(0, 0, side * deep / 2.0), shell)
	part(HauntedShapes.prism(rib, deep, Blocks.material("#5a2410 r0.3")), Vector3.ZERO, shell)
	var front := deep / 2.0 + 0.003
	for side: float in [-1.0, 1.0]: # Sound holes.
		tube([Vector3(side * 0.034, 0.16, front), Vector3(side * 0.03, 0.165, front), Vector3(side * 0.036, 0.185, front), Vector3(side * 0.03, 0.206, front), Vector3(side * 0.035, 0.211, front)], 0.0022, DARK, shell)
	var board := box(Vector3(0.027, 0.27, 0.006), Vector3(0, 0.375, front + 0.014), DARK, shell)
	board.rotation.x = -0.045
	box(Vector3(0.022, 0.135, 0.018), Vector3(0, 0.415, front - 0.002), WOOD, shell)
	rounded(Vector3(0.024, 0.075, 0.022), 0.006, Vector3(0, 0.53, front - 0.003), WOOD, shell)
	var curl: Array[Vector3] = []
	for i: int in 15:
		var a := i * 0.62
		curl.append(Vector3(0, 0.578 + sin(a) * (0.017 - i * 0.0009), front - 0.004 + cos(a) * (0.017 - i * 0.0009)))
	tube(curl, 0.0055, WOOD, shell)
	for i: int in 4:
		tube([Vector3((-0.026 if i % 2 else 0.026), 0.51 + 0.012 * i, front - 0.003), Vector3((0.012 if i % 2 else -0.012), 0.51 + 0.012 * i, front - 0.003)], 0.0026, DARK, shell)
	box(Vector3(0.042, 0.026, 0.003), Vector3(0, 0.178, front + 0.013), "#c9a06a r0.5", shell)
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.009, 0), Vector2(0.009, 0), Vector2(0.02, 0.095), Vector2(-0.02, 0.095)]), 0.005, Blocks.material(DARK)), Vector3(0, 0.022, front + 0.012), shell)
	for i: int in 4:
		var x := (i - 1.5) * 0.0085
		tube([Vector3(x, 0.117, front + 0.015), Vector3(x, 0.19, front + 0.027), Vector3(x * 0.62, 0.507, front + 0.012)], 0.0006 + 0.0002 * (3 - i), "#d8d4c8 r0.25 m0.9", shell)
	if pin:
		tube([Vector3(0, 0.0, 0), Vector3(0, -0.07, 0.0)], 0.0032, "#c8c8c8 r0.2 m1", shell)
	else:
		part(HauntedShapes.sphere(Vector3(0.09, 0.05, 0.022), Blocks.material(DARK), 14), Vector3(-0.055, 0.035, front + 0.012), shell)


## Lies along X, hair down.
func _build_bow(at: Node3D) -> void:
	tube([Vector3(-0.36, 0.008, 0), Vector3(0, 0.0, 0), Vector3(0.36, 0.01, 0)], 0.0035, "#4a1c0c r0.25", at)
	box(Vector3(0.68, 0.0012, 0.008), Vector3(0.0, -0.016, 0), "#e9e2cc r0.7", at)
	rounded(Vector3(0.045, 0.02, 0.011), 0.003, Vector3(-0.325, -0.006, 0), "#120c0a r0.25", at)
	box(Vector3(0.008, 0.026, 0.008), Vector3(0.352, -0.005, 0), "haunted_bone", at)
