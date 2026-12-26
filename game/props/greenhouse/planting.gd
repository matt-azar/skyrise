extends Prop
## A bed of mixed plants with a stone or iron edge: tall ones behind, low ones in
## front. Each kind is drawn once for the whole bed.
##
## The middle is at the origin and the front faces +Z. The "moon" bed leaves round
## clearings, given by `clearings()`, for flowers that are props of their own.

const IRON := "#3f6b5c r0.45 m0.35"
const STONE := Color("b9b3a2")
const BUDGET := 4050.0 # Triangles for each square meter, edge and all.
const MOST_KINDS := 9
const CLEARING := 0.3
## No walking over even the lowest edge.
const LOWEST_SOLID := 0.42

## Plants as [kind, size, weight]. Those in `tall` stand at the back, or down the
## middle of a bed that can be walked around. `cover` fills the front.
const THEMES: Dictionary[String, Dictionary] = {
	"fernery": {
		"tall": [["tree_fern", 1.0, 1.4], ["birdsnest_fern", 1.3, 0.8]],
		"middle": [["boston_fern", 1.15, 1.0], ["birdsnest_fern", 1.1, 0.7], ["foxglove", 1.0, 0.5]],
		"low": [["ghost_fern", 0.9, 0.9], ["hosta", 0.9, 0.7]],
		"cover": [["maidenhair", 0.75, 0.6], ["liverwort", 1.2, 0.5], ["moss", 1.4, 0.7]],
		"title": "Fernery", "ground": "2c2119", "second": "53702c", "stone": "6f7365", "tufts": 75, "tuft": "5f8a3c", "stones": 1.6},
	"tropics": {
		"tall": [["banana", 1.25, 1.0], ["bird_of_paradise", 1.15, 1.0]],
		"middle": [["monstera", 0.9, 1.0], ["croton", 1.0, 0.9], ["philodendron", 1.1, 0.8]],
		"low": [["calathea", 0.8, 1.0], ["bromeliad", 0.95, 1.0], ["anthurium", 0.8, 0.7]],
		"cover": [["bromeliad", 0.7, 1.0], ["calathea", 0.6, 0.6]],
		"title": "Tropics", "ground": "2a1f18", "second": "3c3420", "stone": "78705f", "tufts": 40, "tuft": "4a7038", "stones": 0.8},
	"desert": {
		"tall": [["column_cactus", 1.6, 1.0], ["euphorbia", 1.45, 0.9]],
		"middle": [["agave", 1.25, 1.0], ["prickly_pear", 1.25, 0.8], ["barrel_cactus", 1.3, 0.9]],
		"low": [["aloe", 1.0, 1.0], ["barrel_cactus", 0.8, 0.8]],
		"cover": [["echeveria", 1.0, 1.0], ["living_stones", 1.5, 0.7]],
		"title": "Dry bed", "ground": "b08e62", "second": "9a7650", "stone": "a07a58", "tufts": 16, "tuft": "b8a468", "stones": 2.6},
	"alpine": {
		"tall": [["iris", 0.95, 0.7], ["grass", 1.35, 1.0]],
		"middle": [["grass", 0.9, 1.0], ["dusty_miller", 0.8, 0.9]],
		"low": [["gentian", 1.7, 1.0], ["saxifrage", 1.7, 1.0], ["echeveria", 0.9, 0.5]],
		"cover": [["saxifrage", 1.3, 1.0], ["gentian", 1.3, 1.0], ["moss", 1.0, 0.5]],
		"title": "Alpines", "ground": "77756c", "second": "5f6a48", "stone": "8d9090", "tufts": 60, "tuft": "7a8f52", "stones": 3.0},
	"moon": {
		"tall": [["ghost_fern", 1.45, 1.0], ["grass", 1.6, 0.8]],
		"middle": [["ghost_fern", 1.1, 1.0], ["dusty_miller", 1.25, 1.0]],
		"low": [["lambs_ear", 1.2, 1.0], ["dusty_miller", 0.95, 1.0]],
		"cover": [["lambs_ear", 0.95, 1.0], ["echeveria", 0.85, 0.5], ["saxifrage", 1.2, 0.7]],
		"title": "Moon garden", "ground": "33353a", "second": "50565c", "stone": "b9bfc4", "tufts": 45, "tuft": "aebbb6", "stones": 2.0},
}

