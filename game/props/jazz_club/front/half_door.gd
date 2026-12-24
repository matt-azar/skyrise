class_name LullFrontHalfDoor
extends Prop
## The waist-high door in the hat check's counter. It stands open: Dolly has only stepped out.
## The origin is on the floor at the middle of the opening, and it swings toward +Z.

@export var wide := 0.68
@export var high := 1.0

var is_open := true

var _leaf: AnimatableBody3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_leaf = AnimatableBody3D.new()
	_leaf.sync_to_physics = false
	_leaf.position = Vector3(-wide / 2.0, 0, 0)
	add_child(_leaf)
	var made := pivot(Vector3(wide / 2.0, 0, 0), _leaf)
	box(Vector3(wide - 0.01, high - 0.12, 0.03), Vector3(0, high / 2.0 + 0.05, 0), "#111a38 r0.25", made)
	for face: float in [-1.0, 1.0]:
		for inset: float in [0.05, 0.085]:
			for side: float in [-1.0, 1.0]:
				box(Vector3(0.006, high - 0.14 - inset * 2.0, 0.004), Vector3(side * (wide / 2.0 - inset), high / 2.0 + 0.05, face * 0.0165), LullFront.COPPER, made)
				box(Vector3(wide - inset * 2.0, 0.006, 0.004), Vector3(0, high / 2.0 + 0.05 + side * (high / 2.0 - 0.07 - inset), face * 0.0165), LullFront.COPPER, made)
	rounded(Vector3(wide + 0.0, 0.03, 0.09), 0.008, Vector3(0, high + 0.0, 0), LullFront.DARK_WOOD, made)
	LullFront.merge(made)
	Blocks.add_shape(_leaf, "Shape", Vector3(wide, high, 0.05), Vector3(wide / 2.0, high / 2.0, 0))
	_handle = handle("", Vector3(wide, high, 0.1), Vector3(wide / 2.0, high / 2.0, 0), func(_player: Player) -> void: _swing(not is_open, false), _leaf)
	_swing(true, true)


func _swing(opening: bool, instant: bool) -> void:
	is_open = opening
	_handle.prompt = "Close the half door" if opening else "Open the half door"
	_leaf.collision_layer = 0
	var angle := deg_to_rad(-96.0) if opening else 0.0
	if instant:
		_leaf.rotation.y = angle
		_settle()
		return
	sound("door_open" if opening else "door_close", Vector3(0, 0.6, 0), -15.0, 1.4)
	var tween := create_tween()
	tween.tween_property(_leaf, "rotation:y", angle, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_settle)


## Solid once it is shut and nobody stands in it.
func _settle() -> void:
	while is_inside_tree() and not is_open and LullFront.player_near(self, Vector3.ZERO, 0.75):
		await get_tree().create_timer(0.2, false, true).timeout
	_leaf.collision_layer = 0 if is_open else 1


func capture() -> bool:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
