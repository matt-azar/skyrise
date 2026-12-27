extends Prop
## The transmitter behind everything Halflight says. The carrier switch takes the
## station off the air. Putting it back takes four steps in order: filaments,
## plate, tuning, carrier. Any other order trips the breaker.

const FRONT := 0.45
const WARM_SECONDS := 9.0
const COOL_SECONDS := 5.0
const TUNED := 0.88
const NEAR := 16.0

const BREAKER := Vector3(-2.4, 1.3, FRONT)
const METERS := {
	"line": Vector3(-2.4, 1.86, FRONT), "plate": Vector3(-0.37, 1.8, FRONT), "output": Vector3(0, 1.8, FRONT),
	"antenna": Vector3(0.37, 1.8, FRONT), "four": Vector3(2.62, 1.92, FRONT),
}
const SOCKET := Vector3(2.7, 0.98, 0.1)

var filaments := true
var plate := true
var tripped := false
## Where the tuning wheel is, and where the antenna wants it, from 0 to 1.
var tuning := 0.5
var best := 0.5
## Health of the tube in the fifth cabinet's last socket, or "" for none.
var socket := "dead"

var _on := true
var _heat := 1.0
var _spin := 1.0
var _needles: Dictionary[String, Node3D] = {}
var _shown: Dictionary[String, float] = {}
var _lamps: Dictionary[String, StandardMaterial3D] = {}
var _glow: StandardMaterial3D
var _four_glow: StandardMaterial3D
var _four_heat := 0.0
var _tube_stand: Node3D
var _light: OmniLight3D
var _hum: AudioStreamPlayer3D
var _fans: Array[Node3D] = []
var _levers: Dictionary[String, Node3D] = {}
var _handles: Dictionary[String, Interactable] = {}
var _wheel: Node3D
var _station: PropStation
var _air: RadioAir


func _ready() -> void:
	remember()
	_glow = _own("#ff6a1c r0.4")
	_four_glow = _own("#ff6a1c r0.4")
	_make_tubes()
	for id: String in METERS:
		_make_meter(id)
	_make_controls()
	_make_panels()
	for x: float in [-2.4, 1.2]:
		var fan := pivot(Vector3(x, 0.52, FRONT + 0.012))
		var outline := PackedVector2Array()
		for i: int in 5:
			for part: Array in [[0.02, 0.0], [0.15, 0.12], [0.155, 0.75], [0.03, 0.95]]:
				var angle: float = TAU * (i + part[1]) / 5.0
				outline.append(Vector2(cos(angle), sin(angle)) * part[0])
		part(Shapes.prism(outline, 0.006, Blocks.material("#8f9490 r0.4 m0.6")), Vector3.ZERO, fan)
		_fans.append(fan)
	_light = lamp(Vector3(0.6, 1.35, 0.75), Color("ff9a4a"), 1.4, 5.0)
	_hum = loop("loop_radio_hum", Vector3(0, 1.0, 0.3), -14.0, 13.0)
	_hum.play()
	_show(true)
	FloorManager.when_complete(_find_air)


func capture() -> Variant:
	return {"filaments": filaments, "plate": plate, "tripped": tripped, "tuning": tuning, "best": best, "socket": socket, "on": _on}


func restore(state: Variant) -> void:
	filaments = bool(state.filaments)
	plate = bool(state.plate)
	tripped = bool(state.tripped)
	tuning = float(state.tuning)
	best = float(state.best)
	socket = String(state.socket)
	_heat = 1.0 if filaments else 0.0
	_on = bool(state.on)
	_place_socket_tube()
	_show(true)


func is_warm() -> bool:
	return filaments and _heat >= 0.98


## How well the antenna takes the power, from 0 to 1.
func match_quality() -> float:
	return exp(-pow((tuning - best) / 0.07, 2.0))


## The carrier switch, both ways.
func throw_carrier() -> void:
	sound("radio_big_switch", _levers.carrier.position, -2.0)
	if _on:
		filaments = false
		plate = false
		_shift_best()
		_set_air(false)
		sound("radio_spin_down", Vector3(0, 1, 0.3), -8.0)
	elif tripped:
		_flick("carrier")
		_ask_for_reset()
		return
	elif not plate or match_quality() < TUNED:
		trip("The antenna was not tuned." if plate else "The plate voltage was off.")
		return
	else:
		_set_air(true)
	_show()


func throw_filaments() -> void:
	sound("radio_small_switch", _handles.filaments.position, -4.0)
	if tripped:
		_flick("filaments")
		_ask_for_reset()
		return
	if filaments and plate:
		trip("The plate voltage was still on.")
		return
	filaments = not filaments
	if filaments:
		sound("radio_spin_up", Vector3(0, 1, 0.3), -10.0)
	_show()


