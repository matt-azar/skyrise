extends Prop
## One small thing lying about in the studio, ready to be picked up.

@export var thing := "clicker"


func _ready() -> void:
	var held := StudioA.make(thing)
	add_child(held)
	Blocks.light_from_probes(held)
	var pick := Interactable.new()
	pick.prompt = "Pick up " + held.title.to_lower()
	add_child(pick)
	Blocks.add_shape(pick, "Shape", held.size.max(Vector3.ONE * 0.09), Vector3.UP * held.size.y / 2.0)
	pick.used.connect(func(player: Player) -> void:
		pick.queue_free()
		Hands.of(player).take(held))
