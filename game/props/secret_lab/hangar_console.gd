class_name LabHangarConsole
extends Prop
## The four desks in the gallery that raise the lifting field: power, coils, tuning
## and field, in that order. Each step is remembered, and nothing can be broken.
##
## Everything that floats reads `power`, from 0 to 1. The rest of the floor hears
## the news `field`.

signal stepped
## The field was set at once, without its minute of rising.
signal jumped

const GROUP := &"lab_hangar_console"
const DESKS: Array[float] = [-2.07, -0.69, 0.69, 2.07]
const SLOPE := Vector3(0, 0.84, 0.1815) # The middle of a desk's sloping face
const FASCIA := Vector3(0, 0.9975, 0.0115)
const GREEN := Vector2(0.6, 0.72) # Where the bus should stand
const LOCK := 0.03 # Turns between the notes that count as in tune
const HINTS: Array[String] = [
	"[Space]  Main breaker      [A] [D]  Exciter      [Esc]  Step back",
	"[1] to [8]  Coil switches, or [A] [D] and [Space]      [Esc]  Step back",
	"[A] [D]  Pitch      [W] [S]  Phase      [Esc]  Step back",
	"[W] [S]  Field lever      [Space]  Quench      [Esc]  Step back",
]

var power := 0.0
var breaker := false
var exciter := 0.0
var coils: Array[bool] = [false, false, false, false, false, false, false, false]
var pitch := 0.18
var phase := 0.3
var is_tuned := false
var lever := 0.0
## Where the pitch knob has to stand. 
var note_at := 0.63

var stations: Array[PropStation] = []

var _slopes: Array[Node3D] = []
var _fascias: Array[Node3D] = []
var _bus := 0.0
var _balance := 0.0
var _load := 0.0
var _drift := 0.0
var _chosen := 0
var _waiting := -1 # The coil whose opposite must come next
var _was_on := false
var _held := 0.0
var _settling := 0.0
var _ready_before := false
var _tick := 0.0
var _needles: Dictionary[String, Node3D] = {}
var _lamps: Dictionary[String, MeshInstance3D] = {}
var _coil_lamps: Array[MeshInstance3D] = []
var _toggles: Array[Node3D] = []
var _marker: MeshInstance3D
var _breaker_arm: Node3D
var _knobs: Dictionary[String, Node3D] = {}
var _grip: Node3D
var _scope: ShaderMaterial
var _hum: AudioStreamPlayer3D
var _their_note: AudioStreamPlayer3D
var _our_note: AudioStreamPlayer3D
var _voice: Voice


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	for i: int in 4:
		var slope := pivot(SLOPE + Vector3(DESKS[i], 0, 0))
		slope.rotation_degrees.x = -68.0
		_slopes.append(slope)
		var fascia := pivot(FASCIA + Vector3(DESKS[i], 0, 0))
		fascia.rotation_degrees.x = -12.4
		_fascias.append(fascia)
		var id: String = ["power", "coils", "tuning", "field"][i]
		LabHangarKit.faces(slope, [[id + "_desk", Vector2(1.28, 0.32), Vector3(0, 0, 0.002)]])
		LabHangarKit.faces(fascia, [[id + "_fascia", Vector2(1.28, 0.2), Vector3(0, 0, 0.002)]])
		stations.append(_seat_at(i))
	await FloorManager.breathe(self)
	_build_power()
	_build_coils()
	await FloorManager.breathe(self)
	_build_tuning()
	_build_field()
	_hum = loop("loop_lab_hangar_hum", Vector3(0, 0.4, 0), -14.0, 16.0)
	_their_note = loop("loop_lab_hangar_note", Vector3(DESKS[2], 1, 0), -12.0, 8.0)
	_our_note = loop("loop_lab_hangar_ours", Vector3(DESKS[2], 1, 0), -14.0, 8.0)
	_voice = Voice.add_to(self, Vector3(0, 1.1, 0), -2.0)
	_show(true)
	FloorManager.when_complete(_begin)


func capture() -> Variant:
	return {"breaker": breaker, "exciter": exciter, "coils": coils.duplicate(), "pitch": pitch, "phase": phase, "tuned": is_tuned, "lever": lever, "note": note_at}


