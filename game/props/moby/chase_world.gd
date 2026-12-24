class_name MobyChaseWorld
extends Node3D
## The open sea of the chase: water, sky, light, spray and birds. It is made while the
## chase is played and freed afterwards, far below the building. MobyChaseHunt plays in it.
##
## Everything here is in this node's own space, where the calm sea is y 0. The shader and
## `height` add up the same waves, so whatever asks `height` rides them.

const MODELS := "res://art/models/moby_chase/"
const RINGS := 150
const SPOKES := 160
const FOAMS := 32
const LENGTHS: Array[float] = [61.0, 37.0, 21.0, 12.3, 7.1, 4.3] # Of each wave, in metres
const TURNS: Array[float] = [0.0, 0.42, -0.35, 0.8, -0.7, 0.25] # Away from straight to leeward (-Z)

## What the days look like. `waves` are heights in metres of the LENGTHS.
const WEATHERS: Dictionary[StringName, Dictionary] = {
	# "Smooth as oil": a long blue calm
	&"first": {
		"zenith": Color("1c5fae"), "horizon": Color("bcd6e6"), "sun": Color("fff0d2"), "sun_at": Vector2(48, 38), "glow": 1.0, "side": 0.15,
		"cloud_light": Color("ffffff"), "cloud_dark": Color("b9cbdc"), "cover": 0.34, "stars": 0.0, "moon": 0.0,
		"deep": Color("083a68"), "thin": Color("2f9fb0"), "foam": Color("f2fbfb"), "caps": 0.02, "ripple": 0.62, "haze": 900.0, "steep": 0.5,
		"light": 1.25, "ambient": Color("9fc4e4"), "ambient_energy": 0.75, "waves": [0.26, 0.13, 0.055, 0.03, 0.016, 0.010], "wind": 1.5,
	},
	# Wind, a big following sea, and light that comes and goes
	&"second": {
		"zenith": Color("3a5570"), "horizon": Color("aebcc2"), "sun": Color("ffe9c0"), "sun_at": Vector2(24, -28), "glow": 0.9, "side": 0.35,
		"cloud_light": Color("dfe5e6"), "cloud_dark": Color("5d6b78"), "cover": 0.66, "stars": 0.0, "moon": 0.0,
		"deep": Color("0a3038"), "thin": Color("3f9c8c"), "foam": Color("e9f0ee"), "caps": 0.30, "ripple": 1.25, "haze": 480.0, "steep": 0.85,
		"light": 0.95, "ambient": Color("93a7b4"), "ambient_energy": 0.8, "waves": [1.25, 0.66, 0.36, 0.17, 0.085, 0.045], "wind": 9.0,
	},
	# "Gold-beaten out to ages"
	&"third": {
		"zenith": Color("41719c"), "horizon": Color("f2dca6"), "sun": Color("ffd489"), "sun_at": Vector2(33, 14), "glow": 1.35, "side": 0.3,
		"cloud_light": Color("fff1cf"), "cloud_dark": Color("c2a988"), "cover": 0.42, "stars": 0.0, "moon": 0.0,
		"deep": Color("123f55"), "thin": Color("6db39a"), "foam": Color("fff6e0"), "caps": 0.14, "ripple": 1.0, "haze": 620.0, "steep": 0.7,
		"light": 1.35, "ambient": Color("d8c49c"), "ambient_energy": 0.75, "waves": [0.62, 0.36, 0.20, 0.10, 0.055, 0.03], "wind": 5.0,
	},
	# Between days, towed astern of the ship
	&"night": {
		"zenith": Color("0a1428"), "horizon": Color("26344a"), "sun": Color("b9cbe6"), "sun_at": Vector2(34, -24), "glow": 0.55, "side": 0.1,
		"cloud_light": Color("56657c"), "cloud_dark": Color("1c2536"), "cover": 0.36, "stars": 1.0, "moon": 1.0,
		"deep": Color("04101c"), "thin": Color("1c4a56"), "foam": Color("8ea2b4"), "caps": 0.0, "ripple": 0.7, "haze": 800.0, "steep": 0.5,
		"light": 0.32, "ambient": Color("3c5070"), "ambient_energy": 0.75, "waves": [0.34, 0.16, 0.07, 0.035, 0.02, 0.012], "wind": 2.0,
	},
	# "A soft and dirgelike main"
	&"dirge": {
		"zenith": Color("343a5c"), "horizon": Color("c07a5c"), "sun": Color("ff9c5c"), "sun_at": Vector2(4.5, 32), "glow": 0.9, "side": 0.85,
		"cloud_light": Color("e09a78"), "cloud_dark": Color("4a4560"), "cover": 0.46, "stars": 0.25, "moon": 0.0,
		"deep": Color("0a1c30"), "thin": Color("2f5f70"), "foam": Color("d8b8a4"), "caps": 0.0, "ripple": 0.45, "haze": 900.0, "steep": 0.4,
		"light": 0.7, "ambient": Color("6c6484"), "ambient_energy": 0.8, "waves": [0.30, 0.12, 0.04, 0.018, 0.01, 0.006], "wind": 0.8,
	},
	# What the player goes through on the way down from the ship, and back
	&"mist": {
		"zenith": Color("8fa0ae"), "horizon": Color("9fadb8"), "sun": Color("ffffff"), "sun_at": Vector2(40, 0), "glow": 0.0, "side": 0.0,
		"cloud_light": Color("a4b1bb"), "cloud_dark": Color("93a1ad"), "cover": 0.0, "stars": 0.0, "moon": 0.0,
		"deep": Color("33505c"), "thin": Color("4d7480"), "foam": Color("c4ced4"), "caps": 0.0, "ripple": 0.5, "haze": 14.0, "steep": 0.4,
		"light": 0.1, "ambient": Color("9fadb8"), "ambient_energy": 0.8, "waves": [0.2, 0.1, 0.05, 0.03, 0.016, 0.010], "wind": 1.0,
	},
}

