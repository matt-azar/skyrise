class_name PlantShovel
extends Held
## A stoker's shovel, empty or full of coal.

const ID := &"plant_shovel"

var full := false

var _load: MeshInstance3D


func _init() -> void:
	super(ID, "Coal shovel", Vector3(0.3, 0.12, 1.1))
	mass = 2.0
	pose = Transform3D(Basis.from_euler(Vector3(-0.1, 0.16, 0.0)), Vector3(0.2, -0.42, -0.72))
	add_child(_node(model()))
	var coal := BowlingAssembly.new()
	coal.ball(Vector3(0.26, 0.13, 0.32), Vector3(0, 0.05, -0.34), "plant_coal", Vector3.ZERO, 10)
	for i: int in 7:
		coal.box(Vector3.ONE * 0.06, Vector3(sin(i * 2.1) * 0.07, 0.1, -0.34 + cos(i * 1.7) * 0.1), "plant_coal", Vector3(i * 40, i * 70, i * 23))
	_load = _node(coal.build())
	_load.hide()
	add_child(_load)


## Lying along Z with its blade toward -Z.
static func model() -> Mesh:
	var made := BowlingAssembly.new()
	made.box(Vector3(0.28, 0.008, 0.36), Vector3(0, 0, -0.34), "#6b6e6e r0.4 m0.7")
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.008, 0.05, 0.36), Vector3(side * 0.14, 0.022, -0.34), "#6b6e6e r0.4 m0.7")
	made.box(Vector3(0.28, 0.06, 0.008), Vector3(0, 0.026, -0.16), "#6b6e6e r0.4 m0.7")
	made.tube([Vector3(0, 0.02, -0.18), Vector3(0, 0.07, 0.0), Vector3(0, 0.08, 0.56)], 0.018, "#5b3a22 r0.6")
	made.cylinder(0.016, 0.14, Vector3(0, 0.08, 0.6), "#5b3a22 r0.6", Vector3(0, 0, 90))
	made.tube([Vector3(-0.06, 0.08, 0.6), Vector3(0, 0.08, 0.52), Vector3(0.06, 0.08, 0.6)], 0.01, PlantKit.STEEL)
	return made.build()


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
