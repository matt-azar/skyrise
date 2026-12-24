class_name HospitalLabCentrifuge
extends Prop
## The centrifuge. Tubes go in so that every one has its weight opposite, the lid
## goes down, and it sings. It sings better if asked nicely, as Miss Vale does.
## The origin is on the bench top.

const PLACES := 6
const RADIUS := 0.088
const MOUTH := Vector3(0, 0.235, 0)
const TOP_SPEED := 30.0
const UP := 3.2 # Seconds to get there.
const SING := 7.2

enum Step { OPEN, SPINNING, SLOWING }

var tubes: Array[bool] = [false, false, false, false, false, false]
var parted: Array[bool] = [false, false, false, false, false, false]
var place := 0
var step := Step.OPEN
var asked := false
var speed := 0.0
var songs := 0

var _station: PropStation
var _rotor: Node3D
var _lid: Node3D
var _body: Node3D
var _in: Array[Node3D] = []
var _out: Array[Node3D] = []
var _whole: ArrayMesh
var _split: ArrayMesh
var _marker: MeshInstance3D
var _hum: AudioStreamPlayer3D
var _seconds := 0.0
var _turn := 0.0
var _busy := false


func _ready() -> void:
	remember()
	_whole = _tube_mesh(false)
	_split = _tube_mesh(true)
	_make_machine()
	_station = station("Use the centrifuge", "", Vector3(0.42, 0.34, 0.42), Vector3(0, 0.17, 0.0), Vector3(0, 0.66, 0.4), Vector3(0, 0.17, 0.05))
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void:
		_marker.show()
		_say_hint())
	_station.finished.connect(func() -> void: _marker.hide())
	_station.pressed.connect(_on_pressed)
	Hospital.listen_to(_body, "loop_hospital_lab_hum", "It hums between songs. The tune is almost something.")
	set_process(false)
	_show()


func capture() -> Dictionary:
	return {"tubes": tubes, "parted": parted, "songs": songs}


func restore(state: Dictionary) -> void:
	for i: int in PLACES:
		tubes[i] = _flag(state.get("tubes", []) as Array, i)
		parted[i] = _flag(state.get("parted", []) as Array, i)
	songs = int(state.get("songs", 0))
	_show()


func _flag(list: Array, i: int) -> bool:
	return i < list.size() and bool(list[i])


## True if the weight is even all round.
func is_balanced() -> bool:
	var pull := Vector2.ZERO
	for i: int in PLACES:
		if tubes[i]:
			pull += Vector2.from_angle(TAU * i / PLACES)
	return pull.length() < 0.01


## Brings another place to the front.
func turn(by: int) -> void:
	if step != Step.OPEN:
		return
	place = posmod(place + by, PLACES)
	sound("click", MOUTH, -18.0, 1.5)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_rotor, "rotation:y", _nearest(_rotor.rotation.y, -TAU * place / PLACES), 0.16)


## Puts a tube in the front place, or takes it out.
func change_tube() -> void:
	if step != Step.OPEN:
		return
	tubes[place] = not tubes[place]
	parted[place] = false
	sound("clink", MOUTH, -14.0, 1.6 if tubes[place] else 1.3)
	_show()


func ask() -> void:
	if step != Step.OPEN or asked:
		return
	asked = true
	Captions.say(self, "\"Please,\" you say. A small light warms up.", 3.0)
	sound("hospital_lab_please", MOUTH, -12.0)


func start() -> void:
	if step != Step.OPEN or _busy:
		return
	if not tubes.has(true):
		Captions.say(self, "It would only be going round. Give it something to carry.", 3.0)
		return
	step = Step.SPINNING
	_seconds = 0.0
	_marker.hide()
	sound("lid", MOUTH, -10.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_lid, "rotation:x", 0.0, 0.4)
	_hum.play()
	_station.say_hint("[Esc]  Step back. It will finish by itself")
	set_process(true)


func _process(delta: float) -> void:
	_seconds += delta
	if step == Step.SPINNING:
		speed = move_toward(speed, TOP_SPEED, delta * TOP_SPEED / UP)
		if not is_balanced():
			var shake := clampf(speed / 10.0, 0.0, 1.0) * 0.006
			_body.position = Vector3(randf_range(-shake, shake), 0, randf_range(-shake, shake))
			if speed > 11.0:
				sound("thud", MOUTH, -8.0, 1.2)
				Captions.say(self, "It says no. Every tube wants a friend across from it, or two friends evenly spaced.", 5.0)
				step = Step.SLOWING
		elif _seconds > UP and _seconds - delta <= UP:
			songs += 1
			sound("hospital_lab_song" if asked else "hospital_lab_scale", MOUTH, -7.0)
			if songs == 1 or asked:
				_tell_song()
		elif _seconds > UP + SING:
			for i: int in PLACES:
				parted[i] = tubes[i]
			step = Step.SLOWING
	else:
		_body.position = Vector3.ZERO
		speed = move_toward(speed, 0.0, delta * 9.0)
		if speed <= 0.0:
			_stop()
	_turn += speed * delta
	_rotor.rotation.y = _turn
	_hum.pitch_scale = maxf(0.35 + 0.65 * speed / TOP_SPEED, 0.05)
	_hum.volume_db = lerpf(-30.0, -13.0, sqrt(speed / TOP_SPEED))


