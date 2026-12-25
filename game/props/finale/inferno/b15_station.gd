class_name B15Station
extends PropStation
## Lying in the dark tomb. Walking or leaving gets the player up, until the lid moves.

var held := false


func leave() -> void:
	var finale := Finale.of(self) if is_inside_tree() else null
	if not held or finale == null or finale.crossing:
		super()


## Once it is over, whatever holds it.
func let_go() -> void:
	held = false
	leave()


func _station_input(event: InputEvent) -> void:
	super(event)
	for action: StringName in [&"forward", &"back", &"left", &"right", &"hop"]:
		if event.is_action_pressed(action):
			leave()
			return
