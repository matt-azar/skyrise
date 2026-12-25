class_name FinaleSteps
extends Node
## For trying out the finale: Page Down finishes a level's act and goes on to the next
## level, Page Up goes back one.


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	var game := get_parent() as Game
	var finale := Finale.of(self)
	var order := Finale.levels()
	var here := order.find(game.floors.level)
	if here < 0 or finale.crossing or game.elevator.destination != 0:
		return
	if key.keycode == KEY_PAGEDOWN and here + 1 < order.size():
		if not Facts.has(Finale.LAMP):
			finale.take_lamp()
		finale.finish(order[here])
		finale.cross(order[here + 1])
	elif key.keycode == KEY_PAGEUP and here > 0:
		finale.cross(order[here - 1])