func _tell_song() -> void:
	var hospital := Hospital.of(self)
	if hospital != null and asked:
		hospital.remark("Asked the centrifuge nicely. It sang.")
	fact("hospital_lab_centrifuge")


func _stop() -> void:
	step = Step.OPEN
	asked = false
	set_process(false)
	_hum.stop()
	sound("desk_bell", MOUTH, -16.0, 1.2)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_lid, "rotation:x", -1.75, 0.6)
	_rotor.rotation.y = fposmod(_turn, TAU)
	_turn = 0.0
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_rotor, "rotation:y", _nearest(_rotor.rotation.y, -TAU * place / PLACES), 0.5)
	_marker.visible = _station.in_use()
	_show()
	_say_hint()


func _nearest(from: float, to: float) -> float:
	return from + wrapf(to - from, -PI, PI)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		turn(-1)
	elif event.is_action_pressed(&"right"):
		turn(1)
	elif event.is_action_pressed(&"interact"):
		start()
	elif event.is_action_pressed(&"fire"):
		change_tube()
	elif event.is_action_pressed(&"extra"):
		ask()


func _say_hint() -> void:
	if step == Step.OPEN:
		_station.say_hint("[A] [D]  Next place      [Space]  Tube in or out      [Q]  Say please      [E]  Start")


func _show() -> void:
	var left := PLACES - tubes.count(true)
	for i: int in PLACES:
		_in[i].visible = tubes[i]
		(_in[i] as MeshInstance3D).mesh = _split if parted[i] else _whole
		_out[i].visible = i < left


func _tube_mesh(split: bool) -> ArrayMesh:
	var parts: Array[Array] = [
		[HospitalLab.glass(HospitalLab.TEST_TUBE, 0.92, "glass", 12), Vector3.ZERO],
		[Blocks.cylinder_mesh(Vector3(0.017, 0.009, 0.017), HospitalLab.COBALT), Vector3(0, 0.094, 0)],
	]
	if split:
		parts.append([Blocks.cylinder_mesh(Vector3(0.0125, 0.03, 0.0125), "#7a1c4c r0.2"), Vector3(0, 0.018, 0)])
		parts.append([Blocks.cylinder_mesh(Vector3(0.0125, 0.004, 0.0125), "#f4ecd8 r0.3"), Vector3(0, 0.035, 0)])
		parts.append([Blocks.cylinder_mesh(Vector3(0.0125, 0.036, 0.0125), "#e8b83c r0.15"), Vector3(0, 0.055, 0)])
	else:
		parts.append([Blocks.cylinder_mesh(Vector3(0.0125, 0.07, 0.0125), "#b06a5c r0.3"), Vector3(0, 0.038, 0)])
	return HospitalLab.joined(parts)