func throw_plate() -> void:
	sound("button", _handles.plate.position, -4.0)
	if tripped:
		_ask_for_reset()
		return
	if plate:
		if _on:
			trip("The carrier was still on.")
			return
		plate = false
	elif not is_warm():
		trip("The filaments were not warm.")
		return
	else:
		plate = true
		sound("radio_plate_on", Vector3(0.6, 1, 0.3), -4.0)
	_show()


func throw_breaker() -> void:
	if not tripped:
		Captions.say(self, "The breaker is already on.")
		return
	tripped = false
	sound("radio_big_switch", BREAKER, -4.0, 1.25)
	_show()


func _ask_for_reset() -> void:
	Captions.say(self, "Reset the main breaker first.")


## Out of order. Everything lets go at once, and the reason is said.
func trip(why: String) -> void:
	var was_warm := filaments
	tripped = true
	filaments = false
	plate = false
	_shift_best()
	sound("radio_trip", BREAKER, 2.0)
	if was_warm:
		sound("radio_spin_down", Vector3(0, 1, 0.3), -10.0)
	_set_air(false)
	Captions.say(self, "The breaker has tripped. " + why, 5.0)
	_show()


func _find_air() -> void:
	_air = RadioAir.on(self)
	if _air == null:
		return
	_air.carrier_changed.connect(_on_carrier_changed)
	_on_carrier_changed(_air.carrier)


## Somebody else may switch the carrier too, so keep up.
func _on_carrier_changed(now: bool) -> void:
	if now == _on:
		return
	_on = now
	if now:
		filaments = true
		plate = true
		tripped = false
		tuning = best
		_heat = 1.0
	else:
		plate = false
	_show()


func _set_air(now: bool) -> void:
	_on = now
	if _air != null:
		_air.set_carrier(now)


func _shift_best() -> void:
	best = fposmod(tuning + randf_range(0.25, 0.7) - 0.1, 0.8) + 0.1


func _on_socket(player: Player) -> void:
	var hands := Hands.of(player)
	var held := hands.item as RadioTube
	var old := socket
	if held == null and old.is_empty():
		return
	socket = held.health() if held != null else ""
	if held != null:
		hands.discard()
	if not old.is_empty():
		hands.take(RadioTube.new(old))
	sound("radio_tube_seat", SOCKET, -4.0)
	_place_socket_tube()
	_show()
	if socket == "weak":
		await get_tree().create_timer(3.5, false).timeout
		if socket == "weak":
			socket = "dead"
			sound("radio_tube_die", SOCKET, -4.0)
			_place_socket_tube()
			_show()


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var far := player.global_position.distance_to(global_position) > NEAR
	var warmth := 1.0 if filaments else 0.0
	if not is_equal_approx(_heat, warmth):
		var was_warm := is_warm()
		_heat = move_toward(_heat, warmth, delta / (WARM_SECONDS if filaments else COOL_SECONDS))
		_light_up()
		if is_warm() != was_warm:
			_show()
			if filaments:
				sound("click", _handles.plate.position, -6.0)
	if far:
		return
	var turning := (1.0 if plate else 0.55) if filaments else 0.0
	_spin = move_toward(_spin, turning, delta / 3.5)
	for fan: Node3D in _fans:
		fan.rotation.z += delta * 17.0 * _spin
	_hum.volume_db = linear_to_db(maxf(_spin, 0.001)) - 14.0
	_hum.pitch_scale = 0.5 + 0.5 * _spin
	if _hum.playing != (_spin > 0.0):
		_hum.playing = _spin > 0.0
	_move_socket_glow(delta)
	_move_needles(delta)
	_tune(delta)
	var held := Hands.carried(self) as RadioTube
	_handles.socket.enabled = held != null or not socket.is_empty()
	_handles.socket.prompt = ("Fit the tube" if socket.is_empty() else "Swap the tube") if held != null else "Pull the tube"


func _move_needles(delta: float) -> void:
	var program := _air.program_level() if _air != null and _on else 0.0
	var time := Time.get_ticks_msec() / 1000.0
	var match_now := match_quality()
	var goals: Dictionary[String, float] = {
		"line": 0.0 if tripped else 0.74 + 0.012 * sin(time * 1.7),
		"plate": (0.36 + 0.3 * (1.0 - match_now) + 0.22 * program) if plate else 0.05 * _heat,
		"output": ((0.12 + 0.8 * program) if _on else 0.9) * match_now if plate else 0.0,
		"antenna": 0.82 * match_now if plate else 0.0,
		"four": (0.5 + 0.35 * sin(time * 0.9) * sin(time * 2.3)) * _four_heat,
	}
	for id: String in goals:
		_shown[id] = lerpf(_shown[id], goals[id], 1.0 - exp(-9.0 * delta))
		_needles[id].rotation.z = lerpf(0.85, -0.85, clampf(_shown[id], 0.0, 1.05))


