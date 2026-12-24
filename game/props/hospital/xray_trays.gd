class_name HospitalXrayTrays
extends HospitalXrayProp
## The wet side of the darkroom: developer, stop, fixer and wash. A and D rock the tray,
## and the picture comes up slowly. E lifts the film into the next one. Nothing happens
## to a film while nobody is with it.

signal developed(id: String)

const NAMES := ["DEVELOPER", "STOP", "FIXER", "WASH"]
const EACH := 0.8
const TOP := 0.875
const LIQUID := ["#6a4018 r0.05 a0.28", "#c8b060 r0.05 a0.18", "#90a8c0 r0.05 a0.22", "#a8c8d8 r0.05 a0.16"]

## {"id", "look"} of the film in the trays, and which tray it is in, or -1.
var film: Dictionary = {}
var stage := -1

var _station: PropStation
var _pans: Array[Node3D] = []
var _waters: Array[MeshInstance3D] = []
var _sheet: MeshInstance3D
var _tilt := 0.0
var _goal := 0.0
var _speed := 0.0
var _stir := 0.0 # How well it is being rocked, 0 to 1.
var _done := 0.0 # In the trays after the first.
var _rang := false
var _slosh: AudioStreamPlayer3D
var _hand: Node3D
var _eye := 0.0


func _ready() -> void:
	for i: int in 4:
		_build_tray(i)
	_build_timer()
	_station = station("Develop a film", "", Vector3(3.2, 0.34, 0.50), Vector3(0, 0.95, 0.05), Vector3(-1.2, 1.62, 0.50), Vector3(-1.2, TOP, 0.0))
	_station.field_of_view = 52.0
	_station.began.connect(_begin)
	_station.finished.connect(_leave)
	_station.pressed.connect(_key)
	_slosh = loop("loop_hospital_xray_slosh", Vector3(0, TOP, 0), -40.0, 8.0)
	Hospital.listen_to(self, "loop_hospital_xray_slosh", "Something in there is becoming clear.")
	set_process(false)
	remember()
	watch_hands()
	FloorManager.when_complete(func() -> void:
		var dark := get_tree().get_first_node_in_group(&"hospital_xray_dark")
		if dark != null:
			dark.connect(&"switched", _light_changed))


static func _x(i: int) -> float:
	return -1.2 + i * EACH


func _build_tray(i: int) -> void:
	var pan := pivot(Vector3(_x(i), TOP - 0.01, 0))
	const W := 0.44
	const D := 0.47
	box(Vector3(W, 0.006, D), Vector3(0, 0.003, 0), MILK, pan)
	for side: float in [-1.0, 1.0]:
		var wall := rounded(Vector3(0.014, 0.065, D + 0.03), 0.006, Vector3(side * W / 2.0, 0.032, 0), MILK, pan)
		wall.rotation.z = -side * 0.14
		wall = rounded(Vector3(W + 0.02, 0.065, 0.014), 0.006, Vector3(0, 0.032, side * D / 2.0), MILK, pan)
		wall.rotation.x = side * 0.14
		tube([Vector3(side * (W / 2.0 + 0.005), 0.064, -D / 2.0), Vector3(side * (W / 2.0 + 0.005), 0.064, D / 2.0)], 0.005, BLUE, pan)
		tube([Vector3(-W / 2.0, 0.064, side * (D / 2.0 + 0.005)), Vector3(W / 2.0, 0.064, side * (D / 2.0 + 0.005))], 0.005, BLUE, pan)
	var water := box(Vector3(W - 0.012, 0.002, D - 0.012), Vector3(0, 0.034, 0), LIQUID[i], pan)
	_pans.append(pan)
	_waters.append(water)
	words(NAMES[i], 0.052, Vector3(_x(i), 1.171, -0.330), Color("f0e8d4"), "sign")
	# Tongs, lying across the back corner
	for side: float in [-1.0, 1.0]:
		var arm := cylinder(0.004, 0.20, Vector3(_x(i) + 0.25 + side * 0.005, TOP + 0.066, -0.13), ["#5a1a14 r0.45", "#b88a28 r0.4", "#17307f r0.22", CHROME][i])
		arm.rotation = Vector3(PI / 2.0, 0, side * 0.05)


