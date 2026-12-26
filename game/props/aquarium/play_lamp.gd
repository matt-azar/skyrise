class_name AqPlayLamp
extends Prop
## The school lamp in the Blue Hour. The sardines gather around its light and follow it about
## the tank, and two brass counters tell how many of the hundred and fifty are in it, now and at
## most. They lose interest in a light that stands still, and one that hurries leaves them
## behind. A shark that swims through scatters them.

const HEAD := Vector3(0, 1.17, -0.02)
const EYE := Vector3(0, 1.5, 0.85)
const PLANE := -2.75 # How far beyond the lamp the light gathers, in the prop's own space.
const SIDE := deg_to_rad(52.0)
const LOW := deg_to_rad(-9.0)
const HIGH := deg_to_rad(48.0)
const AROUND := 1.12 # A fish this near the middle of the light is counted.
const REACH := 2.9 # And this is how far the light carries in the water.
const WARM := Color(1.0, 0.84, 0.56)
const HELD_FOR := 0.7 # Seconds a count has to last, to stay on the counter.
const HINT := "[Mouse] or [W] [A] [S] [D]  Turn the lamp"
const BRASS := "aq_brass"
const GREEN := "#0d2e2c r0.4"

## The most fish there have been in the light at once.
var most := 0
var count := 0
var is_lit := false

var _station: PropStation
var _tank: Tank
var _school: Shoal
var _yoke: Node3D
var _drum: Node3D
var _beam: MeshInstance3D
var _air: ShaderMaterial
var _lens: StandardMaterial3D
var _glow: OmniLight3D
var _aim := Vector2(0, 0.2)
var _spot := Vector3.ZERO
var _was := Vector3.ZERO
var _pace := 0.0
var _keen := 0.0
var _power := 0.0
var _shaded := 0.0
var _old_lamp: Array = []
var _now: Label3D
var _best: Label3D
var _shown := -1
var _held := 0.0
var _least := 0
var _ticked := 0.0
var _full := false
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_build()
	_hum = loop("loop_aquarium_hum", HEAD, -22.0, 5.0)
	_station = station("Turn on the school lamp", HINT, Vector3(0.5, 0.62, 0.45), Vector3(0, 1.12, 0.0), EYE, Vector3(0, 1.9, -3))
	_station.field_of_view = 70.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null:
			_turn(Vector2(motion.screen_relative.x, -motion.screen_relative.y) * Player.MOUSE_RADIANS * 0.6 * Settings.mouse_sensitivity))
	_show_counts()
	_place_drum()
	set_process(false)
	FloorManager.when_complete(func() -> void:
		_tank = Tank.find(self, "ocean")
		_school = _tank.get_node_or_null(^"Sardine") as Shoal if _tank != null else null)


func capture() -> Dictionary:
	return {"most": most}


func restore(state: Dictionary) -> void:
	most = int(state.get("most", 0))
	_show_counts()


# --- Building ---

