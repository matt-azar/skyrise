extends Prop
## A bar stool that turns to face the bar when someone sits, and drifts back when they get up.

const GROUP := &"bowling_bar_stool"

## Stools that look alike share a mesh.
var look := "bar stool"

var _top: Node3D
var _seat: Seat
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	_top = pivot(Vector3(0, 0.5, 0))
	BarMesh.once(look, _top, _build_top)
	_top.rotation.y = fposmod(position.x * 7.3 + position.z * 3.1, 1.0) * 0.7 - 0.35
	for child: Node in get_children():
		if child is Seat:
			_seat = child
			_seat.used.connect(func(_player: Player) -> void: _sat())


func _build_top() -> void:
	cylinder(0.018, 0.2, Vector3(0, 0.1, 0), "#b08a3c r0.28 m1", _top)
	lathe([Vector2(0, 0.17), Vector2(0.17, 0.17), Vector2(0.186, 0.176), Vector2(0.186, 0.196), Vector2(0, 0.196)], Vector3.ZERO, "#b08a3c r0.28 m1", _top)
	lathe([Vector2(0.18, 0.196), Vector2(0.197, 0.206), Vector2(0.2, 0.235), Vector2(0.188, 0.262), Vector2(0.15, 0.276), Vector2(0.03, 0.27), Vector2(0, 0.264)], Vector3.ZERO, "#5c1a1c r0.35", _top)
	ball(0.011, Vector3(0, 0.267, 0), "#5c1a1c r0.35", _top)
	# A short curved back, so turning shows.
	var rail: Array[Vector3] = []
	for i: int in 13:
		var angle := lerpf(-1.05, 1.05, i / 12.0)
		rail.append(Vector3(sin(angle) * 0.215, 0.44, cos(angle) * 0.215))
	tube(rail, 0.034, "#5c1a1c r0.35", _top)
	for i: int in [1, 6, 11]:
		tube([rail[i] * Vector3(0.84, 0, 0.84) + Vector3(0, 0.185, 0), rail[i] * Vector3(1.02, 0, 1.02) + Vector3(0, 0.3, 0), rail[i]], 0.008, "#b08a3c r0.28 m1", _top)


func swivel(to: float, seconds := 0.7) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_top, "rotation:y", to, seconds).set_trans(Tween.TRANS_SINE)


func _sat() -> void:
	sound("bowling_bar_stool", Vector3(0, 0.7, 0), -14.0)
	swivel(0.0, 0.45)
	while _seat.sitter != null and is_inside_tree():
		await get_tree().create_timer(0.3, false).timeout
	if is_inside_tree():
		sound("bowling_bar_stool", Vector3(0, 0.7, 0), -18.0, 1.15)
		swivel(randf_range(0.25, 0.6) * (1.0 if randf() > 0.5 else -1.0), 1.4)
