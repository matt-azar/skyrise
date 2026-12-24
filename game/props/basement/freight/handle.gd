class_name FreightHandle
extends Interactable
## Something to use whose words depend on the moment, such as on what the player
## carries. `ask` gets the player and returns the prompt, or "" for nothing.
## FreightFloor asks while the player points at it.

var ask := Callable()


static func add(parent: Node3D, size: Vector3, at: Vector3, new_ask: Callable, action: Callable) -> FreightHandle:
	var made := FreightHandle.new()
	made.ask = new_ask
	made.prompt = ""
	made.position = at
	parent.add_child(made)
	Blocks.add_shape(made, "Shape", size, Vector3.ZERO)
	made.used.connect(func(player: Player) -> void:
		made.look(player)
		if not made.prompt.is_empty():
			action.call(player)
			made.look(player))
	return made


func look(player: Player) -> void:
	prompt = ask.call(player)
