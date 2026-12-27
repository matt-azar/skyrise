class_name DinerYardScopes
extends Prop
## Three Moonwatch telescopes in a row on a trestle, aimed along the meridian, as
## volunteers had them in 1957. Looking through one, the player can sweep the whole
## sky, find constellations, and time the satellite as it crosses the wire.
##
## The trestle faces south, where people stand. The telescopes look north.

const FIELD := 21.0 # Degrees from top to bottom of what is seen.
const RING := 0.42 # The circle's size as a share of the picture's height.
const HOLD := 6.0 # Degrees from the middle that count as held.
const RESTS: Array[float] = [42.0, 48.0, 54.0]
const SPEED := 26.0 # Degrees a second.
const TABLE := 0.92
const HINT := "[A] [D] [W] [S]  Sweep      [Space]  Mark the time as it crosses the red wire      [Esc]  Step away"

var _stations: Array[PropStation] = []
var _tubes: Array[Node3D] = []
var _aims: Array[Vector2] = [] # Yaw and pitch in degrees, 0 is north and level.
var _using := -1
var _veil: CanvasLayer
var _glass: Control
var _held := 0.0
var _seen := 0.0
var _timed := false
var _on := 0.0
var _shown: Dictionary = {}
var _shown_for := 0.0
var _said := ""
var _said_for := 0.0
var _timer_handle: Interactable
var _bell: Node3D


func _ready() -> void:
	for i: int in 3:
		_build_scope(i)
	_build_timer()
	_veil = CanvasLayer.new()
	_veil.layer = 0
	add_child(_veil)
	_glass = Control.new()
	_glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glass.draw.connect(_draw_glass)
	_veil.add_child(_glass)
	_veil.hide()
	set_process(false)
	Blocks.light_from_probes(self)


func _build_scope(i: int) -> void:
	var x := (i - 1) * 0.62
	var made := BowlingAssembly.new()
	# A cradle on a wooden block, with a wing nut.
	made.rounded(Vector3(0.2, 0.03, 0.2), 0.006, Vector3(x, TABLE + 0.015, 0), "#b58a55 r0.7")
	for side: float in [-1.0, 1.0]:
		made.rounded(Vector3(0.016, 0.17, 0.06), 0.005, Vector3(x + side * 0.062, TABLE + 0.11, 0), "#b58a55 r0.7")
		made.cylinder(0.014, 0.014, Vector3(x + side * 0.077, TABLE + 0.165, 0), DinerYard.STEEL, Vector3(0, 0, 90), 10)
	made.rounded(Vector3(0.006, 0.04, 0.012), 0.002, Vector3(x + 0.089, TABLE + 0.165, 0), DinerYard.STEEL)
	part(made.build(), Vector3.ZERO)
	var tube_ := pivot(Vector3(x, TABLE + 0.165, 0))
	var body := BowlingAssembly.new()
	# Along -Z: the big lens ahead, and the eyepiece at the near end.
	body.lathe([Vector2(0.0, -0.2), Vector2(0.021, -0.2), Vector2(0.023, -0.19), Vector2(0.023, -0.13), Vector2(0.03, -0.12), Vector2(0.034, -0.1), Vector2(0.034, 0.12), Vector2(0.04, 0.125), Vector2(0.04, 0.17), Vector2(0.036, 0.17), Vector2(0.034, 0.15), Vector2(0, 0.15)],
			Vector3.ZERO, "#e4e0d2 r0.4", Vector3(-90, 0, 0), 22)
	body.cylinder(0.0245, 0.03, Vector3(0, 0, 0.165), "#1b1d20 r0.5", Vector3(90, 0, 0), 20)
	body.cylinder(0.0355, 0.02, Vector3(0, 0, 0.02), "#1b1d20 r0.5", Vector3(90, 0, 0), 20)
	body.cylinder(0.0335, 0.002, Vector3(0, 0, -0.152), "#243a55 r0.05 m0.3", Vector3(90, 0, 0), 20)
	part(body.build(), Vector3.ZERO, tube_)
	words(["A", "B", "C"][i], 0.045, Vector3(x, TABLE + 0.016, 0.105), Color("4a2f1c"), "typed").rotation.x = -PI / 2.0
	_tubes.append(tube_)
	_aims.append(Vector2(0, RESTS[i]))
	tube_.rotation.x = deg_to_rad(RESTS[i])
	var made_station := station("Look through telescope %s" % ["A", "B", "C"][i], HINT, Vector3(0.24, 0.36, 0.42), Vector3(x, TABLE + 0.18, 0.02),
			Vector3(x, 1.62, -0.05), Vector3(x, 1.62, -1))
	made_station.name = "Scope%d" % (i + 1)
	made_station.field_of_view = FIELD
	made_station.began.connect(_look.bind(i))
	made_station.finished.connect(_step_back)
	made_station.pressed.connect(_on_pressed)
	_stations.append(made_station)


