class_name LabFilesProjector
extends Prop
## The Annex's 16 mm projector. Put the film on, thread it, run the motor, light the
## lamp and turn down the room. Watching the last reel to its end stamps the card.

const FILM := &"lab_files_film"
const SIDE := 0.118 # The film runs in this plane, on the +X side.
const FRAMES := 12.0 # As many pictures a second as are drawn
const BODY := "#6f7466 r0.45 m0.3"
const TRIM := "#a9adae r0.35 m0.85"
const DARK := "#1d1d1c r0.5"
const FEED := Vector3(0.15, 0.55, 0.15)
const TAKE := Vector3(0.15, 0.52, -0.23)
const LENS := Vector3(0.02, 0.27, 0.31)
## What the film passes, in order, and what threading each part is called.
const STEPS: Array[Dictionary] = [
	{"say": "Under the first sprocket", "path": [Vector3(0, 0.44, 0.2), Vector3(0, 0.385, 0.13), Vector3(0, 0.375, 0.1)]},
	{"say": "Leave a loop above the gate", "path": [Vector3(0, 0.37, 0.12), Vector3(0, 0.395, 0.165), Vector3(0, 0.365, 0.195)]},
	{"say": "Down through the gate", "path": [Vector3(0, 0.33, 0.19), Vector3(0, 0.27, 0.19), Vector3(0, 0.21, 0.19)]},
	{"say": "And a loop below", "path": [Vector3(0, 0.165, 0.185), Vector3(0, 0.15, 0.15), Vector3(0, 0.175, 0.115)]},
	{"say": "Round the sound drum", "path": [Vector3(0, 0.15, 0.06), Vector3(0, 0.115, 0.02), Vector3(0, 0.13, -0.03)]},
	{"say": "Tail into the empty reel", "path": [Vector3(0, 0.2, -0.12), Vector3(0, 0.36, -0.2), Vector3(0, 0.42, -0.215)]},
]

var is_loaded := false
var threaded := 0
## Seconds into the film.
var at := 0.0
var motor := false
var is_lit := false
var focus := 0.65 # 0 is sharp.

var _screen: LabFilesScreen
var _station: PropStation
var _reels: Array[Node3D] = []
var _wound: Array[MeshInstance3D] = []
var _strips: Array[MeshInstance3D] = []
var _glow: MeshInstance3D
var _place: Interactable
var _motor_switch: Interactable
var _lamp_switch: Interactable
var _focus_ring: Interactable
var _knob: Node3D
var _whirr: AudioStreamPlayer3D
var _tail: AudioStreamPlayer3D
var _music: AudioStreamPlayer3D
var _shot := -1
var _spoken := false
var _drawn := 0.0
var _burn := -1.0
var _away := 0.0
var _seen := 0.0
var _is_rewinding := false


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	remember()
	_build()
	_place = handle("Put the film on", Vector3(0.12, 0.42, 0.62), Vector3(0.15, 0.55, -0.03), func(player: Player) -> void: _use_reel(player))
	_station = station("Thread the film", "", Vector3(0.05, 0.34, 0.4), Vector3(0.12, 0.27, 0.03), Vector3(0.78, 0.36, 0.0), Vector3(0.1, 0.3, 0.02))
	_station.field_of_view = 48.0
	_station.began.connect(_hint)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			thread())
	_motor_switch = handle("Start the motor", Vector3(0.09, 0.08, 0.07), Vector3(-0.045, 0.1, -0.2), func(_player: Player) -> void: run(not motor))
	_motor_switch.name = "Motor"
	_lamp_switch = handle("Light the lamp", Vector3(0.09, 0.08, 0.07), Vector3(0.055, 0.1, -0.2), func(_player: Player) -> void: light(not is_lit))
	_lamp_switch.name = "Lamp"
	_focus_ring = handle("Turn the focus", Vector3(0.09, 0.09, 0.09), LENS + Vector3(-0.02, 0, -0.02), func(_player: Player) -> void: _turn_focus())
	_focus_ring.name = "Focus"
	var dimmer := handle("Turn down the room", Vector3(0.09, 0.09, 0.09), Vector3(-0.25, 0.05, -0.17), func(_player: Player) -> void: _dim())
	dimmer.name = "Dimmer"
	_whirr = loop("loop_lab_files_projector", Vector3(0, 0.2, 0), -13.0, 12.0)
	_tail = loop("loop_lab_files_tail", TAKE, -10.0, 12.0)
	set_process(false)
	_show()
	FloorManager.when_complete(func() -> void: _screen = LabFilesScreen.of(self))


