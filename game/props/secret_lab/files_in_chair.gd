extends LabFilesInside
## The first of the forty chairs that were tried for comfort. It can be sat in.

var _seat: Seat


func fill() -> void:
	straw(30, 0.02)
	var chair := (load("res://art/models/modern_arm_chair_01/modern_arm_chair_01.gltf") as PackedScene).instantiate() as Node3D
	chair.position = Vector3(0, 0.0, -0.02)
	chair.scale = Vector3.ONE * 0.96
	add_child(chair)
	_seat = Seat.new()
	_seat.name = "Seat"
	_seat.position = Vector3(0, 0.52, 0.0)
	_seat.size = Vector3(0.86, 1.0, 0.9)
	add_child(_seat)
	_uses.append(_seat)
	var tag := paper("chair_tag", Vector3(0.44, 0.02, 0.4), 0.3)
	tag.rotation = Vector3(0, 0.3, 0)
	crate.box(Vector3(0.05, 0.05, 0.05), Vector3(0.45, 1.42, 0.0), "#17130f r0.4", self)
	var bulb := crate.ball(0.024, Vector3(0.45, 1.375, 0.0), "#ffe0a8 g3", self)
	bulb.name = "Bulb"
	var cord := use("Pull the cord", Vector3(0.1, 0.4, 0.1), Vector3(0.45, 1.2, 0.0), func(_player: Player) -> void:
		bulb.visible = not bulb.visible
		hear("lab_files_lamp", -10.0))
	cord.name = "Cord"
	crate.cylinder(0.0025, 0.3, Vector3(0.45, 1.2, 0.03), "#b08d4a r0.35 m0.85", self)


func shut() -> void:
	if _seat.sitter != null:
		_seat.sitter.stand()