static var _shapes: Dictionary[String, Mesh] = {}

var clock := 0.0
var weather: Dictionary = {}
var environment: Environment
var sun: DirectionalLight3D
var spray: MobyChaseSpray
var birds: MobyChaseFlock
var whale: MobyChaseWhale
## The boat's place on the sea and heading, for the shader. The sheet of water follows it.
var hull := Vector4(0, 0, 0, -1)
var hull_speed := 0.0
## A vortex: x, z, how wide, how deep.
var whirl := Vector4(0, 0, 1, 0)
## Places where the sea stands higher: x, z, how wide, how high.
var swells := PackedVector4Array([Vector4(), Vector4(), Vector4(), Vector4()])
## How clearly the whale shows below the surface, and how open his mouth is there.
var ghost := 0.0
var ghost_clear := 14.0
var ghost_shine := 1.0

var _sea_look: ShaderMaterial
var _sky_look: ShaderMaterial
var _sea: MeshInstance3D
var _dome: MeshInstance3D
var _waves := PackedVector4Array()
var _speeds := PackedFloat32Array()
var _foams := PackedVector4Array()
var _fades := PackedFloat32Array() # How much of its strength each foam loses a second
var _next_foam := 0
var _from: Dictionary = {}
var _to: Dictionary = {}
var _blend := 1.0
var _blend_seconds := 1.0
var _whirl_turn := 0.0


## A mesh from art/models/moby_chase/boat.glb by name.
static func shape(id: String) -> Mesh:
	if _shapes.is_empty():
		var scene := (load(MODELS + "boat.glb") as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "MeshInstance3D", true, false):
			_shapes[String(node.name)] = (node as MeshInstance3D).mesh
		scene.free()
	return _shapes[id]


## A new material for those meshes.
static func wood(wet := 0.0, grained := 1.0) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/props/moby/chase_wood.gdshader")
	made.set_shader_parameter(&"grain", load(MODELS + "grain.webp"))
	made.set_shader_parameter(&"wet", wet)
	made.set_shader_parameter(&"grained", grained)
	return made


## Adds one of the meshes to `parent`.
static func piece(id: String, parent: Node3D, material: Material, at := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = id
	node.mesh = shape(id)
	node.material_override = material
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.position = at
	parent.add_child(node, true)
	return node


## The way to the sun from its height and bearing in degrees, where 0 is over the bow (-Z).
static func _way_of(at: Vector2) -> Vector3:
	var up := deg_to_rad(at.x)
	var round_ := deg_to_rad(at.y)
	return Vector3(sin(round_) * cos(up), sin(up), -cos(round_) * cos(up))


func _init() -> void:
	name = "ChaseWorld"
	_waves.resize(LENGTHS.size())
	_speeds.resize(LENGTHS.size())
	for i: int in LENGTHS.size():
		_speeds[i] = sqrt(9.8 * TAU / LENGTHS[i])
	_foams.resize(FOAMS)
	_fades.resize(FOAMS)
	_make_sky()
	_make_sea()
	spray = MobyChaseSpray.new()
	add_child(spray)
	birds = MobyChaseFlock.new()
	add_child(birds)
	whale = MobyChaseWhale.make()
	add_child(whale)
	set_weather(&"first")


func _make_sky() -> void:
	_sky_look = ShaderMaterial.new()
	_sky_look.shader = load("res://game/props/moby/chase_sky.gdshader")
	_sky_look.set_shader_parameter(&"noise", load(MODELS + "sea.webp"))
	_sky_look.render_priority = -100
	var dome := SphereMesh.new()
	dome.radius = 3500.0
	dome.height = 7000.0
	dome.radial_segments = 32
	dome.rings = 20
	_dome = MeshInstance3D.new()
	_dome.name = "Sky"
	_dome.mesh = dome
	_dome.material_override = _sky_look
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dome)
	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42.0
	sun.shadow_bias = 0.04
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(sun)
	environment = Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_white = 6.0
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL


