extends Prop
## A music box. Open it and the moon and star turn while it plays the show's
## tune. Close it and it stops, most of the time at once.

const GROUP := &"attic_music_box"

var is_open := false

var _lid: Node3D
var _turner: Node3D
var _speaker: AudioStreamPlayer3D
var _handle: Interactable
var _spin := 0.0


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_lid = pivot(Vector3(0, 0.082, -0.07))
	rounded(Vector3(0.22, 0.02, 0.15), 0.006, Vector3(0, 0.01, 0.075), "wood", _lid)
	box(Vector3(0.19, 0.002, 0.12), Vector3(0, -0.001, 0.075), "#9fb4b8 r0.08 m0.9", _lid)
	_turner = pivot(Vector3(0, 0.08, 0.005))
	cylinder(0.05, 0.006, Vector3(0, 0.0, 0), AtticKit.BRASS, _turner)
	var crescent: Array[Vector2] = []
	for i: int in 17:
		crescent.append(Vector2.from_angle(PI / 2.0 + PI * i / 16.0) * 0.034)
	for i: int in 15:
		crescent.append(Vector2.from_angle(-PI / 2.0 - PI * (i + 1) / 16.0) * Vector2(0.018, 0.032))
	part(Shapes.prism(PackedVector2Array(crescent), 0.008, Blocks.material("#f0d890 r0.3")), Vector3(-0.004, 0.048, 0), _turner)
	part(Shapes.prism(PackedVector2Array(AtticKit.star(0.013)), 0.006, Blocks.material("#e07a2c r0.4 g0.4")), Vector3(0.018, 0.05, 0), _turner)
	cylinder(0.002, 0.02, Vector3(-0.01, 0.01, 0), AtticKit.BRASS, _turner)
	_speaker = loop("loop_tv_attic_music_box", Vector3(0, 0.1, 0), -9.0, 10.0)
	_handle = handle("", Vector3(0.26, 0.2, 0.2), Vector3(0, 0.09, 0), func(_by: Player) -> void: _set_open(not is_open))
	_set_open(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_set_open(bool(state), true)


## Plays along when somebody plays the tune on the toy piano.
func answer() -> void:
	if not is_open:
		get_tree().create_timer(0.8, false).timeout.connect(func() -> void: _set_open(true))


func _set_open(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the music box" if now else "Open the music box"
	if instant:
		_lid.rotation.x = -1.7 if now else 0.0
	else:
		create_tween().tween_property(_lid, "rotation:x", -1.7 if now else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
		sound("tv_attic_box_shut", Vector3.UP * 0.1, -14.0, 1.4)
	if now:
		if not _speaker.playing:
			_speaker.play.call_deferred()
	elif instant:
		_speaker.stop()
	else: # One more bar than it should.
		get_tree().create_timer(1.2, false).timeout.connect(func() -> void:
			if not is_open:
				_speaker.stop())


func _process(delta: float) -> void:
	_spin = move_toward(_spin, 1.0 if is_open else 0.0, delta * 0.8)
	_turner.scale.y = clampf(-_lid.rotation.x, 0.05, 1.0)
	if _spin > 0.0:
		_turner.rotate_y(delta * 1.6 * _spin)