func restore(state: Variant) -> void:
	breaker = bool(state.get("breaker", false))
	exciter = float(state.get("exciter", 0.0))
	for i: int in 8:
		coils[i] = bool((state.get("coils", coils) as Array)[i])
	pitch = float(state.get("pitch", pitch))
	phase = float(state.get("phase", phase))
	is_tuned = bool(state.get("tuned", false))
	lever = float(state.get("lever", 0.0))
	note_at = float(state.get("note", note_at))
	_waiting = -1
	for i: int in 8:
		if coils[i] and not coils[_opposite(i)]:
			_waiting = i
	_bus = exciter if breaker else 0.0
	_ready_before = is_powered()
	power = lever if can_lift() else 0.0
	_show(true)


## The console on this floor, or null.
static func on(node: Node) -> LabHangarConsole:
	return node.get_tree().get_first_node_in_group(GROUP) as LabHangarConsole


func is_powered() -> bool:
	return breaker and exciter >= GREEN.x and exciter <= GREEN.y


func has_coils() -> bool:
	return not coils.has(false)


func can_lift() -> bool:
	return is_powered() and has_coils() and is_tuned


## Turns between the Article's note and ours.
func apart() -> float:
	return wrapf(_drift + (phase - 0.5) * 1.6, -0.5, 0.5)


## Cycles between them.
func off_pitch() -> float:
	var off := (pitch - note_at) * 12.0
	return 0.0 if absf(off) < 0.12 else off # Close enough, and the two notes pull together.


## Everything ready and the field up, for tests and pictures.
func start_up(at := 1.0) -> void:
	breaker = true
	exciter = 0.66
	coils.fill(true)
	_waiting = -1
	pitch = note_at
	is_tuned = true
	lever = at
	_bus = exciter
	power = at
	_ready_before = true
	_show(true)
	_share()
	jumped.emit()


func throw_breaker() -> void:
	breaker = not breaker
	Sounds.play(_slopes[0], "lab_hangar_breaker", Vector3.ZERO, -2.0)
	if not breaker:
		_drop("The bus has no power.")
	_show()


func turn_exciter(by: float) -> void:
	exciter = clampf(exciter + by, 0.0, 1.0)


## Throws one coil's switch. They go in as opposite pairs, or the balance relay
## opens them all again.
func throw_coil(i: int) -> void:
	_chosen = i
	coils[i] = not coils[i]
	Sounds.play(_slopes[1], "switch", Vector3.ZERO, -6.0, 0.8)
	if coils[i]:
		if not is_powered():
			stations[1].say_hint("Coil %d is switched in, but the bus has no power. See desk 1." % (i + 1))
		else:
			Sounds.play(_slopes[1], "lab_hangar_coil", Vector3.ZERO, -4.0, 0.9 + i * 0.02)
		if _waiting >= 0 and i != _opposite(_waiting):
			_trip()
			return
		_waiting = -1 if _waiting >= 0 else i
	else:
		_waiting = -1
		for k: int in 8:
			if coils[k] and not coils[_opposite(k)]:
				if _waiting >= 0: # Two pairs broken at once.
					_trip()
					return
				_waiting = k
		if lever > 0.0 and power > 0.0:
			_drop("The coil ring is open, so the field dropped.")
	if has_coils() and is_powered():
		stations[1].say_hint("All eight coils are in and balanced. Next, go to desk 3.")
	elif coils[i] and is_powered():
		stations[1].say_hint("Coil %d is in. " % (i + 1) + ("Now switch in its opposite, %d." % (_opposite(i) + 1) if _waiting >= 0 else "The ring is balanced."))
	_show()


func quench() -> void:
	Sounds.play(_slopes[3], "button", Vector3.ZERO, 0.0, 0.8)
	if power > 0.0 or lever > 0.0:
		_drop("The field is off. Stand clear until everything is down.")
	_show()


func _opposite(i: int) -> int:
	return (i + 4) % 8


func _trip() -> void:
	coils.fill(false)
	_waiting = -1
	Sounds.play(_slopes[1], "lab_hangar_trip")
	stations[1].say_hint("The coils were out of balance, so the relay opened all of them. Use opposite pairs, such as 1 and 5.")
	if power > 0.0 or lever > 0.0:
		_drop("")
	_show()