## A kitchen timer. Whatever crosses the sky seems to keep to it.
func _build_timer() -> void:
	var at := Vector3(0.93, TABLE, 0.13)
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.04, 0.008), Vector2(0.036, 0.03), Vector2(0, 0.03)], at, DinerYard.CHERRY, Vector3.ZERO, 22)
	part(made.build(), Vector3.ZERO)
	_bell = pivot(at + Vector3(0, 0.03, 0))
	var knob := BowlingAssembly.new()
	knob.lathe([Vector2(0.035, 0), Vector2(0.036, 0.012), Vector2(0.03, 0.02), Vector2(0, 0.022)], Vector3.ZERO, "#efe6d0 r0.4", Vector3.ZERO, 22)
	knob.rounded(Vector3(0.008, 0.016, 0.05), 0.003, Vector3(0, 0.026, 0), DinerYard.CHERRY)
	part(knob.build(), Vector3.ZERO, _bell)
	_timer_handle = handle("Set the egg timer", Vector3(0.12, 0.12, 0.12), at + Vector3(0, 0.04, 0), func(_by: Player) -> void: set_timer())
	_timer_handle.name = "Timer"


func set_timer() -> void:
	var watch := DinerMoonwatch.of(self)
	sound("diner_yard_knob", _bell.position, -8.0)
	if watch == null or watch.is_up:
		Captions.say(self, "Time is up.")
		return
	Captions.say(self, "Fifteen seconds.")
	var turn := create_tween()
	turn.tween_property(_bell, ^"rotation:y", -2.4, 0.4).set_trans(Tween.TRANS_BACK)
	turn.tween_property(_bell, ^"rotation:y", 0.0, 14.6)
	turn.tween_callback(func() -> void:
		sound("order_bell", _bell.position, -12.0, 1.5)
		if not watch.is_up:
			watch.call_it())


# --- Looking


func _look(which: int) -> void:
	_using = which
	_held = 0.0
	_seen = 0.0
	_timed = false
	_on = 0.0
	_shown = {}
	_said = ""
	_veil.show()
	_apply()
	set_process(true)


func _step_back() -> void:
	_using = -1
	_veil.hide()
	set_process(false)


func aim_at(way: Vector3) -> void:
	if _using >= 0:
		_aims[_using] = Vector2(rad_to_deg(atan2(-way.x, -way.z)), rad_to_deg(asin(way.y)))
		_apply()


## The way the telescope in use looks, on the floor.
func looking() -> Vector3:
	var aim := _aims[maxi(_using, 0)]
	return Basis.from_euler(Vector3(deg_to_rad(aim.y), deg_to_rad(aim.x), 0)) * Vector3.FORWARD


func _apply() -> void:
	var aim := _aims[_using]
	aim.y = clampf(aim.y, 4.0, 86.0)
	aim.x = wrapf(aim.x, -180.0, 180.0)
	_aims[_using] = aim
	var turned := Vector3(deg_to_rad(aim.y), deg_to_rad(aim.x) - rotation.y, 0)
	_tubes[_using].rotation = turned
	_stations[_using].view.rotation = turned


func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_aims[_using] -= motion.screen_relative * rad_to_deg(Player.MOUSE_RADIANS) * Settings.mouse_sensitivity * 0.4
		_apply()
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		call_time()


## Marks the moment. This is what the whole evening is for.
func call_time() -> void:
	var watch := DinerMoonwatch.of(self)
	if watch == null or _using < 0:
		return
	sound("switch", _tubes[_using].position, -6.0, 1.6)
	if not watch.is_up:
		_tell("The satellite is not up yet. %s" % _soon(watch.wait_left()))
	elif _timed:
		_tell("You can mark each pass only once.")
	elif looking().angle_to(watch.way()) > deg_to_rad(HOLD * 1.6):
		_tell("It isn't in the ring.")
	else:
		_timed = true
		var result := watch.mark(_held / maxf(_seen, 0.1))
		fact("diner_satellite_timed")
		var beside := absf(float(result.error))
		if result.good:
			_tell("%.1f s too %s. It goes on the chart." % [beside, "early" if float(result.error) < 0.0 else "late"] if beside > 0.05 else "It was exactly on the wire. It goes on the chart.")
		else:
			_tell("%.1f s too %s. It goes in the log, but not on the chart." % [beside, "early" if float(result.error) < 0.0 else "late"])