func _build() -> void:
	_yoke = pivot(HEAD)
	var fork: Array[Vector3] = []
	for i: int in 13:
		var angle := PI + PI * i / 12.0
		fork.append(Vector3(cos(angle) * 0.155, sin(angle) * 0.17, 0))
	part(KeepersKit.join([
		[KeepersKit.tube(fork, 0.012, BRASS, 10), Vector3.ZERO],
		[KeepersKit.lathe([Vector2(0.0, 0), Vector2(0.03, 0), Vector2(0.03, 0.018), Vector2(0.018, 0.03), Vector2(0, 0.03)], BRASS), KeepersKit.turned(Vector3(0, 0, 90), Vector3(-0.142, 0, 0))],
		[KeepersKit.lathe([Vector2(0.0, 0), Vector2(0.03, 0), Vector2(0.03, 0.018), Vector2(0.018, 0.03), Vector2(0, 0.03)], BRASS), KeepersKit.turned(Vector3(0, 0, -90), Vector3(0.142, 0, 0))],
	] as Array[Array]), Vector3.ZERO, _yoke)
	_drum = pivot(Vector3.ZERO, _yoke)
	var parts: Array[Array] = [
		# The drum, its rim, the vents on top and a cap behind
		[KeepersKit.lathe([Vector2(0, -0.12), Vector2(0.05, -0.118), Vector2(0.09, -0.1), Vector2(0.112, -0.06), Vector2(0.112, 0.1), Vector2(0.126, 0.106), Vector2(0.126, 0.138), Vector2(0.108, 0.14), Vector2(0.104, 0.11), Vector2(0.0, 0.1)], GREEN, 36), KeepersKit.turned(Vector3(-90, 0, 0))],
		[KeepersKit.lathe([Vector2(0.127, 0.104), Vector2(0.131, 0.11), Vector2(0.131, 0.134), Vector2(0.126, 0.142), Vector2(0.106, 0.142)], BRASS, 36), KeepersKit.turned(Vector3(-90, 0, 0))],
		[KeepersKit.lathe([Vector2(0.1135, -0.05), Vector2(0.116, -0.046), Vector2(0.116, -0.034), Vector2(0.1135, -0.03)], BRASS, 36), KeepersKit.turned(Vector3(-90, 0, 0))],
		[KeepersKit.lathe([Vector2(0.04, 0), Vector2(0.04, 0.03), Vector2(0.055, 0.034), Vector2(0.055, 0.044), Vector2(0.03, 0.06), Vector2(0, 0.062)], GREEN), Vector3(0, 0.1, 0)],
	]
	for side: float in [-1.0, 1.0]: # Handles behind, for both hands
		parts.append([KeepersKit.tube([Vector3(side * 0.06, 0.02, 0.105), Vector3(side * 0.1, 0.025, 0.15), Vector3(side * 0.155, 0.03, 0.165)], 0.008, BRASS), Vector3.ZERO])
		parts.append([KeepersKit.lathe([Vector2(0, 0), Vector2(0.013, 0.004), Vector2(0.016, 0.03), Vector2(0.014, 0.075), Vector2(0.017, 0.088), Vector2(0, 0.094)], "#3a2418 r0.35", 16), KeepersKit.turned(Vector3(0, 0, -90.0 * side), Vector3(side * 0.145, 0.03, 0.165))])
	part(KeepersKit.join(parts), Vector3.ZERO, _drum)
	# The lens is ground in rings.
	_lens = StandardMaterial3D.new()
	_lens.albedo_color = Color("9fb4b0")
	_lens.roughness = 0.08
	_lens.metallic = 0.2
	_lens.emission_enabled = true
	_lens.emission = WARM
	_lens.emission_energy_multiplier = 0.0
	var ground: Array[Vector2] = []
	for i: int in 5:
		ground.append(Vector2(0.104 - i * 0.021, 0.122 + i * 0.002))
		ground.append(Vector2(0.086 - i * 0.021, 0.13 + i * 0.002))
	ground[-1].x = 0.0
	var glass := part(Shapes.lathe(PackedVector2Array(ground), _lens, 32), Vector3.ZERO, _drum)
	glass.rotation.x = -PI / 2.0
	_air = ShaderMaterial.new()
	_air.shader = preload("res://game/props/aquarium/play_beam.gdshader")
	_beam = part(_cone(), Vector3(0, 0, -0.14), _drum)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_beam.hide()
	_glow = lamp(Vector3(0, 0, -0.3), WARM, 0.0, 1.6, _drum)
	# The counters stand in the case under the lamp, lit from behind.
	lamp(Vector3(0, 0.95, 0.34), WARM, 0.35, 0.9)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var label := words("0", 0.048, Vector3(side * 0.105, 0.895, 0.1008), Color("1d2a28"), "typed")
		words("IN THE LIGHT" if i == 0 else "MOST AT ONCE", 0.019, Vector3(side * 0.105, 0.842, 0.1005), Color("ece6d2"), "sign_light")
		if i == 0:
			_now = label
		else:
			_best = label
	words("THE SCHOOL IS 150 SARDINES. LEAD IT SLOWLY.", 0.0175, Vector3(0, 0.81, 0.1005), Color("ece6d2"), "sign_light")


## A cone of light, open at both ends, with UV.y along it.
func _cone() -> ArrayMesh:
	const SIDES := 28
	const LONG := 4.2
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_air)
	for ring: int in 9:
		var t := ring / 8.0
		for i: int in SIDES + 1:
			var angle := TAU * i / SIDES
			var out := Vector3(cos(angle), sin(angle), 0)
			tool.set_uv(Vector2(i / float(SIDES), t))
			tool.set_normal(out)
			tool.add_vertex(out * lerpf(0.1, 0.62, t) + Vector3(0, 0, -LONG * t))
	for ring: int in 8:
		for i: int in SIDES:
			var a := ring * (SIDES + 1) + i
			var b := a + SIDES + 1
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				tool.add_index(index)
	return tool.commit()


# --- The light ---

func _begin() -> void:
	if _tank == null or _school == null:
		return
	is_lit = true
	_full = false
	_old_lamp = _tank.lamp_now
	_keen = 0.35
	_spot = _spot_now()
	_was = _spot
	_held = 0.0
	_least = 0
	_beam.show()
	_hum.play()
	sound("aquarium_dial", HEAD, -4.0)
	set_process(true)
	fact("aquarium_school_lamp")


