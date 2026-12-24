extends Prop
## The warden's dictation machine. Five colored belts stand in the rack, one
## memo on each. The second one is about the safe.

const BELTS: Array[Array] = [["#3f6fa0 r0.4", "blue"], ["#a5402c r0.4", "red"], ["#c79a34 r0.4", "yellow"], ["#3f7a58 r0.4", "green"], ["#4a4a4a r0.4", "black"]]
const DRUM := Vector3(-0.0, 0.115, -0.07)

## The memo that is playing, or -1.
var playing := -1

var _voice: Voice
var _hiss: AudioStreamPlayer3D
var _drum: Node3D
var _belt: MeshInstance3D
var _rack: Array[MeshInstance3D] = []
var _part := 0


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(-0.09, 0.15, 0.09), -2.0)
	_voice.said.connect(_on_said)
	_hiss = loop("loop_security_warden_belt", DRUM, -20.0, 5.0)
	_drum = pivot(DRUM)
	var across := cylinder(0.03, 0.2, Vector3.ZERO, "chrome", _drum)
	across.rotation.z = PI / 2.0
	_belt = cylinder(0.032, 0.09, Vector3.ZERO, BELTS[0][0], _drum)
	_belt.rotation.z = PI / 2.0
	for i: int in 3:
		box(Vector3(0.201, 0.004, 0.045), Vector3.ZERO, "#20302c r0.5", _drum).rotation.x = i * PI / 3.0
	_belt.hide()
	words("DICTAFAST", 0.014, Vector3(0.05, 0.084, 0.107), Color("20302c"), "deco").rotation.x = -PI / 2.0
	for i: int in BELTS.size():
		var spot := Vector3(0.2 + i * 0.035, 0.075, 0.02)
		var belt := cylinder(0.034, 0.02, spot, BELTS[i][0])
		belt.rotation.z = PI / 2.0
		_rack.append(belt)
		var play := handle("Play the %s belt" % BELTS[i][1], Vector3(0.033, 0.1, 0.14), spot, func(_player: Player) -> void: play_belt(i))
		play.name = "Belt%d" % (i + 1)
	handle("Stop", Vector3(0.24, 0.09, 0.26), Vector3(0, 0.09, 0), func(_player: Player) -> void:
		if playing >= 0:
			stop()
		else:
			sound("click", DRUM, -12.0)
			Captions.say(self, "There is no belt on it. The belts are in the rack.")).name = "Machine"
	set_process(false)


func play_belt(i: int) -> void:
	if playing == i:
		stop()
		return
	stop()
	playing = i
	_part = 0
	_rack[i].hide()
	_belt.material_override = Blocks.material(BELTS[i][0])
	_belt.show()
	sound("security_warden_catch", DRUM, -12.0, 1.4)
	_hiss.play()
	set_process(true)
	_voice.speak("security_warden/memo_%da" % (i + 1))


func stop() -> void:
	if playing < 0:
		return
	_rack[playing].show()
	playing = -1
	_belt.hide()
	_hiss.stop()
	if not _voice.line.is_empty():
		_voice.quiet()
	sound("click", DRUM, -10.0)
	set_process(false)


func _on_said(_id: String) -> void:
	_part += 1
	if playing >= 0 and _part == 1:
		_voice.speak("security_warden/memo_%db" % (playing + 1))
	else:
		stop()


func _process(delta: float) -> void:
	_drum.rotation.x += delta * 4.0
