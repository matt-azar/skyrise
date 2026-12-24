extends Prop
## The small things on a makeup counter: "powder", "spray", "brushes" or "tissues".

@export_enum("powder", "spray", "brushes", "tissues") var style := "powder"

var _part: Node3D
var _busy := false


func _ready() -> void:
	match style:
		"powder":
			_part = pivot(Vector3(0, 0.05, 0))
			ball(0.045, Vector3(0, 0.0, 0), "#e8b7a4 r0.95", _part).scale.y = 0.55
			part(Shapes.prism(PackedVector2Array([Vector2(-0.018, 0), Vector2(0, -0.012), Vector2(0.018, 0), Vector2(0, 0.012)]), 0.008, Blocks.material("#c9652a r0.6")), Vector3(0, 0.03, 0), _part)
			handle("Dust with powder", Vector3(0.14, 0.12, 0.14), Vector3(0, 0.05, 0), func(player: Player) -> void: _dust(player))
		"spray":
			_can(_part_for(Vector3.ZERO))
			handle("Take the hairspray", Vector3(0.08, 0.2, 0.08), Vector3(0, 0.1, 0), _take_spray)
		"brushes":
			_part = pivot(Vector3(0, 0.02, 0))
			for i: int in 7:
				var brush := pivot(Vector3.ZERO, _part)
				brush.rotation = Vector3(0.2 * cos(i * 2.4), 0, 0.2 * sin(i * 2.4))
				cylinder(0.004, 0.13, Vector3(0, 0.075, 0), ["wood", "#14213d r0.25", "#c9652a r0.3"][i % 3], brush)
				cylinder(0.006, 0.02, Vector3(0, 0.148, 0), "chrome", brush)
				lathe([Vector2(0.005, 0), Vector2(0.012, 0.018), Vector2(0.009, 0.034), Vector2(0, 0.042)], Vector3(0, 0.156, 0), ["#4a3324 r0.95", "#d9c3a0 r0.95"][i % 2], brush)
			handle("Stir the brushes", Vector3(0.12, 0.24, 0.12), Vector3(0, 0.12, 0), func(_player: Player) -> void: _stir())
		"tissues":
			_part = pivot(Vector3(0, 0.075, 0))
			_sheet(_part)
			handle("Take a tissue", Vector3(0.24, 0.14, 0.13), Vector3(0, 0.06, 0), _take_tissue)

	if _part != null:
		TvWeld.all(_part)


func _part_for(at: Vector3) -> Node3D:
	_part = pivot(at)
	return _part


func _dust(player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("tv_makeup_puff", Vector3.ZERO, -9.0)
	var start := _part.position
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for i: int in 3:
		tween.tween_property(_part, "position:y", start.y + 0.07, 0.07)
		tween.tween_property(_part, "position:y", start.y, 0.06)
	tween.tween_callback(func() -> void: _busy = false)
	puff_of(self, start, Color("#f2d9c8"), 26, 0.16)
	if randi() % 3 == 0:
		Captions.say(player, "It settles on everything but you.")


func _stir() -> void:
	sound("tv_makeup_brush", Vector3.ZERO, -8.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_part, "rotation:y", _part.rotation.y + PI / 1.5, 0.5)


## A soft cloud that fades by itself.
static func puff_of(parent: Node3D, at: Vector3, tint: Color, amount: int, speed: float) -> CPUParticles3D:
	var cloud := CPUParticles3D.new()
	cloud.position = at
	cloud.one_shot = true
	cloud.emitting = true
	cloud.amount = amount
	cloud.lifetime = 1.8
	cloud.explosiveness = 0.85
	cloud.direction = Vector3.UP
	cloud.spread = 80.0
	cloud.initial_velocity_min = speed * 0.4
	cloud.initial_velocity_max = speed
	cloud.gravity = Vector3(0, -0.04, 0)
	cloud.damping_min = 0.1
	cloud.damping_max = 0.2
	cloud.scale_amount_min = 0.5
	cloud.scale_amount_max = 1.4
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(tint, 0.34), Color(tint, 0.0)])
	cloud.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.07
	var soft := StandardMaterial3D.new()
	soft.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.vertex_color_use_as_albedo = true
	soft.roughness = 1.0
	var spot := GradientTexture2D.new()
	spot.fill = GradientTexture2D.FILL_RADIAL
	spot.fill_from = Vector2(0.5, 0.5)
	spot.fill_to = Vector2(0.5, 0.0)
	spot.width = 32
	spot.height = 32
	var ramp := Gradient.new()
	ramp.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	spot.gradient = ramp
	soft.albedo_texture = spot
	quad.material = soft
	cloud.mesh = quad
	cloud.finished.connect(cloud.queue_free)
	parent.add_child(cloud)
	return cloud


