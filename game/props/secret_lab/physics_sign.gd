extends Prop
## Something printed, on a wall, a rail or a pad: any part of the physics rooms' sheet.

@export var sign_name := "radiation"
@export var width := 0.3
@export var plate := true


func _ready() -> void:
	var face := LabPhysicsKit.panel(self, sign_name, width, Vector3(0, 0, 0.006))
	if plate:
		var size := (face.mesh as ArrayMesh).get_aabb().size
		box(Vector3(size.x + 0.008, size.y + 0.008, 0.005), Vector3(0, 0, 0.0025), "#b9bcbd r0.35 m0.85")
