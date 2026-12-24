extends CasinoVowsProp
## A house telephone. It has no dial to speak of: pick it up, and somebody asks.
## The one in the suite gets room service first, and the dumbwaiter brings it.

const REST := Vector3(0, 0.115, -0.01)
## What to say, and the answer.
const HOUSE: Array[Array] = [["“The showroom, please.”", "desk_show"], ["“The bar, please.”", "desk_bar"], ["“We'd like to get married.”", "desk_chapel"], ["“What's in the suite?”", "desk_suite"], ["“What time is it?”", "desk_time"]]
const ORDERS: Array[Array] = [["“A club sandwich.”", "rs_sandwich", "sandwich"], ["“A shrimp cocktail.”", "rs_shrimp", "shrimp"], ["“A baked Alaska.”", "rs_alaska", "alaska"], ["“Surprise me.”", "rs_surprise", "surprise"]]

@export var paint := "#12595c r0.25"
@export var room_service := false

var _station: PropStation
var _handset: Node3D
var _voice: Voice
var _open := false


func _ready() -> void:
	var body := pivot(Vector3.ZERO)
	var shell := part(Shapes.prism(PackedVector2Array([Vector2(-0.09, 0), Vector2(0.1, 0), Vector2(0.1, 0.02), Vector2(-0.02, 0.095), Vector2(-0.09, 0.095)]), 0.17, Blocks.material(paint)), Vector3.ZERO, body)
	shell.rotation.y = -PI / 2.0
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.022, 0.03, 0.05), 0.006, Vector3(side * 0.055, 0.105, -0.055), paint, body)
	var face := pivot(Vector3(0, 0.0625, 0.047), body)
	face.rotation.x = -1.013
	cylinder(0.05, 0.008, Vector3.ZERO, "#ecdcb6 r0.3", face).rotation.x = PI / 2.0
	starry(face)
	merge_parts(body)
	words("ROOM\nSERVICE" if room_service else "HOUSE\nPHONE", 0.011, Vector3(0, 0, 0.006), Color("3a1730"), "sign", face)
	_handset = pivot(REST)
	tube([Vector3(-0.09, 0, 0), Vector3(-0.05, 0.02, 0), Vector3(0.05, 0.02, 0), Vector3(0.09, 0, 0)], 0.012, paint, _handset)
	for side: float in [-1.0, 1.0]:
		lathe([Vector2(0, -0.022), Vector2(0.026, -0.022), Vector2(0.028, -0.012), Vector2(0.014, 0.014), Vector2(0, 0.016)], Vector3(side * 0.092, -0.004, 0), paint, _handset)
	merge_parts(_handset)
	_handset.position.z = -0.055
	_voice = Voice.add_to(self, Vector3(0, 0.3, 0.2), -4.0)
	_voice.said.connect(func(_line: String) -> void: _offer())
	_station = station("Call room service" if room_service else "Pick up the house phone", "[1]-[5]  Speak      [Q]  Hang up", Vector3(0.24, 0.2, 0.24), Vector3(0, 0.09, 0), Vector3(0, 0.46, 0.34), Vector3(0, 0.12, 0))
	_station.began.connect(_pick_up)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(_on_pressed)


func starry(face: Node3D) -> void:
	for i: int in 10: # Finger holes.
		var turn := 0.6 + i * 0.52
		cylinder(0.0065, 0.003, Vector3(cos(turn) * 0.038, sin(turn) * 0.038, 0.004), "#17130f r0.6", face).rotation.x = PI / 2.0


func _pick_up() -> void:
	sound("hotel_receiver_up", REST, -8.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_handset, "transform", Transform3D(Basis.from_euler(Vector3(0.5, 0.3, 1.1)), Vector3(0.2, 0.32, 0.12)), 0.35)
	_open = false
	await get_tree().create_timer(0.6, false).timeout
	if _station.in_use():
		_voice.speak("casino_vows/" + ("rs_hello" if room_service else "desk_hello"))


func _hang_up() -> void:
	_open = false
	_voice.quiet()
	sound("hotel_receiver_down", REST, -8.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_handset, "transform", Transform3D(Basis.IDENTITY, Vector3(0, REST.y, -0.055)), 0.3)


func lines() -> Array[Array]:
	return ORDERS if room_service else HOUSE


func _offer() -> void:
	if not _station.in_use():
		return
	_open = true
	Captions.offer(self, lines().map(func(row: Array) -> String: return row[0]))


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	var which := Captions.picked(event)
	if _open and which >= 0 and which < lines().size():
		choose(which)


func choose(which: int) -> void:
	_open = false
	Captions.offer(self, [])
	var row := lines()[which]
	if room_service:
		var lift := get_tree().get_first_node_in_group(&"casino_vows_dumbwaiter") as CasinoVowsDumbwaiter
		if lift != null and not lift.order(row[2]):
			_voice.speak("casino_vows/rs_busy")
			return
	fact("casino_vows_phone")
	_voice.speak("casino_vows/" + String(row[1]))
