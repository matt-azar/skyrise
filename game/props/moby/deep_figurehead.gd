class_name MobyDeepFigurehead
extends Prop
## A ship's figurehead, sunk to the waist. She used to look ahead of a ship. Now
## she looks for him, and has always just found him.

@export var scroll := true


func _ready() -> void:
	MobyDeep.add(self, "figurehead")
	var ship := Pequod.of(self)
	if ship != null:
		ship.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"whale_moved" and about.has("at"):
				_turn_to(about.at))


func _turn_to(at: Vector3) -> void:
	if Pequod.of(self).is_watched(global_position + Vector3.UP * 0.9):
		return
	rotation.y = atan2(at.x - global_position.x, at.z - global_position.z)