func capture() -> Variant:
	return {"loaded": is_loaded, "threaded": threaded, "at": at, "focus": focus}


func restore(state: Variant) -> void:
	is_loaded = bool(state.get("loaded", false))
	threaded = int(state.get("threaded", 0))
	at = float(state.get("at", 0.0))
	focus = float(state.get("focus", 0.65))
	_show()


func is_over() -> bool:
	return at >= LabFilesFilm.length()


## Takes the film from whoever carries it, or winds back one that has been shown.
func _use_reel(player: Player) -> void:
	if is_loaded:
		if threaded < STEPS.size():
			_station.use(player)
		elif is_over() or at > 0.0:
			_rewind()
		return
	if not Hands.has(self, FILM):
		Captions.say(self, "It wants a film. There are some in the rack against the wall.")
		return
	Hands.of(player).discard()
	is_loaded = true
	at = 0.0
	threaded = 0
	sound("lab_files_tin", FEED, -6.0)
	_show()


## One more step of the threading.
func thread() -> void:
	if not is_loaded or threaded >= STEPS.size():
		return
	threaded += 1
	sound("lab_files_thread", Vector3(0.1, 0.3, 0.1), -8.0, randf_range(0.94, 1.06))
	_show()
	_hint()
	if threaded == STEPS.size():
		await get_tree().create_timer(0.9, false).timeout
		_station.leave()


func run(on: bool) -> void:
	if on == motor or _is_rewinding:
		return
	motor = on
	_away = 0.0
	sound("lab_files_motor" if on else "lab_files_motor_off", Vector3(0, 0.2, 0), -9.0)
	if on:
		_whirr.play()
		if threaded == STEPS.size() and not is_over():
			# It backs up a little, to where the voice was
			at = float(LabFilesFilm.shots()[LabFilesFilm.shot_at(at)].from)
			_play_music()
	else:
		_whirr.stop()
		_tail.stop()
		_hush()
		if is_lit and threaded == STEPS.size() and at > 0.0 and not is_over():
			_burn = 0.0
	_shot = -1
	set_process(motor or _burn >= 0.0)
	_show()


func light(on: bool) -> void:
	if on == is_lit:
		return
	if on and _screen == null:
		return
	is_lit = on
	_burn = -1.0
	sound("lab_files_lamp", Vector3(0.05, 0.1, -0.2), -8.0)
	if on:
		if _screen.showing == "slides": # One picture at a time
			for node: Node in get_tree().get_nodes_in_group(&"lab_files_slides"):
				(node as LabFilesSlideProjector).light(false)
		_screen.paint.set_shader_parameter("burn", 0.0)
		_screen.paint.set_shader_parameter("blur", focus)
		_screen.film.show_at(at if threaded == STEPS.size() else LabFilesFilm.length())
		_screen.throw("film", to_global(LENS))
		if not _screen.is_dim:
			Captions.say(self, "It is hard to see with the lights up.")
	elif _screen != null and _screen.showing == "film":
		_screen.throw("")
	_show()


## Goes to a moment, for tests and pictures.
func jump(to: float, lit := true, dim := true) -> void:
	_screen = LabFilesScreen.of(self)
	is_loaded = true
	threaded = STEPS.size()
	focus = 0.0
	if dim:
		_screen.dim(true)
	run(true)
	at = to
	_shot = LabFilesFilm.shot_at(to)
	_spoken = true
	light(lit)
	_play_music()
	_show()


func _dim() -> void:
	if _screen != null:
		_screen.dim(not _screen.is_dim)
		(get_node(^"Dimmer") as Interactable).prompt = "Turn up the room" if _screen.is_dim else "Turn down the room"


func _turn_focus() -> void:
	focus = [0.65, 0.3, 0.0, 0.35][([0.65, 0.3, 0.0, 0.35].find(snappedf(focus, 0.05)) + 1) % 4]
	sound("lab_files_dial", LENS, -10.0, 0.8)
	create_tween().tween_property(_knob, "rotation:z", _knob.rotation.z + 0.6, 0.2)
	if _screen != null and is_lit:
		_screen.paint.set_shader_parameter("blur", focus)


