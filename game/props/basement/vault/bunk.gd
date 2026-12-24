class_name VaultBunk
extends Seat
## Somewhere to lie down. The origin is on the mattress where the head goes, and
## the feet are toward +Z. Whoever lies here looks up.

const LYING := Vector3(0, 0.2, 0.1)

## Said now and then on lying down.
var says := ""


func _init() -> void:
	super()
	prompt = "Lie down"


func use(by: Player) -> void:
	var was_empty := sitter == null
	super(by)
	if was_empty and sitter != null:
		by.pitch = deg_to_rad(38.0)
		Sounds.play(self, "penthouse_bedroom_bed", Vector3.ZERO, -14.0)
		if not says.is_empty():
			Captions.say(self, says, 5.0)


func eye() -> Vector3:
	return global_transform * LYING
