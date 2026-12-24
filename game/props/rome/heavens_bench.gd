extends Prop
## The carpenter's bench. Somebody was planing the edge of a cloud.

const STROKES := 9

var strokes := 0

var _plane: Node3D
var _board: Node3D
var _curls: Array[MeshInstance3D] = []
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	_board = pivot(Vector3(0.05, 0.89, 0.02))
	box(Vector3(1.1, 0.035, 0.19), Vector3.ZERO, "rome_timber_moving", _board)
	_plane = pivot(Vector3(-0.42, 0.94, 0.02))
	rounded(Vector3(0.24, 0.06, 0.062), 0.008, Vector3(0, 0.032, 0), "#8a5a34 r0.5", _plane)
	var iron := box(Vector3(0.008, 0.13, 0.042), Vector3(0.02, 0.08, 0), "#6d6f6c r0.5 m0.7", _plane)
	iron.rotation.z = 0.6
	rounded(Vector3(0.03, 0.09, 0.03), 0.01, Vector3(-0.085, 0.09, 0), "#6b4a2f r0.75", _plane).rotation.z = 0.35
	RomeHeavensKit.merge(_plane)
	for i: int in STROKES: # Curls of shaving, over the bench and the floor.
		var curl: Array[Vector3] = []
		for step: int in 15:
			var angle := step * 0.62
			curl.append(Vector3(cos(angle) * (0.032 - step * 0.0011), 0.034 + sin(angle) * (0.032 - step * 0.0011), step * 0.004))
		var made := tube(curl, 0.0035, "#e2c08a r0.8")
		made.position = Vector3(-0.5 + 0.13 * (i * 5 % 9), 0.87 if i % 3 == 0 else 0.0, 0.18 if i % 3 == 0 else 0.42 + 0.05 * (i % 4))
		made.rotation.y = i * 1.3
		_curls.append(made)
	_handle = handle("Plane the board", Vector3(1.2, 0.3, 0.4), Vector3(0, 0.98, 0.1), func(_player: Player) -> void: _stroke())
	remember()
	_show()


func _stroke() -> void:
	if _tween != null and _tween.is_running():
		return
	if strokes >= STROKES:
		strokes = 0
		_show()
		sound("rome_heavens_thunk", Vector3(0, 0.9, 0), -10.0)
		Captions.say(self, "Another board. There is always another board.", 3.0)
		return
	sound("rome_heavens_plane", Vector3(0, 0.9, 0), -6.0, randf_range(0.93, 1.07))
	_tween = create_tween()
	_tween.tween_property(_plane, "position:x", 0.5, 0.75).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		strokes += 1
		_show()
		if strokes == STROKES:
			Captions.say(self, "Flat. From the stage nobody will know.", 3.0))
	_tween.tween_property(_plane, "position:x", -0.42, 0.45)


func _show() -> void:
	for i: int in _curls.size():
		_curls[i].visible = i < strokes
	_board.scale.y = 1.0 - 0.03 * strokes
	_handle.prompt = "Take a stroke with the plane" if strokes < STROKES else "Fetch another board"


func capture() -> Dictionary:
	return {"strokes": strokes}


func restore(state: Dictionary) -> void:
	strokes = int(state.get("strokes", strokes))
	_show()
