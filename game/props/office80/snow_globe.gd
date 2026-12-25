extends Prop
## A snow globe with this building in it. One of its windows is lit.

var _snow: CPUParticles3D


func _ready() -> void:
	var inside := pivot(Vector3(0, 0.032, 0))
	cylinder(0.034, 0.006, Vector3(0, 0.003, 0), "#e8ece8 r0.9", inside)
	for step: Vector2 in [Vector2(0.012, 0.052), Vector2(0.008, 0.055), Vector2(0.0015, 0.064)]: # The shaft, its crown and the spire.
		box(Vector3(step.x, step.y, step.x), Vector3(0, step.y / 2.0, 0), "#5a5048 r0.7", inside)
	box(Vector3(0.0025, 0.003, 0.0006), Vector3(0.002, 0.026, 0.0062), "#ffd27a g2.5", inside)
	Office80Brandt.fuse(inside)
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.8, 0.9, 1.0, 0.13)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.04
	part(Shapes.sphere(Vector3.ONE * 0.088, glass), Vector3(0, 0.066, 0))
	_snow = CPUParticles3D.new()
	_snow.emitting = false
	_snow.one_shot = true
	_snow.explosiveness = 0.9
	_snow.amount = 60
	_snow.lifetime = 7.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_snow.emission_sphere_radius = 0.026
	_snow.direction = Vector3.UP
	_snow.spread = 180.0
	_snow.initial_velocity_min = 0.001
	_snow.initial_velocity_max = 0.004
	_snow.gravity = Vector3(0, -0.0011, 0)
	var flake := Shapes.sphere(Vector3.ONE * 0.0012, Blocks.material("#ffffff r0.9"))
	_snow.mesh = flake
	_snow.position = Vector3(0, 0.074, 0)
	_snow.visibility_range_end = 5.0
	add_child(_snow)
	handle("Shake", Vector3(0.1, 0.12, 0.1), Vector3(0, 0.058, 0), func(_player: Player) -> void: shake())


func shake() -> void:
	_snow.restart()
	sound("office80_desk_glass_tap", Vector3(0, 0.06, 0), -12.0, 1.4)
	var move := create_tween()
	for angle: float in [0.25, -0.25, 0.18, -0.12, 0.0]:
		move.tween_property(self, ^"rotation:z", angle, 0.07)
