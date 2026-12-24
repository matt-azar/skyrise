extends Prop
## Nine cells of seedlings, a little taller on every visit. One never comes up.

@export var seed_number := 1

const FULL_GROWN := 12.0
const LAZY := 6


func _ready() -> void:
	var grown := clampf((Garden.of(self).clock() + float(seed_number % 4)) / FULL_GROWN, 0.08, 1.0)
	var sprouts := Flora.new(seed_number)
	for i: int in 9:
		if i == LAZY:
			continue
		var at := Vector3((i % 3 - 1) * 0.0705 + sprouts.vary(0, 0.006), 0.052, (floori(i / 3.0) - 1) * 0.0705 + sprouts.vary(0, 0.006))
		var tall := lerpf(0.012, 0.1, grown) * sprouts.vary(1.0, 0.25)
		var top := at + Vector3(sprouts.vary(0, 0.008), tall, sprouts.vary(0, 0.008))
		var green := sprouts.shade(Color("6fa04a"))
		sprouts.stem([at, at.lerp(top, 0.5) + Vector3(0.002, 0, 0), top], 0.0016, 0.0012, Color("a9c078"), 4)
		var heading := sprouts.vary(0, 180)
		for pair: int in 1 + int(grown * 2.9):
			for side: float in [0.0, 180.0]:
				var size := lerpf(0.012, 0.034, grown) * (1.0 - 0.15 * pair)
				sprouts.leaf(Flora.aim(top.lerp(at, pair * 0.28), heading + side + pair * 90.0, 28.0), size, size * 0.62, 35.0, green, Color(0, 0, 0, 0), [0.2, 0.9, 1.0, 0.7, 0.1], 10.0, 0.4)
	part(sprouts.mesh(), Vector3.ZERO)
	handle("Look closer", Vector3(0.24, 0.1, 0.24), Vector3(0, 0.06, 0), func(_player: Player) -> void:
		Captions.say(self, "Nine cells, eight seedlings. The ninth is thinking about it."))
