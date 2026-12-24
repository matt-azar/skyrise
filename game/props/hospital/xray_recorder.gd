extends HospitalXrayProp
## Walter Pike's wire recorder, where he says what he saw.

const LINES := 5

var line := 0

var _voice: Voice
var _spools: Array[Node3D] = []
var _eye: StandardMaterial3D
var _hiss: AudioStreamPlayer3D
var _button: Interactable


func _ready() -> void:
	rounded(Vector3(0.34, 0.09, 0.26), 0.014, Vector3(0, 0.045, 0), "#4c1712 r0.5")
	rounded(Vector3(0.32, 0.008, 0.24), 0.003, Vector3(0, 0.092, 0), "#d8cfb6 r0.35")
	for side: float in [-1.0, 1.0]:
		var spool := pivot(Vector3(side * 0.085, 0.097, -0.035))
		cylinder(0.058, 0.004, Vector3(0, 0.002, 0), CHROME, spool)
		cylinder(0.036, 0.020, Vector3(0, 0.012, 0), "#8a7a5a r0.35 m0.7", spool)
		cylinder(0.058, 0.004, Vector3(0, 0.024, 0), CHROME, spool)
		cylinder(0.012, 0.012, Vector3(0, 0.030, 0), DARK, spool)
		for i: int in 3:
			var hole := box(Vector3(0.016, 0.001, 0.026), Vector3(sin(i * TAU / 3.0), 0, cos(i * TAU / 3.0)) * 0.040 + Vector3(0, 0.0265, 0), DARK, spool)
			hole.rotation.y = i * TAU / 3.0
		_spools.append(spool)
	rounded(Vector3(0.05, 0.028, 0.03), 0.006, Vector3(0, 0.108, 0.02), CHROME)
	for i: int in 4:
		rounded(Vector3(0.026, 0.012, 0.022), 0.004, Vector3(-0.05 + i * 0.034, 0.101, 0.088), ["#c02a1a r0.3", "#f0ead8 r0.3", "#f0ead8 r0.3", BLUE][i])
	for i: int in 9:
		box(Vector3(0.10, 0.003, 0.002), Vector3(-0.08, 0.02 + i * 0.007, 0.1305), "#2a0c08 r0.6")
	rounded(Vector3(0.11, 0.026, 0.002), 0.001, Vector3(0.08, 0.05, 0.131), "#ece4cc r0.9")
	words("PIKE. PRIVATE.\nPLAY IT IF YOU LIKE.", 0.0085, Vector3(0.08, 0.05, 0.1325), Color("2a2420"), "typed").line_spacing = -8.0
	_eye = StandardMaterial3D.new()
	_eye.albedo_color = Color("40100a")
	_eye.emission_enabled = true
	_eye.emission = Color("ff6a30")
	_eye.emission_energy_multiplier = 0.0
	ball(0.007, Vector3(0.12, 0.098, 0.088), DARK).material_override = _eye
	_button = handle("Play the recorder", Vector3(0.36, 0.16, 0.28), Vector3(0, 0.07, 0), func(_player: Player) -> void: _press())
	_voice = Voice.add_to(self, Vector3(0, 0.1, 0.1), -2.0)
	_voice.finished.connect(_stop)
	_hiss = loop("loop_hospital_xray_wire", Vector3(0, 0.1, 0), -26.0, 6.0)
	set_process(false)
	remember()


func _press() -> void:
	sound("hospital_xray_switch", Vector3(0, 0.1, 0.09), -5.0)
	if is_processing():
		_voice.stop()
		_stop()
		return
	line = line % LINES + 1
	_voice.speak("hospital_xray/wire_%d" % line)
	_hiss.play()
	_eye.emission_energy_multiplier = 2.5
	_button.prompt = "Stop the recorder"
	set_process(true)
	if not _voice.playing: # Nothing recorded yet, only words.
		get_tree().create_timer(6.0, false).timeout.connect(_stop)


func _stop() -> void:
	if not is_processing():
		return
	set_process(false)
	_hiss.stop()
	_eye.emission_energy_multiplier = 0.0
	_button.prompt = "Play the recorder"
	sound("hospital_xray_switch", Vector3(0, 0.1, 0.09), -9.0)


func _process(delta: float) -> void:
	_spools[0].rotation.y -= delta * 2.6
	_spools[1].rotation.y -= delta * 3.4


func capture() -> Dictionary:
	return {"line": line}


func restore(state: Dictionary) -> void:
	line = int(state.get("line", 0))
