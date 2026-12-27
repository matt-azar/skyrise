class_name FinaleFooting
extends Prop
## Worn stones under both sides of a gate and the figures beside it, for ground that
## slopes away from them. It stands where the gate does. Most of it is in the ground.

@export var stone := "" ## The color of the gate's stone.

const MODEL := "res://art/models/finale_rock/gate_foot.glb"
const TOP := 0.03 ## Over the foot of the gate, in meters.
const FROM := Vector3(0.72, -1.1, -1.5)
const TO := Vector3(2.46, TOP, 0.62)


func _ready() -> void:
	var worn := Finale.realm_of(FloorManager.containing(self).level) == "inferno"
	var color := stone if not stone.is_empty() else ("#6d6670" if worn else "#d8d0c4") # As FinaleGate has them.
	var material := FinaleFigures.stone(Color(color), 0.8, 0.0, 0.1 if worn else 0.35)
	var land := (load(MODEL) as PackedScene).instantiate()
	var middle := (FROM + TO) / 2.0
	for side: float in [-1.0, 1.0]:
		var under := pivot(Vector3.ZERO)
		if side < 0.0: # Turned round, not mirrored, so that its faces still look outward.
			under.position = Vector3(0.0, 0.0, middle.z * 2.0)
			under.rotation.y = PI
		for piece: Node in land.find_children("part_*", "MeshInstance3D", true, false):
			part((piece as MeshInstance3D).mesh, Vector3.ZERO, under).material_override = material
		var solid := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = TO - FROM
		solid.shape = shape
		solid.position = Vector3(middle.x * side, middle.y, middle.z)
		add_child(solid)
	land.free()