func _make_sea() -> void:
	_sea_look = ShaderMaterial.new()
	_sea_look.shader = load("res://game/props/moby/chase_sea.gdshader")
	_sea_look.set_shader_parameter(&"detail", load(MODELS + "sea.webp"))
	var points := PackedVector3Array()
	var triangles := PackedInt32Array()
	points.append(Vector3.ZERO)
	for i: int in RINGS:
		var r := 0.35 * pow(1.0575, i) + 0.10 * i
		for j: int in SPOKES:
			var a := TAU * (j + 0.5 * (i % 2)) / SPOKES
			points.append(Vector3(cos(a) * r, 0, sin(a) * r))
	for j: int in SPOKES:
		triangles.append_array([0, 1 + j, 1 + (j + 1) % SPOKES])
	for i: int in RINGS - 1:
		for j: int in SPOKES:
			var a := 1 + i * SPOKES + j
			var b := 1 + i * SPOKES + (j + 1) % SPOKES
			var c := a + SPOKES
			var d := b + SPOKES
			if i % 2 == 0:
				triangles.append_array([a, c, b, b, c, d])
			else:
				triangles.append_array([a, c, d, a, d, b])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = triangles
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_sea = MeshInstance3D.new()
	_sea.name = "Sea"
	_sea.mesh = mesh
	_sea.material_override = _sea_look
	_sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sea.custom_aabb = AABB(Vector3(-3000, -30, -3000), Vector3(6000, 60, 6000))
	add_child(_sea)


## Changes the weather, over some seconds or at once.
func set_weather(id: StringName, seconds := 0.0) -> void:
	_to = WEATHERS[id]
	_from = weather.duplicate(true) if not weather.is_empty() else _to
	_blend = 0.0 if seconds > 0.0 else 1.0
	_blend_seconds = maxf(seconds, 0.01)
	_show_weather()


func tick(delta: float) -> void:
	clock += delta
	if _blend < 1.0:
		_blend = minf(_blend + delta / _blend_seconds, 1.0)
		_show_weather()
	_whirl_turn += delta * 1.5
	for i: int in FOAMS:
		if _foams[i].w > 0.0:
			_foams[i].w = maxf(_foams[i].w - _fades[i] * delta, 0.0)
			_foams[i].z += delta * 0.25
	spray.tick(delta, Vector3(0.3, 0.2, -1.0).normalized() * float(weather.wind) * 0.5)
	if birds.visible:
		birds.tick(delta)
	_dome.position = Vector3(hull.x, 0, hull.y)
	_sea.position = Vector3(hull.x, 0, hull.y)
	_sky_look.set_shader_parameter(&"clock", clock)
	for pair: Array in [[&"clock", clock], [&"foams", _foams], [&"swells", swells], [&"whirl", whirl], [&"whirl_turn", _whirl_turn], [&"hull", hull],
			[&"hull_speed", hull_speed], [&"ghost", ghost], [&"ghost_clear", ghost_clear], [&"ghost_jaw", whale.jaw], [&"ghost_shine", ghost_shine]]:
		_sea_look.set_shader_parameter(pair[0], pair[1])
	if ghost > 0.0:
		_sea_look.set_shader_parameter(&"ghost_from", (global_transform.affine_inverse() * whale.global_transform).affine_inverse())


## Foam that lies on the sea and fades.
func foam(at: Vector3, reach: float, strength: float, seconds: float) -> void:
	_foams[_next_foam] = Vector4(at.x, at.z, reach, strength)
	_fades[_next_foam] = strength / maxf(seconds, 0.1)
	_next_foam = (_next_foam + 1) % FOAMS


func clear() -> void:
	_foams.fill(Vector4())
	swells.fill(Vector4())
	whirl = Vector4(0, 0, 1, 0)
	ghost = 0.0
	ghost_clear = 14.0
	ghost_shine = 1.0
	spray.clear()


