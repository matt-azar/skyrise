extends Prop
## Still things that say what they are when looked at closely.

## Each has at [x, y, z], size [x, y, z], title and text.
@export var things: Array = []


func _ready() -> void:
	for thing: Dictionary in things:
		handle("Look at " + String(thing.title), Vector3(thing.size[0], thing.size[1], thing.size[2]),
				Vector3(thing.at[0], thing.at[1], thing.at[2]),
				func(_player: Player) -> void: Captions.say(self, thing.text))
