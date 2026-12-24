class_name GreenhousePottedPlant
extends Prop
## One plant in a pot, for the floor or a table. It has a label to read, and can
## be watered with the can. See GreenhousePlants for the kinds.

const POTS: Array[String] = ["terracotta", "glazed", "brass", "none"]
const GLAZES: Array[String] = ["#7fa08c r0.12", "#27457e r0.12", "#e2d8bd r0.15", "#6a2420 r0.12"]
const BRASS := "#b8924a r0.3 m0.9"
const TERRACOTTA := Color("a9583a")
const SOIL := Color("33261d")

static var _pots: Dictionary[String, ArrayMesh] = {}

@export var kind := "boston_fern"
## 0 picks one by where the plant stands.
@export var seed := 0
@export_enum("terracotta", "glazed", "brass", "none") var pot := "terracotta"
## 1 is a grown plant for the floor. 0.5 suits most tables.
@export var size := 1.0

var _number := 1
var _plant: Node3D
var _touch: GreenhouseThirst
var _perk: Tween


func _ready() -> void:
	if not GreenhousePlants.KINDS.has(kind):
		push_error("There is no greenhouse plant called " + kind)
		kind = "boston_fern"
	_number = seed if seed != 0 else absi(hash(global_position.snappedf(0.1))) % 9973 + 1
	var mesh := GreenhousePlants.grow(kind, _number, size)
	var bounds := mesh.get_aabb()
	var radius := GreenhousePlants.pot_radius(kind, size)
	var soil := 0.0
	if pot != "none":
		soil = _stand_in_pot(radius)
	_plant = pivot(Vector3(0, soil, 0))
	_plant.rotation.y = fmod(_number * 2.39996, TAU)
	part(mesh, Vector3.ZERO, _plant)
	var top := soil + clampf(bounds.end.y, 0.05, 0.55)
	var wide := maxf(radius * 2.3, minf(minf(bounds.size.x, bounds.size.z) * 0.6, 0.5))
	var name_here := GreenhousePlantLabels.title(kind)
	_touch = GreenhouseThirst.new(GreenhousePlantLabels.short(kind), name_here + ": read label",
			func(_player: Player) -> void: Captions.say(self, GreenhousePlantLabels.text(kind, _number)))
	_touch.watered.connect(_perk_up)
	add_child(_touch)
	Blocks.add_shape(_touch, "Shape", Vector3(wide, top + 0.02, wide), Vector3(0, top / 2.0 + 0.01, 0))


## Pot, soil and label. Returns how high the soil is.
func _stand_in_pot(radius: float) -> float:
	part(pot_mesh(pot, radius, _number), Vector3.ZERO)
	Blocks.add_shape(self, "Pot", Vector3(radius * 1.75, radius * 1.65, radius * 1.75), Vector3(0, radius * 0.825, 0))
	var card := words(GreenhousePlantLabels.title(kind), 0.0085, Vector3.ZERO, Color("ece6d2"), "serif")
	card.transform = _card(radius) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0014))
	card.pixel_size *= minf(1.0, 15.0 / card.text.length())
	card.visibility_range_end = 2.6
	return radius * 1.5


## Where the label stands in the soil.
static func _card(radius: float) -> Transform3D:
	return Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, radius * 1.62 + 0.022, radius * 0.74))


