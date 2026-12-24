extends GymRingProp
## The studio's tape machine, with two reels to choose from: one for the first
## class of the day and one for the last.
##
## The origin is the middle of its foot. The reels face +Z.

const TAPES: Array[Dictionary] = [{"name": "MORNING CLASS", "id": "loop_gym_ring_reel_morning", "color": "#f2b632 r0.5"},
		{"name": "LAST CLASS", "id": "loop_gym_ring_reel_last", "color": "#1f57b8 r0.5"}]
const REEL := 0.125

var tape := 0
var playing := false

var _reels: Array[Node3D] = []
var _cores: Array[MeshInstance3D] = []
var _label: Label3D
var _speaker: AudioStreamPlayer3D
var _play: Interactable
var _swap: Interactable
var _needles: Array[Node3D] = []
var _pause := 0.0


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var reel := pivot(Vector3(side * 0.142, 0.33, 0.115))
		_reels.append(reel)
		var chrome := Blocks.material("#c9cdd2 r0.3 m0.9")
		var parts: Array[Array] = []
		for flange: float in [0.0, 0.016]: # Three spokes and a rim, front and back.
			var rim := PackedVector3Array()
			for k: int in 41:
				rim.append(Vector3(cos(TAU * k / 40.0), sin(TAU * k / 40.0), 0) * (REEL - 0.005) + Vector3(0, 0, flange))
			parts.append([Shapes.tube(rim, 0.004, chrome, 6), Vector3.ZERO])
			for k: int in 3:
				var out_way := Basis(Vector3.BACK, TAU * k / 3.0)
				parts.append([Blocks.box_mesh(Vector3(0.036, REEL - 0.01, 0.0025), "#c9cdd2 r0.3 m0.9"), Transform3D(out_way, out_way * Vector3(0, REEL / 2.0, flange))])
		parts.append([Blocks.cylinder_mesh(Vector3(0.05, 0.03, 0.05), "#f1ece0 r0.5"), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, 0.008))])
		part(joined(parts), Vector3.ZERO, reel)
		var core := cylinder(0.5, 0.012, Vector3(0, 0, 0.008), "#4a2f24 r0.35", reel)
		core.rotation.x = PI / 2.0
		_cores.append(core)
	for side: float in [-1.0, 1.0]:
		var needle := pivot(Vector3(side * 0.05, 0.095, 0.113))
		box(Vector3(0.0015, 0.03, 0.001), Vector3(0, 0.018, 0), "#e4572e r0.5", needle)
		_needles.append(needle)
	_label = words("", 0.017, Vector3(0, 0.168, 0.113), Color("f1ece0"), "bold")
	_speaker = loop(TAPES[0].id, Vector3(0, 0.3, 0.2), -3.0, 26.0)
	_speaker.unit_size = 5.0
	_play = handle("", Vector3(0.5, 0.16, 0.08), Vector3(0, 0.09, 0.13), func(_by: Player) -> void: play(not playing))
	_swap = handle("", Vector3(0.54, 0.27, 0.08), Vector3(0, 0.33, 0.14), func(_by: Player) -> void: swap())
	_show()


func capture() -> Variant:
	return {"tape": tape, "playing": playing}


func restore(state: Variant) -> void:
	tape = int(state.tape)
	play(state.playing, true)


func play(now := true, quietly := false) -> void:
	playing = now
	if not quietly:
		sound(S + "key", Vector3(0, 0.1, 0.1), -4.0, 1.0 if now else 0.85)
		if now:
			fact("gym_ring_reels")
	if playing:
		_speaker.stream = Sounds.stream(TAPES[tape].id)
		_speaker.play()
	else:
		_speaker.stop()
	_show()


func swap() -> void:
	var was := playing
	if was:
		play(false)
	tape = 1 - tape
	sound(S + "mat", Vector3(0, 0.3, 0.1), -14.0, 1.8)
	_show()
	if was:
		play()


func _process(delta: float) -> void:
	var gone := _speaker.get_playback_position() / maxf(_speaker.stream.get_length(), 1.0)
	for i: int in 2:
		var wound := lerpf(0.105, 0.05, gone if i == 0 else 1.0 - gone)
		_cores[i].scale = Vector3(wound * 2.0, 1, wound * 2.0)
		_reels[i].rotation.z -= delta * 0.19 / wound
	_pause -= delta
	if _pause <= 0.0:
		_pause = randf_range(0.08, 0.2)
		for needle: Node3D in _needles:
			needle.create_tween().tween_property(needle, "rotation:z", randf_range(-0.15, 0.55), _pause)


func _show() -> void:
	set_process(playing)
	_label.text = TAPES[tape].name
	_play.prompt = "Stop the tape" if playing else "Play " + String(TAPES[tape].name).capitalize()
	_swap.prompt = "Put on " + String(TAPES[1 - tape].name).capitalize()
	if not playing:
		_cores[0].scale = Vector3(0.21, 1, 0.21)
		_cores[1].scale = Vector3(0.1, 1, 0.1)
		for needle: Node3D in _needles:
			needle.rotation.z = 0.7