func _rewind() -> void:
	if motor or _is_rewinding or at <= 0.0:
		return
	_is_rewinding = true
	light(false)
	_whirr.pitch_scale = 1.7
	_whirr.play()
	set_process(true)
	var tween := create_tween()
	tween.tween_property(self, "at", 0.0, 3.0)
	await tween.finished
	_whirr.stop()
	_whirr.pitch_scale = 1.0
	_is_rewinding = false
	threaded = 0
	sound("lab_files_thread", FEED, -8.0)
	set_process(motor)
	_show()


func _process(delta: float) -> void:
	if _is_rewinding:
		for reel: Node3D in _reels:
			reel.rotation.x -= delta * 16.0
		_wind()
		return
	if _burn >= 0.0:
		_melt(delta)
		return
	for reel: Node3D in _reels:
		reel.rotation.x += delta * 2.4
	if not LabFilesKit.in_briefing(self, 2.5):
		_away += delta
		if _away > 5.0: # It is not left running.
			light(false)
			run(false)
			if _screen != null:
				_screen.dim(false)
		return
	_away = 0.0
	if threaded < STEPS.size():
		return
	if is_over():
		if not _tail.playing:
			_tail.play()
		return
	at += delta
	if is_lit:
		_seen += delta
	_follow()
	_wind()
	if is_over():
		_finish()
	_drawn += delta
	if is_lit and _drawn >= 1.0 / FRAMES:
		_drawn = fmod(_drawn, 1.0 / FRAMES)
		_screen.film.sitting = _chair_of(LabFilesKit.player_of(self))
		_screen.film.show_at(at)
		_screen.paint.set_shader_parameter("frame", floorf(at * FRAMES))
		_screen.refresh()


## Speaks each shot's line as it comes.
func _follow() -> void:
	var now := LabFilesFilm.shot_at(at)
	var shot := LabFilesFilm.shots()[now]
	if now != _shot:
		_shot = now
		_spoken = false
	if String(shot.id) == "leader":
		var second := int(at / 1.2)
		if int((at - get_process_delta_time()) / 1.2) != second or at <= get_process_delta_time():
			if _screen != null:
				_screen.sound("lab_files_pip", LabFilesScreen.MIDDLE, -14.0)
	if not _spoken and at >= float(shot.voice) and not String(shot.line).is_empty() and _screen != null:
		_spoken = true
		var line := String(shot.line)
		if String(shot.id) == "room" and _chair_of(LabFilesKit.player_of(self)) == -2:
			line = "lab_files/film_standing"
		_screen.voice.speak(line)


## Which chair the player is in: -2 for none, -1 for one that is not a folding chair.
func _chair_of(player: Player) -> int:
	if player == null or player.seat == null:
		return -2
	var chair := String(player.seat.get_parent().name)
	return chair.trim_prefix("FilesChair").to_int() - 1 if chair.begins_with("FilesChair") else -1


func _finish() -> void:
	_hush()
	_tail.play()
	_show()
	if not is_lit:
		return
	_screen.film.show_at(at)
	_screen.refresh()
	if _seen > LabFilesFilm.length() * 0.4 and LabFilesKit.in_briefing(self):
		fact("lab_film")
		SecretLab.stamp(self, "film")
	_seen = 0.0


func _hush() -> void:
	if _screen != null and _screen.voice.is_speaking():
		_screen.voice.quiet()
	if _music != null:
		_music.stop()


func _play_music() -> void:
	if _screen == null or is_over():
		return
	if _music == null:
		_music = _screen.loop("lab_files_music", LabFilesScreen.MIDDLE + Vector3(-1.9, -0.4, 0.1), -15.0, 16.0)
	_music.play(at)


## A frame held still over the lamp.
func _melt(delta: float) -> void:
	var before := _burn
	_burn += delta
	if before < 0.7 and _burn >= 0.7:
		sound("lab_files_burn", LENS, -4.0)
	_screen.paint.set_shader_parameter("burn", clampf((_burn - 0.7) / 1.8, 0.0, 1.2))
	if _burn > 3.4:
		_burn = -1.0
		set_process(motor)
		light(false)
		at = minf(at + 1.5, LabFilesFilm.length() - 0.1)
		Captions.say(self, "The film has burned through. You splice it. That makes ten.")


