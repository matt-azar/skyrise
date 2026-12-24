class_name CasinoPoolMusicBox
extends Prop
## The deck's music box: three records and a button that stops them.

const TUNES: Array[Array] = [["Marimba Moon", "casino_pool_marimba"], ["Cha-Cha Mirage", "casino_pool_chacha"], ["Slow Boat to Barstow", "casino_pool_slow"]]

var tune := -1

var _speakers: Array[AudioStreamPlayer3D] = []
var _labels: Array[Label3D] = []
var _bulbs: CasinoBulbs


func _ready() -> void:
	for i: int in TUNES.size():
		var y := 1.115 - i * 0.072
		_labels.append(words(String(TUNES[i][0]).to_upper(), 0.034, Vector3(0.02, y, 0.2465), Color("ffe2a4"), "sign_light"))
		cylinder(0.018, 0.02, Vector3(-0.3, y, 0.25), "#ecdcb6 r0.3").rotation.x = PI / 2.0
		handle("Play " + String(TUNES[i][0]), Vector3(0.7, 0.07, 0.08), Vector3(0, y, 0.27), func(_player: Player) -> void: play(i))
		var speaker := loop("loop_" + String(TUNES[i][1]), Vector3(0, 0.75, 0.3), -9.0, 17.0)
		speaker.unit_size = 4.0
		_speakers.append(speaker)
	words("STARLIGHT", 0.075, Vector3(0, 1.36, 0.208), Color("7c1e26"), "script")
	handle("Stop the music", Vector3(0.7, 0.24, 0.08), Vector3(0, 0.76, 0.27), func(_player: Player) -> void: play(-1))
	var arc_path := PackedVector3Array()
	for i: int in 19:
		arc_path.append(Vector3(cos(PI * i / 18.0) * 0.37, 1.22 + sin(PI * i / 18.0) * 0.37, 0.205))
	_bulbs = CasinoBulbs.along(self, arc_path, 0.06, CasinoBulbs.AMBER, 0.0, 0.012)
	remember()
	_light()
	CasinoPoolWet.only_near(self, 11.0)


func play(i: int) -> void:
	sound("casino_pool_lever", Vector3(0, 1.0, 0.25), -14.0, 1.4)
	if tune >= 0:
		_speakers[tune].stop()
	tune = -1 if i == tune else i
	if tune >= 0:
		_speakers[tune].play()
	_light()


func _light() -> void:
	_bulbs.chase(4.0 if tune >= 0 else 0.0)
	_bulbs.dim(1.0 if tune >= 0 else 0.4)
	for i: int in _labels.size():
		_labels[i].modulate = Color("ffd070") * 1.7 if i == tune else Color("ffe2a4") * 0.7


func capture() -> Dictionary:
	return {"tune": tune}


func restore(state: Dictionary) -> void:
	var wanted := int(state.get("tune", -1))
	if wanted != tune and wanted < TUNES.size():
		play(wanted if wanted >= 0 else tune)