## A luminous clock over the first tray.
func _build_timer() -> void:
	var face := pivot(Vector3(-0.8, 1.36, -0.32))
	cylinder(0.105, 0.05, Vector3.ZERO, DARK, face).rotation.x = PI / 2.0
	cylinder(0.092, 0.004, Vector3(0, 0, 0.0255), "#10100e r0.4", face).rotation.x = PI / 2.0
	for i: int in 12:
		var a := i * TAU / 12.0
		var mark := box(Vector3(0.005, 0.018 if i % 3 == 0 else 0.010, 0.001), Vector3(sin(a), cos(a), 0) * 0.076 + Vector3(0, 0, 0.0285), "#cfe8ff r0.5 g1.2" if i != 8 else "#ff5a30 r0.5 g1.8", face)
		mark.rotation.z = -a
	_hand = pivot(Vector3(0, 0, 0.030), face)
	box(Vector3(0.005, 0.070, 0.001), Vector3(0, 0.03, 0), "#cfe8ff r0.5 g1.4", _hand)


func hands_changed() -> void:
	if held_id() == HospitalXrayThings.SHEET:
		_station.prompt = "Slip the film into the developer"
	else:
		_station.prompt = "Go on with the film" if stage >= 0 else "The trays"


func _begin() -> void:
	var item := Hands.carried(self)
	if stage < 0 and item != null and String(item.id) == HospitalXrayThings.SHEET:
		start(HospitalXrayThings.film_of(item).duplicate(true))
		Hands.of(_station.player).discard()
	elif stage < 0:
		Captions.say(self, "Four quiet trays. Open a cassette on the blue mat, and bring what is in it.")
		_station.leave.call_deferred()
		return
	_slosh.play()
	_eye = _x(stage)
	set_process(true)
	_hint()


func start(about: Dictionary) -> void:
	if about.is_empty():
		about = {"id": "", "look": {}}
	film = about
	film["look"] = (film.get("look", {}) as Dictionary).duplicate()
	film.look["developed"] = 0.0
	film.look["milk"] = 0.45
	stage = 0
	_rang = false
	_done = 0.0
	sound("hospital_xray_lift", Vector3(_x(0), TOP, 0), -6.0)
	if preload("xray_dark.gd").is_light(self):
		film.look["fog"] = minf(float(film.look.get("fog", 0.0)) + 0.6, 1.4)
	_draw()


func _draw() -> void:
	if _sheet != null:
		_sheet.queue_free()
		_sheet = null
	if stage < 0:
		return
	_sheet = HospitalXrayFilm.sheet(String(film.id), 0.33, film.look, 0.6)
	_sheet.rotation.x = -PI / 2.0
	_sheet.position = Vector3(0, 0.022, 0)
	_pans[stage].add_child(_sheet)
	_tint()


func _tint() -> void:
	if _sheet == null:
		return
	var white: bool = preload("xray_dark.gd").is_light(self)
	var paint := _sheet.material_override as ShaderMaterial
	paint.set_shader_parameter(&"tint", Color(0.92, 0.96, 1.0) if white else Color(1.0, 0.22, 0.13))
	paint.set_shader_parameter(&"lit", 0.85)


func _light_changed(white: bool) -> void:
	if white and stage in [0, 1] and _is_near():
		film.look["fog"] = minf(float(film.look.get("fog", 0.0)) + 0.8, 1.4)
		Captions.say(self, "The film in the tray goes gray all at once.")
		HospitalXrayFilm.apply(_sheet.material_override as ShaderMaterial, String(film.id), film.look)
	_tint()


func _is_near() -> bool:
	return is_inside_tree()


func _hint() -> void:
	var words_now: String = [
		"[A] [D]  Rock the tray     [E]  Lift it out when it looks right",
		"Stop bath     [A] [D]  A little rocking     [E]  On to the fixer",
		"Fixer     [A] [D]  Rock it until the milk clears     [E]  On to the wash",
		"Water     [A] [D]  Rinse it     [E]  Take the film",
	][maxi(stage, 0)]
	_station.say_hint(words_now)


func _key(event: InputEvent) -> void:
	var move := way(event)
	if move.x != 0:
		_goal = -0.13 * move.x
		_stir = minf(_stir + (0.34 if signf(_goal) != signf(_tilt) or absf(_tilt) < 0.03 else 0.08), 1.0)
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		next()