func _tune(delta: float) -> void:
	if not _station.in_use():
		return
	var turn := _station.stick().x
	if is_zero_approx(turn):
		return
	tuning = clampf(tuning + turn * delta * 0.16, 0.0, 1.0)
	_wheel.rotation.z = -tuning * TAU * 2.0
	if _on and match_quality() < 0.3:
		_station.leave()
		trip("The antenna was tuned too far off.")


func _move_socket_glow(delta: float) -> void:
	var alive := filaments and socket in ["good", "weak", "odd"]
	var goal := _heat if alive else 0.0
	if socket == "weak" and alive:
		goal *= randf_range(0.2, 0.7)
	if is_equal_approx(goal, _four_heat):
		return
	_four_heat = move_toward(_four_heat, goal, delta * (4.0 if socket == "weak" else 0.6))
	_four_glow.emission_energy_multiplier = _four_heat * 3.5
	if socket == "odd":
		_four_glow.emission = Color("8a7aff")
	else:
		_four_glow.emission = Color("ff7a28")
	_set_lamp("four", _four_heat > 0.9 and socket != "weak")


func _light_up() -> void:
	_glow.emission_energy_multiplier = _heat * _heat * (2.8 if plate else 1.7)
	_light.light_energy = 1.4 * _heat * (1.0 if plate else 0.6)
	_light.visible = _heat > 0.01


## Puts every lamp and lever where the state says.
func _show(instant := false) -> void:
	_set_lamp("power", not tripped)
	_set_lamp("fault", tripped)
	_set_lamp("filaments", filaments)
	_set_lamp("ready", is_warm())
	_set_lamp("plate", plate)
	_set_lamp("carrier", _on)
	_light_up()
	_handles.carrier.prompt = "Switch off the carrier" if _on else "Switch on the carrier"
	_handles.filaments.prompt = "Switch off the filaments" if filaments else "Switch on the filaments"
	_handles.plate.prompt = "Plate voltage off" if plate else "Plate voltage on"
	_handles.breaker.prompt = "Reset the breaker" if tripped else "Main breaker"
	_wheel.rotation.z = -tuning * TAU * 2.0
	var angles := {"carrier": -0.75 if _on else 0.75, "filaments": -0.4 if filaments else 0.4, "breaker": 0.7 if tripped else -0.7}
	for id: String in angles:
		if instant:
			_levers[id].rotation.x = angles[id]
		else:
			create_tween().tween_property(_levers[id], "rotation:x", angles[id], 0.16).set_trans(Tween.TRANS_BACK)


func _flick(id: String) -> void:
	var lever := _levers[id]
	var back := lever.rotation.x
	var tween := create_tween()
	tween.tween_property(lever, "rotation:x", -back, 0.08)
	tween.tween_property(lever, "rotation:x", back, 0.12)


func _set_lamp(id: String, lit: bool) -> void:
	_lamps[id].emission_energy_multiplier = 2.6 if lit else 0.0


