extends Prop
## A brass bell for the front desk. Nobody comes, though somebody hears.

const ANSWER_AFTER := 3
const HURRY_SECONDS := 4.0

var rings := 0

var _button: MeshInstance3D
var _dome: Node3D
var _last := -100.0
var _hurried := 0
var _answered := false
var _tween: Tween


func _ready() -> void:
	lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.052, 0.006), Vector2(0.044, 0.014), Vector2(0, 0.014)], Vector3.ZERO, Lobby.BLACK)
	cylinder(0.006, 0.02, Vector3(0, 0.022, 0), Lobby.BRASS_DARK)
	Lobby.merge(self)
	_dome = pivot(Vector3(0, 0.02, 0))
	lathe([Vector2(0.043, 0), Vector2(0.0445, 0.002), Vector2(0.043, 0.007), Vector2(0.038, 0.018), Vector2(0.029, 0.028), Vector2(0.016, 0.0345), Vector2(0.005, 0.0365), Vector2(0, 0.0365)], Vector3.ZERO, Lobby.BRASS, _dome)
	_button = lathe([Vector2(0.0035, -0.01), Vector2(0.0035, 0.006), Vector2(0.009, 0.007), Vector2(0.01, 0.01), Vector2(0.006, 0.0135), Vector2(0, 0.0145)], Vector3(0, 0.057, 0), Lobby.BRASS)
	handle("Ring the bell", Vector3(0.12, 0.11, 0.12), Vector3(0, 0.045, 0), func(_player: Player) -> void: ring())


func ring() -> void:
	rings += 1
	sound("desk_bell", Vector3(0, 0.05, 0), -3.0, randf_range(0.995, 1.005))
	if _tween != null:
		_tween.kill()
	_button.position.y = 0.051
	_dome.rotation = Vector3(0.05, 0, 0.03)
	_tween = create_tween().set_parallel()
	_tween.tween_property(_button, "position:y", 0.057, 0.14)
	_tween.tween_property(_dome, "rotation", Vector3.ZERO, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var now := Time.get_ticks_msec() / 1000.0
	_hurried = _hurried + 1 if now - _last < HURRY_SECONDS else 1
	_last = now
	if _hurried == ANSWER_AFTER and not _answered:
		_answered = true
		_answer()


## Once a visit, another bell answers from upstairs.
func _answer() -> void:
	await get_tree().create_timer(3.4, false).timeout
	sound("desk_bell", Vector3(0, 9.0, -14.0), -4.0, 0.84)
