class_name PlantPhone
extends Prop
## A wall telephone with a crank. It reaches the house exchange, which still
## answers, after a fashion.

const CALLS: Array[Array] = [
	["Boiler room", ["\"Boilers.\" A long wait. \"You're standing where I'm standing.\"", "It rings below you, through the floor. Nobody picks up. It stops ringing before you hang up."]],
	["Chief engineer", ["\"The Chief went down to look at Six. He said not to hold supper.\"", "\"He is still down there. We send the car every night.\""]],
	["House exchange", ["\"What level, please?\" You haven't spoken. \"Thank you. Connecting B10.\"", "\"All our lines are engaged. All of them, sir. All at once.\""]],
	["Ivy, temporary", ["\"Oh, good, somebody's there. Can you tell them the lights are fine now?\"", "The line is open. A pencil, writing. Then a page turned."]],
]

var _station: PropStation
var _receiver: Node3D
var _crank: Node3D
var _home := Transform3D(Basis.IDENTITY, Vector3(-0.17, 0.06, 0.1))
var _talking := false
var _times: Array[int] = [0, 0, 0, 0]


func _ready() -> void:
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.26, 0.5, 0.14), 0.012, Vector3(0, 0, 0.07), "#5b3a22 r0.4")
	made.box(Vector3(0.32, 0.03, 0.2), Vector3(0, -0.26, 0.09), "#4a2e1a r0.4")
	for x: float in [-0.055, 0.055]:
		made.ball(Vector3.ONE * 0.09, Vector3(x, 0.17, 0.155), PlantKit.BRASS)
	made.tube([Vector3(0, 0, 0.13), Vector3(0, 0, 0.2), Vector3(0, 0.03, 0.26)], 0.013, PlantKit.BLACK)
	made.lathe([Vector2(0.015, 0), Vector2(0.05, 0.05), Vector2(0.045, 0.05), Vector2(0, 0.02)], Vector3(0, 0.03, 0.25), PlantKit.BLACK, Vector3(80, 0, 0))
	made.box(Vector3(0.08, 0.012, 0.012), Vector3(-0.15, 0.09, 0.08), PlantKit.BRASS)
	part(made.build(), Vector3.ZERO)
	_receiver = pivot(Vector3.ZERO)
	_receiver.transform = _home
	var ear := BowlingAssembly.new()
	ear.lathe([Vector2(0, -0.1), Vector2(0.015, -0.1), Vector2(0.018, 0.02), Vector2(0.036, 0.05), Vector2(0.036, 0.065), Vector2(0, 0.065)], Vector3.ZERO, PlantKit.BLACK)
	part(ear.build(), Vector3.ZERO, _receiver)
	_crank = pivot(Vector3(0.14, 0, 0.07))
	var handle_mesh := BowlingAssembly.new()
	handle_mesh.tube([Vector3.ZERO, Vector3(0.04, 0, 0), Vector3(0.04, -0.07, 0), Vector3(0.09, -0.07, 0)], 0.008, PlantKit.STEEL, 6)
	part(handle_mesh.build(), Vector3.ZERO, _crank)
	_station = station("Use the telephone", "", Vector3(0.45, 0.6, 0.25), Vector3(0, 0, 0.12), Vector3(0.05, 0.12, 0.85), Vector3(0, 0.02, 0))
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)


func _begin() -> void:
	_talking = false
	sound("plant_receiver", Vector3.ZERO, -8.0)
	create_tween().tween_property(_receiver, "transform", Transform3D(Basis.from_euler(Vector3(0, 0, -1.2)), Vector3(-0.26, 0.2, 0.55)), 0.4)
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
		sound("plant_murmur", Vector3.ZERO, -8.0, randf_range(0.9, 1.15))
		var lines: Array = CALLS[picked][1]
		Captions.say(self, lines[mini(_times[picked], lines.size() - 1)], 5.0)
		_times[picked] += 1
		fact("plant_phone")
	await get_tree().create_timer(3.4, false).timeout
	_talking = false
	if _station.in_use():
		_offer()
