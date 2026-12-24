extends Prop
## A siren with a crank. It has a sock in it, and it is kept quiet.

var speed := 0.0
var times := 0

var _station: PropStation
var _crank: Node3D
var _wail: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	words("QUIET PLEASE", 0.02, Vector3(0, 0.805, 0.127), Color("1c1408"), "sign")
	_crank = pivot(Vector3(0.2, 0.99, -0.02))
	cylinder(0.012, 0.1, Vector3(-0.02, 0, 0), "chrome", _crank).rotation.z = PI / 2.0
	box(Vector3(0.014, 0.17, 0.02), Vector3(0.03, 0.08, 0), "chrome", _crank)
	cylinder(0.017, 0.1, Vector3(0.085, 0.155, 0), "#2e1d13 r0.4", _crank).rotation.z = PI / 2.0
	_wail = loop("loop_security_lamp_siren", Vector3(0, 0.95, -0.2), -40.0, 24.0)
	_station = station("Crank the siren", "Hold [Space] to crank     [Esc] Step back", Vector3(0.5, 0.45, 0.4), Vector3(0.05, 1.0, 0), Vector3(-0.1, 1.62, 0.75), Vector3(0.02, 0.95, -0.1))
	_station.began.connect(func() -> void: set_process(true))
	var sock := handle("The sock", Vector3(0.3, 0.24, 0.2), Vector3(0, 1.0, -0.4), func(_player: Player) -> void: Captions.say(self, "Better left where it is."))
	sock.name = "Sock"
	set_process(false)


func _process(delta: float) -> void:
	var was := speed
	speed = move_toward(speed, 1.0 if _station.is_held() else 0.0, delta * (0.3 if _station.is_held() else 0.22))
	_crank.rotation.x -= speed * delta * 9.0
	if speed > 0.02:
		if not _wail.playing:
			_wail.play()
		_wail.pitch_scale = 0.22 + speed * 0.75
		_wail.volume_db = lerpf(-38.0, -17.0, speed)
		if speed >= 1.0 and was < 1.0:
			times += 1
			Captions.say(self, "It wails, softly, into the sock.")
	elif _wail.playing:
		_wail.stop()
	if speed <= 0.0 and not _station.in_use():
		set_process(false)


func capture() -> int:
	return times


func restore(state: Variant) -> void:
	times = int(state)