func _make_controls() -> void:
	for lamp_data: Array in [["power", Vector3(-2.62, 1.55, FRONT), "ffb04a"], ["fault", Vector3(-2.18, 1.55, FRONT), "ff3020"],
			["filaments", Vector3(-0.4, 1.36, FRONT), "ffb04a"], ["ready", Vector3(-0.22, 1.36, FRONT), "7fe08a"],
			["plate", Vector3(-0.04, 1.36, FRONT), "ff5a30"], ["carrier", Vector3(0.4, 1.36, FRONT), "ff3020"],
			["four", Vector3(2.2, 1.92, FRONT), "ffb04a"]]:
		var tint := Color(String(lamp_data[2]))
		var paint := _own("#" + tint.darkened(0.65).to_html(false) + " r0.2")
		paint.emission = tint
		_lamps[lamp_data[0]] = paint
		var bulb := ball(0.019, lamp_data[1], "#401810 r0.2")
		(bulb.mesh as ArrayMesh).surface_set_material(0, paint)
	# The carrier: a long arm with an orange grip.
	var carrier := _lever("carrier", Vector3(0.4, 1.12, FRONT), 0.17, 0.011)
	ball(0.027, Vector3(0, 0, 0.18), "#c8582c r0.25", carrier)
	_handles["carrier"] = handle("", Vector3(0.2, 0.36, 0.16), Vector3(0.4, 1.12, FRONT + 0.06), func(_player: Player) -> void: throw_carrier())
	_lever("filaments", Vector3(-0.4, 1.17, FRONT), 0.055, 0.008)
	_handles["filaments"] = handle("", Vector3(0.15, 0.18, 0.1), Vector3(-0.4, 1.17, FRONT + 0.03), func(_player: Player) -> void: throw_filaments())
	cylinder(0.028, 0.03, Vector3(-0.13, 1.17, FRONT + 0.012), "#b8301c r0.3").rotation.x = PI / 2.0
	_handles["plate"] = handle("", Vector3(0.15, 0.18, 0.1), Vector3(-0.13, 1.17, FRONT + 0.03), func(_player: Player) -> void: throw_plate())
	var breaker := _lever("breaker", BREAKER, 0.12, 0.012)
	rounded(Vector3(0.12, 0.032, 0.032), 0.01, Vector3(0, 0, 0.13), "#1a1a1c r0.5", breaker)
	_handles["breaker"] = handle("", Vector3(0.28, 0.34, 0.14), BREAKER + Vector3(0, 0, 0.05), func(_player: Player) -> void: throw_breaker())
	_handles["socket"] = handle("Pull the tube", Vector3(0.32, 0.6, 0.08), Vector3(SOCKET.x, 1.32, FRONT + 0.03), _on_socket)
	_wheel = pivot(Vector3(0.14, 1.17, FRONT + 0.03))
	var rim := part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.012), Vector2(0.05, -0.012), Vector2(0.056, 0), Vector2(0.05, 0.012), Vector2(0, 0.014)]), Blocks.material("#1c1a18 r0.35")), Vector3.ZERO, _wheel)
	rim.rotation.x = PI / 2.0
	ball(0.009, Vector3(0, 0.038, 0.018), "#e8dcc0 r0.3", _wheel)
	_station = station("Tune the antenna", "[A] [D]  Turn the wheel", Vector3(0.17, 0.2, 0.1), Vector3(0.14, 1.17, FRONT + 0.03),
			Vector3(0.05, 1.56, FRONT + 0.85), Vector3(0.05, 1.53, FRONT))


## The engraved words around the controls.
func _make_panels() -> void:
	var ink := Color("3a2a20")
	BackRoomArt.add(self, Vector2i(1040, 500), Vector2(1.04, 0.5), Vector3(0, 1.21, FRONT + 0.003), func(canvas: Control) -> void:
		canvas.draw_rect(Rect2(0, 0, 1040, 500), Color("d9cba6"))
		canvas.draw_rect(Rect2(12, 12, 1016, 476), Color("b8532a"), false, 4)
		canvas.draw_line(Vector2(770, 40), Vector2(770, 460), Color("b8532a"), 4)
		for label: Array in [["FILAMENTS", 120, 188], ["READY", 300, 188], ["PLATE", 480, 188], ["CARRIER", 920, 188],
				["1", 120, 400], ["2", 390, 400], ["3", 660, 400], ["4", 920, 440]]:
			BackRoomArt.write(canvas, label[0], Vector2(label[1], label[2]), 30 if String(label[0]).length() > 1 else 40, ink, "sign")
		BackRoomArt.write(canvas, "HEAT", Vector2(120, 445), 24, ink, "sign_light")
		BackRoomArt.write(canvas, "VOLTS", Vector2(390, 445), 24, ink, "sign_light")
		BackRoomArt.write(canvas, "TUNE", Vector2(660, 445), 24, ink, "sign_light"), 0.12)
	BackRoomArt.add(self, Vector2i(800, 760), Vector2(0.8, 0.76), Vector3(-2.4, 1.36, FRONT + 0.003), func(canvas: Control) -> void:
		canvas.draw_rect(Rect2(0, 0, 800, 760), Color("d9cba6"))
		canvas.draw_rect(Rect2(12, 12, 776, 736), Color("b8532a"), false, 4)
		BackRoomArt.write(canvas, "POWER", Vector2(180, 240), 28, ink)
		BackRoomArt.write(canvas, "FAULT", Vector2(620, 240), 28, ink)
		BackRoomArt.write(canvas, "MAIN BREAKER", Vector2(400, 610), 34, ink)
		BackRoomArt.write(canvas, "RESET BEFORE FILAMENTS", Vector2(400, 660), 22, ink, "sign_light"), 0.12)
	BackRoomArt.add(self, Vector2i(1500, 32), Vector2(5.6, 0.12), Vector3(0, 2.14, FRONT + 0.003), func(canvas: Control) -> void:
		canvas.draw_rect(Rect2(0, 0, 1500, 32), Color("1b3f41"))
		for i: int in 5:
			BackRoomArt.write(canvas, ["POWER SUPPLY", "DRIVER", "CONTROL", "FINAL STAGE", "LINES 1 TO 4"][i],
					Vector2(750 + (i - 2) * 1.2 / 5.6 * 1500, 16), 17, Color("e8dcc0"), "round"), 0.25)
	words("4", 0.06, Vector3(2.2, 1.85, FRONT + 0.003), Color("e8dcc0"), "round")


