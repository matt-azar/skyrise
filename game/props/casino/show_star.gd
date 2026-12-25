class_name CasinoShowStar
extends Prop
## The star on Dinah Vale's dressing room door. It hangs itself on the nearest door, so that
## it swings with it. Its front is +Z.

@export var text := "DINAH VALE"


func _ready() -> void:
	FloorManager.when_complete(_hang)


func _hang() -> void:
	var nearest: Door = null
	for node: Node in FloorManager.containing(self).floor_root.find_children("*", "Door", true, false):
		var door := node as Door
		if door.global_position.distance_to(global_position) < 1.2 and (nearest == null or door.global_position.distance_to(global_position) < nearest.global_position.distance_to(global_position)):
			nearest = door
	var onto: Node3D = self
	if nearest != null:
		for child: Node in nearest.get_children():
			if child is AnimatableBody3D:
				onto = child as Node3D
	var plate := Node3D.new()
	onto.add_child(plate)
	plate.global_transform = global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.62, 0.026))
	var shape := PackedVector2Array()
	for i: int in 10:
		shape.append(Vector2.from_angle(PI * i / 5.0 + PI / 2.0) * (0.19 if i % 2 == 0 else 0.08))
	part(Shapes.prism(shape, 0.012, Blocks.material("#e8b04a r0.3 m0.7 g0.15")), Vector3.ZERO, plate)
	words(text, 0.05, Vector3(0, -0.28, 0.0), Color("ffe2a4"), "deco", plate)
