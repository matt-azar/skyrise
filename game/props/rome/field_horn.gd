extends Prop
## A war horn on a rest, and a drum below it. Somebody across the valley answers the horn.

var _rings := 0


func _ready() -> void:
	handle("Blow the horn", Vector3(0.9, 0.55, 0.35), Vector3(0, 1.25, 0), func(_player: Player) -> void:
		sound("rome_field_horn", Vector3(0, 1.3, 0), 0.0)
		_rings += 1
		get_tree().create_timer(3.4, false).timeout.connect(_answer))
	handle("Beat the drum", Vector3(0.55, 0.4, 0.55), Vector3(0, 0.52, 0.1), func(_player: Player) -> void:
		sound("rome_field_drum" if randf() < 0.3 else "rome_field_drum_one", Vector3(0, 0.7, 0.1), 0.0, randf_range(0.96, 1.04)))


func _answer() -> void:
	if not is_inside_tree():
		return
	sound("rome_field_horn_low", Vector3(12, 2, 0), 2.0)
	if _rings == 3:
		Captions.say(self, "They are getting tired of you over there.")
