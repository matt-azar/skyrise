class_name MobyDeepRack
extends Prop
## Two diving dresses that hang by their breastplates from an iron rail and stand in their boots, with
## their helmets on the shelf above. tools/assets/moby_diving_dress.py makes them. The wall is at z = 0.

const GROUP := &"moby_deep_rack"
const MODEL := "res://art/models/moby_diving_dress/moby_diving_dress.gltf"
const APART := 0.66
const SHELF := 1.79

static var _shapes: Dictionary[String, Mesh] = {}

var _spare: Array[MeshInstance3D] = [] # The dress that is taken, and its helmet
var _handle: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in 2:
		var x := (i - 0.5) * APART
		var dress := part(_shape("Dress"), Vector3(x, 0, 0.27))
		var helmet := part(_shape("Helmet"), Vector3(x - 0.02, SHELF, 0.26))
		dress.rotation.y = -0.05 if i == 0 else 0.07
		helmet.rotation.y = 0.32 if i == 0 else -0.24
		if i == 1:
			_spare = [dress, helmet]
	part(_shape("Hose"), Vector3(0, SHELF, 0.25))
	_handle = handle("", Vector3(1.36, 2.1, 0.5), Vector3(0, 1.05, 0.28), func(_player: Player) -> void:
		put_on(not MobyDeepSea.of(self).dress.on))
	show_dresses(false)


## Takes a dress, or hangs it up again.
func put_on(now := true) -> void:
	var dress := MobyDeepSea.of(self).dress
	dress.chosen = now
	dress.wear(now)


func show_dresses(worn: bool) -> void:
	for one: MeshInstance3D in _spare:
		one.visible = not worn
	_handle.prompt = "Take off the diving dress" if worn else "Put on a diving dress"


static func _shape(id: String) -> Mesh:
	if _shapes.is_empty():
		var scene := (load(MODEL) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_shapes[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _shapes[id]


func _exit_tree() -> void:
	_shapes.clear()
