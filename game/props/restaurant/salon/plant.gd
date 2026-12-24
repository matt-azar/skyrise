extends Prop
## A plant of the winter garden in a glazed pot, or in a hanging basket. The plants are
## the greenhouse's.

## The pot's outline, where 1 is its radius.
const POT: Array[Vector2] = [Vector2(0, 0), Vector2(0.62, 0), Vector2(0.7, 0.07), Vector2(0.62, 0.14), Vector2(0.86, 0.55), Vector2(1.0, 1.0), Vector2(0.98, 1.35), Vector2(0.9, 1.52), Vector2(1.06, 1.62), Vector2(1.08, 1.7), Vector2(0.98, 1.7), Vector2(0.88, 1.5)]
const LINES: Dictionary[String, String] = {
	"boston_fern": "This is a Boston fern.", "maidenhair": "This is a maidenhair fern.",
	"bird_of_paradise": "This is a bird of paradise.", "philodendron": "This is a philodendron.",
	"calathea": "This is a calathea.", "lily": "These are white lilies.", "pothos": "This is a pothos.",
}

@export var species := "boston_fern"
@export var seed := 1
@export var size := 1.0
@export_enum("peacock", "cream", "plum", "gilt") var glaze := "peacock"
## Hangs from the origin on three cords this long, instead of standing on it.
@export var drop := 0.0


func prepare() -> void:
	GreenhousePlants.grow(species, seed, size)


func _ready() -> void:
	var paint: String = {"peacock": "#1f6468 r0.18", "cream": "#e8dfc6 r0.2", "plum": "#4b2440 r0.2", "gilt": "#b08a45 r0.34 m0.85"}[glaze]
	var radius := GreenhousePlants.pot_radius(species, size)
	var home := pivot(Vector3(0, -drop, 0))
	var foot := radius * 1.5
	var outline := PackedVector2Array()
	for point: Vector2 in POT:
		outline.append(point * radius)
	var pieces: Array[Array] = [
		[Shapes.lathe(outline, Blocks.material(paint), 26), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(radius * 0.94, foot), Vector2(0, foot + 0.004)]), Blocks.material("#33261d r0.95"), 18), Vector3.ZERO],
	]
	if drop > 0.0:
		for i: int in 3:
			var out := Vector3(sin(i * TAU / 3.0), 0, cos(i * TAU / 3.0)) * radius * 1.04
			pieces.append([Shapes.tube(PackedVector3Array([out + Vector3.UP * radius * 1.66, out * 0.6 + Vector3.UP * (radius * 1.7 + 0.25), Vector3.UP * minf(drop, 0.5), Vector3.UP * drop]), 0.0035, Blocks.material("#b08a45 r0.34 m0.85"), 5), Vector3.ZERO])
	part(Ironwork.join(pieces, "rest_salon_pot %s %.3f %.2f" % [glaze, radius, drop]), Vector3.ZERO, home)
	var plant := part(GreenhousePlants.grow(species, seed, size), Vector3(0, foot, 0), home)
	plant.rotation.y = seed * 2.4
	if drop == 0.0:
		Blocks.add_shape(self, "Pot", Vector3(radius * 1.8, radius * 1.7, radius * 1.8), Vector3(0, radius * 0.85, 0))
	handle("Look at the plant", Vector3(radius * 2.2, radius * 1.7 + 0.24, radius * 2.2), Vector3(0, radius * 0.85 + 0.1, 0), func(_player: Player) -> void:
		Captions.say(self, LINES.get(species, "This is a potted plant."))
		sound("greenhouse_leaves", Vector3.UP * 0.3, -18.0)
		var sway := create_tween().set_trans(Tween.TRANS_SINE)
		sway.tween_property(plant, ^"rotation:x", 0.05, 0.25)
		sway.tween_property(plant, ^"rotation:x", -0.03, 0.4)
		sway.tween_property(plant, ^"rotation:x", 0.0, 0.4), home)
	Blocks.light_from_probes(self)
