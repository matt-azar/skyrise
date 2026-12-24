extends Prop
## A boot polishing machine: two brushes, a foot rail and a button. Hold a boot
## to it and it comes up like a mirror. There is always somebody in the shine.

const STAGES: Array[String] = ["Dull. They have been places.", "Better.", "Good. You could read by them.", "There is a face in the left one.", "There is a face in the right one. It isn't looking at you."]
const STEP := 2.4 # Seconds of brushing for each.

var shine := 0.0
var running := false

var _brushes: Array[Node3D] = []
var _hum: AudioStreamPlayer3D
var _station: PropStation
var _lamp: MeshInstance3D
var _speed := 0.0
var _told := 0


func _ready() -> void:
	remember()
	for i: int in 2:
		var brush := pivot(Vector3(-0.17 + i * 0.34, 0.27, 0.12))
		var made := Office80Weld.new()
		made.cylinder(0.1, 0.13, Vector3.ZERO, "#1a1512 r1" if i == 0 else "#8a5a2c r1", Vector3(0, 0, 90))
		for tuft: int in 14:
			var turn := TAU * tuft / 14.0
			made.box(Vector3(0.12, 0.022, 0.016), Vector3(0, cos(turn) * 0.103, sin(turn) * 0.103), "#2a211c r1" if i == 0 else "#a87438 r1", Vector3(rad_to_deg(turn), 0, 0))
		part(made.done(), Vector3.ZERO, brush)
		_brushes.append(brush)
	_lamp = cylinder(0.024, 0.02, Vector3(0, 0.93, 0.2), "#5a2010 r0.3")
	_lamp.rotation.x = PI / 2.0
	_hum = loop("loop_security_lockers_brush", Vector3(0, 0.3, 0.1), -8.0, 13.0)
	_station = station("Polish your boots", "Hold [Space]  Brush", Vector3(0.62, 0.95, 0.4), Vector3(0, 0.5, 0.05), Vector3(0, 1.3, 0.72), Vector3(0, 0.3, 0.14))
	_station.finished.connect(func() -> void: _run(false))
	set_process(false)
	_station.began.connect(func() -> void: set_process(true))


func capture() -> Variant:
	return shine


func restore(state: Variant) -> void:
	shine = float(state)
	_told = mini(floori(shine), STAGES.size() - 1)


func _run(now: bool) -> void:
	if now == running:
		return
	running = now
	(_lamp.mesh as CylinderMesh).material = Blocks.material("#ff7a30 g2.4" if now else "#5a2010 r0.3")
	if now:
		_hum.play()


func _process(delta: float) -> void:
	_run(_station.is_held())
	_speed = move_toward(_speed, 16.0 if running else 0.0, delta * 20.0)
	for i: int in 2:
		_brushes[i].rotate_x(_speed * delta * (1.0 if i == 0 else -1.0))
	_hum.pitch_scale = maxf(0.4, _speed / 16.0)
	if running:
		brush(delta)
	elif _speed <= 0.0:
		_hum.stop()
		if not _station.in_use():
			set_process(false)


func brush(seconds: float) -> void:
	shine = minf(shine + seconds / STEP, STAGES.size() - 1.0)
	if floori(shine) > _told:
		_told = floori(shine)
		Captions.say(self, STAGES[_told])
