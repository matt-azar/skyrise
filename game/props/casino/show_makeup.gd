class_name CasinoShowMakeup
extends Prop
## What stands on a dressing table: a powder puff, scent in an atomizer and a lipstick.
## The origin is on the table top, and the front is +Z.

var _puff: GPUParticles3D


func _ready() -> void:
	part(CasinoShapes.mesh("PowderBox"), Vector3(-0.2, 0, 0))
	var pad := part(CasinoShapes.mesh("Puff"), Vector3(-0.2, 0.05, 0))
	part(CasinoShapes.mesh("ScentBottle"), Vector3(0.2, 0, 0.02))
	var bulb := part(CasinoShapes.mesh("ScentBulb"), Vector3(0.26, 0.085, 0.03))
	part(CasinoShapes.mesh("Lipstick"), Vector3(0.02, 0, 0.05))
	var dust := ParticleProcessMaterial.new()
	dust.direction = Vector3(0, 1, 0.4)
	dust.spread = 50.0
	dust.initial_velocity_min = 0.1
	dust.initial_velocity_max = 0.45
	dust.gravity = Vector3(0, -0.12, 0)
	dust.damping_min = 0.4
	dust.damping_max = 0.6
	var speck := QuadMesh.new()
	speck.size = Vector2.ONE * 0.012
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	white.albedo_color = Color(1, 0.93, 0.88, 0.35)
	white.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	speck.material = white
	_puff = GPUParticles3D.new()
	_puff.amount = 60
	_puff.lifetime = 1.6
	_puff.one_shot = true
	_puff.explosiveness = 0.9
	_puff.emitting = false
	_puff.process_material = dust
	_puff.draw_pass_1 = speck
	_puff.position = Vector3(-0.2, 0.09, 0)
	add_child(_puff)
	handle("Powder", Vector3(0.13, 0.11, 0.13), Vector3(-0.2, 0.05, 0), func(_player: Player) -> void:
		sound("casino_show_powder", pad.position, -8.0, randf_range(0.9, 1.1))
		_puff.restart()
		create_tween().tween_property(pad, "position:y", 0.05, 0.3).from(0.12))
	handle("Spray the scent", Vector3(0.14, 0.13, 0.1), Vector3(0.22, 0.06, 0.02), func(_player: Player) -> void:
		sound("casino_show_spray", bulb.position, -8.0)
		create_tween().tween_property(bulb, "scale", Vector3.ONE, 0.4).from(Vector3(0.6, 0.6, 0.6))
		Captions.say(self, "It smells of gardenia.", 2.5))
