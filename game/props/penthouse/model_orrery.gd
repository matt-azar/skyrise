extends Prop
## A hand-cranked brass orrery. Every planet stands where it really stood on the
## date on the dial, and goes round at its true rate. The tenth arm isn't on the
## maker's plate: it has a small tower on it, and it points at whoever is near.

## Name, days in a year, where it was on January 1, 2000 (degrees), arm, size, color.
const PLANETS: Array[Array] = [
	["Mercury", 87.969, 252.25, 0.15, 0.022, "#8a7a68 r0.5"],
	["Venus", 224.701, 181.98, 0.22, 0.034, "#d8b878 r0.35"],
	["Earth", 365.256, 100.46, 0.31, 0.036, "#2f6a78 r0.3"],
	["Mars", 686.98, 355.45, 0.39, 0.027, "#a04a28 r0.5"],
	["Jupiter", 4332.59, 34.4, 0.5, 0.078, "#c89868 r0.4"],
	["Saturn", 10759.22, 49.94, 0.63, 0.064, "#d0b47c r0.4"],
	["Uranus", 30688.5, 313.23, 0.74, 0.046, "#8ab8b0 r0.3"],
	["Neptune", 60182.0, 304.88, 0.83, 0.045, "#3a5a8a r0.3"],
	["Pluto", 90560.0, 238.93, 0.91, 0.018, "#6a5a50 r0.6"],
]
const START := -24838.0 # December 31, 1931, in days from January 1, 2000.
const EPOCH_UNIX := 946684800
const DAYS_PER_TURN := 10.0
const HUB := 0.9
const DAYS: Array[String] = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
const MONTHS: Array[String] = ["", "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

var days := START

var _speed := 0.0 # Turns of the crank each second.
var _held_for := 0.0
var _arms: Array[Node3D] = []
var _moon: Node3D
var _tenth: Node3D
var _crank: Node3D
var _date: Label3D
var _station: PropStation
var _ratchet: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	for i: int in PLANETS.size():
		var planet := PLANETS[i]
		var arm := pivot(Vector3(0, HUB + 0.2 - i * 0.016, 0))
		var out: float = planet[3]
		var ball_size: float = planet[4]
		cylinder(0.022 + i * 0.004, 0.012, Vector3.ZERO, "pent_brass", arm)
		tube([Vector3(0.01, 0, 0), Vector3(out - 0.02, 0, 0), Vector3(out, 0.02, 0), Vector3(out, 0.27 + i * 0.016 - ball_size, 0)], 0.005, "pent_brass", arm)
		var globe := part(Shapes.sphere(Vector3.ONE * ball_size * 2.0, Blocks.material(planet[5])), Vector3(out, 0.27 + i * 0.016, 0), arm)
		if planet[0] == "Saturn":
			var hoop := part(Shapes.lathe(PackedVector2Array([Vector2(0.085, 0), Vector2(0.125, 0), Vector2(0.125, 0.003), Vector2(0.085, 0.003), Vector2(0.085, 0)]), Blocks.material("pent_brass"), 36), Vector3.ZERO, globe)
			hoop.rotation = Vector3(0.45, 0, 0.1)
		elif planet[0] == "Earth":
			_moon = pivot(Vector3.ZERO, globe)
			tube([Vector3(0.03, 0, 0), Vector3(0.062, 0.012, 0)], 0.0018, "pent_brass", _moon)
			ball(0.01, Vector3(0.068, 0.013, 0), "#d8d0c0 r0.7", _moon)
		_arms.append(arm)
	_tenth = pivot(Vector3(0, HUB + 0.04, 0))
	tube([Vector3(0, 0, 0.02), Vector3(0, 0, 0.93), Vector3(0, 0.02, 0.96), Vector3(0, 0.26, 0.96)], 0.005, "#4a5a50 m0.7 r0.5", _tenth)
	for step: int in 3:
		box(Vector3(0.036 - step * 0.01, 0.034, 0.036 - step * 0.01), Vector3(0, 0.275 + step * 0.032, 0.96), "#4a5a50 m0.7 r0.5", _tenth)
	box(Vector3(0.006, 0.006, 0.002), Vector3(0, 0.335, 0.9695), "#ffc87a g6", _tenth)
	# The sun is a lamp under a brass star.
	ball(0.075, Vector3(0, HUB + 0.48, 0), "#ffcf80 g3.2")
	for i: int in 12:
		var ray := box(Vector3(0.008, 0.055 if i % 2 == 0 else 0.03, 0.003), Vector3(0, HUB + 0.48, 0), "pent_brass")
		ray.rotation.y = 0.0
		ray.transform = Transform3D(Basis(Vector3.BACK, TAU * i / 12.0), Vector3(0, HUB + 0.48, 0)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.11 if i % 2 == 0 else 0.1, 0))
	lamp(Vector3(0, HUB + 0.52, 0), Color("ffc07a"), 0.9, 3.2)
	_crank = pivot(Vector3(0, 0.79, 0.51))
	var axle := cylinder(0.012, 0.12, Vector3(0, 0, -0.03), "pent_brass", _crank)
	axle.rotation.x = PI / 2.0
	rounded(Vector3(0.024, 0.13, 0.012), 0.005, Vector3(0, 0.055, 0.03), "pent_brass", _crank)
	var grip := cylinder(0.014, 0.07, Vector3(0, 0.11, 0.065), "pent_walnut", _crank)
	grip.rotation.x = PI / 2.0
	_date = words("", 0.034, Vector3(0, 0.71, 0.4835), Color("ffd9a0"), "serif")
	_station = station("Turn the crank", "[D]  Turn forward   [A]  Turn back   [Esc]  Let go", Vector3(0.5, 0.5, 0.3), Vector3(0, 0.78, 0.52), Vector3(0, 1.72, 1.36), Vector3(0, 0.98, 0.05))
	_station.finished.connect(func() -> void: _held_for = 0.0)
	_ratchet = loop("loop_penthouse_orrery", Vector3(0, 0.8, 0.4), -60.0, 8.0)
	Blocks.light_from_probes(self)
	_show()


