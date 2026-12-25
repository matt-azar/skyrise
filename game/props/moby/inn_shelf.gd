class_name MobyInnShelf
extends Prop
## Bottles along the shelves behind the bar. Each kind is drawn all at once.

const MODELS := "res://art/models/moby_bottles/moby_bottles.gltf"
const HEIGHTS: Array[float] = [0.88, 1.28, 1.66, 2.02] ## The tops of the boards.
const DEPTH := 0.13

@export var wide := 2.8
@export var arrangement := 1

static var _meshes: Dictionary[String, Mesh] = {}


## One of the bottles from tools/assets/moby_bottles.py, by name.
static func bottle(id: String) -> Mesh:
	if _meshes.is_empty():
		var models := (load(MODELS) as PackedScene).instantiate()
		for one: MeshInstance3D in models.find_children("*", "MeshInstance3D", true, false):
			_meshes[String(one.name)] = one.mesh
		models.free()
	return _meshes[id]


func _ready() -> void:
	bottle("rum")
	var dice := RandomNumberGenerator.new()
	dice.seed = arrangement * 7919
	var places: Dictionary[String, Array] = {}
	for i: int in HEIGHTS.size():
		var lean := tan(deg_to_rad(0.5 * sin(i * 3.0 + arrangement))) # The boards have settled.
		var x := -wide / 2.0 + 0.07
		var id := ""
		var left := 0
		while x < wide / 2.0 - 0.06:
			if left <= 0: # A few of a kind together, and then a gap.
				id = _meshes.keys()[dice.randi() % _meshes.size()]
				left = dice.randi_range(2, 5)
				x += dice.randf_range(0.0, 0.08)
			left -= 1
			var half := bottle(id).get_aabb().size.x / 2.0
			x += half
			if x + half > wide / 2.0:
				break
			var at := Transform3D(Basis(Vector3.UP, dice.randf_range(-0.5, 0.5)), Vector3(x, HEIGHTS[i] + x * lean, DEPTH + dice.randf_range(-0.03, 0.03)))
			places.get_or_add(id, []).append(at)
			x += half + dice.randf_range(0.008, 0.03)
	for id: String in places:
		add_child(_row(id, places[id]))


func _row(id: String, places: Array) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = bottle(id)
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.visibility_range_end = 20.0
	return node
