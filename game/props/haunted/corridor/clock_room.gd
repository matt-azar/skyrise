class_name HauntedClockRoom
extends HauntedProp
## The clockmaker's bench, which keeps the time of every clock in the room.
##
## Wind the family's seven clocks and they fall into step, and the house gets an
## old afternoon back for a minute. Set the clock on the bench to the hour
## somebody died and it says what they were doing. After all seven, it lets the
## player have the minute under the dome.

signal struck
signal afternoon_began
signal afternoon_ended

const GROUP := &"haunted_clock_room"
const START := 34800.0 # 9:40
const DIAL := Vector3(-0.25, 1.13, -0.063)
const DIAL_SIZE := 0.168
const NEAR := 11.0
const AFTERNOON := 42.0
const SHEET := "res://art/textures/haunted_corridor/faces.webp"
const DAY := Color(1.0, 0.72, 0.36)
const SAID: Array[String] = ["afternoon_1", "afternoon_2", "afternoon_3", "afternoon_4"]

var time := START
var told: Array[String] = []
var has_minute := true
var is_afternoon := false

var _clocks: Array[HauntedClock] = []
var _hours: Array = []
var _hands: Array[MultiMesh] = []
var _station: PropStation
var _dome: Node3D
var _minute: Node3D
var _voice: Voice
var _beat := 0
var _since := 0.0
var _speed := 0.0
var _is_sweeping := false
var _day: Array[OmniLight3D] = []
var _panes: Array[StandardMaterial3D] = []
var _music: AudioStreamPlayer3D
var _drawn := -1.0


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	_hours = Building.read_json("res://data/haunted_corridor.json").hours
	_station = station("Set the house clock", "[A] [D]  Turn the hands      [Esc]  Let it go", Vector3(0.42, 0.5, 0.2), DIAL + Vector3(0, -0.02, 0.02), DIAL + Vector3(0, 0.03, 0.62), DIAL)
	_station.finished.connect(_on_set)
	_voice = Voice.add_to(self, DIAL, -2.0)
	_dome = pivot(Vector3(0.3, 0.86, -0.16))
	lathe([Vector2(0.074, 0), Vector2(0.075, 0.14), Vector2(0.062, 0.2), Vector2(0.03, 0.235), Vector2(0, 0.245)], Vector3.ZERO, "#dce8ea r0.04 a0.16", _dome)
	ball(0.011, Vector3(0, 0.25, 0), "#dce8ea r0.04 a0.5", _dome)
	_minute = HauntedSpareMinute.glass()
	_minute.position = Vector3(0.3, 0.866, -0.16)
	add_child(_minute)
	box(Vector3(0.11, 0.035, 0.002), Vector3(0.3, 0.862, -0.066), "#efe6cf r0.9").rotation.x = -0.4
	words("One minute, unused", 0.011, Vector3(0.3, 0.863, -0.0645), Color("#2a2018"), "hand").rotation.x = -0.4
	handle("The spare minute", Vector3(0.17, 0.28, 0.17), Vector3(0.3, 0.98, -0.16), _on_minute)
	FloorManager.when_complete(_gather)


func capture() -> Variant:
	return {"told": told, "minute": has_minute, "wound": _clocks.filter(func(clock: HauntedClock) -> bool: return clock.wound and not clock.whose.is_empty()).map(func(clock: HauntedClock) -> String: return clock.whose), "time": time}


func restore(state: Variant) -> void:
	told.assign(state.told as Array)
	has_minute = state.minute
	time = state.time
	_minute.visible = has_minute
	FloorManager.when_complete(_set_clocks.bind(state.wound))


func _set_clocks(wound: Array) -> void:
	for clock: HauntedClock in _clocks:
		if clock.whose in wound:
			clock.wound = true
			clock.turn_to(time)
			clock.describe()
	_draw_hands()


## Sets one of the family's clocks going.
func wind(clock: HauntedClock) -> void:
	if clock.wound or is_afternoon:
		Captions.say(self, "It is going. Listen.")
		return
	Sounds.play(clock, "hotel_wind", clock.dial(), -5.0, randf_range(0.9, 1.15))
	clock.wound = true
	clock.describe()
	var tween := create_tween()
	tween.tween_interval(1.2)
	tween.tween_method(clock.turn_to, clock.shown, time if time > clock.shown else time + 43200.0, 1.8).set_trans(Tween.TRANS_SINE)
	_sweep(3.0)
	if family_wound() == _hours.size():
		_since = 0.0
		Captions.say(self, "They are falling into step.")


func family_wound() -> int:
	return _clocks.filter(func(clock: HauntedClock) -> bool: return clock.wound and not clock.whose.is_empty()).size()