## Grass by moonlight.
const SILVER := Color(1.55, 1.38, 2.3)

static var _iron_hoops: Dictionary[String, ArrayMesh] = {}

## Length along the front and depth, in meters, as [x, z].
@export var size: Array = [4.0, 1.5]
@export_enum("fernery", "tropics", "desert", "alpine", "moon") var theme := "fernery"
@export var seed := 1
## How high the edge is. Under 0.2 the bed looks set into the floor.
@export var edge := 0.38
@export_enum("stone", "iron") var edging := "stone"
## True for a bed against a wall. False puts the tall plants down the middle.
@export var backed := true
## From 0 to 1: how much of the ground is planted.
@export var fullness := 1.0

## How the bed is planted: kind to a list of Transform3D. For tests.
var planted: Dictionary[String, Array] = {}

var _random := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
var _wide: Vector2
var _inside: Vector2
var _look: Dictionary


func _ready() -> void:
	if _look.is_empty():
		prepare()
		await FloorManager.breathe(self)
	var solid := maxf(edge, LOWEST_SOLID)
	Blocks.add_shape(self, "Bed", Vector3(_wide.x, solid, _wide.y), Vector3(0, solid / 2.0, 0))
	if theme != "moon": # There the flowers in the clearings are what to use.
		_put_up_plaque(solid)


## Plants the bed. See FloorManager._read.
func prepare() -> void:
	_look = THEMES.get(theme, THEMES.fernery)
	_wide = Vector2(float(size[0]), float(size[1]))
	_inside = _wide - Vector2.ONE * (0.3 if edging == "stone" else 0.08)
	_random.seed = hash(theme) + seed * 101
	_noise.seed = seed
	_noise.frequency = 1.0
	_plan(BUDGET * _wide.x * _wide.y - _lay_ground())
	if backed:
		_clear_wall()
	for kind: String in planted:
		_draw(kind, planted[kind])


func _put_up_plaque(solid: float) -> void:
	var tall := minf(0.075, edge * 0.7)
	var at := Vector3(_wide.x * 0.5 - 0.35, edge * 0.5 if edging == "iron" else (edge - 0.065) * 0.55, _wide.y / 2.0 + (0.001 if edging == "iron" else -0.001))
	rounded(Vector3(tall * 3.6, tall, 0.012), 0.004, at, "#1f3d30 r0.5")
	words(String(_look.title), tall * 0.44, at + Vector3(0, 0, 0.0065), Color("ece6d2"), "serif").visibility_range_end = 5.0
	var touch := GreenhouseThirst.new("bed", String(_look.title) + ": read label", func(_player: Player) -> void: Captions.say(self, contents()))
	add_child(touch)
	touch.enough = 6
	Blocks.add_shape(touch, "Shape", Vector3(_wide.x + 0.03, 0.22, _wide.y + 0.03), Vector3(0, solid + 0.05, 0))


## What the label says: "Fernery. Hosta, bird's-nest fern and soft tree fern."
func contents() -> String:
	var names := PackedStringArray()
	for kind: String in planted:
		names.append(GreenhousePlantLabels.title(kind).to_lower())
	if names.is_empty():
		return "%s. Vacant." % _look.title
	var last := names[-1]
	names.remove_at(names.size() - 1)
	var list := last if names.is_empty() else ", ".join(names) + " and " + last
	return "%s.\n%s." % [_look.title, list[0].to_upper() + list.substr(1)]


## The middles of the round clearings in a moon bed, on the soil.
func clearings() -> Array[Vector3]:
	var found: Array[Vector3] = []
	if theme != "moon":
		return found
	var space := _wide - Vector2.ONE * 0.3
	var count := maxi(floori(space.x / 0.95), 1)
	for i: int in count:
		var at := Vector2((i + 0.5) / count * space.x - space.x / 2.0, space.y * (0.06 if i % 2 == 0 else 0.2) if backed else 0.0)
		found.append(Vector3(at.x, height(at), at.y))
	return found


