extends Prop
## A wrapped present. It is polite to shake it and rude to open it.

@export var paper := "#58b8d8 r0.4"
@export var ribbon := "#f0b040 r0.4"
@export var size := Vector3(0.3, 0.2, 0.24)
@export var says := "Something soft."
@export var opens := false

var _parcel: Node3D


func _ready() -> void:
	_parcel = pivot(Vector3.ZERO)
	box(size, Vector3(0, size.y / 2.0, 0), paper, _parcel)
	box(Vector3(size.x + 0.004, size.y + 0.004, 0.03), Vector3(0, size.y / 2.0, 0), ribbon, _parcel)
	box(Vector3(0.03, size.y + 0.004, size.z + 0.004), Vector3(0, size.y / 2.0, 0), ribbon, _parcel)
	for side: float in [-1.0, 1.0]:
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.018
		hoop.outer_radius = 0.032
		hoop.material = Blocks.material(ribbon)
		part(hoop, Vector3(side * 0.028, size.y + 0.02, 0), _parcel).rotation = Vector3(PI / 2.0, 0, side * 0.5)
	handle("Shake the present", size + Vector3.ONE * 0.04, Vector3(0, size.y / 2.0, 0), func(_player: Player) -> void:
		sound("ice_drop", Vector3.ZERO, -18.0, 0.5)
		var tween := create_tween()
		for i: int in 6:
			tween.tween_property(_parcel, "position", Vector3(0.012 if i % 2 == 0 else -0.012, 0.04, 0), 0.06)
		tween.tween_property(_parcel, "position", Vector3.ZERO, 0.1)
		Captions.say(self, says))
