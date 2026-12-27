extends Prop
## The swing gate beside the public counter. It stands open, back toward the clerk's side, until somebody shuts it.

const WIDE := 1.08
const OPEN := -1.45

var is_open := true

var _leaf: AnimatableBody3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	remember()
	_leaf = AnimatableBody3D.new()
	_leaf.sync_to_physics = false
	add_child(_leaf)
	part(LabFrontKit.model("gate_leaf"), Vector3.ZERO, _leaf)
	Blocks.add_shape(_leaf, "Shape", Vector3(WIDE, 0.72, 0.05), Vector3(WIDE / 2.0, 0.46, 0))
	_handle = handle("", Vector3(WIDE, 0.8, 0.1), Vector3(WIDE / 2.0, 0.44, 0), func(_player: Player) -> void: swing(not is_open), _leaf)
	swing(true, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	swing(bool(state), true)


func swing(opening: bool, instant := false) -> void:
	is_open = opening
	_handle.prompt = "Close the gate" if opening else "Open the gate"
	if _tween != null:
		_tween.kill()
	var goal := OPEN if opening else 0.0
	if instant:
		_leaf.rotation.y = goal
		return
	_leaf.collision_layer = 0 # Passes through the player instead of trapping them.
	sound("lab_front_lever", Vector3(0, 0.7, 0), -14.0, 0.7)
	_tween = create_tween()
	_tween.tween_property(_leaf, "rotation:y", goal, 0.5).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_settle)


## Solid again, once nobody stands in it.
func _settle() -> void:
	while is_inside_tree() and _is_blocked():
		await get_tree().create_timer(0.3, false).timeout
	_leaf.collision_layer = 1


func _is_blocked() -> bool:
	var player := LabFrontKit.player(self)
	if player == null:
		return false
	var at := _leaf.to_local(player.global_position)
	return at.x > -0.35 and at.x < WIDE + 0.35 and absf(at.z) < 0.36 and absf(at.y) < 1.5
