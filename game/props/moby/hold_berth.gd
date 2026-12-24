class_name MobyHoldBerth
extends Seat
## Somewhere to lie down: a bunk, a hammock or a coffin. The origin is on top of the
## mattress under the sleeper's head, and +Z runs toward the feet. Unlike a chair, only the
## bed itself can be pointed at, so berths can be one above another.

const HEAD := 0.24 ## The eyes above the mattress.

@export var bed := Vector3(0.7, 0.3, 1.9)
@export var tilt := 0.18 ## How far the sleeper looks up at first, in radians.


func _ready() -> void:
	prompt = "Lie down"
	Blocks.add_shape(self, "Shape", bed, Vector3(0, bed.y / 2.0 - 0.05, bed.z / 2.0 - 0.3))
	used.connect(func(player: Player) -> void:
		(func() -> void: player.pitch = tilt).call_deferred())


func eye() -> Vector3:
	return global_transform * Vector3(0, HEAD, 0)