func _make_machine() -> void:
	_body = pivot(Vector3.ZERO)
	var shell: Array[Array] = [
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0.012), Vector2(0.16, 0.012), Vector2(0.172, 0.022), Vector2(0.178, 0.12), Vector2(0.172, 0.215), Vector2(0.158, 0.24), Vector2(0.146, 0.245), Vector2(0.138, 0.238), Vector2(0.134, 0.13), Vector2(0, 0.125)]), Blocks.material(HospitalLab.ENAMEL), 40), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0.176, 0.06), Vector2(0.1795, 0.064), Vector2(0.1795, 0.078), Vector2(0.176, 0.082)]), Blocks.material(HospitalLab.COBALT), 40), Vector3.ZERO],
		[Blocks.rounded_mesh(Vector3(0.13, 0.072, 0.03), 0.008, HospitalLab.ENAMEL), Vector3(0, 0.145, 0.172)],
		[Blocks.cylinder_mesh(Vector3(0.042, 0.008, 0.042), HospitalLab.STEEL), HospitalLab.turned(Vector3(-0.03, 0.146, 0.189), Vector3(90, 0, 0))],
		[Blocks.cylinder_mesh(Vector3(0.036, 0.0084, 0.036), "#f4ecd4 r0.5 g0.2"), HospitalLab.turned(Vector3(-0.03, 0.146, 0.1896), Vector3(90, 0, 0))],
		[Blocks.box_mesh(Vector3(0.0015, 0.015, 0.0008), "#8a1f18"), HospitalLab.turned(Vector3(-0.034, 0.149, 0.1942), Vector3(0, 0, 40))],
		[Blocks.cylinder_mesh(Vector3(0.024, 0.016, 0.024), HospitalLab.BLACK), HospitalLab.turned(Vector3(0.032, 0.146, 0.194), Vector3(90, 0, 0))],
		[Blocks.rounded_mesh(Vector3(0.07, 0.014, 0.018), 0.004, HospitalLab.STEEL), Vector3(0, 0.235, -0.162)],
	]
	for i: int in 3:
		var way := Vector3(sin(TAU * i / 3.0), 0, cos(TAU * i / 3.0)) * 0.13
		shell.append([Blocks.cylinder_mesh(Vector3(0.03, 0.014, 0.03), HospitalLab.BLACK), way + Vector3(0, 0.007, 0)])
	part(HospitalLab.joined(shell), Vector3.ZERO, _body)
	words("PLEASE.", 0.013, Vector3(0, 0.096, 0.181), Color("17307f"), "sign", _body)
	_rotor = pivot(Vector3(0, 0.15, 0), _body)
	var spokes: Array[Array] = [[Shapes.lathe(PackedVector2Array([Vector2(0, 0.02), Vector2(0.026, 0.02), Vector2(0.03, 0.03), Vector2(0.03, 0.052), Vector2(0.012, 0.066), Vector2(0, 0.068)]), Blocks.material(HospitalLab.STEEL), 20), Vector3.ZERO]]
	for i: int in PLACES:
		var turn_it := Basis(Vector3.UP, TAU * i / PLACES)
		var lean := turn_it * Basis(Vector3.RIGHT, 0.32)
		var at := turn_it * Vector3(0, 0, RADIUS)
		spokes.append([Blocks.rounded_mesh(Vector3(0.014, 0.01, 0.07), 0.003, HospitalLab.STEEL), Transform3D(turn_it, turn_it * Vector3(0, 0.038, 0.05))])
		spokes.append([Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.028), Vector2(0.01, -0.028), Vector2(0.012, -0.02), Vector2(0.012, 0.044), Vector2(0.0135, 0.047), Vector2(0.0098, 0.047), Vector2(0.0098, -0.015)]), Blocks.material(HospitalLab.BRASS), 14), Transform3D(lean, at)])
		var tube := part(_whole, at, _rotor)
		tube.basis = lean
		tube.position += lean * Vector3(0, -0.018, 0)
		_in.append(tube)
	part(HospitalLab.joined(spokes), Vector3.ZERO, _rotor)
	_marker = part(Shapes.lathe(PackedVector2Array([Vector2(0.02, 0), Vector2(0.0185, 0.002), Vector2(0.0155, 0.002), Vector2(0.014, 0)]), Blocks.material("#ffc860 r0.4 g1.6"), 20), Vector3(0, 0.2, RADIUS + 0.015), _body)
	_marker.rotation.x = 0.32
	_marker.hide()
	_lid = pivot(Vector3(0, 0.242, -0.158), _body)
	part(HospitalLab.joined([
		[Shapes.lathe(PackedVector2Array([Vector2(0.158, 0), Vector2(0.16, 0.008), Vector2(0.14, 0.024), Vector2(0.09, 0.036), Vector2(0.082, 0.036), Vector2(0.084, 0.03), Vector2(0.136, 0.016), Vector2(0.15, 0.002)]), Blocks.material(HospitalLab.ENAMEL), 40), Vector3(0, 0.003, 0.158)],
		[Shapes.lathe(PackedVector2Array([Vector2(0.084, 0.033), Vector2(0.05, 0.039), Vector2(0, 0.041)]), Blocks.material("glass"), 24), Vector3(0, 0.003, 0.158)],
		[Shapes.sphere(Vector3(0.03, 0.022, 0.03), Blocks.material(HospitalLab.COBALT), 14), Vector3(0, 0.036, 0.283)],
	]), Vector3.ZERO, _lid)
	_lid.rotation.x = -1.75
	_hum = loop("loop_hospital_lab_spin", MOUTH, -20.0, 9.0)
	# The tubes that wait, in a block beside it.
	var block := pivot(Vector3(0.265, 0, 0.09))
	var holder: Array[Array] = [[Blocks.rounded_mesh(Vector3(0.09, 0.045, 0.13), 0.006, "hospital_birch"), Vector3(0, 0.0225, 0)]]
	for i: int in PLACES:
		var waiting := part(_whole, Vector3(-0.022 + 0.044 * (i % 2), 0.018, -0.04 + 0.04 * (i / 2)), block)
		_out.append(waiting)
	part(HospitalLab.joined(holder), Vector3.ZERO, block)
