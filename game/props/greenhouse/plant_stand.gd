extends Prop
## Nine pots on a stepped iron stand. The stand comes from data. The pots draw as
## one mesh, but each has its own label and can be watered.

const PLANTS: Array[String] = [
	"calathea", "maidenhair", "anthurium", "begonia", "boston_fern", "bromeliad", "moth_orchid", "saxifrage", "slipper_orchid",
	"echeveria", "dusty_miller", "gentian", "aloe", "lambs_ear", "philodendron", "croton", "ghost_fern", "iris",
]
## Heights and places of the three shelves, front to back.
const SHELVES: Array[Vector2] = [Vector2(0.262, 0.27), Vector2(0.532, 0.0), Vector2(0.802, -0.27)]
const LOW: Array[String] = ["echeveria", "saxifrage", "gentian", "lambs_ear", "maidenhair", "dusty_miller", "bromeliad"]

static var _made: Dictionary[int, ArrayMesh] = {}

@export var seed := 1


func _ready() -> void:
	var which := posmod(seed, 3)
	var random := RandomNumberGenerator.new()
	random.seed = which * 57 + 11
	var tall := PLANTS.filter(func(kind: String) -> bool: return not kind in LOW)
	var low := LOW.duplicate()
	var b := GreenhouseFoliage.new(which)
	for i: int in 9:
		var shelf := SHELVES[floori(i / 3.0)]
		var from: Array = low if i < 3 else tall
		var kind: String = from.pop_at(random.randi() % from.size())
		var size := random.randf_range(0.68, 0.78)
		var radius := clampf(GreenhousePlants.pot_radius(kind, size), 0.07, 0.1)
		var at := Vector3((i % 3 - 1) * 0.36 + random.randf_range(-0.025, 0.025), shelf.x, shelf.y)
		if not _made.has(which):
			b.graft(GreenhousePottedPlant.pot_mesh("terracotta", radius, i, true), Transform3D(Basis(Vector3.UP, random.randf_range(-0.3, 0.3)), at))
			b.graft(GreenhousePlants.grow(kind, i, 1.0, true), Transform3D(Basis(Vector3.UP, i * 2.4).scaled(Vector3.ONE * size), at + Vector3.UP * radius * 1.5))
		var number := which * 9 + i
		var touch := GreenhouseThirst.new(GreenhousePlantLabels.short(kind), GreenhousePlantLabels.title(kind) + ": read label",
				func(_player: Player) -> void: Captions.say(self, GreenhousePlantLabels.text(kind, number)))
		add_child(touch)
		Blocks.add_shape(touch, "Shape", Vector3(0.25, 0.26, 0.24), at + Vector3.UP * 0.135)
		await FloorManager.breathe(self)
	if not _made.has(which):
		_made[which] = b.finish(0.3, true)
	part(_made[which], Vector3.ZERO)