func _hint() -> void:
	_station.say_hint("[Space]  %s      [Esc]  Leave" % STEPS[threaded].say if threaded < STEPS.size() else "Threaded.")


func _show() -> void:
	for reel: Node3D in _reels:
		reel.visible = is_loaded or reel == _reels[1]
	for i: int in STEPS.size():
		_strips[i].visible = is_loaded and i < threaded
	var ready_to_run := is_loaded and threaded == STEPS.size()
	LabFilesKit.allow(_station, is_loaded and not ready_to_run)
	LabFilesKit.allow(_place, not is_loaded or ready_to_run and not motor and at > 0.0)
	_place.prompt = "Rewind the film" if is_loaded else "Put the film on"
	_motor_switch.prompt = "Stop the motor" if motor else "Start the motor"
	_lamp_switch.prompt = "Put out the lamp" if is_lit else "Light the lamp"
	_glow.visible = is_lit
	_wind()


## The film goes from one reel to the other.
func _wind() -> void:
	var part_done := clampf(at / LabFilesFilm.length(), 0.0, 1.0)
	_wound[0].scale = Vector3(1, 1, 1) * lerpf(1.0, 0.36, part_done)
	_wound[1].scale = Vector3(1, 1, 1) * lerpf(0.36, 1.0, part_done)
	_wound[1].visible = is_loaded and threaded == STEPS.size()


