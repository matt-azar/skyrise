extends Prop
## A music box that plays while its lid is up.

var open := false

var _lid: Node3D
var _drum: Node3D
var _tune: AudioStreamPlayer3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	_lid = pivot(Vector3(0, 0.092, -0.075))
	rounded(Vector3(0.24, 0.016, 0.156), 0.004, Vector3(0, 0.008, 0.075), "pent_walnut", _lid)
	rounded(Vector3(0.17, 0.008, 0.1), 0.003, Vector3(0, 0.02, 0.075), "pent_walnut", _lid)
	for i: int in 5:
		var ray := box(Vector3(0.0025, 0.002, 0.075), Vector3(0, 0.025, 0.112), "pent_brass", _lid)
		ray.transform = Transform3D(Basis(Vector3.UP, (i - 2) * 0.42), Vector3(0, 0.025, 0.112)) * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.036))
	box(Vector3(0.21, 0.002, 0.125), Vector3(0, -0.001, 0.075), "#c8b890 r0.1 m1", _lid) # A mirror.
	_drum = pivot(Vector3(-0.015, 0.066, -0.015))
	cylinder(0.019, 0.13, Vector3.ZERO, "pent_brass", _drum).rotation.z = PI / 2.0
	var random := RandomNumberGenerator.new()
	random.seed = 9
	for i: int in 46:
		var turn := random.randf_range(0, TAU)
		box(Vector3(0.0016, 0.003, 0.0016), Vector3(random.randf_range(-0.06, 0.06), cos(turn) * 0.02, sin(turn) * 0.02), "chrome", _drum).rotation.x = turn
	for i: int in 24:
		box(Vector3(0.0035, 0.002, 0.03 - i * 0.0006), Vector3(-0.072 + i * 0.005, 0.068, 0.025), "steel")
	_tune = loop("loop_penthouse_music_box", Vector3(0, 0.1, 0), -5.0, 16.0)
	_handle = handle("Open the lid", Vector3(0.24, 0.1, 0.18), Vector3(0, 0.07, 0.0), func(_player: Player) -> void: _swing(not open))
	set_process(false)


func _process(delta: float) -> void:
	_drum.rotation.x += delta * 0.5


func _swing(now: bool) -> void:
	open = now
	_handle.prompt = "Close the lid" if now else "Open the lid"
	sound("penthouse_box_lid", Vector3(0, 0.1, 0), -10.0, 1.0 if now else 0.9)
	set_process(now)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_lid, "rotation:x", -1.75 if now else 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	if now:
		fact("penthouse_music_box")
		_tune.play(_tune.get_playback_position())
		_tune.stream_paused = false
	else:
		_tune.stream_paused = true # It goes on from the same note.
