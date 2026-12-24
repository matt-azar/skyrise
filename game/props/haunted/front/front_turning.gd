class_name HauntedFrontTurning
extends Prop
## A statue that has always just turned to look at the player, though nobody
## has ever caught it at it. Give it a turntable by naming the part that turns.

## Seconds between looks.
@export var every := 3.0
## Rooms from which it takes an interest.
@export var rooms: Array = ["gallery", "hall"]
## Where its face is.
@export var face := Vector3(0, 1.45, 0)
@export var remark := "It is only marble."
@export var turns_from := 0.0

var _head: Node3D
var turned := 0


func _ready() -> void:
	_head = pivot(Vector3.ZERO)
	for model: Node in get_children():
		if model is Node3D and not String(model.scene_file_path).is_empty():
			model.reparent(_head)
	handle("Look it in the eye", Vector3(0.36, 0.5, 0.36), face, func(_by: Player) -> void:
		var house := HauntedHouse.of(self)
		Captions.say(self, "It looks away first." if house != null and house.is_at_peace() else remark))
	HauntedHouse.behind_back(self, every, face, _turn)


func _turn() -> void:
	var house := HauntedHouse.of(self)
	if house.is_at_peace() or not house.player_place() in rooms:
		return
	var away := to_local(house.player().global_position)
	var wanted := atan2(away.x, away.z) + deg_to_rad(turns_from)
	if absf(angle_difference(_head.rotation.y, wanted)) < 0.12:
		return
	_head.rotation.y = wanted
	turned += 1
	if house.is_restless():
		sound("haunted_front_creak", face, -26.0, 0.6)