static func pot_mesh(style: String, radius: float, number: int, lite := false) -> ArrayMesh:
	var glaze := number % GLAZES.size() if style == "glazed" else number % 2
	var key := "%s %.3f %d %s" % [style, radius, glaze, lite]
	if _pots.has(key):
		return _pots[key]
	var outline: Array[Vector2] = []
	match style:
		"glazed":
			outline = [Vector2(0, 0), Vector2(0.6, 0), Vector2(0.64, 0.05), Vector2(0.62, 0.09), Vector2(0.8, 0.32), Vector2(0.95, 0.68), Vector2(1.0, 1.0),
					Vector2(0.98, 1.28), Vector2(0.92, 1.45), Vector2(0.94, 1.5), Vector2(1.04, 1.56), Vector2(1.05, 1.62), Vector2(1.0, 1.65), Vector2(0.92, 1.62), Vector2(0.9, 1.44)]
		"brass":
			outline = [Vector2(0, 0), Vector2(0.72, 0), Vector2(0.74, 0.05), Vector2(0.62, 0.11), Vector2(0.66, 0.17), Vector2(0.88, 0.36), Vector2(0.98, 0.7), Vector2(1.0, 1.1),
					Vector2(1.0, 1.42), Vector2(1.07, 1.46), Vector2(1.09, 1.53), Vector2(1.07, 1.6), Vector2(0.97, 1.6), Vector2(0.95, 1.44)]
		_:
			outline = [Vector2(0.69, 0.04), Vector2(0.92, 1.22), Vector2(1.03, 1.23), Vector2(1.07, 1.27),
					Vector2(1.09, 1.6), Vector2(1.05, 1.65), Vector2(0.98, 1.63), Vector2(0.95, 1.44)]
	var points := PackedVector2Array()
	for point: Vector2 in outline:
		points.append(point * radius)
	var b := GreenhouseFoliage.new(number)
	b.lite = lite
	if style == "terracotta":
		b.pattern(GreenhouseFoliage.WEATHERED, 14.0)
		# The saucer is a dish of its own.
		var saucer := PackedVector2Array([Vector2(0, 0), Vector2(0.94, 0), Vector2(1.02, 0.17), Vector2(0.96, 0.17), Vector2(0.9, 0.05), Vector2(0, 0.045)])
		b.take(Shapes.lathe(saucer, null, 14 if lite else 22), Transform3D(Basis.from_scale(Vector3.ONE * radius), Vector3.ZERO), TERRACOTTA.darkened(0.12))
		b.take(Shapes.lathe(points, null, 16 if lite else 26), Transform3D.IDENTITY, TERRACOTTA.lightened(0.06 * glaze))
	# Soil with some grit in it, and the label.
	b.pattern(GreenhouseFoliage.ROUGH, 170)
	b.take(Shapes.lathe(PackedVector2Array([Vector2(radius * 0.96, radius * 1.45), Vector2(radius * 0.6, radius * 1.5), Vector2(0, radius * 1.52)]), null, 10 if lite else 18), Transform3D.IDENTITY, SOIL)
	for i: int in 9:
		var way := Vector3(radius * b.vary(0.6, 0.28), radius * 1.49, 0).rotated(Vector3.UP, i * 2.4)
		b.blob(way, Vector3(b.vary(0.007, 0.003), 0.004, b.vary(0.006, 0.002)), b.shade(Color("8a7a68"), 0.3), 2, 5)
	b.pattern()
	var card := _card(radius)
	b.block(card, Vector3(0.068, 0.034, 0.002), 0.0008, Color("1f3d30"))
	b.block(card * Transform3D(Basis.IDENTITY, Vector3(0, -0.028, -0.002)), Vector3(0.007, 0.05, 0.002), 0.0008, Color("8b9088"))
	var made := b.finish(0.18)
	if style != "terracotta":
		var body := Shapes.lathe(points, Blocks.material(GLAZES[glaze] if style == "glazed" else BRASS), 30)
		_add(made, body)
		if style == "brass":
			_add(made, _rings(radius))
	_pots[key] = made
	return made


## A ring to carry it by on either side.
static func _rings(radius: float) -> ArrayMesh:
	var b := GreenhouseFoliage.new(1)
	for side: float in [-1.0, 1.0]:
		var ring := PackedVector3Array()
		for i: int in 13:
			ring.append(Vector3(side * radius * 1.04, radius * (1.0 + 0.2 * cos(TAU * i / 12.0)), radius * 0.2 * sin(TAU * i / 12.0)))
		b.take(Shapes.tube(ring, radius * 0.028, null, 6), Transform3D.IDENTITY, Color.WHITE)
		b.take(Shapes.sphere(Vector3.ONE * radius * 0.13, null, 10), Transform3D(Basis.IDENTITY, Vector3(side * radius * 1.01, radius * 1.2, 0)), Color.WHITE)
	var made := b.finish()
	made.surface_set_material(0, Blocks.material(BRASS))
	return made


static func _add(to: ArrayMesh, from: ArrayMesh) -> void:
	to.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, from.surface_get_arrays(0))
	to.surface_set_material(to.get_surface_count() - 1, from.surface_get_material(0))


func _perk_up() -> void:
	if _perk != null:
		_perk.kill()
	var taller := 1.0 + 0.025 * _touch.waterings
	_perk = create_tween().set_trans(Tween.TRANS_SINE)
	_perk.tween_property(_plant, ^"scale", Vector3(1.02, 0.965, 1.02) * _plant.scale.y, 0.25)
	_perk.tween_property(_plant, ^"scale", Vector3(0.995, 1.03, 0.995) * taller, 0.7)
	_perk.tween_property(_plant, ^"scale", Vector3.ONE * taller, 0.6)
