class_name LullDeskBin
extends Prop
## The ideas that weren't good enough. Uncrumple one, and the piano says why.

const MOUTH := Vector3(0, 0.36, 0)

var _ideas: Array = []
var _next := 0
var _ball: MeshInstance3D
var _flat: Node3D
var _busy := false


func _ready() -> void:
	_ideas = Building.read_json(LullDeskTable.WORDS).rejected
	_ball = ball(0.04, MOUTH, "#efe6cf r0.9")
	_ball.visible = false
	_flat = pivot(MOUTH + Vector3(0, 0.45, 0))
	box(Vector3(0.2, 0.26, 0.001), Vector3.ZERO, "#efe6cf r0.9", _flat)
	for i: int in 4:
		for j: int in 5:
			box(Vector3(0.17, 0.0007, 0.0004), Vector3(0, 0.09 - i * 0.055 - j * 0.006, 0.0008), "#5b5148 r0.9", _flat)
		for j: int in 4:
			box(Vector3(0.008, 0.006, 0.0004), Vector3(-0.06 + j * 0.036, 0.086 - i * 0.055 - (i * 3 + j * 5) % 4 * 0.006, 0.001), "#33313a r0.9", _flat).rotation.z = 0.4
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.21, 0.006, 0.0004), Vector3(0, 0, 0.0014), "#a8321f r0.9", _flat).rotation.z = side * 0.9
	_flat.rotation.x = -0.5
	_flat.visible = false
	handle("Read a rejected idea", Vector3(0.32, 0.4, 0.32), Vector3(0, 0.22, 0), _read)


func _read(_by: Player) -> void:
	if _busy:
		return
	_busy = true
	var idea: Dictionary = _ideas[_next % _ideas.size()]
	_next += 1
	sound("jazz_desk_crumple", MOUTH, -8.0, randf_range(0.9, 1.1))
	_ball.visible = true
	_ball.position = MOUTH
	var tween := create_tween()
	tween.tween_property(_ball, "position", _flat.position, 0.35).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_ball.visible = false
		_flat.visible = true
		Captions.say(self, String(idea.say), 4.5))
	await tween.finished
	var piano := Piano.near(self)
	if piano != null and not piano.playing:
		for note: int in idea.notes:
			if note > 0:
				piano.keys.press(note, 0.5)
			await get_tree().create_timer(0.3, false).timeout
			if not is_inside_tree() or not is_instance_valid(piano):
				return
			if note > 0:
				piano.keys.release(note)
	await get_tree().create_timer(1.6, false).timeout
	if not is_inside_tree():
		return
	_flat.visible = false
	_ball.visible = true
	sound("jazz_desk_crumple", MOUTH, -10.0, 1.2)
	var back := create_tween()
	back.tween_property(_ball, "position", MOUTH, 0.3).set_trans(Tween.TRANS_SINE)
	back.tween_callback(func() -> void:
		_ball.visible = false
		_busy = false)
