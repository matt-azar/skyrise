extends Prop
## A brass model of the planets. Turning the crank runs the years forward or
## back. Sizes and distances are squeezed to fit, but the timing is right.

## Name, arm length, ball radius, days for one orbit, degrees along it at noon on
## January 1, 2000, and paint.
const PLANETS: Array[Array] = [
	["Mercury", 0.15, 0.013, 87.969, 252.25, "#8f8a82 r0.35 m0.4"],
	["Venus", 0.215, 0.021, 224.701, 181.98, "#d9c08a r0.3 m0.3"],
	["Earth", 0.295, 0.023, 365.256, 100.46, "#2f62a8 r0.2"],
	["Mars", 0.375, 0.016, 686.98, 355.45, "#b04a28 r0.4"],
	["Jupiter", 0.485, 0.052, 4332.59, 34.40, "#c8a27a r0.3"],
	["Saturn", 0.615, 0.043, 10759.22, 49.94, "#d8bf86 r0.3"],
	["Uranus", 0.735, 0.032, 30685.4, 313.23, "#8fc4c8 r0.3"],
	["Neptune", 0.835, 0.031, 60189.0, 304.88, "#3f5fc0 r0.3"],
]
const EPOCH := 946728000.0 # Noon on January 1, 2000, in Unix seconds.
const DAY := 86400.0
const FIRST := -146097.0 # The year 1600. The dial goes no further.
const LAST := 146097.0
const START := -25050.0 # June 1931, when the museum moved in.

## Days since noon on January 1, 2000.
var days := START

var _arms: Array[Node3D] = []
var _moon: Node3D
var _crank: Node3D
var _date: Label3D
var _speed := 0.0
var _station: PropStation
var _clicked := 0.0


func _ready() -> void:
	remember()
	var middle := pivot(Vector3(0, 1.12, 0))
	var sun := StandardMaterial3D.new()
	sun.albedo_color = Color("f3c65a")
	sun.metallic = 0.6
	sun.roughness = 0.25
	sun.emission_enabled = true
	sun.emission = Color("ffb84a")
	sun.emission_energy_multiplier = 0.7
	ball(0.085, Vector3.ZERO, "#f3c65a", middle).material_override = sun
	lamp(Vector3(0, 1.3, 0), Color("ffd08a"), 0.9, 1.8)
	for i: int in PLANETS.size():
		var planet: Array = PLANETS[i]
		var arm := pivot(Vector3(0, -0.13 - 0.017 * i, 0), middle)
		var reach: float = planet[1]
		var lift := 0.13 + 0.017 * i
		tube([Vector3.ZERO, Vector3(reach - 0.02, 0, 0), Vector3(reach, 0.02, 0), Vector3(reach, lift, 0)], 0.0045, "museum_brass", arm)
		cylinder(0.034 - i * 0.0005, 0.013, Vector3.ZERO, "museum_brass", arm)
		ball(planet[2], Vector3(reach, lift, 0), planet[5], arm)
		if planet[0] == "Saturn":
			var ring := lathe([Vector2(0.058, 0), Vector2(0.088, 0), Vector2(0.088, 0.002), Vector2(0.058, 0.002)], Vector3(reach, lift, 0), "#bfa56c r0.3 m0.5", arm)
			ring.rotation.z = 0.45
		if planet[0] == "Earth":
			_moon = pivot(Vector3(reach, lift, 0), arm)
			tube([Vector3.ZERO, Vector3(0.048, 0, 0)], 0.0016, "museum_brass", _moon)
			ball(0.007, Vector3(0.048, 0, 0), "#cfccc4 r0.6", _moon)
		_arms.append(arm)
	_crank = pivot(Vector3(0.45, 0.72, 0.86))
	cylinder(0.02, 0.06, Vector3.ZERO, "museum_brass", _crank).rotation.x = PI / 2.0
	rounded(Vector3(0.024, 0.17, 0.014), 0.006, Vector3(0, 0.07, 0.03), "museum_brass", _crank)
	cylinder(0.015, 0.08, Vector3(0, 0.145, 0.075), "museum_walnut", _crank).rotation.x = PI / 2.0
	var plate := rounded(Vector3(0.5, 0.11, 0.02), 0.006, Vector3(0, 0.83, 0.93), "museum_brass")
	plate.rotation.x = deg_to_rad(-48)
	box(Vector3(0.47, 0.085, 0.004), Vector3(0, 0, 0.01), "#efe6cf r0.7", plate)
	_date = words("", 0.046, Vector3(0, 0, 0.013), Color("2a2018"), "typed", plate)
	_station = station("Turn the crank", "[A] [D]  Turn back or forward      [Shift]  Faster      [Esc]  Step back",
			Vector3(0.9, 0.5, 0.3), Vector3(0, 0.75, 0.82), Vector3(0, 1.9, 1.42), Vector3(0, 0.88, 0.16))
	_station.field_of_view = 66.0
	_station.began.connect(func() -> void:
		fact("museum/orrery")
		set_process(true))
	set_process(false)
	_place()


func _process(delta: float) -> void:
	var push := _station.stick().x
	var fastest := 900.0 if Input.is_action_pressed(&"sprint") else 45.0
	_speed = lerpf(_speed, push * fastest, 1.0 - exp(-3.0 * delta))
	if not _station.in_use() and absf(_speed) < 0.2:
		_speed = 0.0
		set_process(false)
		return
	if absf(_speed) < 0.01:
		return
	advance(_speed * delta)
	_crank.rotation.z -= signf(_speed) * minf(absf(_speed) / 9.0, 11.0) * delta
	_clicked += absf(_speed) / fastest * delta
	if _clicked > 0.13:
		_clicked = 0.0
		sound("museum_ratchet", Vector3(0.4, 0.7, 0.7), -18.0, randf_range(0.95, 1.05))


func advance(more: float) -> void:
	days = clampf(days + more, FIRST, LAST)
	_place()


## Where a planet stands on its orbit, in degrees.
func longitude(planet: int) -> float:
	return fposmod(float(PLANETS[planet][4]) + 360.0 * days / float(PLANETS[planet][3]), 360.0)


func date_text() -> String:
	var date := Time.get_datetime_dict_from_unix_time(int(EPOCH + days * DAY))
	const MONTHS: Array[String] = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
	return "%s %d, %d" % [MONTHS[int(date.month) - 1], date.day, date.year]


func capture() -> Dictionary:
	return {"days": days}


func restore(state: Dictionary) -> void:
	days = float(state.get("days", START))
	_place()


func _place() -> void:
	for i: int in _arms.size():
		_arms[i].rotation.y = deg_to_rad(longitude(i)) # Counter-clockwise from above, as in the sky from the north.
	_moon.rotation.y = TAU * fposmod(days / 27.3217, 1.0) - _arms[2].rotation.y
	_date.text = date_text()
