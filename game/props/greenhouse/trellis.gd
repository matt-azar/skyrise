extends Prop
## Jasmine on an iron trellis, 2 m wide, in a trough. The iron and the trough
## come from data.

const SMELLS: Array[String] = [
	"It smells of tea, and of somebody just gone.",
	"Sweeter on this side.",
	"It smells the way evenings used to.",
	"Jasmine. And a little coal smoke.",
]
const FOOT := 0.3
const HALF := 0.9
const TOP := 2.05

static var _climbers: Dictionary[int, ArrayMesh] = {}

@export var seed := 1

var _said := 0


## Grows what all copies share. See FloorManager._read.
func prepare() -> void:
	var which := posmod(seed, 3)
	if not _climbers.has(which):
		_climbers[which] = _climb(which)


func _ready() -> void:
	prepare()
	part(_climbers[posmod(seed, 3)], Vector3.ZERO)
	_said = seed
	var touch := GreenhouseThirst.new("jasmine", "Smell the jasmine", func(_player: Player) -> void:
		Captions.say(self, SMELLS[posmod(_said, SMELLS.size())])
		_said += 1)
	add_child(touch)
	Blocks.add_shape(touch, "Shape", Vector3(2.0, 1.75, 0.3), Vector3(0, 1.2, 0.02))


static func _climb(which: int) -> ArrayMesh:
	var b := GreenhouseFoliage.new(60 + which)
	b.lite = true
	b.pattern(GreenhouseFoliage.ROUGH, 150)
	b.ground(Vector2(1.92, 0.24), 0.12, func(at: Vector2) -> float: return FOOT + 0.012 * sin(at.x * 9.0), func(_at: Vector2) -> Color: return Color("2a1f18"))
	b.drift = 0.2
	for i: int in 9:
		var x := lerpf(-HALF, HALF, i / 8.0)
		var path: Array[Vector3] = [Vector3(x * 0.9, FOOT, 0.02)]
		var way := 1.0 if (i + which) % 2 == 0 else -1.0
		var top := TOP - b.random.randf() * (0.5 if i % 3 == 1 else 0.12)
		for step: int in 6:
			path.append(Vector3(clampf(x + way * sin((step + 1) * 0.9 + i) * 0.16, -HALF - 0.06, HALF + 0.06), lerpf(FOOT, top, (step + 1) / 6.0), 0.0))
		GreenhousePlants.twine(b, path, 1, 0.045, 0.06, 0.42, 0.125)
	for i: int in 2: # Along the top rail, where it is thickest.
		GreenhousePlants.twine(b, [Vector3(-HALF - 0.05, TOP - 0.03, 0), Vector3(0, TOP + 0.03, 0), Vector3(HALF + 0.05, TOP - 0.03, 0)], 1, 0.06, 0.05, 0.55, 0.11)
	b.pattern(GreenhouseFoliage.PLAIN)
	for i: int in 26: # Fallen flowers.
		b.floret(Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(b.vary(0, 0.92), FOOT + 0.016, b.vary(0, 0.1))), 0.014, b.shade(Color("eee6d0"), 0.1), 5)
	return b.finish(0.4, true)
