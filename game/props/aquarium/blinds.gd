extends Prop
## The dark boxes around the tanks (aq_shells) hide the rooms behind them, but
## only walls and slabs do that by themselves. This stops those rooms from being
## drawn. Each box is a little inside the one that is seen.

const BOXES: Array[AABB] = [
	# Under and over the Ocean tank.
	AABB(Vector3(-7.8, -0.11, 7), Vector3(15.6, 0.08, 7.9)), AABB(Vector3(-7.9, 7.43, 6.9), Vector3(15.8, 0.08, 8)),
	# Between its two storeys.
	AABB(Vector3(-7.9, 3.5, 6.72), Vector3(15.8, 0.5, 0.16)), AABB(Vector3(-8.08, 3.5, 6.9), Vector3(0.16, 0.5, 8)), AABB(Vector3(7.92, 3.5, 6.9), Vector3(0.16, 0.5, 8)),
	# The kelp.
	AABB(Vector3(-4.53, 0.15, -4.75), Vector3(0.06, 7.3, 5.7)), AABB(Vector3(-7.9, 0.15, 0.97), Vector3(3.3, 7.3, 0.06)), AABB(Vector3(-7.9, 0.15, -4.83), Vector3(3.3, 7.3, 0.06)),
	# Prospera's den.
	AABB(Vector3(5.07, 4.78, -4.35), Vector3(0.06, 1.8, 3.2)), AABB(Vector3(5.15, 6.54, -4.35), Vector3(2.7, 0.06, 3.2)), AABB(Vector3(5.15, 4.75, -4.35), Vector3(2.7, 0.06, 3.2)),
	AABB(Vector3(5.15, 4.78, -4.43), Vector3(2.7, 1.8, 0.06)), AABB(Vector3(5.15, 4.78, -1.13), Vector3(2.7, 1.8, 0.06)),
	# Behind the four portholes.
	AABB(Vector3(-4.45, 0.53, -2.23), Vector3(8.9, 2.2, 0.06)), AABB(Vector3(-4.45, 2.74, -4.95), Vector3(8.9, 0.06, 2.7)), AABB(Vector3(-4.45, 0.5, -4.95), Vector3(8.9, 0.06, 2.7)),
	AABB(Vector3(-4.48, 0.53, -4.9), Vector3(0.06, 2.2, 2.6)), AABB(Vector3(4.42, 0.53, -4.9), Vector3(0.06, 2.2, 2.6)),
]


func _ready() -> void:
	for box_at: AABB in BOXES:
		var shape := BoxOccluder3D.new()
		shape.size = box_at.size
		var blind := OccluderInstance3D.new()
		blind.occluder = shape
		blind.position = box_at.get_center()
		add_child(blind)
