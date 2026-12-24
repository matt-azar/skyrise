extends Prop
## A reel-to-reel tape player on a trolley, for music to do floor routines to.
## Two tapes, each with Nadia Fenn counting in.

const TAPES: Array[Dictionary] = [
	{"title": "FLOOR, NO. 2", "sound": "gym_hall_music_floor", "count": "gym_hall/count_floor", "wait": 5.4, "color": "7fb9e0"},
	{"title": "RIBBON", "sound": "gym_hall_music_ribbon", "count": "gym_hall/count_ribbon", "wait": 4.4, "color": "e4572e"},
]

var tape := 0
var playing := false

var _speaker: AudioStreamPlayer3D
var _reels: Array[Node3D] = []
var _packs: Array[MeshInstance3D] = []
var _label: Label3D
var _voice: Voice
var _play_key: Node3D
var _needle: Node3D
var _turn := 0


func _ready() -> void:
	remember()
	_speaker = loop("gym_hall_music_floor", Vector3(0, 0.8, 0.1), 2.0, 30.0)
	_speaker.unit_size = 5.0
	_speaker.finished.connect(stop)
	_voice = Voice.add_to(self)
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(side * 0.12, 1.075, 0.093))
		var disc := cylinder(0.1, 0.003, Vector3(0, 0, 0.012), "#d5d9dc r0.25 m1", reel)
		disc.rotation.x = PI / 2.0
		_packs.append(cylinder(0.07, 0.009, Vector3(0, 0, 0.005), "#4a2f22 r0.35", reel))
		_packs[-1].rotation.x = PI / 2.0
		for i: int in 3: # Windows in the reel.
			var hole := cylinder(0.022, 0.0015, Vector3(0, 0.056, 0.0136).rotated(Vector3.BACK, TAU * i / 3.0), "#2b2320 r0.5", reel)
			hole.rotation.x = PI / 2.0
		cylinder(0.02, 0.014, Vector3(0, 0, 0.012), "#1d1f24 r0.4", reel).rotation.x = PI / 2.0
		_reels.append(reel)
	_label = words("", 0.022, Vector3(0, 1.202, 0.089), Color("1c2b4a"), "round")
	for i: int in 2:
		var key := pivot(Vector3(-0.035 + i * 0.07, 0.905, 0.095))
		rounded(Vector3(0.05, 0.022, 0.022), 0.004, Vector3.ZERO, "#f1ece0 r0.4" if i == 0 else "#e4572e r0.4", key)
		words("PLAY" if i == 0 else "STOP", 0.011, Vector3(0, -0.02, 0.0), Color("f1ece0"), "round", key)
		handle("Play" if i == 0 else "Stop", Vector3(0.065, 0.06, 0.06), key.position, func(_player: Player) -> void:
			key.position.z = 0.089
			create_tween().tween_property(key, "position:z", 0.095, 0.2)
			if i == 0:
				play()
			else:
				stop())
		if i == 0:
			_play_key = key
	_needle = pivot(Vector3(0.16, 0.89, 0.097))
	box(Vector3(0.0018, 0.03, 0.001), Vector3(0, 0.015, 0), "#c02818 r0.5", _needle)
	handle("Change the tape", Vector3(0.46, 0.22, 0.06), Vector3(0, 1.08, 0.1), func(_player: Player) -> void:
		stop()
		tape = (tape + 1) % TAPES.size()
		sound("gym_hall_tape_reel", Vector3(0, 1.0, 0.1), -4.0)
		_show())
	_show()
	set_process(false)


func capture() -> Dictionary:
	return {"tape": tape}


func restore(state: Dictionary) -> void:
	tape = int(state.tape)
	_show()


func play() -> void:
	if playing:
		return
	playing = true
	_turn += 1
	var mine := _turn
	sound("gym_hall_tape_key", Vector3(0, 0.9, 0.1), -3.0)
	set_process(true)
	fact("gym_tape_" + str(tape))
	_voice.speak(TAPES[tape].count)
	await get_tree().create_timer(float(TAPES[tape].wait)).timeout
	if not playing or mine != _turn:
		return
	_speaker.stream = Sounds.stream(TAPES[tape].sound)
	_speaker.play()


func stop() -> void:
	if not playing:
		return
	playing = false
	_speaker.stop()
	_voice.quiet()
	_needle.rotation.z = 0.7
	sound("gym_hall_tape_key", Vector3(0, 0.9, 0.1), -3.0, 0.85)
	set_process(false)


func _show() -> void:
	_label.text = TAPES[tape].title
	_needle.rotation.z = 0.7


func _process(delta: float) -> void:
	var share := 0.0
	if _speaker.playing:
		share = _speaker.get_playback_position() / _speaker.stream.get_length()
	for i: int in 2:
		var full := 1.0 - share if i == 0 else share
		var radius := lerpf(0.045, 0.088, full)
		_packs[i].scale = Vector3(radius / 0.07, 1, radius / 0.07)
		_reels[i].rotate_z(-delta * 0.19 / radius * 1.2)
	var now := Time.get_ticks_msec() / 1000.0
	var loud := 0.5 + 0.3 * sin(now * 7.0) + 0.2 * sin(now * 17.0) if _speaker.playing else 0.1
	_needle.rotation.z = lerpf(_needle.rotation.z, 0.7 - 1.2 * loud, 1.0 - exp(-12.0 * delta))