## Lets the field down.
func _drop(why: String) -> void:
	if power > 0.0:
		Sounds.play(_slopes[3], "lab_hangar_quench", Vector3.ZERO, -2.0)
	lever = 0.0
	if not why.is_empty():
		for one: PropStation in stations:
			if one.in_use():
				one.say_hint(why)


func _speak(id: String) -> void:
	if is_inside_tree():
		_voice.speak("lab_hangar/vail_" + id)


func _begin() -> void:
	_share.call_deferred() # After everybody has started listening.
	if power > 0.0:
		jumped.emit.call_deferred()


## Tells the floor when the field comes up or goes down.
func _share() -> void:
	var on_now := power > 0.03
	if on_now == _was_on:
		return
	_was_on = on_now
	var lab := SecretLab.of(self)
	if lab != null:
		lab.tell(&"field", {"on": on_now})
	stepped.emit()


func _process(delta: float) -> void:
	var used := stations.find_custom(func(one: PropStation) -> bool: return one.in_use())
	var goal := lever if can_lift() else 0.0
	var wanted_bus := exciter if breaker else 0.0
	if used < 0 and is_equal_approx(power, goal) and absf(_bus - wanted_bus) < 0.004 and _tick <= 0.0:
		var keep := breaker and LabHangarKit.is_near(self, 14.0)
		if _hum.playing != keep:
			_hum.playing = keep
		return
	if used >= 0:
		_work(used, delta)
	_bus = lerpf(_bus, wanted_bus, 1.0 - exp(-1.6 * delta))
	var before := power
	power = move_toward(power, goal, delta * (0.22 if goal > power else 0.5))
	if goal == 0.0 and power < 0.005:
		power = 0.0
	_share()
	if lever > 0.0 and not can_lift():
		_drop("The field dropped. Check desks 1, 2 and 3.")
	if used == 3 and power >= 0.45 and before <= power:
		_held += delta
		if _held > 2.0:
			_held = -INF
			SecretLab.stamp(self, "field")
			_speak("field")
	elif power < 0.1:
		_held = 0.0
	var is_good := is_powered() and absf(_bus - exciter) < 0.03
	if is_good and not _ready_before:
		_ready_before = true
		stations[0].say_hint("The bus voltage is in range. Next, go to desk 2.")
	elif not is_powered():
		_ready_before = false
	_tick = 0.5 if used >= 0 or not is_equal_approx(power, goal) or absf(_bus - wanted_bus) > 0.004 else _tick - delta
	_hum.playing = breaker if _hum.playing != breaker else _hum.playing
	_hum.pitch_scale = 0.8 + _bus * 0.35
	_show()


func _work(desk: int, delta: float) -> void:
	var stick := stations[desk].stick()
	match desk:
		0:
			if stick.x != 0.0:
				turn_exciter(stick.x * delta * 0.22)
				_click(delta, stick.x)
		2:
			var before := off_pitch()
			if stick != Vector2.ZERO:
				if is_tuned and power > 0.0 and absf(stick.x) > 0.1:
					is_tuned = false
				pitch = clampf(pitch + stick.x * delta * 0.13, 0.0, 1.0)
				phase = clampf(phase - stick.y * delta * 0.22, 0.0, 1.0)
				_click(delta, stick.x + stick.y)
				_settling = 0.0
			var off := off_pitch()
			_drift = wrapf(_drift + off * delta * 0.35, -0.5, 0.5)
			if before != 0.0 and off == 0.0:
				stations[2].say_hint("The pitch matches. Now bring the two traces together.    [W] [S]  Phase")
				# Whatever is left between them can always be taken up by the phase knob.
				_drift = clampf(_drift, -0.42, 0.42)
			elif before == 0.0 and off != 0.0:
				is_tuned = false
			var has_power := is_powered()
			_their_note.playing = _their_note.playing or has_power
			_our_note.playing = _our_note.playing or has_power
			if not has_power:
				_their_note.stop()
				_our_note.stop()
				stations[2].say_hint("The bus has no power. See desk 1.")
			_our_note.pitch_scale = 1.0 + off * 0.7 / 196.0
			var close := has_power and off == 0.0 and absf(apart()) < LOCK
			if close and not is_tuned:
				_settling += delta
				if _settling > 0.5:
					is_tuned = true
					Sounds.play(_fascias[2], "beep", Vector3.ZERO, -16.0, 0.7)
					stations[2].say_hint("The field is in tune. Next, go to desk 4.")
			elif not close and off == 0.0 and stick.y != 0.0:
				is_tuned = false
		3:
			if stick.y != 0.0:
				if can_lift():
					lever = clampf(lever - stick.y * delta * 0.3, 0.0, 1.0)
				elif stick.y < 0.0:
					stations[3].say_hint("The lever is locked. Still to do: %s." % _missing())