func _build() -> void:
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.2, 0.05, 0.46), 0.012, Vector3(0, 0.03, -0.02), BODY)
	art.rounded(Vector3(0.17, 0.33, 0.34), 0.03, Vector3(-0.0, 0.22, 0.0), BODY)
	art.rounded(Vector3(0.02, 0.3, 0.3), 0.008, Vector3(0.09, 0.24, 0.03), TRIM)
	art.rounded(Vector3(0.15, 0.2, 0.17), 0.04, Vector3(-0.02, 0.29, -0.12), "#5d6256 r0.45 m0.3") # Lamp house
	for i: int in 6:
		art.box(Vector3(0.1, 0.006, 0.09), Vector3(-0.02, 0.394, -0.16 + i * 0.016), DARK)
		art.box(Vector3(0.004, 0.006, 0.12), Vector3(-0.0965, 0.22 + i * 0.022, -0.12), DARK)
	# Lens barrel and gate
	art.cylinder(0.034, 0.1, Vector3(0.02, 0.27, 0.215), DARK, Vector3(90, 0, 0), 24)
	art.cylinder(0.041, 0.03, Vector3(0.02, 0.27, 0.275), TRIM, Vector3(90, 0, 0), 24)
	art.box(Vector3(0.03, 0.17, 0.022), Vector3(0.112, 0.27, 0.178), DARK)
	art.box(Vector3(0.034, 0.03, 0.026), Vector3(0.113, 0.27, 0.18), TRIM)
	# Sprockets, rollers and the sound drum
	for wheel: Array in [[0.36, 0.1, 0.022], [0.19, 0.1, 0.022], [0.125, 0.02, 0.03], [0.155, 0.065, 0.011], [0.2, -0.11, 0.011], [0.42, 0.18, 0.011]]:
		art.cylinder(wheel[2], 0.034, Vector3(SIDE, wheel[0], wheel[1]), TRIM, Vector3(0, 0, 90), 18)
		art.cylinder(wheel[2] * 0.4, 0.04, Vector3(SIDE, wheel[0], wheel[1]), DARK, Vector3(0, 0, 90), 10)
	# Arms to the reels
	art.tube([Vector3(0.09, 0.36, 0.06), Vector3(0.1, 0.46, 0.11), FEED + Vector3(-0.045, 0, 0)], 0.014, BODY)
	art.tube([Vector3(0.09, 0.32, -0.1), Vector3(0.1, 0.42, -0.18), TAKE + Vector3(-0.045, 0, 0)], 0.014, BODY)
	for hub: Vector3 in [FEED, TAKE]:
		art.cylinder(0.007, 0.075, hub + Vector3(-0.01, 0, 0), TRIM, Vector3(0, 0, 90), 10)
	# Its back, with the switches, and a dimmer for the room on a cord
	art.rounded(Vector3(0.17, 0.07, 0.03), 0.008, Vector3(0.0, 0.095, -0.175), DARK)
	art.text("MOTOR", 0.014, Vector3(-0.045, 0.121, -0.1915), "#e4dfcd r0.6", "sign", Vector3(0, 180, 0))
	art.text("LAMP", 0.014, Vector3(0.055, 0.121, -0.1915), "#e4dfcd r0.6", "sign", Vector3(0, 180, 0))
	art.rounded(Vector3(0.07, 0.045, 0.1), 0.01, Vector3(-0.25, 0.0225, -0.17), DARK)
	art.text("ROOM", 0.014, Vector3(-0.25, 0.0456, -0.2), "#e4dfcd r0.6", "sign", Vector3(-90, 180, 0))
	art.cylinder(0.014, 0.014, Vector3(-0.25, 0.05, -0.16), TRIM, Vector3.ZERO, 14)
	art.tube([Vector3(-0.25, 0.015, -0.12), Vector3(-0.2, 0.008, 0.0), Vector3(-0.12, 0.008, 0.05), Vector3(-0.08, 0.02, 0.06)], 0.005, DARK)
	art.rounded(Vector3(0.12, 0.045, 0.004), 0.002, Vector3(-0.0865, 0.12, 0.06), "#e4dfcd r0.5", Vector3(0, 90, 0))
	part(art.build(), Vector3.ZERO)
	for x: float in [-0.045, 0.055]:
		var lever := LabFilesArt.new()
		lever.cylinder(0.006, 0.03, Vector3(0, 0, -0.012), TRIM, Vector3(70, 0, 0), 10)
		part(lever.build(), Vector3(x, 0.09, -0.192))
	_glow = ball(0.028, LENS + Vector3(0, 0, -0.02), "#fff3da g5")
	_knob = pivot(Vector3(0.02, 0.27, 0.245))
	var ring := LabFilesArt.new()
	for i: int in 16:
		ring.box(Vector3(0.008, 0.004, 0.022), Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0) * 0.038, TRIM, Vector3(0, 0, 360.0 * i / 16.0))
	part(ring.build(), Vector3.ZERO, _knob)
	for hub: Vector3 in [FEED, TAKE]:
		var reel := pivot(hub)
		part(reel_mesh(), Vector3.ZERO, reel)
		_reels.append(reel)
		var wound := LabFilesArt.new()
		wound.cylinder(0.125, 0.017, Vector3.ZERO, "#2a2320 r0.3", Vector3(0, 0, 90), 28)
		_wound.append(part(wound.build(), Vector3.ZERO, reel))
	for step: Dictionary in STEPS:
		var path: Array[Vector3] = []
		for point: Vector3 in step.path:
			path.append(point + Vector3(SIDE + 0.006, 0, 0))
		var strip := LabFilesArt.new()
		strip.tube(path, 0.0045, "#2a2320 r0.25", 5)
		_strips.append(part(strip.build(), Vector3.ZERO))


## A 16 mm reel on its side, turning about X.
static func reel_mesh() -> ArrayMesh:
	var art := LabFilesArt.new()
	for side: float in [-0.0105, 0.0105]:
		art.add(Shapes.lathe(PackedVector2Array([Vector2(0.126, 0), Vector2(0.14, 0), Vector2(0.14, 0.0015), Vector2(0.126, 0.0015)]), null, 32), Vector3(side, 0, 0), TRIM, Vector3(0, 0, 90))
		art.cylinder(0.036, 0.0015, Vector3(side, 0, 0), TRIM, Vector3(0, 0, 90), 20)
		for i: int in 5:
			var a := 72.0 * i
			art.box(Vector3(0.0015, 0.1, 0.018), Vector3(side, cos(deg_to_rad(a)) * 0.083, sin(deg_to_rad(a)) * 0.083), TRIM, Vector3(a, 0, 0))
	art.cylinder(0.03, 0.02, Vector3.ZERO, DARK, Vector3(0, 0, 90), 16)
	return art.build()
