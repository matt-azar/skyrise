class_name Seat
extends Interactable
## Somewhere to sit. Seated players look around and use whatever is in reach,
## and stand up again by walking.
##
## The origin is on top of the cushion, facing +Z. Only the eyes move: the body
## waits where it stood, so nobody can be left stuck in the furniture. An empty
## seat does nothing at all.

const SEAT_LAYER := 4 # Apart, so a chair never hides the computer behind it.
const EYE := Vector3(0, 0.74, 0.04)

## The space that counts as pointing at the seat. It stands on the ground that
## the whole piece of furniture stands on.
@export var size := Vector3(0.6, 1.0, 0.6)

var sitter: Player


func _init() -> void:
	super()
	prompt = "Sit down"
	collision_layer = SEAT_LAYER


func _ready() -> void:
	Blocks.add_shape(self, "Shape", size, Vector3(0, size.y / 2.0 - position.y, 0))


func use(by: Player) -> void:
	if not enabled or sitter != null:
		return
	super(by)
	by.sit(self)


## Where a seated player's eyes are.
func eye() -> Vector3:
	return global_transform * EYE


## The way a seated player faces, as the player's yaw.
func facing() -> float:
	return global_rotation.y + PI


func _exit_tree() -> void:
	if sitter != null:
		sitter.stand()
