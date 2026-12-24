class_name AtticRoller
extends Prop
## Something on wheels that the player pushes from one place to another and back.
## It never rolls into anybody.

@export var title := "cart"
@export var reach := 1.5 ## How far it rolls along its own X.
@export var body := [0.6, 1.4, 0.6] ## Width, height and depth.
@export var grip := [0.6, 0.4, 0.1]
@export var grip_at := [0, 1.0, 0.3]

var rolled := false

var _home := Vector3.INF
var _push: Interactable


func _ready() -> void:
	remember()
	_push = handle("Push the " + title, AtticKit.vec(grip), AtticKit.vec(grip_at), func(_by: Player) -> void: push())
	_push.name = "Push"


func capture() -> Variant:
	return rolled


func restore(state: Variant) -> void:
	rolled = bool(state)
	_find_home()
	position = _goal()


func push() -> void:
	_find_home()
	if _is_blocked():
		Captions.say(self, "You're standing in its way.", 2.0)
		return
	rolled = not rolled
	_push.enabled = false
	sound("tv_attic_wheels", Vector3.UP * 0.1, -6.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "position", _goal(), 1.3)
	tween.tween_callback(func() -> void: _push.enabled = true)
	_moved()


func _moved() -> void:
	pass


func _find_home() -> void:
	if not _home.is_finite():
		_home = position


func _goal() -> Vector3:
	return _home + (basis.x.normalized() * reach if rolled else Vector3.ZERO)


func _is_blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := to_local(player.global_position)
	var size := AtticKit.vec(body)
	var way := -reach if rolled else reach
	return absf(at.z) < size.z / 2.0 + 0.32 and at.y < 2.5 and at.y > -1.0 \
			and at.x > minf(0.0, way) - size.x / 2.0 - 0.32 and at.x < maxf(0.0, way) + size.x / 2.0 + 0.32
