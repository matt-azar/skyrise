class_name MobyCabinChair
extends Prop
## The captain's screwed chair. The chair and its seat are the prop's data.


func _ready() -> void:
	FloorManager.when_complete(_find_seat)


func _find_seat() -> void:
	for node: Node in get_children():
		if node is Seat:
			(node as Seat).used.connect(func(_player: Player) -> void:
				sound("moby_cabin_cot", Vector3(0, 0.45, 0), -14.0, 1.5)
				Captions.say(self, "“… thou shalt sit here in my own screwed chair; another screw to it, thou must be.”", 5.0))