func _missing() -> String:
	var left := PackedStringArray()
	if not is_powered():
		left.append("1 Power")
	if not has_coils():
		left.append("2 Coils")
	if not is_tuned:
		left.append("3 Tuning")
	return ", ".join(left)


func _click(delta: float, turned: float) -> void:
	_settling = 0.0
	if fmod(Time.get_ticks_msec() / 1000.0, 0.14) < delta and absf(turned) > 0.1:
		sound("plant_detent", Vector3(0, 1, 0.2), -24.0, 1.4)


func _seat_at(i: int) -> PropStation:
	var x := DESKS[i]
	var made := station("%s desk" % ["Power", "Coils", "Tuning", "Field"][i], HINTS[i], Vector3(1.24, 0.42, 0.42), Vector3(x, 0.95, 0.16), Vector3(x, 1.46, 0.74), Vector3(x, 1.02, 0.0))
	made.name = ["Power", "Coils", "Tuning", "Field"][i]
	made.field_of_view = 54.0
	made.pressed.connect(_on_pressed.bind(i))
	made.finished.connect(func() -> void:
		_their_note.stop()
		_our_note.stop()
		made.hint = HINTS[i])
	return made


func _on_pressed(event: InputEvent, desk: int) -> void:
	var fires := event.is_action_pressed(&"fire") and stations[desk].is_held()
	match desk:
		0:
			if fires:
				throw_breaker()
		1:
			var key := event as InputEventKey
			if key != null and key.pressed and not key.echo and key.physical_keycode >= KEY_1 and key.physical_keycode <= KEY_8:
				throw_coil(key.physical_keycode - KEY_1)
			elif fires:
				throw_coil(_chosen)
			elif event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
				_chosen = posmod(_chosen + (1 if event.is_action_pressed(&"right") else -1), 8)
				_show()
		3:
			if fires:
				quench()


func _build_power() -> void:
	var slope := _slopes[0]
	var fascia := _fascias[0]
	var made := BowlingAssembly.new()
	made.box(Vector3(0.09, 0.17, 0.012), Vector3(-0.42, -0.018, 0.006), LabHangarKit.DARK)
	for y: float in [-0.085, 0.05]:
		made.box(Vector3(0.07, 0.02, 0.03), Vector3(-0.42, y, 0.02), "#a9712e r0.35 m0.8")
	part(made.build(), Vector3.ZERO, slope)
	_breaker_arm = pivot(Vector3(-0.42, -0.018, 0.012), slope)
	var arm := BowlingAssembly.new()
	arm.box(Vector3(0.022, 0.012, 0.13), Vector3(0, 0, 0.065), LabHangarKit.STEEL)
	arm.cylinder(0.014, 0.12, Vector3(0, 0, 0.135), LabHangarKit.BAKELITE, Vector3(0, 0, 90))
	part(arm.build(), Vector3.ZERO, _breaker_arm)
	_knobs["exciter"] = _knob(slope, Vector2(0.12, -0.015), 0.055)
	_needles["battery"] = LabHangarKit.needle(fascia, Vector2(-0.46, 0), 0.08)
	_needles["bus"] = LabHangarKit.needle(fascia, Vector2(0, 0), 0.085)
	_needles["load"] = LabHangarKit.needle(fascia, Vector2(0.46, 0), 0.08)
	for one: Array in [["battery", -0.27], ["bus", 0.23], ["ready", 0.31]]:
		_lamps[one[0]] = LabHangarKit.pilot(self, fascia, Vector2(one[1], 0.0))


