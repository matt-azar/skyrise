class_name HotelWireRecorder
extends Prop
## The night manager dictates to this. Pick a spool and listen, or speak.

const TITLES: Array[String] = ["To all staff", "If you are seen", "Coffee", "For the morning man", "Speak into it"]
const HINT := "[1]-[5]  Choose a spool      [Q]  Switch off"

var _station: PropStation
var _line: HotelLine
var _spools: Array[Node3D] = []
var _hum: AudioStreamPlayer3D
var _lamp: MeshInstance3D


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var spool := pivot(Vector3(side * 0.1, 0.165, -0.02))
		lathe([Vector2(0.07, 0), Vector2(0.07, 0.004), Vector2(0.03, 0.006), Vector2(0.03, 0.024), Vector2(0.07, 0.026), Vector2(0.07, 0.03), Vector2(0, 0.03)], Vector3.ZERO, "chrome", spool)
		cylinder(0.034 + side * 0.012, 0.018, Vector3(0, 0.015, 0), "#8a5a30 r0.3 m0.8", spool)
		for i: int in 3:
			cylinder(0.012, 0.002, Vector3(cos(TAU * i / 3.0), 0, sin(TAU * i / 3.0)) * 0.048 + Vector3(0, 0.031, 0), "#0d0c0c r0.6", spool)
		_spools.append(spool)
	_lamp = ball(0.009, Vector3(0.15, 0.168, 0.12), "#ff4020 g3")
	_lamp.visible = false
	_line = HotelLine.add_to(self, Vector3(0, 0.25, 0.1))
	_line.voice.earshot = 6.0
	_line.ran_out.connect(_offer)
	_hum = loop("loop_hotel_spool", Vector3(0, 0.15, 0), -22.0, 7.0)
	_station = station("Listen to the wire recorder", HINT, Vector3(0.46, 0.26, 0.36), Vector3(0, 0.13, 0), Vector3(0, 0.55, 0.42), Vector3(0, 0.12, 0))
	_station.began.connect(_offer)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	set_process(false)


func _offer() -> void:
	_run(false)
	Captions.offer(self, TITLES)


func _run(now: bool) -> void:
	set_process(now)
	_lamp.visible = false
	if now:
		_hum.play()
	else:
		_hum.stop()


func _stop() -> void:
	set_process(false)
	_line.cut()
	if is_inside_tree():
		_run(false)
		Captions.offer(self, [])


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	var which := Captions.picked(event)
	if which < 0 or which >= TITLES.size() or _line.is_busy():
		return
	Captions.offer(self, [])
	sound("click", Vector3(0, 0.17, 0.1), -6.0, 0.7)
	_run(true)
	var recordings: Array = HotelLine.data().recordings
	if which < recordings.size():
		_line.run([0.8, recordings[which], 0.6])
		return
	_lamp.visible = true
	_line.run([0.5, "(The red lamp is lit. The wire turns. You say nothing much.)", func() -> void: _lamp.visible = false, 0.8,
			"(It plays back. A quiet room. Somebody comes in, and tries not to disturb you.)", 0.6])


func _process(delta: float) -> void:
	_spools[0].rotation.y -= delta * 2.2
	_spools[1].rotation.y -= delta * 3.4
