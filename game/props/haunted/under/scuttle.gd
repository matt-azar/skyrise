class_name HauntedScuttle
extends Held
## A brass coal scuttle. Full, it is worth two shovels.

const ID := &"coal_scuttle"

var is_full := false

var _coal: MeshInstance3D


func _init() -> void:
	super(ID, "Coal scuttle", Vector3(0.3, 0.3, 0.3))
	pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.3, 0)), Vector3(0.24, -0.46, -0.6))
	mass = 2.0
	var brass := Blocks.material("haunted_brass")
	Blocks.add_mesh(self, "Pail", HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.1, 0.015), Vector2(0.12, 0.06), Vector2(0.15, 0.2), Vector2(0.155, 0.205), Vector2(0.142, 0.2), Vector2(0.11, 0.06), Vector2(0, 0.05)]), brass), Vector3.ZERO)
	Blocks.add_mesh(self, "Bail", HauntedShapes.tube(PackedVector3Array(range(13).map(func(i: int) -> Vector3: return Vector3(cos(PI * i / 12.0) * 0.152, 0.2 + sin(PI * i / 12.0) * 0.13, 0))), 0.005, brass), Vector3.ZERO)
	_coal = Blocks.add_mesh(self, "Coal", HauntedShapes.sphere(Vector3(0.27, 0.12, 0.27), Blocks.material("haunted_under_coal"), 9), Vector3(0, 0.185, 0))
	fill(false)


func fill(now: bool) -> void:
	is_full = now
	_coal.visible = now
	title = "Coal scuttle, full" if now else "Coal scuttle"
