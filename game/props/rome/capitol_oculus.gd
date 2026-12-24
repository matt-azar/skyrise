class_name RomeCapitolOculus
extends Prop
## The eye in the ceiling, with two pierced bronze shutters worked by a chain. With them
## open the rain comes in, and so can the lightning. The origin is in the middle of the
## hole, level with the soffit.

signal moved(open: bool)

const RADIUS := 1.3
const FLOOR := -7.05
const CHAIN := Vector3(-2.45, 0, 2.3)
const SECONDS := 2.0

var is_open := false

var _leaves: Array[Node3D] = []
var _rain: CPUParticles3D
var _patter: AudioStreamPlayer3D
var _light: SpotLight3D
var _shaft: ShaderMaterial
var _pull: Node3D
var _arcs: Array[MeshInstance3D] = []
var _tween: Tween


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(RADIUS * side, -0.04, 0))
		part(_grille(-side), Vector3.ZERO, hinge)
		_leaves.append(hinge)
	# The chain, over a ring in the soffit
	var links: Array = [[Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, FLOOR + 1.62, 0)]), 0.007, Blocks.material("#4a3a24 r0.5 m0.8"), 5), Transform3D.IDENTITY]]
	var ring := PackedVector3Array()
	for i: int in 17:
		ring.append(Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0) * 0.075)
	links.append([Shapes.tube(ring, 0.011, Blocks.material(RomeCapitol.GOLD), 6), Transform3D(Basis.IDENTITY, Vector3(0, FLOOR + 1.545, 0))])
	for i: int in 26:
		links.append([Blocks.rounded_mesh(Vector3(0.012, 0.05, 0.026), 0.005, "#4a3a24 r0.5 m0.8"), Transform3D(Basis(Vector3.UP, PI / 2.0 * (i % 2)), Vector3(0, FLOOR + 1.68 + i * 0.05, 0))])
	_pull = pivot(CHAIN)
	part(RomeCapitol.joined(links), Vector3.ZERO, _pull).visibility_range_end = 0.0
	handle("Haul on the chain", Vector3(0.24, 0.6, 0.24), CHAIN + Vector3(0, FLOOR + 1.6, 0), func(_player: Player) -> void: swing(not is_open))
	_shaft = ShaderMaterial.new()
	_shaft.shader = load("res://game/props/rome/capitol_shaft.gdshader") as Shader
	var beam := CylinderMesh.new()
	beam.top_radius = RADIUS - 0.08
	beam.bottom_radius = RADIUS + 0.35
	beam.height = -FLOOR - 0.02
	beam.cap_top = false
	beam.cap_bottom = false
	beam.radial_segments = 48
	beam.material = _shaft
	part(beam, Vector3(0, FLOOR / 2.0, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_light = SpotLight3D.new()
	_light.light_color = Color("a9bfe6")
	_light.rotation.x = -PI / 2.0
	_light.position.y = 0.5
	_light.spot_range = 9.0
	_light.spot_angle = 15.0
	_light.spot_attenuation = 0.4
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 18.0
	add_child(_light)
	_make_rain()
	_patter = loop("loop_rome_capitol_rain", Vector3(0, FLOOR, 0), -14.0, 12.0)
	remember()
	_show(is_open)


func _enter_tree() -> void:
	var rome := Rome.of(self)
	if rome != null and not rome.weather_changed.is_connected(_on_weather):
		rome.weather_changed.connect(_on_weather)


func swing(open: bool) -> void:
	is_open = open
	sound("rome_capitol_hatch", CHAIN + Vector3(0, -3.0, 0), -2.0, 1.0 if open else 1.08)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN if open else Tween.EASE_OUT)
	for i: int in 2:
		_tween.tween_property(_leaves[i], ^"rotation:z", _angle(i, open), SECONDS)
	var tug := create_tween()
	tug.tween_property(_pull, ^"position:y", -0.18, 0.25)
	tug.tween_property(_pull, ^"position:y", 0.0, 0.9)
	_weather()
	moved.emit(open)


## Blue fire crawling once round the bronze rim.
func spark() -> void:
	for old: MeshInstance3D in _arcs:
		old.queue_free()
	_arcs.clear()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.albedo_color = Color(0.55, 0.75, 1.0, 1.0)
	for k: int in 7:
		var path := PackedVector3Array()
		var from := TAU * k / 7.0
		for i: int in 9:
			var turned := from + i * 0.13
			path.append(Vector3(cos(turned), 0, sin(turned)) * (RADIUS + randf_range(-0.1, 0.06)) + Vector3(0, randf_range(-0.16, 0.02), 0))
		_arcs.append(part(Shapes.tube(path, 0.007, glow, 4), Vector3.ZERO))
	var fade := create_tween()
	fade.tween_property(glow, ^"albedo_color:a", 0.0, 2.2).set_ease(Tween.EASE_IN)
	fade.tween_callback(func() -> void:
		for arc: MeshInstance3D in _arcs:
			arc.queue_free()
		_arcs.clear())


func _angle(leaf: int, open: bool) -> float:
	return (deg_to_rad(82.0) * (-1.0 if leaf == 0 else 1.0)) if open else 0.0


func _show(open: bool) -> void:
	is_open = open
	for i: int in 2:
		_leaves[i].rotation.z = _angle(i, open)
	_weather()
	moved.emit(open)


func _on_weather(_storm: float) -> void:
	_weather()


func _weather() -> void:
	if _rain == null:
		return
	var rome := Rome.of(self)
	var wet := is_open and (rome == null or rome.storm > 0.35)
	_rain.emitting = wet
	if wet and not _patter.playing:
		_patter.play()
	elif not wet:
		_patter.stop()
	_shaft.set_shader_parameter(&"strength", 0.1 if is_open else 0.05)
	_light.light_energy = 2.4 if is_open else 1.0


## Half of a round grille, reaching from its hinge toward the middle (`way` is 1 to the east).
func _grille(way: float) -> Mesh:
	var bronze := Blocks.material(RomeCapitol.BRONZE)
	var parts: Array = []
	var middle := Vector3(RADIUS * way, 0, 0)
	for radius: float in [1.24, 0.82, 0.4]:
		var bend := PackedVector3Array()
		for i: int in 25:
			var turned := PI * i / 24.0
			bend.append(middle + Vector3(-sin(turned) * way * radius, 0, cos(turned) * radius))
		parts.append([Shapes.tube(bend, 0.024 if radius > 1.0 else 0.016, bronze, 6), Transform3D.IDENTITY])
	for i: int in 9:
		var turned := PI * i / 8.0
		var ray := Vector3(-sin(turned) * way, 0, cos(turned))
		parts.append([Shapes.tube(PackedVector3Array([middle + ray * (0.02 if i % 2 == 0 else 0.4), middle + ray * 1.24]), 0.015, bronze, 6), Transform3D.IDENTITY])
		if i % 2 == 1:
			parts.append([Shapes.sphere(Vector3(0.09, 0.05, 0.09), Blocks.material(RomeCapitol.GOLD), 8), Transform3D(Basis.IDENTITY, middle + ray * 0.61)])
	parts.append([Blocks.rounded_mesh(Vector3(0.05, 0.05, 2.5), 0.015, RomeCapitol.BRONZE), Transform3D(Basis.IDENTITY, middle - Vector3(0.026 * way, 0, 0))])
	return RomeCapitol.joined(parts)


func _make_rain() -> void:
	_rain = CPUParticles3D.new()
	_rain.amount = 110
	_rain.lifetime = 0.95
	_rain.preprocess = 1.0
	_rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_rain.emission_sphere_radius = 1.0
	_rain.position.y = 0.6
	_rain.direction = Vector3.DOWN
	_rain.spread = 0.5
	_rain.initial_velocity_min = 6.5
	_rain.initial_velocity_max = 7.5
	_rain.gravity = Vector3(0, -2.0, 0)
	var drop := BoxMesh.new()
	drop.size = Vector3(0.004, 0.2, 0.004)
	drop.material = Blocks.material("#a9bfe6 r0.2 g0.35 a0.35")
	_rain.mesh = drop
	_rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rain.visibility_aabb = AABB(Vector3(-1.4, -8, -1.4), Vector3(2.8, 8.6, 2.8))
	add_child(_rain)


func capture() -> Dictionary:
	return {"open": is_open}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("open", is_open)))