func _end() -> void:
	if not is_lit:
		return
	is_lit = false
	_school.lure = Vector3.INF
	_hum.stop()
	sound("aquarium_dial", HEAD, -6.0, 0.85)
	_tank.set_lamp(_old_lamp[0], _old_lamp[1], _old_lamp[2])
	count = 0
	_show_counts()
	_station.view.transform = Transform3D(Basis.looking_at(Vector3(0, 0.3, -3)), EYE - _station.position)


func _turn(by: Vector2) -> void:
	_aim = Vector2(clampf(_aim.x + by.x, -SIDE, SIDE), clampf(_aim.y + by.y, LOW, HIGH))


## Where the light gathers, in the prop's own space.
func _spot_now() -> Vector3:
	var way := Basis.from_euler(Vector3(_aim.y, -_aim.x, 0)) * Vector3.FORWARD
	return HEAD + way * (PLANE / way.z)


func _process(delta: float) -> void:
	_power = move_toward(_power, 1.0 if is_lit else 0.0, delta * 1.1)
	var bright := _power * _power * (0.985 + 0.015 * sin(Time.get_ticks_msec() * 0.02))
	_air.set_shader_parameter(&"strength", bright)
	_lens.emission_energy_multiplier = 3.0 * bright
	_glow.light_energy = 0.5 * bright
	if _shaded != _power:
		_shaded = _power
		_tank.shade(smoothstep(0.0, 1.0, _power))
	if not is_lit:
		if _power <= 0.0:
			_beam.hide()
			set_process(false)
		return
	var stick := _station.stick()
	_turn(Vector2(stick.x, -stick.y) * delta * 0.5)
	_place_drum()
	_spot = _spot_now()
	_pace = lerpf(_pace, _spot.distance_to(_was) / maxf(delta, 0.001), 1.0 - exp(-3.0 * delta))
	_was = _spot
	# A light led slowly holds them best.
	var liked := smoothstep(0.03, 0.14, _pace) * smoothstep(1.5, 0.8, _pace)
	_keen = move_toward(_keen, liked, delta * (0.14 if liked > _keen else 0.22 if _pace < 0.8 else 0.6))
	_school.keen = _keen
	var there := _tank.to_local(to_global(_spot))
	_school.lure = _tank.keep_in(there, 0.7)
	_tank.set_lamp(_tank.to_global(_tank.keep_in(there + Vector3(0, 0.3, -0.75), 0.25)), REACH, WARM * 8.0 * bright)
	_count(delta)
	var look := Basis.from_euler(Vector3(_aim.y * 0.72 + 0.02, -_aim.x * 0.8, 0))
	var lean := EYE + Vector3(-sin(_aim.x) * 0.12, 0, 0)
	var goal := Transform3D(look, lean)
	_station.aim(global_transform * (global_transform.affine_inverse() * _station.view.global_transform).interpolate_with(goal, 1.0 - exp(-9.0 * delta)))


func _count(delta: float) -> void:
	var middle := _school.lure
	var found := 0
	for at: Vector3 in _school.positions():
		if at.distance_squared_to(middle) < AROUND * AROUND:
			found += 1
	_ticked -= delta
	if found != count and _ticked <= 0.0:
		_ticked = 0.12
		if absi(found - count) > 2:
			sound("aquarium_ratchet", Vector3(0, 0.9, 0.1), -26.0, 1.7)
		count += clampi(found - count, -9, 9)
		_show_counts()
		if not _full:
			_station.say_hint(HINT + "      In the light  %d      Most  %d" % [count, most])
	# The other counter only takes a number that lasts a moment.
	_least = mini(_least, count) if _held > 0.0 else count
	_held += delta
	if count <= most:
		_held = 0.0
	elif _held >= HELD_FOR:
		_held = 0.0
		if _least > most:
			most = _least
			_show_counts()
			sound("aquarium_token", Vector3(0.1, 0.9, 0.1), -16.0, 1.2)
	if count >= 135 and not _full: # Nearly every fish there is
		_full = true
		sound("aquarium_chord", HEAD, -4.0)
		_station.say_hint("The whole school is in the light.")
		fact("aquarium_school")


func _show_counts() -> void:
	if _shown != count:
		_shown = count
		_now.text = "%03d" % count
	_best.text = "%03d" % most


func _place_drum() -> void:
	_yoke.rotation.y = -_aim.x
	_drum.rotation.x = _aim.y


## For pictures: the light on, with the school around it.
func show_off() -> void:
	_aim = Vector2(0.2, 0.42)
	_power = 1.0
	for i: int in 700:
		_aim = Vector2(0.2 + 0.16 * sin(i * 0.02), 0.42 + 0.05 * cos(i * 0.02))
		ShoalMood.of(_tank)._frame = -1
		_school._process(0.05)
		_process(0.05)
