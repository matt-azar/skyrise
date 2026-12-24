extends Prop
## A copper pipe under the ceiling that breathes mist while the Garden's "mist"
## is on, and drips for a while afterward. The origin is on the pipe itself, so
## place it by its height. The pipe runs along x.

const SPACING := 0.9
const DRIP_SECONDS := 45.0
const FALL := 9.8

@export var length := 3.0
## From the pipe up to whatever it hangs from.
@export var hang := 0.4
## From the pipe down to the ground, for the drops.
@export var above := 3.0
## Fewer puffs for pipes that hang close together.
@export_range(0.2, 1.5) var thickness := 1.0

var _garden: Garden
var _mist: GPUParticles3D
var _drops: GPUParticles3D
var _hiss: AudioStreamPlayer3D
var _dripping := 0.0
var _next_drop := 0.0


func _ready() -> void:
	_make_pipe()
	await FloorManager.breathe(self)
	_make_mist()
	await FloorManager.breathe(self)
	_make_drops()
	await FloorManager.breathe(self)
	_hiss = loop("loop_greenhouse_mist", Vector3.ZERO, -16.0, 11.0)
	_garden = Garden.of(self)
	GreenhouseClimate.of(self)
	_garden.changed.connect(func(key: StringName) -> void:
		if key == &"mist":
			_run(bool(_garden.value(key, false))))
	set_process(false)
	if _garden.value(&"mist", false):
		_run(true)


func is_misting() -> bool:
	return _mist.emitting


func is_dripping() -> bool:
	return _drops.emitting


func _run(now: bool) -> void:
	_mist.emitting = now
	_drops.emitting = not now
	set_process(not now)
	if now:
		_hiss.play()
	else:
		_hiss.stop()
		_dripping = DRIP_SECONDS
		sound("greenhouse_mist_stop", Vector3.ZERO, -14.0)


## Only while it drips: a plink here and there, further and further apart.
func _process(delta: float) -> void:
	_dripping -= delta
	_next_drop -= delta
	_drops.amount_ratio = clampf(_dripping / DRIP_SECONDS, 0.12, 1.0)
	if _next_drop <= 0.0:
		_next_drop = randf_range(0.5, 1.3) * lerpf(5.0, 1.0, _dripping / DRIP_SECONDS)
		sound("greenhouse_drop", Vector3(randf_range(-0.5, 0.5) * length, -above, 0), randf_range(-24.0, -16.0), randf_range(0.8, 1.3))
	if _dripping <= 0.0:
		_drops.emitting = false
		set_process(false)


func _make_pipe() -> void:
	var pipe := pivot(Vector3.ZERO)
	var half := length / 2.0
	tube([Vector3(-half, 0, 0), Vector3(half, 0, 0)], 0.017, GreenhouseParts.COPPER, pipe)
	for end: float in [-half, half]:
		var cap := cylinder(0.024, 0.03, Vector3(end, 0, 0), GreenhouseParts.BRASS, pipe)
		cap.rotation.z = PI / 2.0
	var hangers := maxi(roundi(length / 1.8), 1) + 1
	for i: int in hangers:
		var x := lerpf(-half + 0.15, half - 0.15, float(i) / (hangers - 1))
		var strap := part(Shapes.tube(PackedVector3Array(GreenhouseParts.circle(0.021, 12)), 0.004, Blocks.material(GreenhouseParts.IRON), 6), Vector3(x, 0, 0), pipe)
		strap.rotation.y = PI / 2.0
		tube([Vector3(x, 0.02, 0), Vector3(x, hang, 0)], 0.005, GreenhouseParts.IRON, pipe)
		lathe([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.035, 0.012), Vector2(0, 0.012)], Vector3(x, hang - 0.012, 0), GreenhouseParts.IRON, pipe)
	var nozzles := maxi(roundi(length / SPACING), 1)
	for i: int in nozzles:
		var x := (i - (nozzles - 1) / 2.0) * length / nozzles
		for side: float in [-1.0, 1.0]:
			tube([Vector3(x, -0.008, side * 0.01), Vector3(x, -0.028, side * 0.035)], 0.008, GreenhouseParts.BRASS, pipe)
			tube([Vector3(x, -0.026, side * 0.033), Vector3(x, -0.037, side * 0.046)], 0.0125, GreenhouseParts.BRASS, pipe)
	GreenhouseParts.join(pipe, "mister %.2f %.2f" % [length, hang]).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC


func _make_mist() -> void:
	_mist = GPUParticles3D.new()
	_mist.amount = clampi(roundi(length * 13.0 * thickness), 8, 120)
	_mist.lifetime = 5.5
	_mist.emitting = false
	_mist.randomness = 0.5
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(length / 2.0 - 0.1, 0.03, 0.12)
	way.direction = Vector3(0, -1, 0)
	way.spread = 60.0
	way.initial_velocity_min = 0.25
	way.initial_velocity_max = 0.7
	way.damping_min = 0.12
	way.damping_max = 0.2
	way.gravity = Vector3(0.015, -0.07, 0.01)
	way.angle_max = 360.0
	way.angular_velocity_min = -9.0
	way.angular_velocity_max = 9.0
	way.scale_min = 0.6
	way.scale_max = 1.25
	way.scale_curve = _curve([Vector2(0, 0.16), Vector2(0.3, 0.65), Vector2(1, 1.35)])
	way.alpha_curve = _curve([Vector2(0, 0), Vector2(0.08, 1), Vector2(0.45, 0.6), Vector2(1, 0)])
	_mist.process_material = way
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 1.1
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_texture = GreenhouseParts.puff()
	paint.albedo_color = Color(0.72, 0.79, 0.8, 0.095)
	paint.vertex_color_use_as_albedo = true
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.billboard_keep_scale = true
	# Puffs that would fill the whole view fade out before they cost much.
	paint.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	paint.distance_fade_min_distance = 0.35
	paint.distance_fade_max_distance = 1.5
	quad.material = paint
	_mist.draw_pass_1 = quad
	_mist.visibility_aabb = AABB(Vector3(-length / 2.0 - 1, -3.0, -1.8), Vector3(length + 2, 3.6, 3.6))
	_mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mist)


func _make_drops() -> void:
	_drops = GPUParticles3D.new()
	_drops.amount = clampi(roundi(length * 2.0), 3, 16)
	_drops.lifetime = sqrt(2.0 * maxf(above, 0.3) / FALL)
	_drops.explosiveness = 0.0
	_drops.randomness = 1.0
	_drops.emitting = false
	var way := ParticleProcessMaterial.new()
	way.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	way.emission_box_extents = Vector3(length / 2.0 - 0.1, 0, 0.04)
	way.gravity = Vector3(0, -FALL, 0)
	way.initial_velocity_max = 0.0
	_drops.process_material = way
	var drop := SphereMesh.new()
	drop.radius = 0.0045
	drop.height = 0.022
	drop.radial_segments = 5
	drop.rings = 3
	drop.material = Blocks.material("#dbe8ea r0.05 a0.75")
	_drops.draw_pass_1 = drop
	_drops.visibility_aabb = AABB(Vector3(-length / 2.0, -above, -0.3), Vector3(length, above + 0.1, 0.6))
	_drops.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_drops)


static func _curve(points: Array[Vector2]) -> CurveTexture:
	var curve := Curve.new()
	curve.max_value = 2.0
	for point: Vector2 in points:
		curve.add_point(point)
	var made := CurveTexture.new()
	made.width = 64
	made.curve = curve
	return made