## How high the soil is at a place in the bed.
func height(at: Vector2) -> float:
	var rim := minf(_inside.x / 2.0 - absf(at.x), _inside.y / 2.0 - absf(at.y))
	var up := smoothstep(0.0, 0.35, rim) * (0.05 + 0.13 * _back(at) + 0.05 * _noise.get_noise_2dv(at * 1.7) + 0.02 * _noise.get_noise_2dv(at * 6.0))
	return maxf(edge - 0.045, 0.012) + up


## 0 at the front edge to 1 at the back, or in the middle if it is not backed.
func _back(at: Vector2) -> float:
	var part := 0.5 - at.y / _inside.y if backed else 1.0 - absf(at.y) * 2.0 / _inside.y
	return clampf(part, 0.0, 1.0)


func _plan(left: float) -> void:
	var taken := _open()
	var area := _inside.x * _inside.y
	left *= fullness
	# How far back each layer stands, its share of the triangles and how closely
	# its plants may grow into each other.
	for layer: Array in [["tall", 0.62, 1.0, 0.34, 0.27], ["middle", 0.34, 0.8, 0.42, 0.25], ["low", 0.1, 0.55, 0.6, 0.27], ["cover", 0.03, 1.0, 1.0, 0.29]]:
		var choices: Array = _look[layer[0]]
		var budget: float = left * layer[3]
		for attempt: int in 60 + int(area * 90.0):
			var at := Vector2(_random.randf_range(-0.5, 0.5) * _inside.x, _random.randf_range(-0.5, 0.5) * _inside.y)
			var back := _back(at)
			if back < layer[1] or back > layer[2]:
				continue
			var choice := _choose(choices, at)
			var kind: String = choice[0]
			var grown := float(choice[1]) * _random.randf_range(0.86, 1.12)
			var mesh := GreenhousePlants.grow(kind, _which(kind), 1.0, true)
			var bounds := mesh.get_aabb()
			var radius := (bounds.size.x + bounds.size.z) / 2.0 * grown * float(layer[4])
			# Trees may lean out over the edge, but their stems stay inside.
			var margin := minf(radius * (0.45 if bounds.size.y > 1.0 else 0.75), minf(_inside.x, _inside.y) * 0.36)
			if absf(at.x) > _inside.x / 2.0 - margin or absf(at.y) > _inside.y / 2.0 - margin:
				continue
			if not _is_free(at, radius, taken):
				continue
			var cost := mesh.surface_get_array_index_len(0) / 3.0
			if cost > left or (cost > budget and not planted.is_empty()):
				continue
			if not planted.has(kind):
				if planted.size() >= MOST_KINDS:
					continue
				planted[kind] = []
			budget -= cost
			left -= cost
			taken.append(Vector3(at.x, at.y, radius))
			var lean := Basis(Vector3(_random.randf_range(-1, 1), 0, _random.randf_range(-1, 1)).normalized(), _random.randf_range(0.0, 0.07))
			planted[kind].append(Transform3D(lean * Basis(Vector3.UP, _random.randf() * TAU) * Basis.from_scale(Vector3.ONE * grown), Vector3(at.x, height(at) - 0.008, at.y)))


## Moves plants that would grow through the wall behind the bed toward the front.
## Their stems stay at least 0.3 m from the front edge.
func _clear_wall() -> void:
	for kind: String in planted:
		var bounds := GreenhousePlants.grow(kind, _which(kind), 1.0, true).get_aabb()
		var places: Array = planted[kind]
		for i: int in places.size():
			var place: Transform3D = places[i]
			var reach := (bounds.size.x + bounds.size.z) / 4.0 * place.basis.get_scale().x
			var z := minf(reach - _wide.y / 2.0, _wide.y / 2.0 - 0.3)
			if z > place.origin.z:
				places[i] = Transform3D(place.basis, Vector3(place.origin.x, height(Vector2(place.origin.x, z)) - 0.008, z))


## What nothing may grow into: x, z and radius.
func _open() -> Array[Vector3]:
	var found: Array[Vector3] = []
	for open: Vector3 in clearings():
		found.append(Vector3(open.x, open.z, CLEARING))
	return found


