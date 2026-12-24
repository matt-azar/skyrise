class_name CasinoShowMakeup
extends Prop
## What stands on a dressing table: a powder puff, scent in an atomizer and a lipstick.
## The origin is on the table top, and the front is +Z.

var _puff: GPUParticles3D


func _ready() -> void:
	cylinder(0.055, 0.035, Vector3(-0.2, 0.018, 0), "#f3b7b0 r0.4")
	var pad := part(Shapes.sphere(Vector3(0.09, 0.045, 0.09), Blocks.material("#fbeee6 r0.95"), 12), Vector3(-0.2, 0.05, 0))
	lathe([Vector2(0.03, 0.0), Vector2(0.036, 0.03), Vector2(0.012, 0.075), Vector2(0.012, 0.09)], Vector3(0.2, 0, 0.02), "#7fd0cc r0.05 a0.6")
	var bulb := ball(0.022, Vector3(0.26, 0.085, 0.03), "#c8452f r0.7")
	tube([Vector3(0.2, 0.09, 0.02), Vector3(0.245, 0.087, 0.028)], 0.004, "#d9a441 r0.35 m0.6")
	cylinder(0.009, 0.05, Vector3(0.02, 0.025, 0.05), "#d9a441 r0.35 m0.6")
	cylinder(0.007, 0.018, Vector3(0.02, 0.058, 0.05), "#c8203a r0.35")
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
		create_tween().tween_property(pad, "position:y", 0.05, 0.3).from(0.12)
		Captions.say(self, ["Matte.", "More matte.", "That is all the powder there is. There is always more."].pick_random(), 2.0))
	handle("Spray the scent", Vector3(0.14, 0.13, 0.1), Vector3(0.22, 0.06, 0.02), func(_player: Player) -> void:
		sound("casino_show_spray", bulb.position, -8.0)
		create_tween().tween_property(bulb, "scale", Vector3.ONE, 0.4).from(Vector3(0.6, 0.6, 0.6))
		Captions.say(self, ["Gardenia, and hot dust on a lamp.", "Orange blossom. Somebody just left the room.", "Rain on the desert. It says so on the bottle."].pick_random(), 2.5))
