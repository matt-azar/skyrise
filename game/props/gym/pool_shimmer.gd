extends Prop
## Moving light from the pool on the floor and walls of the underwater gallery.


func _ready() -> void:
	var pool := GymPool.of(self)
	var gallery := pool._shader("pool_shimmer")
	var end := pool._shader("pool_shimmer")
	end.set_shader_parameter(&"along_x", true)
	end.set_shader_parameter(&"windows_a", Vector4(12.45, 16.25, 100, 100))
	_sheet(Vector2(2.36, 15.0), Vector3(9.23, 0.012, -5.6), Basis.IDENTITY, gallery)
	_sheet(Vector2(3.7, 6.75), Vector3(8.135, 1.85, -11.4), Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), gallery)
	_sheet(Vector2(3.7, 8.6), Vector3(8.135, 1.85, -2.35), Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), gallery)
	_sheet(Vector2(9.4, 2.1), Vector3(15.1, 0.012, -13.77), Basis.IDENTITY, end)
	_sheet(Vector2(11.6, 3.7), Vector3(14.0, 1.85, -14.84), Basis(Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, -1, 0)), end)


## A flat sheet whose upper side has the light.
func _sheet(size: Vector2, at: Vector3, turn: Basis, look: ShaderMaterial) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var node := part(plane, at)
	node.basis = turn
	node.material_override = look
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