static func _soon(seconds: float) -> String:
	return "It rises in about %d seconds." % maxi(ceili(seconds / 10.0) * 10, 10)


func _tell(text: String) -> void:
	_said = text
	_said_for = 5.0


func _process(delta: float) -> void:
	if _using < 0:
		return
	var user := _stations[_using].player
	if user == null or user.station != _stations[_using]: # Somebody was called away.
		_step_back()
		return
	_on += delta
	var stick := _stations[_using].stick()
	if stick != Vector2.ZERO:
		_aims[_using] += Vector2(-stick.x / maxf(cos(deg_to_rad(_aims[_using].y)), 0.35), -stick.y) * SPEED * delta * 0.75
		_apply()
	_said_for -= delta
	var watch := DinerMoonwatch.of(self)
	if watch != null:
		if watch.is_up:
			if watch.way().y > 0.3 and watch.way().x < 0.5:
				_seen += delta
				if looking().angle_to(watch.way()) < deg_to_rad(HOLD):
					_held += delta
		else:
			_timed = false
			_held = 0.0
			_seen = 0.0
		_find_stars(watch, delta)
	_glass.queue_redraw()


func _find_stars(watch: DinerMoonwatch, delta: float) -> void:
	var here := watch.constellation_at(looking()) if watch.starlight() > 0.2 else {}
	if here.is_empty() or here != _shown:
		_shown = here
		_shown_for = 0.0
		return
	_shown_for += delta
	if _shown_for > 0.9 and _shown_for - delta <= 0.9:
		var fresh := watch.find(here)
		_tell(String(here.words))
		_said_for = 8.0
		if fresh:
			sound("order_bell", _tubes[_using].position, -18.0, 2.0)
			fact("diner_constellation")


# --- What is drawn over the sky: a black tube, a ring, cross hairs and the meridian


func _draw_glass() -> void:
	var size := _glass.size
	var middle := size / 2.0
	var radius := size.y * RING
	var fade := clampf(_on * 2.5 - 0.6, 0.0, 1.0)
	var camera := get_viewport().get_camera_3d()
	if fade > 0.0 and camera != null:
		var wire := Color(1.0, 0.42, 0.26, 0.75 * fade)
		var line := PackedVector2Array()
		for i: int in range(6, 90, 2): # The meridian, as a lit wire.
			var at: Variant = _seen_at(camera, Vector3(0, sin(deg_to_rad(i)), -cos(deg_to_rad(i))))
			if at != null:
				line.append(at)
		if line.size() > 1:
			_glass.draw_polyline(line, wire, 1.6, true)
		if _shown_for > 0.9:
			var ink := Color(0.62, 0.85, 1.0, 0.55 * minf(_shown_for - 0.9, 1.0))
			for pair: Array in _shown.lines:
				var one: Variant = _seen_at(camera, DinerMoonwatch.way_of(_shown.stars[int(pair[0])]))
				var two: Variant = _seen_at(camera, DinerMoonwatch.way_of(_shown.stars[int(pair[1])]))
				if one != null and two != null:
					_glass.draw_line(one, two, ink, 1.4, true)
		var hair := Color(0.85, 0.9, 0.9, 0.4 * fade)
		var hold := size.y * HOLD / FIELD
		for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			_glass.draw_line(middle + way * hold * 0.35, middle + way * radius, hair, 1.0, true)
		_glass.draw_arc(middle, hold, 0, TAU, 64, hair, 1.2, true)
	var wide := size.length()
	_glass.draw_arc(middle, radius + wide / 2.0, 0, TAU, 96, Color(0, 0, 0, fade), wide)
	_glass.draw_arc(middle, radius, 0, TAU, 96, Color(0.02, 0.03, 0.04, fade), 7.0, true)
	if _said_for > 0.0 and fade > 0.0:
		var below := Vector2(0, size.y * 0.9)
		var tint := Color(0.93, 0.9, 0.8, clampf(_said_for, 0.0, 1.0))
		if _shown_for > 0.9:
			DinerYard.write(_glass, String(_shown.name), Vector2(0, size.y * 0.075), int(size.y * 0.042), tint, "script", HORIZONTAL_ALIGNMENT_CENTER, size.x)
		DinerYard.write(_glass, _said, below, int(size.y * 0.03), tint, "typed", HORIZONTAL_ALIGNMENT_CENTER, size.x)


## Where a direction is on the screen, or null behind the eye.
func _seen_at(camera: Camera3D, way: Vector3) -> Variant:
	var point := camera.global_position + way * 50.0
	if camera.is_position_behind(point):
		return null
	return camera.unproject_position(point) * _glass.size / Vector2(get_viewport().get_visible_rect().size)
