extends Prop
## Six knives on a board. When nobody is looking they arrange themselves.

const LENGTHS: Array[float] = [0.34, 0.3, 0.26, 0.22, 0.18, 0.15]
## Where each knife's middle goes and how it turns, in degrees from hanging.
const NEAT := 0
const SHAPES: Array[Array] = [
	[[-0.25, 0.0, 0], [-0.15, 0.0, 0], [-0.05, 0.0, 0], [0.05, 0.0, 0], [0.15, 0.0, 0], [0.24, 0.0, 0]],
	[[-0.25, 0.0, 0], [-0.15, 0.0, 180], [-0.05, 0.0, 0], [0.05, 0.0, 180], [0.15, 0.0, 0], [0.24, 0.0, 180]], # Heads and tails.
	[[0.0, 0.11, 180], [0.13, 0.04, 120], [0.12, -0.09, 60], [0.0, -0.13, 0], [-0.13, -0.08, -60], [-0.12, 0.05, -120]], # A sun.
	[[-0.15, 0.13, 0], [0.13, 0.12, 0], [-0.17, -0.07, 40], [-0.06, -0.14, 70], [0.07, -0.14, 110], [0.17, -0.08, 140]], # A smile.
	[[-0.16, 0.12, 90], [-0.16, 0.04, 90], [-0.18, -0.04, 90], [-0.2, -0.11, 90], [0.14, 0.1, 90], [0.14, 0.02, 90]], # All pointing one way.
]
const SAYS: Array[String] = ["Largest to smallest. For now.", "Heads and tails, like sardines.", "A sun, or an eye.", "They are smiling at you.", "All of them point at the pantry."]

var shape := NEAT

var _knives: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	for i: int in 6:
		var knife := pivot(Vector3(0, 0, 0.03))
		var long := LENGTHS[i]
		var blade := PackedVector2Array([Vector2(-0.018, 0.02), Vector2(0.018, 0.02), Vector2(0.018, -long * 0.35), Vector2(-0.006, -long * 0.62), Vector2(-0.018, -long * 0.62)])
		HotelFood.mesh(knife, HauntedShapes.prism(blade, 0.003, Blocks.material("haunted_silver")))
		HotelFood.soft(knife, Vector3(0.024, 0.11, 0.018), 0.008, Vector3(0, 0.075, 0), "#1c1410 r0.4")
		for k: int in 2:
			HotelFood.ball(knife, Vector3(0.007, 0.007, 0.022), Vector3(0, 0.05 + 0.045 * k, 0), "haunted_brass", 8)
		_knives.append(knife)
	_handle = handle("", Vector3(0.7, 0.5, 0.08), Vector3(0, 0, 0.04), func(_by: Player) -> void:
		if shape == NEAT:
			Captions.say(self, SAYS[0])
			return
		sound("hotel_silver", Vector3.ZERO, -8.0, 0.8)
		arrange(NEAT, 0.5))
	arrange(NEAT)
	HauntedHouse.behind_back(self, 14.0, Vector3(0, 0, 0.05), func() -> void:
		if shape == NEAT and not HauntedHouse.of(self).is_at_peace() and randf() < 0.6:
			arrange(randi_range(1, SHAPES.size() - 1)))


func arrange(to: int, seconds := 0.0) -> void:
	shape = to
	_handle.prompt = "Knives, in order" if to == NEAT else "Straighten the knives"
	for i: int in 6:
		var spot: Array = SHAPES[to][i]
		var at := Vector3(spot[0], float(spot[1]), 0.03)
		if seconds > 0.0:
			var move := create_tween().set_parallel()
			move.tween_property(_knives[i], ^"position", at, seconds).set_trans(Tween.TRANS_SINE)
			move.tween_property(_knives[i], ^"rotation:z", deg_to_rad(spot[2]), seconds)
		else:
			_knives[i].position = at
			_knives[i].rotation.z = deg_to_rad(spot[2])


func capture() -> Variant:
	return shape


func restore(state: Variant) -> void:
	arrange(int(state))
