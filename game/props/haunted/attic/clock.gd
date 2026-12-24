class_name HauntedTowerClock
extends HauntedAtticProp
## The house's clock: a glass dial in the rose window, seen from behind, and the
## works that drive it. Wound, it knows the time. It tells the house "strike"
## {"hour", "at"} on the hour, or when its hands are sent there.
##
## The origin is on the ground under the middle of the dial, which is a little
## toward +Z of it. The room is on the -Z side.

const DIAL := Vector3(0, 1.82, 0)
const RADIUS := 1.2
const HOURS: Array[String] = ["XII", "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI"]
const WORKS := Vector3(2.55, 0, -0.85)

var wound := false
var striking := 0

var _hour: Node3D
var _minute: Node3D
var _shown := 11.78 # Hours after twelve.
var _goal := -1.0 # Where the hands are sent, or -1 for the real time.
var _wheels: Array[Node3D] = []
var _pendulum: Node3D
var _crank: Node3D
var _tick: AudioStreamPlayer3D
var _clock := 0.0
var _wait := 0.0
var _last := -1


func _ready() -> void:
	remember()
	_build_dial()
	_build_works()
	_tick = loop("loop_haunted_attic_clock", WORKS + Vector3(0, 1.1, 0), -14.0, 14.0)
	_point()
	set_process(false)


func _build_dial() -> void:
	var iron := "#0c0b0d r0.6 m0.5"
	for ring: Array in [[RADIUS, 0.022], [RADIUS * 0.74, 0.01], [RADIUS * 0.12, 0.016]]:
		var circle: Array[Vector3] = []
		for i: int in 49:
			circle.append(DIAL + Vector3(cos(TAU * i / 48.0), sin(TAU * i / 48.0), 0) * float(ring[0]))
		tube(circle, ring[1], iron)
	for i: int in 12:
		var angle := TAU * i / 12.0
		var way := Vector3(sin(angle), cos(angle), 0)
		# It faces the city, so from in here the hours run the wrong way.
		var numeral := words(HOURS[i], 0.26, DIAL + way * RADIUS * 0.87, Color("0c0b0d"), "serif_bold")
		numeral.rotation.z = -angle
		var bar := box(Vector3(0.012, RADIUS * 0.62, 0.012), DIAL + way * RADIUS * 0.43, iron)
		bar.rotation.z = -angle
	_hour = pivot(DIAL + Vector3(0, 0, -0.03))
	_minute = pivot(DIAL + Vector3(0, 0, -0.045))
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.018, -0.16), Vector2(0.018, -0.16), Vector2(0.024, 0.3), Vector2(0.075, 0.4), Vector2(0.03, 0.47), Vector2(0, 0.62), Vector2(-0.03, 0.47), Vector2(-0.075, 0.4), Vector2(-0.024, 0.3)]), 0.012, Blocks.material(iron)), Vector3.ZERO, _hour)
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.016, -0.24), Vector2(0.016, -0.24), Vector2(0.014, 0.6), Vector2(0.045, 0.68), Vector2(0, 0.98), Vector2(-0.045, 0.68), Vector2(-0.014, 0.6)]), 0.01, Blocks.material(iron)), Vector3.ZERO, _minute)
	# The rod from the works, down the side of the window.
	tube([DIAL + Vector3(0, 0, -0.03), DIAL + Vector3(0, 0, -0.2), DIAL + Vector3(1.3, 0, -0.2), Vector3(WORKS.x, DIAL.y, -0.2), Vector3(WORKS.x, 1.45, WORKS.z)], 0.014, "haunted_brass")
	lathe([Vector2(0.0, -0.03), Vector2(0.07, -0.03), Vector2(0.07, 0.03), Vector2(0, 0.03)], DIAL + Vector3(0, 0, -0.2), "haunted_brass").rotation.x = PI / 2.0


func _build_works() -> void:
	# Brass wheels in the iron frame that comes with the prop.
	for wheel: Array in [[-0.32, 0.98, 0.26, 32], [0.02, 1.12, 0.2, 26], [0.3, 0.94, 0.17, 22], [0.12, 0.8, 0.1, 14], [-0.05, 1.36, 0.12, 16]]:
		var made := pivot(WORKS + Vector3(wheel[0], wheel[1], 0.02))
		_gear(float(wheel[2]), int(wheel[3]), made)
		_wheels.append(made)
	for drum: Array in [[-0.32, "#a08a5e r0.95"], [0.3, "#a08a5e r0.95"]]:
		cylinder(0.08, 0.3, WORKS + Vector3(drum[0], 0.95, -0.2), drum[1]).rotation.x = PI / 2.0
	_pendulum = pivot(WORKS + Vector3(0.02, 1.5, -0.36))
	cylinder(0.009, 1.1, Vector3(0, -0.55, 0), "haunted_wood", _pendulum)
	lathe([Vector2(0, -0.03), Vector2(0.09, -0.022), Vector2(0.12, 0), Vector2(0.09, 0.022), Vector2(0, 0.03)], Vector3(0, -1.12, 0), "haunted_brass", _pendulum).rotation.x = PI / 2.0
	_crank = pivot(WORKS + Vector3(-0.32, 0.98, -0.42))
	tube([Vector3.ZERO, Vector3(0, 0, -0.08), Vector3(0.02, -0.22, -0.1)], 0.013, "haunted_iron", _crank)
	cylinder(0.018, 0.12, Vector3(0.02, -0.22, -0.16), "haunted_wood", _crank).rotation.x = PI / 2.0
	handle("Wind the clock", Vector3(0.44, 0.56, 0.34), WORKS + Vector3(-0.32, 0.9, -0.42), func(_by: Player) -> void: wind())
	handle("Send the hands to the hour", Vector3(0.46, 0.5, 0.3), WORKS + Vector3(0.28, 1.1, -0.36), func(_by: Player) -> void: send())