## Picks a plant for a place. Neighbors tend to be the same, so kinds grow in drifts.
func _choose(choices: Array, at: Vector2) -> Array:
	var best: Array = choices[0]
	var most := -INF
	for i: int in choices.size():
		var liking := float(choices[i][2]) * (1.0 + 1.6 * _noise.get_noise_3d(at.x * 0.8, at.y * 0.8, i * 37.0) + _random.randf() * 0.7)
		if liking > most:
			most = liking
			best = choices[i]
	return best


func _which(kind: String) -> int:
	return seed + hash(kind) % 7


func _is_free(at: Vector2, radius: float, taken: Array[Vector3]) -> bool:
	for other: Vector3 in taken:
		if at.distance_to(Vector2(other.x, other.y)) < radius + other.z:
			return false
	return true


func _draw(kind: String, places: Array) -> void:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = GreenhousePlants.grow(kind, _which(kind), 1.0, true)
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
		var tint := _random.randf_range(0.9, 1.05)
		var shade := Color(tint * _random.randf_range(0.96, 1.04), tint, tint * _random.randf_range(0.92, 1.04))
		many.set_instance_color(i, shade * SILVER if theme == "moon" and kind == "grass" else shade)
	var node := MultiMeshInstance3D.new()
	node.name = kind.to_pascal_case()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)


## Soil, stones and a stone edge, all in one mesh. Returns how many triangles
## that and an iron edge take.
func _lay_ground() -> float:
	var b := GreenhouseFoliage.new(seed)
	var soil := Color(_look.ground as String)
	var second := Color(_look.second as String)
	var loose := theme == "desert" or theme == "alpine"
	b.pattern(GreenhouseFoliage.ROUGH, 60 if theme == "alpine" else 230 if theme == "desert" else 150)
	b.ground(_inside + Vector2.ONE * 0.02, 0.15, height, func(at: Vector2) -> Color:
		var patch := smoothstep(-0.15, 0.3, _noise.get_noise_2dv(at * 1.9 + Vector2(9, 4)) + (0.1 if theme == "fernery" else -0.05))
		return soil.lerp(second, patch))
	var stone := Color(_look.stone as String)
	var open := _open()
	b.pattern(GreenhouseFoliage.WEATHERED, 16)
	var area := _inside.x * _inside.y
	for i: int in int(area * float(_look.stones)) + 1: # Boulders, partly buried.
		var large := _random.randf_range(0.05, 0.13) * (1.0 if loose else 0.8)
		var at := Vector2(_random.randf_range(-0.5, 0.5) * (_inside.x - large * 2.4), _random.randf_range(-0.5, 0.5) * (_inside.y - large * 2.4))
		if theme != "moon" or _is_free(at, large, open):
			_rock(b, Vector3(at.x, height(at) + large * 0.12, at.y), large, stone)
	for i: int in int(area * (10.0 if loose else 5.0)): # Pebbles.
		var at := Vector2(_random.randf_range(-0.48, 0.48) * _inside.x, _random.randf_range(-0.48, 0.48) * _inside.y)
		var large := _random.randf_range(0.008, 0.022)
		b.blob(Vector3(at.x, height(at), at.y), Vector3(large, large * 0.6, large * _random.randf_range(0.7, 1.2)), b.shade(stone, 0.25), 2, 5)
	b.pattern()
	var tuft := Color(_look.tuft as String)
	for i: int in int(area * float(_look.tufts) * fullness): # Seedlings and blades of grass.
		var at := Vector2(_random.randf_range(-0.49, 0.49) * _inside.x, _random.randf_range(-0.49, 0.49) * _inside.y)
		var foot := Vector3(at.x, height(at) - 0.002, at.y)
		var color := b.shade(tuft, 0.2)
		for blade: int in 4:
			b.ribbon(Flora.aim(foot, _random.randf() * 360.0, _random.randf_range(25, 80)), _random.randf_range(0.03, 0.075), 0.011, 0, color, 1)
	if edging == "stone":
		_edge_stones(b)
	part(b.finish(0.14), Vector3.ZERO).name = "Ground"
	var used := float(b.triangles())
	if edging == "iron":
		var rail := _iron()
		part(rail, Vector3.ZERO).name = "Edge"
		used += rail.surface_get_array_index_len(0) / 3.0
	return used