## Whose hour a time is, or an empty string.
func whose_hour(seconds: float) -> String:
	for hour: Dictionary in _hours:
		if absf(angle_difference(TAU * seconds / 43200.0, TAU * HauntedClock.seconds_of(hour.time) / 43200.0)) < TAU * 150.0 / 43200.0:
			return hour.id
	return ""


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.distance(global_position) > NEAR:
		return
	if _station.in_use():
		_turn(delta)
	elif not is_afternoon:
		time = fposmod(time + delta, 43200.0)
	var now := Time.get_ticks_msec() / 1000.0
	var all := family_wound() == _hours.size()
	if all and not is_afternoon:
		_since += delta
		if _since > 9.0:
			_afternoon()
	for clock: HauntedClock in _clocks:
		if all and not clock.wound:
			clock.wound = true
		clock.swing(now)
		if all: # In step.
			clock.phase = move_toward(clock.phase, 0.0, delta * 0.12)
		if clock.wound and not _is_sweeping and not is_afternoon:
			clock.turn_to(time if not clock.whose.is_empty() else lerpf(clock.shown, time, 1.0 - exp(-2.0 * delta)))
		if clock.wound and not clock.whose.is_empty() and floori(now - clock.phase) != floori(now - delta - clock.phase):
			Sounds.play(clock, "clock_tick", clock.dial(), -17.0 if not all else -12.0, 0.8 + 0.07 * (hash(clock.whose) % 7))
	if absf(_drawn - time) > 0.9 or _is_sweeping or is_afternoon or all or _station.in_use():
		_draw_hands()


func _turn(delta: float) -> void:
	var wanted := _station.stick().x
	_speed = move_toward(_speed, wanted * 5400.0, delta * (4200.0 if absf(wanted) > 0.1 else 30000.0))
	var before := floori(time / 300.0)
	time = fposmod(time + _speed * delta, 43200.0)
	if floori(time / 300.0) != before:
		sound("clock_tick", DIAL, -14.0, 1.5)


func _on_set() -> void:
	_speed = 0.0
	if not _voice.is_inside_tree(): # The floor is going away.
		return
	_sweep(0.2)
	var whom := whose_hour(time)
	if whom.is_empty():
		_voice.speak("haunted_corridor/clock_no_%d" % (1 + randi() % 3))
		return
	for clock: HauntedClock in _clocks:
		if clock.whose == whom:
			Sounds.play(clock, "hotel_strike", clock.dial(), -4.0, 1.1)
	if whom not in told:
		told.append(whom)
	struck.emit()
	await get_tree().create_timer(1.4).timeout
	_voice.speak("haunted_corridor/clock_" + whom)
	if told.size() == _hours.size() and has_minute:
		await _voice.said
		if is_inside_tree():
			_open_dome()


func _open_dome() -> void:
	sound("hotel_glass", Vector3(0.3, 1.0, -0.16), -8.0)
	create_tween().tween_property(_dome, "position", Vector3(0.6, 0.841, 0.1), 1.2).set_trans(Tween.TRANS_SINE)
	_voice.speak("haunted_corridor/clock_minute")


func _on_minute(player: Player) -> void:
	if not has_minute:
		Captions.say(self, "You have it. There was only the one.")
	elif told.size() < _hours.size():
		Captions.say(self, "The dome is stuck fast. Seven hours to tell, says the card, and %d told." % told.size())
	else:
		has_minute = false
		_minute.visible = false
		_dome.position = Vector3(0.6, 0.841, 0.1)
		Hands.of(player).take(HauntedSpareMinute.new())


# --- The afternoon


func _afternoon() -> void:
	is_afternoon = true
	_since = 0.0
	afternoon_began.emit()
	var house := HauntedHouse.of(self)
	house.gutter(global_position, 9.0, 2.0)
	for clock: HauntedClock in _clocks:
		if not clock.whose.is_empty():
			Sounds.play(clock, "hotel_strike", clock.dial(), -7.0, 0.85 + 0.06 * (hash(clock.whose) % 6))
	var from := time
	sound("haunted_corridor_backward", Vector3(0, 1.5, 0), -4.0)
	var back := create_tween()
	back.set_parallel()
	back.tween_method(_all_to, from + 43200.0, from + 43200.0 - 5.5 * 3600.0, 6.5).set_trans(Tween.TRANS_SINE)
	back.tween_method(_daylight, 0.0, 1.0, 6.0).set_delay(1.5)
	await back.finished
	_music.play()
	house.tell(&"afternoon", {})
	house.memory["corridor_afternoons"] = int(house.memory.get("corridor_afternoons", 0)) + 1
	for i: int in SAID.size():
		await get_tree().create_timer(AFTERNOON / SAID.size() * (0.4 if i == 0 else 1.0), false).timeout
		_voice.position = [Vector3(3, 1.4, 3), Vector3(-3, 1.2, 1), Vector3(2, 1.5, -3), Vector3(-2, 1.5, 3)][i] as Vector3
		_voice.speak("haunted_corridor/" + SAID[i])
	await get_tree().create_timer(AFTERNOON * 0.2, false).timeout
	var on_ := create_tween()
	on_.set_parallel()
	on_.tween_method(_all_to, from - 5.5 * 3600.0 + 43200.0, from + 43200.0, 4.0).set_trans(Tween.TRANS_SINE)
	on_.tween_method(_daylight, 1.0, 0.0, 4.0)
	await on_.finished
	_music.stop()
	_voice.position = DIAL
	for clock: HauntedClock in _clocks:
		clock.wound = false
		clock.turn_to(HauntedClock.seconds_of(clock.stopped))
		clock.describe()
	is_afternoon = false
	_draw_hands()
	Captions.say(self, "They have run down again. That was all of it.")
	afternoon_ended.emit()