func _gear(out: float, teeth: int, parent: Node3D) -> void:
	var outline := PackedVector2Array()
	for i: int in teeth * 4:
		var angle := TAU * i / (teeth * 4.0)
		outline.append(Vector2(cos(angle), sin(angle)) * (out if i % 4 < 2 else out * 0.92))
	part(HauntedShapes.prism(outline, 0.022, Blocks.material("haunted_brass")), Vector3.ZERO, parent)
	for k: int in 5: # Dark cut-outs between the spokes.
		var angle := TAU * k / 5.0
		for side: float in [-1.0, 1.0]:
			cylinder(out * 0.2, 0.002, Vector3(cos(angle), sin(angle), 0) * out * 0.56 + Vector3(0, 0, side * 0.0115), "#0d0b09 r0.9", parent).rotation.x = PI / 2.0
	cylinder(0.018, 0.4, Vector3(0, 0, -0.12), "haunted_iron", parent).rotation.x = PI / 2.0


static func _real_time() -> float:
	var now := Time.get_datetime_dict_from_system()
	return fmod(float(now.hour) + float(now.minute) / 60.0, 12.0)


func wind() -> void:
	sound("haunted_attic_wind", WORKS + Vector3(0, 1, 0), -4.0)
	create_tween().tween_property(_crank, ^"rotation:z", _crank.rotation.z - TAU * 2.0, 1.9)
	if not wound:
		wound = true
		_start()
		Captions.say(self, "It stopped at thirteen minutes to twelve. The hands go to the right time by themselves.")
	else:
		Captions.say(self, "It is wound. It would not like to be wound twice.")
	fact("haunted_attic_clock")


func _start() -> void:
	_goal = -1.0
	if not _tick.playing:
		_tick.play()
	set_process(true)


## On to the next full hour, to hear it strike.
func send() -> void:
	if not wound:
		Captions.say(self, "It is quite run down. Wind it first.")
		return
	if _goal >= 0.0 or striking > 0:
		return
	_goal = floorf(_shown + 0.001) + 1.0
	sound("haunted_attic_hands", WORKS + Vector3(0, 1.2, 0), -6.0)
	set_process(true)


func _point() -> void:
	_minute.rotation.z = -fmod(_shown, 1.0) * TAU
	_hour.rotation.z = -_shown / 12.0 * TAU


func _process(delta: float) -> void:
	_clock += delta
	var swing := sin(_clock * PI)
	_pendulum.rotation.z = swing * 0.09
	for i: int in _wheels.size():
		_wheels[i].rotation.z += delta * [0.05, -0.12, 0.3, -0.5, 0.8][i] * (6.0 if _goal >= 0.0 else 1.0)
	if _goal >= 0.0:
		_shown = move_toward(_shown, _goal, delta * 0.42)
		if is_equal_approx(_shown, _goal):
			_shown = fmod(_shown, 12.0)
			_goal = -1.0
			_strike(roundi(_shown))
	elif striking == 0:
		var now := _real_time()
		var away := fposmod(now - _shown + 6.0, 12.0) - 6.0
		_shown = fposmod(_shown + clampf(away, -delta * 0.5, delta * 0.5), 12.0)
		var hour := int(now)
		if _last >= 0 and hour != _last and absf(away) < 0.05:
			_strike(hour)
		_last = hour
	_point()
	if striking > 0:
		_wait -= delta
		if _wait <= 0.0:
			_wait = 1.9
			striking -= 1
			var bells := get_tree().get_first_node_in_group(HauntedBells.GROUP) as HauntedBells
			if bells != null:
				bells.strike(HauntedBells.COUNT - 1, 2.0)


func _strike(hour: int) -> void:
	hour = 12 if hour % 12 == 0 else hour % 12
	striking = hour
	_wait = 0.3
	Captions.say(self, "It strikes %s." % ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"][hour - 1])
	if house() != null:
		house().tell(&"strike", {"hour": hour, "at": to_global(DIAL)})


func capture() -> Variant:
	return wound


func restore(state: Variant) -> void:
	wound = bool(state)
	if wound:
		_shown = _real_time()
		_start()
