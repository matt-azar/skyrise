class_name PierFunHouseJets
extends PierFunHousePart
## Air jets in the floor, and a hat on a stand that nobody has ever managed to take.

const JETS: Array[Vector2] = [Vector2(0.95, -1.05), Vector2(1.5, -0.35), Vector2(2.1, -0.9)]
const NEAR := 0.36
const REST := 2.2 # Seconds before a jet can blow again.
const HEAD := 1.36 # Where the hat sits.

var blown := 0 # How often a jet has gone off, for tests.
var hat: Node3D

var _puffs: Array[GPUParticles3D] = []
var _ready_at: Array[float] = [0.0, 0.0, 0.0]
var _time := 0.0
var _jump: Tween
var _tries := 0


func build() -> void:
	reach = 6.0
	for at: Vector2 in JETS + [Vector2(0.03, -0.03)] as Array[Vector2]:
		_puffs.append(_make_puff(Vector3(at.x, 0.03 if at.length() > 0.5 else HEAD + 0.08, at.y)))
	hat = pivot(Vector3(0, HEAD, 0))
	var felt: Array[Vector2] = [Vector2(0.0001, 0.13), Vector2(0.05, 0.128), Vector2(0.09, 0.1), Vector2(0.1, 0.05), Vector2(0.102, 0.012), Vector2(0.14, 0.012), Vector2(0.155, 0.03), Vector2(0.158, 0.024), Vector2(0.142, 0.002), Vector2(0.1, 0.0)]
	felt.reverse()
	lathe(felt, Vector3.ZERO, "#2c2622 r0.95", hat)
	lathe([Vector2(0.103, 0.012), Vector2(0.104, 0.036)], Vector3.ZERO, "#a8503f r0.75", hat)
	handle("Take the hat", Vector3(0.36, 0.26, 0.36), Vector3(0, 0.07, 0), func(_player: Player) -> void:
		_tries += 1
		_puff(3)
		_leap()
		if _tries % 3 == 0:
			Captions.say(self, "The hat would rather not."), hat)


func _process(delta: float) -> void:
	_time += delta


func _physics_process(_delta: float) -> void:
	var at := visitor_at()
	if absf(at.y) > 0.5:
		return
	for i: int in JETS.size():
		if _time >= _ready_at[i] and Vector2(at.x, at.z).distance_to(JETS[i]) < NEAR:
			_ready_at[i] = _time + REST
			_puff(i)
			_leap()
			_startle()


func _puff(which: int) -> void:
	blown += 1
	_puffs[which].restart()
	_puffs[which].emitting = true
	sound("pier_fun_house_hiss", _puffs[which].position, -3.0, randf_range(0.92, 1.08))


## The air takes the visitor's chin up for a moment.
func _startle() -> void:
	var player := visitor()
	if guide() == null or player == null:
		return
	var across := Vector3.RIGHT.rotated(Vector3.UP, player.yaw)
	guide().lean(&"jets", Quaternion(across, 0.09 * PierFunHouseGuide.strength()), 16.0)
	await get_tree().create_timer(0.16, false).timeout
	if is_inside_tree() and guide() != null:
		guide().lean(&"jets", Quaternion.IDENTITY, 5.0)


func _leap() -> void:
	if _jump != null and _jump.is_running():
		return
	sound("pier_fun_house_boing", hat.position, -8.0)
	_jump = create_tween()
	_jump.tween_property(hat, "position:y", HEAD + 1.05, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_jump.parallel().tween_property(hat, "rotation", Vector3(TAU, 0.6, 0.0), 0.95)
	_jump.tween_property(hat, "position:y", HEAD, 0.5).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_jump.tween_callback(func() -> void: hat.rotation = Vector3(0.06, 0.6, 0.05))


func _make_puff(at: Vector3) -> GPUParticles3D:
	var puff := GPUParticles3D.new()
	puff.amount = 18
	puff.lifetime = 0.8
	puff.one_shot = true
	puff.explosiveness = 0.75
	puff.emitting = false
	puff.position = at
	var way := ParticleProcessMaterial.new()
	way.direction = Vector3.UP
	way.spread = 9.0
	way.initial_velocity_min = 2.2
	way.initial_velocity_max = 4.6
	way.damping_min = 3.0
	way.damping_max = 5.0
	way.gravity = Vector3.ZERO
	way.scale_min = 0.5
	way.scale_max = 1.2
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1))
	way.scale_curve = CurveTexture.new()
	(way.scale_curve as CurveTexture).curve = grow
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(1, 1, 1, 0.34), Color(1, 1, 1, 0)])
	way.color_ramp = GradientTexture1D.new()
	(way.color_ramp as GradientTexture1D).gradient = fade
	puff.process_material = way
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = PackedColorArray([Color(0.86, 0.85, 0.8, 1), Color(0.86, 0.85, 0.8, 0)])
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	var paint := StandardMaterial3D.new()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.vertex_color_use_as_albedo = true
	paint.albedo_texture = soft
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.albedo_color = Color(0.55, 0.52, 0.48)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.34
	quad.material = paint
	puff.draw_pass_1 = quad
	add_child(puff)
	return puff