func _lever(id: String, at: Vector3, length: float, thick: float) -> Node3D:
	var arm := pivot(at)
	_levers[id] = arm
	var bar := cylinder(thick, length, Vector3(0, 0, length / 2.0), "chrome", arm)
	bar.rotation.x = PI / 2.0
	return arm


func _make_tubes() -> void:
	var filament := _glow
	# Rows of small tubes in the driver, and two giants in the final stage.
	for place: Array in [[Vector3(-1.45, 0.98, 0.1), 2.0], [Vector3(-1.2, 0.98, 0.0), 2.0], [Vector3(-0.95, 0.98, 0.1), 2.0],
			[Vector3(0.96, 0.98, 0.02), 3.5], [Vector3(1.44, 0.98, 0.02), 3.5], [Vector3(2.1, 0.98, 0.1), 2.0], [Vector3(2.4, 0.98, 0.0), 2.0]]:
		_glow_in(place[0], place[1], filament)
	_tube_stand = pivot(SOCKET)
	_glow_in(SOCKET, 2.0, _four_glow)
	_place_socket_tube()


func _glow_in(at: Vector3, size: float, material: Material) -> void:
	var core := Shapes.lathe(PackedVector2Array([Vector2(0, 0.044), Vector2(0.023, 0.044), Vector2(0.023, 0.056), Vector2(0.012, 0.058),
			Vector2(0.012, 0.118), Vector2(0.017, 0.12), Vector2(0.013, 0.138), Vector2(0, 0.141)]), material, 12)
	var node := part(core, at)
	node.scale = Vector3.ONE * size
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _place_socket_tube() -> void:
	for old: Node in _tube_stand.get_children():
		old.queue_free()
	if not socket.is_empty():
		_tube_stand.add_child(RadioTube.shell(socket, 2.0))


func _make_meter(id: String) -> void:
	var words: String = {"line": "LINE", "plate": "PLATE", "output": "OUTPUT", "antenna": "ANTENNA", "four": "4"}[id]
	var radius := 0.085 if id in ["line", "four"] else 0.15
	var at: Vector3 = METERS[id]
	BackRoomArt.add(self, Vector2i(320, 320), Vector2.ONE * radius * 2.0, at + Vector3(0, 0, 0.0055), func(canvas: Control) -> void:
		canvas.draw_rect(Rect2(0, 0, 320, 320), Color("26201a"))
		canvas.draw_circle(Vector2(160, 160), 156, Color("f0dfae"))
		var hub := Vector2(160, 214)
		canvas.draw_arc(hub, 138, -PI / 2.0 - 0.85, -PI / 2.0 + 0.45, 30, Color("2a221c"), 5)
		canvas.draw_arc(hub, 138, -PI / 2.0 + 0.45, -PI / 2.0 + 0.85, 12, Color("b8301c"), 12)
		for i: int in 11:
			var way := Vector2.UP.rotated(lerpf(-0.85, 0.85, i / 10.0))
			canvas.draw_line(hub + way * 138, hub + way * (118 if i % 5 == 0 else 127), Color("2a221c"), 4)
		BackRoomArt.write(canvas, words, Vector2(160, 256), 34, Color("7a3018"), "round")
		canvas.draw_circle(hub, 12, Color("2a221c")), 0.55)
	var needle := pivot(at + Vector3(0, -radius * 0.34, 0.009))
	box(Vector3(radius * 0.03, radius * 0.86, 0.002), Vector3(0, radius * 0.43, 0), "#8a1c10 r0.4", needle)
	_needles[id] = needle
	_shown[id] = 0.0


func _own(paint: String) -> StandardMaterial3D:
	var made := Blocks.paint(paint).duplicate() as StandardMaterial3D
	made.emission_enabled = true
	made.emission = Color(paint.get_slice(" ", 0))
	made.emission_energy_multiplier = 0.0
	return made
