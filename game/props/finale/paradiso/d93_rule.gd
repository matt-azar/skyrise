extends Prop
## The Rule on its desk in the other cell. It opens the poem where Saint Benedict speaks of it.

const LINE := 73


func prepare() -> void:
	FinalePoem.warm()


func _ready() -> void:
	var wood := D93Hall.of(self).metal(0.35, Color("#d9c7a2"), 0.5)
	wood.set_shader_parameter(&"under", 1.0)
	wood.set_shader_parameter(&"book", true)
	part(D93Hall.model("lectern"), Vector3.ZERO).material_override = wood
	var solid := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.6, 1.1, 0.5)
	solid.shape = shape
	solid.position.y = 0.55
	add_child(solid)
	var read := handle("Read", Vector3(0.7, 0.24, 0.5), Vector3(0, 1.12, 0.03), func(player: Player) -> void: FinalePoem.open(player, "paradiso", 22, LINE))
	read.rotation.x = 0.5