func _all_to(seconds: float) -> void:
	for clock: HauntedClock in _clocks:
		clock.turn_to(seconds)


func _daylight(amount: float) -> void:
	for light: OmniLight3D in _day:
		light.visible = amount > 0.0
		light.light_energy = amount * 2.4
	for pane: StandardMaterial3D in _panes:
		pane.albedo_color = Color(DAY * amount * 0.9, 1.0)


# --- Hands and dials


func _sweep(seconds: float) -> void:
	_is_sweeping = true
	await get_tree().create_timer(seconds, false).timeout
	_is_sweeping = false


func _gather() -> void:
	for node: Node in get_parent().get_children():
		if node is HauntedClock:
			_clocks.append(node as HauntedClock)
	_make_faces()
	for hour: bool in [true, false]:
		var hands := MultiMeshInstance3D.new()
		hands.multimesh = MultiMesh.new()
		hands.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		hands.multimesh.use_colors = true
		var outline := PackedVector2Array([Vector2(-0.05, -0.12), Vector2(0.05, -0.12), Vector2(0.03, 0.36), Vector2(0.095, 0.42), Vector2(0.03, 0.5), Vector2(0, 0.62), Vector2(-0.03, 0.5), Vector2(-0.095, 0.42), Vector2(-0.03, 0.36)]) if hour \
				else PackedVector2Array([Vector2(-0.032, -0.18), Vector2(0.032, -0.18), Vector2(0.02, 0.6), Vector2(0, 0.9), Vector2(-0.02, 0.6)])
		var paint := StandardMaterial3D.new()
		paint.vertex_color_use_as_albedo = true
		paint.roughness = 0.4
		hands.multimesh.mesh = HauntedShapes.prism(outline, 0.012, paint)
		hands.multimesh.instance_count = _clocks.size() + 1
		hands.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		hands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(hands)
		_hands.append(hands.multimesh)
		for i: int in _clocks.size() + 1:
			hands.multimesh.set_instance_color(i, Color("#c8a24a") if i < _clocks.size() and _clocks[i].face == 2 else Color("#15120f"))
	_make_day()
	_draw_hands()


## Where a clock's dial is, from the bench.
func _dial_of(i: int) -> Transform3D:
	if i == _clocks.size():
		return Transform3D(Basis.IDENTITY.scaled(Vector3(DIAL_SIZE, DIAL_SIZE, 1)), DIAL)
	var clock := _clocks[i]
	return transform.affine_inverse() * clock.transform * Transform3D(Basis.IDENTITY.scaled(Vector3(clock.radius(), clock.radius(), 1)), clock.dial())


func _draw_hands() -> void:
	_drawn = time
	for i: int in _clocks.size() + 1:
		var seconds := time if i == _clocks.size() else _clocks[i].shown
		var gone := i < _clocks.size() and _clocks[i].has_own_hands()
		for hand: int in 2:
			var angle := TAU * seconds / 43200.0 if hand == 0 else TAU * fmod(seconds, 3600.0) / 3600.0
			var turned := Transform3D(Basis(Vector3.BACK, -angle), Vector3(0, 0, 0.004 + hand * 0.0025))
			_hands[hand].set_instance_transform(i, _dial_of(i) * turned if not gone else Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3.ZERO))


## All the dials are one mesh.
func _make_faces() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in _clocks.size() + 1:
		if i < _clocks.size() and _clocks[i].has_own_hands():
			continue
		var there := _dial_of(i)
		var face := _clocks[i].face if i < _clocks.size() else 1
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			tool.set_normal(there.basis.z.normalized())
			tool.set_uv(Vector2((face % 3 + corner.x * 0.5 + 0.5) / 3.0, (face / 3 + 0.5 - corner.y * 0.5) / 2.0))
			tool.add_vertex(there * Vector3(corner.x, corner.y, 0.001))
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(SHEET) as Texture2D
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.alpha_scissor_threshold = 0.5
	paint.roughness = 0.45
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	tool.set_material(paint)
	part(tool.commit(), Vector3.ZERO).visibility_range_end = 0.0


## The light of an afternoon, for the two windows.
func _make_day() -> void:
	var house := get_parent_node_3d()
	for x: float in [-17.0, -13.0]:
		var at := to_local(house.to_global(Vector3(x, position.y + 1.65, -14.83)))
		var sheet := QuadMesh.new()
		sheet.size = Vector2(1.13, 2.08)
		var pane := StandardMaterial3D.new()
		pane.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		pane.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		sheet.material = pane
		part(sheet, at).global_rotation = Vector3.ZERO
		_panes.append(pane)
		var light := lamp(at + global_basis.inverse() * Vector3(0, 0.3, 0.6), DAY, 0.0, 8.0)
		_day.append(light)
	_music = loop("loop_penthouse_music_box", Vector3(0, 1.6, 0), -14.0, 14.0)
	_daylight(0.0)
