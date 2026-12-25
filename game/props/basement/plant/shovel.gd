class_name PlantShovel
extends Held
## A stoker's shovel, empty or full of coal.

const ID := &"plant_shovel"
## Lying along Z with its blade toward -Z.
const MODEL := "res://art/models/basement_coal_shovel/basement_coal_shovel.gltf"

var full := false

var _load: MeshInstance3D


func _init() -> void:
	super(ID, "Coal shovel", Vector3(0.3, 0.12, 1.1))
	mass = 2.0
	pose = Transform3D(Basis.from_euler(Vector3(-0.1, 0.16, 0.0)), Vector3(0.2, -0.42, -0.72))
	add_child((load(MODEL) as PackedScene).instantiate())
	var coal := BowlingAssembly.new()
	coal.ball(Vector3(0.26, 0.13, 0.32), Vector3(0, 0.05, -0.34), "plant_coal", Vector3.ZERO, 10)
	for i: int in 7:
		coal.box(Vector3.ONE * 0.06, Vector3(sin(i * 2.1) * 0.07, 0.1, -0.34 + cos(i * 1.7) * 0.1), "plant_coal", Vector3(i * 40, i * 70, i * 23))
	_load = _node(coal.build())
	_load.hide()
	add_child(_load)


func fill(now: bool) -> void:
	full = now
	_load.visible = now
	title = "Shovel of coal" if now else "Coal shovel"
	var hands := get_parent() as Hands
	if hands != null:
		hands.describe()


static func _node(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	return node
