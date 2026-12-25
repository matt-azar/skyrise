class_name LabLifeDish
extends Held
## Specimen 9's dish, an enamel bowl. It is carried from the bench to the hatch, and
## `foods` and `heat` are what is in it.

const WIDE := 0.095
const TALL := 0.055

var foods: Array[String] = []
var heat := 20.0

var _heap: Node3D
var _steam: GPUParticles3D


func _init(new_foods: Array = [], new_heat := 20.0) -> void:
	super(&"dish", "Dish", Vector3(0.2, 0.09, 0.2))
	pose = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.32, -0.52))
	for id: String in new_foods:
		foods.append(id)
	heat = new_heat
	var shell := MeshInstance3D.new()
	shell.mesh = _bowl()
	add_child(shell)
	_heap = Node3D.new()
	add_child(_heap)
	describe_food()


static func _bowl() -> ArrayMesh:
	const KEY := "lab life dish"
	if Ironwork.has(KEY):
		return Ironwork.kept(KEY)
	var out: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.058, 0.004), Vector2(0.074, 0.016), Vector2(0.09, 0.044), Vector2(0.098, 0.056), Vector2(0.1, 0.058)]
	var rim: Array[Vector2] = [Vector2(0.1, 0.058), Vector2(0.098, 0.0605), Vector2(0.092, 0.058)]
	var inside: Array[Vector2] = [Vector2(0.092, 0.058), Vector2(0.084, 0.044), Vector2(0.068, 0.018), Vector2(0.05, 0.008), Vector2(0.0, 0.007)]
	return Ironwork.join([[Ironwork.spun(out, "#e4dfcd r0.25", 28), Vector3.ZERO], [Ironwork.spun(rim, "#31506b r0.3", 28), Vector3.ZERO],
			[Ironwork.spun(inside, "#eee9da r0.25", 28), Vector3.ZERO]], KEY)


## Draws what is in it, and names it for the player's hand.
func describe_food() -> void:
	for old: Node in _heap.get_children():
		old.queue_free()
	title = "Empty dish" if foods.is_empty() else ("Warm dish" if heat >= LabLifeFood.WARM else "Cold dish")
	if foods.is_empty():
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(foods)
	var pieces: Array[Array] = []
	for i: int in 30:
		var id: String = foods[i % foods.size()]
		var away := 0.07 * sqrt(dice.randf())
		var turn := dice.randf() * TAU
		var at := Vector3(cos(turn) * away, 0.031 + (0.07 - away) * 0.32 + dice.randf_range(-0.004, 0.004), sin(turn) * away)
		pieces.append([_piece(id), Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.6, 0.6), dice.randf() * TAU, dice.randf_range(-0.6, 0.6))), at)])
	var heap := MeshInstance3D.new()
	heap.mesh = Ironwork.join(pieces)
	heap.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_heap.add_child(heap)
	if heat >= LabLifeFood.WARM:
		_steam = Ironwork.puffs(_heap, Vector3(0, 0.07, 0), 7, 1.8, 0.05, Color(1, 1, 1, 0.16))
		_steam.emitting = true


static func _piece(id: String) -> Mesh:
	var paint := "#%s r0.6" % LabLifeFood.FOODS[id][1]
	match id:
		"saltines":
			return Blocks.rounded_mesh(Vector3(0.036, 0.004, 0.036), 0.002, paint)
		"chalk":
			return Shapes.tube(PackedVector3Array([Vector3(-0.022, 0, 0), Vector3(0.022, 0, 0)]), 0.0045, Blocks.material(paint), 7)
		"marshmallows":
			return Blocks.rounded_mesh(Vector3(0.024, 0.02, 0.024), 0.007, paint)
		"bran_flakes", "spinach":
			return Shapes.sphere(Vector3(0.03, 0.005, 0.022), Blocks.material(paint), 8)
		"custard", "mustard", "coffee":
			return Shapes.sphere(Vector3(0.06, 0.012, 0.06), Blocks.material(paint.replace("r0.6", "r0.2")), 12)
	return Shapes.sphere(Vector3(0.03, 0.016, 0.022), Blocks.material(paint.replace("r0.6", "r0.35")), 10)
