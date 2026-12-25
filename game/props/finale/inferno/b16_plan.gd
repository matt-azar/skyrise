class_name B16Plan
## Where things are on B16, as tools/finale/land/b16.py carves them. All rings are round MIDDLE.

const DATA := "res://data/finale/b16.json"
const MIDDLE := Vector3(0, 0, -108)
const ABYSS := 46.0
const FORD := 1.0
const DIKE := -0.3 ## The top of the dike, and of the last ledge.
const LEDGE_END := -66.6
const SHELF := -128.0
const SHELF_X := -6.0
const GATE_Z := -66.0
const WATER := -0.72
const BROOK := 4.1 ## How far east of the dike's middle line the brook runs.


static func data() -> Dictionary:
	return Building.read_json(DATA)


## How far the dike and the brook bend to the east.
static func bend(z: float) -> float:
	return 1.1 * sin((z + 10.0) * 0.085) * smoothstep(8.0, 20.0, -z) * smoothstep(-64.0, -50.0, z)


## How far a place is from the middle of the abyss.
static func out(at: Vector3) -> float:
	return Vector2(at.x, at.z - MIDDLE.z).length()


## Over the abyss rather than over the land.
static func is_over(at: Vector3) -> bool:
	return out(at) < ABYSS


static func model(name: String) -> Mesh:
	var land := (load("res://art/models/finale_rock/b16_%s.glb" % name) as PackedScene).instantiate()
	var mesh := (land.find_children("part_*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	land.free()
	return mesh
