class_name PlantPhone
extends Prop
## A wall telephone with a crank. It reaches the house exchange and three offices.

const Pieces := preload("res://game/props/mall/pieces.gd")
const CALLS: Array[Array] = [
	["Boiler room", ["\"Boiler room. Pressure is steady at 118.\"", "It rings, and nobody picks up."]],
	["Chief engineer", ["\"The chief is out on his rounds. Please try later.\"", "\"He is still out. I will leave him a note.\""]],
	["House exchange", ["\"House exchange. What level, please?\"", "\"All our lines are engaged. Please call again.\""]],
	["Time office", ["\"Time office. We collect the cards at eight.\"", "\"Please hand in your card at the end of the shift.\""]],
]

var _station: PropStation
var _receiver: Node3D
var _crank: Node3D
var _home := Transform3D(Basis.IDENTITY, Vector3(-0.15, 0.08, 0.06))
var _talking := false
var _times: Array[int] = [0, 0, 0, 0]


func _ready() -> void:
	part(Pieces.of("wall_telephone", "wall_telephone"), Vector3.ZERO)
	_receiver = pivot(Vector3.ZERO)
	_receiver.transform = _home
	part(Pieces.of("wall_telephone", "Receiver"), Vector3.ZERO, _receiver)
	_crank = pivot(Vector3(0.115, 0.02, 0.06))
	part(Pieces.of("wall_telephone", "Crank"), Vector3.ZERO, _crank)
	_station = station("Use the telephone", "", Vector3(0.45, 0.6, 0.25), Vector3(0, 0, 0.12), Vector3(0.05, 0.12, 0.85), Vector3(0, 0.02, 0))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)


func _begin() -> void:
	_talking = false
	sound("plant_receiver", Vector3.ZERO, -8.0)
	create_tween().tween_property(_receiver, "transform", Transform3D(Basis.from_euler(Vector3(0, 0, 1.94)), Vector3(-0.26, 0.2, 0.55)), 0.4)
	_station.say_hint("[1] to [4]  Turn the crank and ask      [Esc]  Hang up")
	_offer()


func _offer() -> void:
	Captions.offer(self, CALLS.map(func(call_now: Array) -> String: return call_now[0]))


func _end() -> void:
	Captions.offer(self, [])
	sound("plant_receiver", Vector3.ZERO, -8.0, 0.9)
	create_tween().tween_property(_receiver, "transform", _home, 0.3)


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked < 0 or picked >= CALLS.size() or _talking:
		return
	_talking = true
	Captions.offer(self, [])
	sound("plant_crank", Vector3.ZERO, -6.0)
	create_tween().tween_property(_crank, "rotation:x", _crank.rotation.x + TAU * 4.0, 1.0)
	await get_tree().create_timer(1.8, false).timeout
	if _station.in_use():
		var lines: Array = CALLS[picked][1]
		var line: String = lines[mini(_times[picked], lines.size() - 1)]
		if line.begins_with("\""):
			sound("plant_murmur", Vector3.ZERO, -8.0, randf_range(0.9, 1.15))
		Captions.say(self, line, 5.0)
		_times[picked] += 1
		fact("plant_phone")
	await get_tree().create_timer(3.4, false).timeout
	_talking = false
	if _station.in_use():
		_offer()
