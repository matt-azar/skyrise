extends Prop
## Two felt erasers on the chalk tray. Clap them.

var _dust: CPUParticles3D


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		part(SchoolThings.mesh("eraser"), Vector3(side * 0.085, 0, 0)).rotation.y = side * 0.1
	_dust = CPUParticles3D.new()
	_dust.emitting = false
	_dust.one_shot = true
	_dust.amount = 40
	_dust.lifetime = 2.4
	_dust.explosiveness = 0.95
	_dust.direction = Vector3(0, 0.6, 1)
	_dust.spread = 70.0
	_dust.initial_velocity_min = 0.15
	_dust.initial_velocity_max = 0.55
	_dust.damping_min = 0.4
	_dust.damping_max = 0.6
	_dust.gravity = Vector3(0, -0.12, 0)
	var puff := SphereMesh.new()
	puff.radius = 0.02
	puff.height = 0.04
	puff.radial_segments = 6
	puff.rings = 3
	var powder := StandardMaterial3D.new()
	powder.albedo_color = Color(0.95, 0.94, 0.88, 0.16)
	powder.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = powder
	_dust.mesh = puff
	_dust.position = Vector3(0, 0.12, 0.12)
	add_child(_dust)
	handle("Clap the erasers", Vector3(0.36, 0.1, 0.1), Vector3(0, 0.03, 0), func(_player: Player) -> void:
		sound("school_clap", Vector3(0, 0.1, 0.1), -5.0, randf_range(0.95, 1.05))
		_dust.restart()
		fact("school_erasers"))