func _build_coils() -> void:
	var slope := _slopes[1]
	var made := BowlingAssembly.new()
	for i: int in 8:
		var x := -0.49 + i * 0.14
		made.cylinder(0.014, 0.012, Vector3(x, -0.021, 0.006), LabHangarKit.ALUMINUM, Vector3(90, 0, 0), 12)
		var bat := pivot(Vector3(x, -0.021, 0.01), slope)
		var lever_part := BowlingAssembly.new()
		lever_part.lathe([Vector2(0.004, 0), Vector2(0.005, 0.02), Vector2(0.009, 0.042), Vector2(0.007, 0.05), Vector2(0, 0.052)], Vector3.ZERO, LabHangarKit.ALUMINUM, Vector3(90, 0, 0), 10)
		part(lever_part.build(), Vector3.ZERO, bat)
		_toggles.append(bat)
		var way := deg_to_rad(i * 45.0)
		_coil_lamps.append(LabHangarKit.bead(self, _fascias[1], Vector3(-0.34 + sin(way) * 0.06, cos(way) * 0.06, 0.005), 0.008))
	part(made.build(), Vector3.ZERO, slope)
	_marker = box(Vector3(0.05, 0.005, 0.003), Vector3.ZERO, LabHangarKit.LAMP_AMBER, slope)
	_needles["balance"] = LabHangarKit.needle(_fascias[1], Vector2(0.02, 0), 0.085)
	_needles["ring"] = LabHangarKit.needle(_fascias[1], Vector2(0.4, 0), 0.08)


func _build_tuning() -> void:
	_knobs["pitch"] = _knob(_slopes[2], Vector2(-0.3, -0.02), 0.055)
	_knobs["phase"] = _knob(_slopes[2], Vector2(0.1, -0.02), 0.044)
	_needles["off"] = LabHangarKit.needle(_fascias[2], Vector2(-0.44, 0), 0.08)
	_lamps["tuned"] = LabHangarKit.pilot(self, _fascias[2], Vector2(0.44, 0), 0.016)
	_scope = ShaderMaterial.new()
	_scope.shader = load("res://game/props/secret_lab/hangar_scope.gdshader") as Shader
	var screen := QuadMesh.new()
	screen.size = Vector2(0.3, 0.168)
	screen.material = _scope
	part(screen, Vector3(0, 0, 0.004), _fascias[2])


func _build_field() -> void:
	var fascia := _fascias[3]
	_needles["lift"] = LabHangarKit.needle(fascia, Vector2(0, 0), 0.09)
	for one: Array in [["i_power", -0.5], ["i_coils", -0.38], ["i_tuned", -0.26]]:
		_lamps[one[0]] = LabHangarKit.pilot(self, fascia, Vector2(one[1], 0.0))
	_lamps["field"] = LabHangarKit.pilot(self, fascia, Vector2(0.42, -0.01), 0.026)
	_grip = pivot(Vector3(-0.1, -0.114, 0), _slopes[3])
	var made := BowlingAssembly.new()
	made.box(Vector3(0.012, 0.02, 0.07), Vector3(0, 0, 0.035), LabHangarKit.STEEL)
	made.rounded(Vector3(0.12, 0.03, 0.034), 0.012, Vector3(0, 0, 0.08), LabHangarKit.BAKELITE)
	part(made.build(), Vector3.ZERO, _grip)
	var button := BowlingAssembly.new()
	button.cylinder(0.05, 0.012, Vector3(0.4, -0.02, 0.006), LabHangarKit.YELLOW, Vector3(90, 0, 0))
	button.lathe([Vector2(0.02, 0), Vector2(0.02, 0.02), Vector2(0.038, 0.022), Vector2(0.038, 0.034), Vector2(0.026, 0.042), Vector2(0, 0.045)], Vector3(0.4, -0.02, 0.01), LabHangarKit.MAGENTA, Vector3(90, 0, 0), 20)
	part(button.build(), Vector3.ZERO, _slopes[3])


