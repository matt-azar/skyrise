extends Prop
## A jewelry box with a heavy lock that was never locked. It plays until the
## spring runs down or the lid is shut.

var is_open := false

var _lid: Node3D
var _star: Node3D
var _tune: AudioStreamPlayer3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	for wall: Array in [
		[Vector3(0.26, 0.09, 0.012), Vector3(0, 0.055, 0.084)], [Vector3(0.26, 0.09, 0.012), Vector3(0, 0.055, -0.084)],
		[Vector3(0.012, 0.09, 0.16), Vector3(0.124, 0.055, 0)], [Vector3(0.012, 0.09, 0.16), Vector3(-0.124, 0.055, 0)],
	]:
		box(wall[0], wall[1], "walnut")
	rounded(Vector3(0.28, 0.014, 0.2), 0.005, Vector3(0, 0.007, 0), "#b08a45 r0.3 m1")
	box(Vector3(0.24, 0.02, 0.156), Vector3(0, 0.04, 0), "velvet_red")
	for i: int in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.008
		ring.outer_radius = 0.0105
		ring.material = Blocks.material("#d2ab62 r0.2 m1")
		part(ring, Vector3(-0.085 + i * 0.028, 0.056, 0.045)).rotation.x = 1.1
	for i: int in 16: # Beads.
		var angle := TAU * i / 16.0
		ball(0.0055, Vector3(0.07 + cos(angle) * 0.032, 0.0555, 0.03 + sin(angle) * 0.026), "#e8e2d4 r0.2")
	_star = pivot(Vector3(0, 0.05, -0.035))
	cylinder(0.022, 0.006, Vector3(0, 0.003, 0), "#b08a45 r0.3 m1", _star)
	cylinder(0.0015, 0.03, Vector3(0, 0.02, 0), "#b08a45 r0.3 m1", _star)
	var outline := PackedVector2Array()
	for i: int in 10:
		outline.append(Vector2(sin(TAU * i / 10.0), cos(TAU * i / 10.0)) * (0.02 if i % 2 == 0 else 0.0085))
	part(Shapes.prism(outline, 0.004, Blocks.material("#c9652a r0.25 m0.4")), Vector3(0, 0.05, 0), _star)
	_lid = pivot(Vector3(0, 0.1, -0.09))
	rounded(Vector3(0.274, 0.03, 0.19), 0.012, Vector3(0, 0.015, 0.09), "walnut", _lid)
	box(Vector3(0.235, 0.004, 0.15), Vector3(0, -0.001, 0.09), "#cfd6d8 r0.05 m1", _lid)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.018, 0.034, 0.194), Vector3(side * 0.09, 0.015, 0.09), "#b08a45 r0.3 m1", _lid)
	rounded(Vector3(0.05, 0.056, 0.014), 0.006, Vector3(0, -0.012, 0.19), "#b08a45 r0.3 m1", _lid)
	cylinder(0.006, 0.004, Vector3(0, -0.014, 0.198), "#121316 r0.5", _lid).rotation.x = PI / 2.0
	TvWeld.all(self)
	_tune = AudioStreamPlayer3D.new()
	Sounds.set_up()
	_tune.stream = Sounds.stream("tv_star_music_box")
	_tune.bus = Sounds.ROOM_BUS
	_tune.volume_db = -10.0
	_tune.max_distance = 14.0
	add_child(_tune)
	_handle = handle("Try the lock", Vector3(0.3, 0.16, 0.22), Vector3(0, 0.08, 0), func(_player: Player) -> void: _swing(not is_open))


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	is_open = bool(state)
	_lid.rotation.x = -1.9 if is_open else 0.0
	_handle.prompt = "Close the box" if is_open else "Open the box"


func _swing(now: bool) -> void:
	is_open = now
	_handle.prompt = "Close the box" if now else "Open the box"
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_lid, "rotation:x", -1.9 if now else 0.0, 0.7)
	if now:
		sound("tv_foley_lock", Vector3(0, 0.1, 0.1), -14.0, 1.5)
		_tune.play()
	else:
		sound("click", Vector3(0, 0.1, 0.1), -10.0, 0.7)
		_tune.stop()


func _process(delta: float) -> void:
	if _tune.playing:
		var left := 1.0 - _tune.get_playback_position() / _tune.stream.get_length()
		_star.rotation.y += delta * (0.6 + 1.8 * left)
