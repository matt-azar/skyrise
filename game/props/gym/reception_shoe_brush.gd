extends Prop
## A shoe-cleaning machine. Three brushes turn for a few seconds.

const SECONDS := 5.0

var _brushes: Array[Node3D] = []
var _hum: AudioStreamPlayer3D
var _left := 0.0
var _speed := 0.0
var _handle: Interactable


func _ready() -> void:
	var colors: Array[String] = [GymClub.ORANGE, GymClub.WHITE, GymClub.INK]
	for i: int in 3:
		var brush := pivot(Vector3(-0.2 + i * 0.2, 0.17, 0.06))
		var made := BowlingAssembly.new()
		made.cylinder(0.05, 0.16, Vector3.ZERO, colors[i], Vector3(0, 0, 90))
		for tuft: int in 60:
			var angle := tuft * 2.4
			made.box(Vector3(0.014, 0.036, 0.014), Vector3(-0.072 + (tuft % 12) * 0.013, cos(angle) * 0.06, sin(angle) * 0.06), colors[i], Vector3(rad_to_deg(angle), 0, 0))
		part(made.build(), Vector3.ZERO, brush)
		_brushes.append(brush)
	var top := BowlingAssembly.new()
	top.text("HEEL        TOE        SHINE", 0.028, Vector3(0, 0.385, -0.0085), GymClub.INK, "bold")
	top.rounded(Vector3(0.1, 0.04, 0.05), 0.016, Vector3(0, 0.435, -0.11), GymClub.ORANGE)
	part(top.build(), Vector3.ZERO)
	_hum = loop("loop_gym_reception_brush", Vector3(0, 0.2, 0), -14.0, 12.0)
	_handle = handle("Brush your shoes", Vector3(0.62, 0.5, 0.46), Vector3(0, 0.27, 0.02), func(_player: Player) -> void:
		if _left > 0.0:
			_left = 0.01
			return
		sound("switch", Vector3(0, 0.43, -0.1), -6.0)
		_left = SECONDS
		_handle.prompt = "Stop the brushes"
		_hum.play()
		set_process(true))
	set_process(false)


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			_handle.prompt = "Brush your shoes"
			Captions.say(self, "Cleaner than the day you got them.")
	_speed = move_toward(_speed, 16.0 if _left > 0.0 else 0.0, delta * 22.0)
	_hum.pitch_scale = maxf(_speed / 16.0, 0.2)
	for i: int in _brushes.size():
		_brushes[i].rotate_x(_speed * delta * (1.0 if i % 2 else -1.0))
	if _left <= 0.0 and _speed <= 0.0:
		_hum.stop()
		set_process(false)
