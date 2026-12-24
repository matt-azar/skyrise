class_name HauntedFrontTurning
extends Prop
## A statue that turns a little toward the player every few minutes, while
## nobody looks.

## Seconds between turns.
@export var every := 150.0
## Where the player has to be.
@export var rooms: Array = ["gallery", "hall"]
## Where its face is.
@export var face := Vector3(0, 1.45, 0)
@export var remark := "A marble bust."
@export var turns_from := 0.0

const STEP := deg_to_rad(9.0)

var _head: Node3D
var turned := 0


func _ready() -> void:
	_head = pivot(Vector3.ZERO)
	for model: Node in get_children():
		if model is Node3D and not String(model.scene_file_path).is_empty():
			model.reparent(_head)
	handle("Look at the statue", Vector3(0.36, 0.5, 0.36), face, func(_by: Player) -> void: Captions.say(self, remark))
	HauntedHouse.behind_back(self, every, face, _turn)


func _turn() -> void:
	var house := HauntedHouse.of(self)
	if house.is_at_peace() or not house.player_place() in rooms:
		return
	var away := to_local(house.player().global_position)
	var wanted := atan2(away.x, away.z) + deg_to_rad(turns_from)
	if absf(angle_difference(_head.rotation.y, wanted)) < STEP:
		return
	_head.rotation.y = rotate_toward(_head.rotation.y, wanted, STEP)
	turned += 1