## A lump with a few flat faces.
func _rock(b: GreenhouseFoliage, at: Vector3, large: float, color: Color) -> void:
	var facing := Basis.from_euler(Vector3(_random.randf_range(-0.3, 0.3), _random.randf() * TAU, _random.randf_range(-0.3, 0.3)))
	var shape := Vector3(1.0, _random.randf_range(0.55, 0.8), _random.randf_range(0.7, 0.95)) * large * 2.0
	b.block(Transform3D(facing, at), shape, large * 0.42, b.shade(color, 0.12))
	b.block(Transform3D(facing * Basis.from_euler(Vector3(0.25, 0.7, 0.2)), at), shape * 0.86, large * 0.36, b.shade(color, 0.12))


## A course of blocks under a coping that stands out a little.
func _edge_stones(b: GreenhouseFoliage) -> void:
	const THICK := 0.16
	var half := _wide / 2.0
	var cope := minf(0.065, edge * 0.6)
	b.pattern(GreenhouseFoliage.WEATHERED, 9)
	for side: int in 4:
		var along := side % 2 == 0
		var length := (_wide.x if along else _wide.y - THICK * 2.0)
		var turn := Basis(Vector3.UP, side * PI / 2.0)
		var out := (half.y if along else half.x) - THICK / 2.0
		for course: int in 2 if edge > 0.16 else 1:
			var tall := cope if course == 0 else edge - cope
			var middle := edge - cope / 2.0 if course == 0 else (edge - cope) / 2.0
			var count := maxi(roundi(length / (0.62 if course == 0 else 0.48)), 1)
			var cuts: Array[float] = [0.0]
			for i: int in count - 1:
				cuts.append((i + 1.0 + _random.randf_range(-0.16, 0.16)) / count)
			cuts.append(1.0)
			for i: int in count:
				var from := (cuts[i] - 0.5) * length
				var to := (cuts[i + 1] - 0.5) * length
				var deep := THICK if course == 0 else THICK - 0.03
				b.block(Transform3D(turn, turn * Vector3((from + to) / 2.0, middle, out - (0.0 if course == 0 else 0.005))),
						Vector3(to - from - 0.003, tall - 0.002, deep), 0.006, b.shade(STONE, 0.09) if course == 0 else b.shade(STONE.darkened(0.12), 0.1))


## A cast iron curb with a row of hoops on it.
func _iron() -> ArrayMesh:
	var key := "%s %.2f" % [_wide, edge]
	if _iron_hoops.has(key):
		return _iron_hoops[key]
	var b := GreenhouseFoliage.new(1)
	for side: int in 4:
		var along := side % 2 == 0
		var length := _wide.x if along else _wide.y
		var out := (_wide.y if along else _wide.x) / 2.0 - 0.02
		var turn := Transform3D(Basis(Vector3.UP, side * PI / 2.0), Vector3.ZERO)
		b.block(turn * Transform3D(Basis.IDENTITY, Vector3(0, edge / 2.0, out)), Vector3(length, edge, 0.03), 0.004, Color.WHITE)
		b.block(turn * Transform3D(Basis.IDENTITY, Vector3(0, edge, out)), Vector3(length + 0.004, 0.022, 0.046), 0.005, Color.WHITE)
		var count := maxi(roundi(length / 0.2), 2)
		var step := (length - 0.02) / count
		for i: int in count:
			var middle := (i + 0.5) * step - length / 2.0 + 0.01
			var hoop: Array[Vector3] = []
			for bend: int in 7:
				var angle := PI * bend / 6.0
				hoop.append(turn * Vector3(middle + cos(angle) * step * 0.62, edge + sin(angle) * 0.13, out + (0.004 if i % 2 == 0 else -0.004)))
			b.stem(hoop, 0.0055, 0.0055, Color.WHITE, 3)
		var post := turn * Vector3(length / 2.0 - 0.02, 0, out)
		b.block(Transform3D(Basis.IDENTITY, post + Vector3.UP * (edge + 0.16) / 2.0), Vector3(0.034, edge + 0.16, 0.034), 0.005, Color.WHITE)
		b.blob(post + Vector3.UP * (edge + 0.182), Vector3.ONE * 0.024, Color.WHITE, 5, 8)
	var made := b.finish()
	made.surface_set_material(0, Blocks.material(IRON))
	_iron_hoops[key] = made
	return made
