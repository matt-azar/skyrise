extends Prop
## The drain in the middle of the floor. It goes further than the plumbing should.

const HEARD: Array[String] = ["Water, a long way down. Under the water, a clarinet.", "Somebody down there is counting off a slow four.", "Only water, this time.", "It gurgles, and you could swear it says “later.”"]

var _next := 0


func _ready() -> void:
	handle("Listen at the drain", Vector3(0.46, 0.08, 0.46), Vector3(0, 0.03, 0), func(_by: Player) -> void:
		sound("jazz_cellar_drain", Vector3(0, -0.2, 0), -4.0, randf_range(0.93, 1.05))
		Captions.say(self, HEARD[_next % HEARD.size()])
		_next += 1)
	FloorManager.when_complete(func() -> void:
		if is_inside_tree():
			loop("loop_aquarium_drips", Vector3.ZERO, -20.0, 7.0).play())
