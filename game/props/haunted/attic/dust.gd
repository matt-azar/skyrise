extends HauntedAtticProp
## Dust hanging in the light.

@export var size: Array = [3.0, 2.0, 2.0]
@export var amount := 40


func _ready() -> void:
	var motes := CPUParticles3D.new()
	motes.amount = amount
	motes.lifetime = 14.0
	motes.preprocess = 14.0
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	motes.emission_box_extents = Vector3(size[0], size[1], size[2]) / 2.0
	motes.direction = Vector3(0.3, -0.2, 0.1)
	motes.spread = 180.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.01
	motes.initial_velocity_max = 0.04
	motes.scale_amount_min = 0.4
	motes.scale_amount_max = 1.2
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.006
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(1.0, 0.88, 0.7, 0.35)
	pale.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pale.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pale.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	speck.material = pale
	motes.mesh = speck
	motes.visibility_range_end = 9.0
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(motes)