func _can(parent: Node3D) -> void:
	lathe([Vector2(0, 0), Vector2(0.027, 0), Vector2(0.028, 0.004), Vector2(0.028, 0.135), Vector2(0.02, 0.148), Vector2(0.014, 0.15)], Vector3.ZERO, "#e2d8c2 r0.25 m0.3", parent)
	for i: int in 3:
		cylinder(0.0284, 0.012, Vector3(0, 0.05 + i * 0.016, 0), ["#2f6f73 r0.3", "#c79a3a r0.3", "#c9652a r0.3"][i], parent)
	cylinder(0.012, 0.022, Vector3(0, 0.16, 0), "#c9652a r0.4", parent)
	words("STAY", 0.022, Vector3(0, 0.112, 0.0286), Color("#14213d"), "round", parent)


func _take_spray(player: Player) -> void:
	var held := Held.new(&"hairspray", "Stay hairspray", Vector3(0.06, 0.17, 0.06))
	_can(held)
	held.pose = Transform3D(Basis(Vector3.UP, 0.3), Vector3(0.17, -0.27, -0.42))
	held.verb = "Spray"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "tv_makeup_spray", Vector3(0.1, -0.1, -0.4), -10.0, randf_range(0.95, 1.05))
		var mist := puff_of(by.get_parent() as Node3D, Vector3.ZERO, Color("#e8f0f4"), 30, 0.7)
		mist.global_position = by.camera.global_transform * Vector3(0.14, -0.1, -0.5)
		mist.direction = -by.camera.global_basis.z
		mist.spread = 16.0
		mist.damping_min = 0.5
		mist.damping_max = 0.9
	Hands.of(player).take(held)
	_part.hide()
	held.tree_exited.connect(func() -> void:
		if is_inside_tree():
			_part.show())


func _sheet(parent: Node3D) -> void:
	for turn: float in [0.0, 1.3]:
		var fold := part(Shapes.prism(PackedVector2Array([Vector2(-0.05, 0), Vector2(0.05, 0), Vector2(0.035, 0.05), Vector2(0.01, 0.035), Vector2(-0.03, 0.06)]), 0.002, Blocks.material("#f4f0ea r0.95")), Vector3.ZERO, parent)
		fold.rotation.y = turn
		fold.rotation.x = 0.25


func _take_tissue(player: Player) -> void:
	sound("page", Vector3.ZERO, -16.0, 1.5)
	var held := Held.new(&"tissue", "Tissue", Vector3(0.1, 0.05, 0.1))
	_sheet(held)
	held.mass = 0.02
	held.verb = "Wipe a mirror"
	held.on_use = func(by: Player) -> void:
		var eye := by.camera
		for node: Node in by.get_tree().get_nodes_in_group(FloorManager.PERSIST):
			var glass := node.get(&"mirror") as TvMirror
			if glass != null and glass.global_position.distance_to(eye.global_position) < 2.2 and not glass.strokes.is_empty() \
					and (glass.global_position - eye.global_position).normalized().dot(-eye.global_basis.z) > 0.7:
				glass.wipe()
				Sounds.play(eye, "tv_makeup_wipe", Vector3(0, -0.1, -0.4), -8.0)
				return
		Captions.say(by, "Nothing here to wipe.")
	Hands.of(player).take(held)