## Lifts the film into the next tray, or out of the last.
func next() -> void:
	if stage < 0:
		return
	sound("hospital_xray_lift", Vector3(_x(stage), TOP, 0), -4.0)
	_goal = 0.0
	if stage == 3:
		_finish_film()
		return
	stage += 1
	_done = 0.0
	_draw()
	_hint()


func _process(delta: float) -> void:
	if _station.player == null:
		return
	_stir = maxf(_stir - delta * 0.42, 0.0)
	_speed += ((_goal - _tilt) * 38.0 - _speed * 5.5) * delta
	_tilt += _speed * delta
	if absf(_tilt - _goal) < 0.02: # It settles back by itself.
		_goal = move_toward(_goal, 0.0, delta * 0.35)
	if stage >= 0:
		_pans[stage].rotation.z = _tilt
		_waters[stage].rotation.z = -_tilt * 0.75 + sin(Time.get_ticks_msec() * 0.006) * 0.012 * _stir
		_work(delta)
	_slosh.volume_db = lerpf(-34.0, -8.0, sqrt(clampf(absf(_speed) * 2.4, 0.0, 1.0)))
	_eye = lerpf(_eye, _x(maxi(stage, 0)), 1.0 - exp(-5.0 * delta))
	var eye := to_global(Vector3(_eye, 1.62, 0.50))
	_station.aim(Transform3D(Basis.looking_at(to_global(Vector3(_eye, TOP + 0.02, -0.02)) - eye), eye))


func _work(delta: float) -> void:
	var look: Dictionary = film.look
	match stage:
		0:
			look["developed"] = minf(float(look.developed) + delta * (0.035 + 0.115 * _stir), 2.2)
			_hand.rotation.z = -float(look.developed) * TAU * 8.0 / 12.0
			if float(look.developed) >= 1.0 and not _rang:
				_rang = true
				sound("hospital_xray_ding", Vector3(-0.8, 1.36, -0.3), -5.0)
			if preload("xray_dark.gd").is_light(self):
				look["fog"] = minf(float(look.get("fog", 0.0)) + delta * 0.25, 1.4)
		2:
			look["milk"] = maxf(float(look.milk) - delta * (0.02 + 0.13 * _stir), 0.0)
	_done += delta * _stir
	if _sheet != null:
		HospitalXrayFilm.apply(_sheet.material_override as ShaderMaterial, String(film.id), look)


func _finish_film() -> void:
	var id := String(film.id)
	var look: Dictionary = film.look
	for name: String in ["developed", "milk", "fog"]:
		look[name] = snappedf(float(look.get(name, 0.0)), 0.01)
	film = {}
	stage = -1
	_draw()
	_hand.rotation.z = 0.0
	var player := _station.player
	var held := HospitalXrayFilm.held(id, look)
	if player != null:
		_station.leave()
		Hands.of(player).take(held)
	else:
		held.queue_free()
	Captions.say(self, HospitalXrayFilm.caption(id, look), 6.0)
	var hospital := Hospital.of(self)
	if hospital != null:
		if id in ["hand", "chest"]:
			hospital.record("xray", _result(id, look))
		hospital.tell(&"developed", {"film": id})
		if float(look.fog) > 0.3:
			hospital.remark("Took a very good picture of a light bulb.")
	Facts.announce(&"device_used", "hospital_darkroom")
	developed.emit(id)


static func _result(id: String, look: Dictionary) -> String:
	if float(look.get("fog", 0.0)) > 0.3:
		return "Fogged. Some gray, and somebody in it"
	var off := HospitalXrayFilm.judge(look)
	if off < 0:
		return "Pale. A " + id + ", probably"
	if off > 0:
		return "Dark. A " + id + " at midnight"
	return "27 bones, all yours. One ring, not yours" if id == "hand" else "Lungs clear. Heart lit, one window"


func _leave() -> void:
	_slosh.stop()
	set_process(false)
	for i: int in 4:
		_pans[i].rotation.z = 0.0
		_waters[i].rotation.z = 0.0
	_tilt = 0.0
	_goal = 0.0
	_stir = 0.0
	hands_changed()


func capture() -> Dictionary:
	return {"film": film, "stage": stage}


func restore(state: Dictionary) -> void:
	film = (state.get("film", {}) as Dictionary).duplicate(true)
	stage = int(state.get("stage", -1)) if not film.is_empty() else -1
	_rang = stage != 0 or float((film.look as Dictionary).get("developed", 0.0)) >= 1.0 if stage >= 0 else false
	_draw()
	hands_changed()