## How high the sea stands at a place.
func height(x: float, z: float) -> float:
	var at := Vector2(x, z)
	var steep: float = weather.steep
	var pull := 0.0
	var way := at - Vector2(whirl.x, whirl.y)
	var near := way.length_squared() / (whirl.z * whirl.z)
	if whirl.w > 0.01:
		pull = exp(-near * 1.4)
	# The waves also slide the water sideways, so look for the drop that ends up here.
	var from := at
	var rise := 0.0
	for pass_: int in 3:
		var slid := Vector2.ZERO
		rise = 0.0
		for i: int in _waves.size():
			var q := _waves[i]
			var phase := q.z * (q.x * from.x + q.y * from.y) - _speeds[i] * clock
			var a := q.w * (1.0 - 0.8 * pull)
			slid += Vector2(q.x, q.y) * steep * a * cos(phase)
			rise += a * sin(phase)
		from = at - slid
	for q: Vector4 in swells:
		if q.w != 0.0:
			rise += q.w * exp(-Vector2(at.x - q.x, at.y - q.y).length_squared() / (q.z * q.z))
	if whirl.w > 0.01:
		rise -= whirl.w * exp(-near * 5.0)
	return rise


## Where something floats that is `length` by `width`, heading `yaw`.
func afloat(at: Vector3, yaw: float, length: float, width: float) -> Transform3D:
	var ahead := Vector3(-sin(yaw), 0, -cos(yaw))
	var right := Vector3(cos(yaw), 0, -sin(yaw))
	var bow := height(at.x + ahead.x * length * 0.4, at.z + ahead.z * length * 0.4)
	var stern := height(at.x - ahead.x * length * 0.4, at.z - ahead.z * length * 0.4)
	var one := height(at.x + right.x * width, at.z + right.z * width)
	var other := height(at.x - right.x * width, at.z - right.z * width)
	var forward := (ahead * length * 0.8 + Vector3.UP * (bow - stern)).normalized()
	var side := (right * width * 2.0 + Vector3.UP * (one - other)).normalized()
	var up := side.cross(forward).normalized()
	return Transform3D(Basis(forward.cross(up).normalized(), up, -forward), Vector3(at.x, (bow + stern + one + other) * 0.25, at.z))


func _show_weather() -> void:
	var t := smoothstep(0.0, 1.0, _blend)
	for key: String in _to:
		var a: Variant = _from[key]
		var b: Variant = _to[key]
		if b is Array:
			var mixed: Array[float] = []
			for i: int in (b as Array).size():
				mixed.append(lerpf(a[i], b[i], t))
			weather[key] = mixed
		else:
			weather[key] = lerp(a, b, t)
	for i: int in LENGTHS.size():
		var turn := TURNS[i]
		_waves[i] = Vector4(sin(turn), -cos(turn), TAU / LENGTHS[i], weather.waves[i])
	var way := _way_of(weather.sun_at)
	for look: ShaderMaterial in [_sky_look, _sea_look]:
		look.set_shader_parameter(&"zenith", weather.zenith)
		look.set_shader_parameter(&"horizon", weather.horizon)
		look.set_shader_parameter(&"sun_color", weather.sun)
		look.set_shader_parameter(&"sun_way", way)
		look.set_shader_parameter(&"sun_glow", weather.glow)
		look.set_shader_parameter(&"dusk_side", weather.side)
	for id: StringName in [&"cloud_light", &"cloud_dark", &"cover", &"stars", &"moon"]:
		_sky_look.set_shader_parameter(id, weather[String(id)])
	for id: StringName in [&"deep", &"thin", &"caps", &"ripple", &"haze", &"steep"]:
		_sea_look.set_shader_parameter(id, weather[String(id)])
	_sea_look.set_shader_parameter(&"foam_color", weather.foam)
	_sea_look.set_shader_parameter(&"waves", _waves)
	_sea_look.set_shader_parameter(&"speeds", _speeds)
	sun.basis = Basis.looking_at(-way, Vector3.UP if absf(way.y) < 0.99 else Vector3.RIGHT)
	sun.light_color = weather.sun
	sun.light_energy = weather.light
	environment.background_color = weather.horizon
	environment.ambient_light_color = weather.ambient
	environment.ambient_light_energy = weather.ambient_energy
	environment.fog_light_color = weather.horizon
	environment.fog_density = 0.75 / float(weather.haze)
	var spray_look := spray.material_override as ShaderMaterial if spray != null else null
	if spray_look != null:
		var bright := (weather.foam as Color).lerp(weather.sun, 0.25)
		var energy := clampf(float(weather.light), 0.25, 1.1)
		spray_look.set_shader_parameter(&"light", bright * Color(energy, energy, energy))
		spray_look.set_shader_parameter(&"dark", (weather.ambient as Color).lerp(weather.foam, 0.35) * Color(energy, energy, energy) * 0.9)
