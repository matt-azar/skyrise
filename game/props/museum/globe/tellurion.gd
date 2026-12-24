extends Prop
## A brass model of the Sun, Earth and Moon, worked by a crank. The shadows fall
## where they should, so an eclipse happens when the three line up.

const HEIGHT := 1.32
const ORBIT := 0.42
const MOON_ORBIT := 0.13
const EARTH := 0.036
const MOON := 0.012
const TILT := 30.0 # The real path tilts 5 degrees. At this scale that would never miss.
const MONTH := 27.32
const YEAR := 365.25
const NODES := 6798.0 # Days for the Moon's path to swing round.
const CRANK := 12.0 # Days in one turn of the handle.

var day := 300.0

var _earth_arm: Node3D
var _earth: MeshInstance3D
var _moon: MeshInstance3D
var _wire: Node3D
var _crank: Node3D
var _station: PropStation
var _speed := 0.0
var _tick := 0
var _said := ""


func _ready() -> void:
	remember()
	ball(0.075, Vector3(0, HEIGHT, 0), "#ffd890 g3.2")
	var glow := lamp(Vector3(0, HEIGHT, 0), Color("ffc878"), 0.7, 2.4)
	glow.light_specular = 0.6
	_earth_arm = pivot(Vector3(0, HEIGHT, 0))
	tube([Vector3(0, -0.2, 0), Vector3(ORBIT, -0.2, 0), Vector3(ORBIT, -EARTH, 0)], 0.006, "museum_brass", _earth_arm)
	cylinder(0.05, 0.014, Vector3(ORBIT, -0.19, 0), "museum_brass", _earth_arm)
	cylinder(0.035, 0.03, Vector3(0, -0.2, 0), "museum_brass", _earth_arm)
	_earth = _world(EARTH, "earth")
	await FloorManager.breathe(self)
	_moon = _world(MOON, "moon")
	await FloorManager.breathe(self)
	(_earth.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("other_radius", MOON)
	(_moon.mesh.surface_get_material(0) as ShaderMaterial).set_shader_parameter("other_radius", EARTH)
	_wire = pivot(Vector3.ZERO)
	var ring: Array[Vector3] = []
	for i: int in 37:
		ring.append(Vector3(cos(TAU * i / 36.0), 0, sin(TAU * i / 36.0)) * MOON_ORBIT)
	tube(ring, 0.0014, "museum_brass", _wire)
	await FloorManager.breathe(self)
	_crank = pivot(Vector3(0, 0.98, 0.4))
	cylinder(0.012, 0.09, Vector3(0, 0, 0.02), "museum_brass", _crank).rotation.x = PI / 2.0
	rounded(Vector3(0.02, 0.13, 0.012), 0.005, Vector3(0, 0.05, 0.065), "museum_brass", _crank)
	cylinder(0.013, 0.07, Vector3(0, 0.105, 0.1), "museum_walnut", _crank).rotation.x = PI / 2.0
	_station = station("Turn the crank", "[A] [D]  Turn the crank", Vector3(1.0, 0.8, 0.9), Vector3(0, 1.2, 0.05),
			Vector3(0, 1.72, 0.98), Vector3(0, HEIGHT - 0.06, 0))
	_station.field_of_view = 50.0
	_place()


func _process(delta: float) -> void:
	var push := _station.stick().x
	_speed = move_toward(_speed, push * 1.1, delta * 3.0)
	if absf(_speed) < 0.001:
		return
	# It drags a little where the shadows meet, so they are easy to stop on.
	var pace := 0.3 if not eclipse().is_empty() else 1.0
	day = fposmod(day + _speed * pace * CRANK * delta, NODES)
	var tick := floori(day * 2.0)
	if tick != _tick:
		_tick = tick
		sound("museum_crank", Vector3(0, 0.98, 0.4), -16.0, randf_range(0.95, 1.05))
	_place()
	var now := describe()
	if now != _said:
		_said = now
		Captions.say(self, now, 4.0)


## "Sun" or "Moon" while that one is being eclipsed, or nothing.
func eclipse() -> String:
	var earth := earth_at()
	var moon := moon_at()
	var away := earth.normalized()
	var along := (moon - earth).dot(away)
	var aside := ((moon - earth) - away * along).length()
	if along < 0.0 and aside < EARTH * 0.9:
		return "Sun"
	if along > 0.0 and aside < EARTH * 0.8:
		return "Moon"
	return ""


## From 0 at new moon to 0.5 at full moon.
func phase() -> float:
	return fposmod(day / MONTH - day / YEAR, 1.0)


func describe() -> String:
	match eclipse():
		"Sun":
			return "New moon. Its shadow touches the Earth: an eclipse of the Sun."
		"Moon":
			return "Full moon, inside the Earth's shadow: an eclipse of the Moon."
	return ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"][
			int(phase() * 8.0 + 0.5) % 8]


func earth_at() -> Vector3:
	var angle := TAU * day / YEAR
	return Vector3(cos(angle), 0, -sin(angle)) * ORBIT


func moon_at() -> Vector3:
	var angle := TAU * day / MONTH + PI # New at day 0.
	return earth_at() + _moon_path() * (Vector3(cos(angle), 0, -sin(angle)) * MOON_ORBIT)


func capture() -> Dictionary:
	return {"day": day}


func restore(state: Dictionary) -> void:
	day = state.get("day", day)
	_place()


func _moon_path() -> Basis:
	var node := -TAU * day / NODES + 0.4
	return Basis(Vector3(cos(node), 0, -sin(node)), deg_to_rad(TILT))


func _place() -> void:
	var middle := Vector3(0, HEIGHT, 0)
	_earth_arm.rotation.y = TAU * day / YEAR
	_earth.position = middle + earth_at()
	_earth.basis = Basis(Vector3.BACK, deg_to_rad(-23.4)) * Basis(Vector3.UP, day * 0.9)
	_moon.position = middle + moon_at()
	_moon.rotation.y = TAU * day / MONTH
	_wire.position = middle + earth_at()
	_wire.basis = _moon_path()
	_crank.rotation.z = -TAU * day / CRANK
	for pair: Array in [[_earth, _moon], [_moon, _earth]]:
		var paint := (pair[0] as MeshInstance3D).mesh.surface_get_material(0) as ShaderMaterial
		paint.set_shader_parameter("lamp_at", to_global(middle))
		paint.set_shader_parameter("other_at", to_global((pair[1] as Node3D).position))


func _world(radius: float, id: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 40
	mesh.rings = 20
	var paint := ShaderMaterial.new()
	paint.shader = load("res://game/props/museum/globe/tellurion.gdshader") as Shader
	paint.set_shader_parameter("map", load("res://art/textures/museum_%s/color.jpg" % id))
	mesh.material = paint
	return part(mesh, Vector3.ZERO)