## A fluted knob with a pointer, facing out of a desk.
func _knob(parent: Node3D, at: Vector2, radius: float) -> Node3D:
	var turning := pivot(Vector3(at.x, at.y, 0), parent)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(radius, 0), Vector2(radius, 0.012), Vector2(radius * 0.72, 0.016), Vector2(radius * 0.66, 0.045), Vector2(radius * 0.5, 0.05), Vector2(0, 0.05)], Vector3.ZERO, LabHangarKit.BAKELITE, Vector3(90, 0, 0), 24)
	for i: int in 10:
		var way := TAU * i / 10.0
		made.cylinder(0.004, 0.03, Vector3(sin(way) * radius * 0.7, cos(way) * radius * 0.7, 0.03), LabHangarKit.BAKELITE, Vector3(90, 0, 0), 5)
	made.box(Vector3(0.004, radius * 0.6, 0.003), Vector3(0, radius * 0.62, 0.0135), "#f4efdf r0.6")
	made.box(Vector3(0.004, radius * 0.45, 0.002), Vector3(0, radius * 0.25, 0.0505), "#f4efdf r0.6")
	part(made.build(), Vector3.ZERO, turning)
	return turning


## Moves every needle, switch and lamp to where things stand.
func _show(instant := false) -> void:
	if _grip == null:
		return
	var moves := 1.0 if instant else 0.25
	var ring := coils.count(true) / 8.0
	_load = lerpf(_load, _bus * (0.1 + ring * 0.35 + power * 0.45), moves)
	_balance = lerpf(_balance, 0.0 if _waiting < 0 else (0.5 if _waiting < 4 else -0.5), moves * 0.6)
	LabHangarKit.point(_needles["battery"], 0.82 - _load * 0.08)
	LabHangarKit.point(_needles["bus"], _bus + sin(Time.get_ticks_msec() * 0.013) * 0.004 * _bus)
	LabHangarKit.point(_needles["load"], _load)
	LabHangarKit.point(_needles["balance"], 0.5 + _balance)
	LabHangarKit.point(_needles["ring"], ring * _bus * 1.3)
	LabHangarKit.point(_needles["off"], 0.5 + clampf((pitch - note_at) * 1.2, -0.5, 0.5) if is_powered() else 0.5)
	LabHangarKit.point(_needles["lift"], power)
	_breaker_arm.rotation.x = lerp_angle(_breaker_arm.rotation.x, deg_to_rad(-50.0 if breaker else 50.0), moves)
	_knobs["exciter"].rotation.z = -deg_to_rad(lerpf(-130, 130, exciter))
	_knobs["pitch"].rotation.z = -deg_to_rad(lerpf(-130, 130, pitch))
	_knobs["phase"].rotation.z = -deg_to_rad(lerpf(-130, 130, phase))
	_grip.position.y = lerpf(-0.114, 0.07, lever)
	for i: int in 8:
		_toggles[i].rotation.x = deg_to_rad(-24.0 if coils[i] else 24.0)
		LabHangarKit.light(_coil_lamps[i], coils[i] and is_powered())
	_marker.position = Vector3(-0.49 + _chosen * 0.14, -0.066, 0.003)
	_marker.visible = stations[1].in_use()
	LabHangarKit.light(_lamps["battery"], true)
	LabHangarKit.light(_lamps["bus"], breaker)
	LabHangarKit.light(_lamps["ready"], is_powered(), LabHangarKit.LAMP_GREEN)
	LabHangarKit.light(_lamps["tuned"], is_tuned and is_powered(), LabHangarKit.LAMP_GREEN)
	LabHangarKit.light(_lamps["i_power"], is_powered(), LabHangarKit.LAMP_GREEN)
	LabHangarKit.light(_lamps["i_coils"], has_coils(), LabHangarKit.LAMP_GREEN)
	LabHangarKit.light(_lamps["i_tuned"], is_tuned, LabHangarKit.LAMP_GREEN)
	LabHangarKit.light(_lamps["field"], power > 0.03, LabHangarKit.LAMP_RED)
	_scope.set_shader_parameter(&"power", 1.0 if is_powered() else 0.0)
	_scope.set_shader_parameter(&"shift", 0.0 if is_tuned else apart())
	_scope.set_shader_parameter(&"tuned", is_tuned)
