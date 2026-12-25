extends Prop
## Six knives on a board.

const LENGTHS: Array[float] = [0.34, 0.3, 0.26, 0.22, 0.18, 0.15]
const PLACES: Array[float] = [-0.25, -0.15, -0.05, 0.05, 0.15, 0.24]


func _ready() -> void:
	for i: int in 6:
		var knife := pivot(Vector3(PLACES[i], 0, 0.03))
		var long := LENGTHS[i]
		var blade := PackedVector2Array([Vector2(-0.018, 0.02), Vector2(0.018, 0.02), Vector2(0.018, -long * 0.35), Vector2(-0.006, -long * 0.62), Vector2(-0.018, -long * 0.62)])
		HotelFood.mesh(knife, HauntedShapes.prism(blade, 0.003, Blocks.material("haunted_silver")))
		HotelFood.soft(knife, Vector3(0.024, 0.11, 0.018), 0.008, Vector3(0, 0.075, 0), "#1c1410 r0.4")
		for k: int in 2:
			HotelFood.ball(knife, Vector3(0.007, 0.007, 0.022), Vector3(0, 0.05 + 0.045 * k, 0), "haunted_brass", 8)
	handle("Look at the knives", Vector3(0.7, 0.5, 0.08), Vector3(0, 0, 0.04), func(_by: Player) -> void: Captions.say(self, "Six knives, sharpened, in order of size."))