func capture() -> Variant:
	return days


func restore(state: Variant) -> void:
	days = float(state)
	_show()


func _process(delta: float) -> void:
	if not _station.in_use() and absf(_speed) < 0.001 and not PenthouseModelKit.near(self, 5.0):
		return
	_follow(delta)
	var push := _station.stick().x
	_held_for = _held_for + delta if absf(push) > 0.1 else 0.0
	# The longer it is turned the faster it goes, up to about a year a second.
	var goal := push * minf(1.2 + _held_for * _held_for * 1.4, 36.0)
	_speed = lerpf(_speed, goal, 1.0 - exp(-(3.0 if push != 0.0 else 1.8) * delta))
	if absf(_speed) < 0.01:
		if _ratchet.playing:
			_ratchet.stop()
		_speed = 0.0
		return
	if not _ratchet.playing:
		_ratchet.play()
	_ratchet.volume_db = linear_to_db(clampf(absf(_speed) * 0.4, 0.02, 0.5))
	_ratchet.pitch_scale = clampf(0.6 + absf(_speed) * 0.2, 0.6, 1.7)
	days += _speed * DAYS_PER_TURN * delta
	_crank.rotation.z = fposmod(_crank.rotation.z - clampf(_speed, -2.2, 2.2) * TAU * delta, TAU)
	_show()


## The tenth arm turns after the player, too slowly to be caught at it.
func _follow(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var to := to_local(player.global_position)
	# It moves off the date while someone reads it.
	_tenth.rotation.y = rotate_toward(_tenth.rotation.y, atan2(to.x, to.z) + (0.5 if _station.in_use() else 0.0), (0.6 if _station.in_use() else 0.05) * delta)


## Where a planet is on a day, in turns from the first point of Aries.
static func place(planet: int, day: float) -> float:
	return fposmod(float(PLANETS[planet][2]) / 360.0 + day / float(PLANETS[planet][1]), 1.0)


static func date_text(day: float) -> String:
	var date := Time.get_datetime_dict_from_unix_time(EPOCH_UNIX + int(floorf(day)) * 86400)
	return "%s, %s %d, %d" % [DAYS[date.weekday], MONTHS[date.month], date.day, date.year]


func _show() -> void:
	for i: int in _arms.size():
		_arms[i].rotation.y = place(i, days) * TAU
	_moon.rotation.y = fposmod(0.606 + days / 27.3217, 1.0) * TAU - _arms[2].rotation.y
	_date.text = date_text(days)
