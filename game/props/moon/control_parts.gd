class_name MoonControlParts
## The parts that move in the control room and the observatory: needles, knobs, reels,
## the telescope. tools/moon/models/control_room.py and control_observatory.py make them.

const FOLDER := "res://art/models/moon_control/"
const DIALS: Array[String] = ["SIGNAL", "EARTH", "KILOWATTS", "PRESSURE", "RADIATION", "KW"]
const SMALL: Array[String] = ["needle", "bat", "nut", "knob", "press", "key", "clip", "lever", "jewel_off", "red_off", "stick", "stick_base"] # Not drawn from across the room.

static var _meshes: Dictionary[String, Mesh] = {}


## A part by its name in one of the files.
static func mesh(id: String, file := "parts") -> Mesh:
	var key := file + "/" + id
	if not _meshes.has(key):
		var scene := (load(FOLDER + file + ".glb") as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_meshes[file + "/" + node.name] = (node as MeshInstance3D).mesh
		scene.free()
	return _meshes[key]


static func add(to: Prop, id: String, at := Vector3.ZERO, parent: Node3D = null, size := 1.0, file := "parts") -> MeshInstance3D:
	var node := to.part(mesh(id, file), at, parent if parent != null else to)
	node.scale = Vector3.ONE * size
	if id in SMALL:
		node.visibility_range_end = 6.5
	return node
