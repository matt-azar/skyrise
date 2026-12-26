class_name PierPlayKite
extends Prop
## The target kite: two lines, a fan over the rail to blow it out over the coaster, and five
## bells hung from the ceiling to ring with it. A bell's lamp burns until it is rung. A kite always flies the way its nose points.
## Pulling one line turns it, and pulling both makes it run.
##
## The kite lives on a ball around the player's hands: `spot` is how far right and up it is,
## in radians, and `heading` is which way its nose points, 0 for straight up.

const HANDS := Vector3(0, 1.3, -0.3)
const EYE := Vector3(0, 1.66, 0.3)
const FAN := Vector3(1.4, 1.42, -0.78)
const PEG := Vector3(-0.72, 0.52, -0.72) # Where the kite hangs when nobody flies it.
const LINE := 7.4
const HALF := Vector2(0.68, 0.84) # The sail's half width and height.
const REACH := 0.62 # How near the kite's middle must come to a bell.
const SIDE := deg_to_rad(60.0)
const LOW := deg_to_rad(-9.0)
const TOP := deg_to_rad(23.0)
const PARKED := deg_to_rad(12.0)
const SPEED := 2.9
const RUNNING := 1.55
const TURN := 3.1 # Radians a second with one line pulled all the way.
const CEILING := 5.2
## Degrees right and up, and the note each bell sounds.
const BELLS: Array[Vector3] = [Vector3(-47, 5, 1.0), Vector3(-25, 20, 1.125), Vector3(1, 2, 1.25), Vector3(26, 19, 1.5), Vector3(48, 6, 1.667)]
const TAIL := 15
const TAIL_GAP := 0.2
const BRASS := "#c09a52 r0.32 m0.85"
const DULL := "#5a3a22 r0.3"
const LIT := "#ffb04a r0.3 g3.0"
const HINT := "[Mouse] or [A] [D]  Pull a line      Hold [Space]  Pull both"
## Tickets for ringing all five within this many seconds.
const PRIZES: Array[Array] = [[14.0, 12], [20.0, 8], [30.0, 5], [45.0, 3]]

## Seconds for all five bells, or 0.
var best := 0.0
var spot := Vector2(0, PARKED)
var heading := 0.0
var rung: Array[bool] = [false, false, false, false, false]
var is_up := false
var time := 0.0

var _station: PropStation
var _blades: Node3D
var _spin := 0.0
var _kite: Node3D
var _sail: ShaderMaterial
var _out := 0.0 # 0 on its peg, 1 at the end of its lines.
var _pull := 0.0
var _mouse := 0.0
var _rush := 1.0
var _strings: MeshInstance3D
var _lines := ImmediateMesh.new()
var _line_ink: StandardMaterial3D
var _ribbon_ink: StandardMaterial3D
var _tail := PackedVector3Array()
var _was := PackedVector3Array()
var _bows: MultiMeshInstance3D
var _swing: Array[Node3D] = []
var _lean: Array[Vector2] = []
var _push: Array[Vector2] = []
var _bulbs: Array[MeshInstance3D] = []
var _hands: Array[Node3D] = []
var _glow: OmniLight3D
var _hum: AudioStreamPlayer3D
var _flap: AudioStreamPlayer3D
var _slate: Label3D
var _look := Vector3.ZERO
var _pause := 0.0
var _said := 0


func _ready() -> void:
	remember()
	_build_fan()
	_build_kite()
	_build_bells()
	_build_words()
	_glow = lamp(Vector3(0, 3.1, -4.6), Color("ffd2a0"), 0.0, 10.0)
	_hum = loop("loop_pier_motor", FAN, -16.0, 12.0)
	_flap = loop("loop_moby_masthead_flutter", Vector3.ZERO, -14.0, 16.0, _kite)
	_station = station("Fly the kite", HINT, Vector3(0.5, 0.5, 0.4), Vector3(0, 0.98, 0.0), EYE, Vector3(0, 2.4, -6))
	_station.field_of_view = 64.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null:
			_mouse = clampf(_mouse + motion.screen_relative.x * 0.006 * Settings.mouse_sensitivity, -1.0, 1.0))
	for i: int in 2: # Gloved hands on the two grips.
		var hand := pivot(Vector3.ZERO, _station.view)
		var grip := part(PierThrowingGame.glove(), Vector3.ZERO, hand)
		grip.rotation = Vector3(0.5, 0.25 if i == 0 else -0.25, 0)
		if i == 0:
			grip.scale.x = -1.0
		var bar := cylinder(0.013, 0.15, Vector3(0, 0.0, -0.01), "#7a5a38 r0.7", hand)
		bar.rotation.z = PI / 2.0
		hand.hide()
		_hands.append(hand)
	_hang()
	_show_best()
	set_process(false)


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = float(state.get("best", 0.0))
	_show_best()


# --- Building ---

func _build_fan() -> void:
	_blades = pivot(FAN)
	var art := BowlingAssembly.new()
	for i: int in 4:
		# A blade is a flat paddle, set at an angle.
		var turn := Vector3(0, 0, 90.0 * i)
		var out := Basis.from_euler(turn * PI / 180.0)
		var paddle := PackedVector2Array([Vector2(-0.03, 0), Vector2(0.03, 0), Vector2(0.095, 0.17), Vector2(0.09, 0.29), Vector2(0.04, 0.34), Vector2(-0.05, 0.33), Vector2(-0.08, 0.25), Vector2(-0.07, 0.12)])
		art.whole(Shapes.prism(paddle, 0.008, Blocks.material("#a8874a r0.4 m0.7")), Transform3D(out * Basis(Vector3.UP, 0.5), out * Vector3(0, 0.05, 0)))
	art.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.07, 0.04), Vector2(0.03, 0.075), Vector2(0, 0.08)], Vector3(0, 0, -0.02), "#a8503f r0.6", Vector3(-90, 0, 0))
	part(art.build(), Vector3.ZERO, _blades)


func _build_kite() -> void:
	_kite = pivot(PEG)
	_sail = ShaderMaterial.new()
	_sail.shader = preload("res://game/props/pier/play_kite.gdshader")
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_sail)
	const STEPS := 14
	for row: int in STEPS + 1:
		var y := lerpf(-1.0, 1.0, row / float(STEPS))
		var wide := (1.0 - y) / 0.7 if y > 0.3 else (y + 1.0) / 1.3
		for column: int in STEPS + 1:
			var x := lerpf(-1.0, 1.0, column / float(STEPS)) * maxf(wide, 0.001)
			tool.set_uv(Vector2(x, y))
			# Bowed back at the wing tips, and the cloth fills between the spars.
			var belly := 0.07 * (1.0 - absf(lerpf(-1.0, 1.0, column / float(STEPS)))) * absf(x) * 2.0
			tool.add_vertex(Vector3(x * HALF.x, y * HALF.y, -0.12 * x * x - belly))
	for row: int in STEPS:
		for column: int in STEPS:
			var a := row * (STEPS + 1) + column
			var b := a + STEPS + 1
			for index: int in [a, b, a + 1, a + 1, b, b + 1]:
				tool.add_index(index)
	tool.generate_normals()
	part(tool.commit(), Vector3.ZERO, _kite)
	var frame := BowlingAssembly.new()
	var wood := "#9a7a4c r0.7"
	frame.tube([Vector3(0, -HALF.y - 0.01, 0.006), Vector3(0, HALF.y + 0.01, 0.006)], 0.007, wood, 6)
	var bow: Array[Vector3] = []
	for i: int in 9:
		var x := lerpf(-1.0, 1.0, i / 8.0)
		bow.append(Vector3(x * HALF.x, HALF.y * 0.3, 0.008 - 0.12 * x * x))
	frame.tube(bow, 0.006, wood, 6)
	for side: float in [-1.0, 1.0]: # The bridle that takes each line
		frame.tube([Vector3(side * HALF.x * 0.5, HALF.y * 0.3, -0.02), Vector3(side * 0.16, 0.06, 0.24), Vector3(0, -HALF.y * 0.45, 0.01)], 0.002, "#d8cba6 r0.9", 4)
	part(frame.build(), Vector3.ZERO, _kite)
	_line_ink = StandardMaterial3D.new()
	_line_ink.albedo_color = Color("d9cfae")
	_line_ink.roughness = 1.0
	_ribbon_ink = StandardMaterial3D.new()
	_ribbon_ink.albedo_color = Color("cdbd96")
	_ribbon_ink.roughness = 1.0
	_ribbon_ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	_strings = part(_lines, Vector3.ZERO)
	_strings.visibility_range_end = 0.0
	_strings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_strings.custom_aabb = AABB(Vector3(-8, -2, -9), Vector3(16, 8, 10))
	# Bows of rag along the tail.
	var bow_tool := BowlingAssembly.new()
	for side: float in [-1.0, 1.0]:
		bow_tool.prism(PackedVector2Array([Vector2(0, 0.008), Vector2(0, -0.008), Vector2(side * 0.075, -0.034), Vector2(side * 0.062, 0), Vector2(side * 0.075, 0.034)] if side < 0.0 else [Vector2(0, -0.008), Vector2(0, 0.008), Vector2(0.075, 0.034), Vector2(0.062, 0), Vector2(0.075, -0.034)]), 0.006, Vector3.ZERO, "#a8503f r0.95")
	bow_tool.ball(Vector3.ONE * 0.022, Vector3.ZERO, "#cdbd96 r0.95")
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = bow_tool.build()
	many.instance_count = TAIL / 2
	_bows = MultiMeshInstance3D.new()
	_bows.multimesh = many
	_bows.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_bows.custom_aabb = _strings.custom_aabb
	add_child(_bows)


func _build_bells() -> void:
	for i: int in BELLS.size():
		var at := bell_at(i)
		var hook := pivot(Vector3(at.x, CEILING, at.z))
		var drop := at.y - CEILING
		var art := BowlingAssembly.new()
		art.tube([Vector3.ZERO, Vector3(0, drop + 0.1, 0)], 0.006, "#1d1a18 r0.9", 5)
		art.lathe([Vector2(0.19, 0), Vector2(0.2, 0.016), Vector2(0.165, 0.07), Vector2(0.13, 0.17), Vector2(0.11, 0.24), Vector2(0.065, 0.275), Vector2(0.028, 0.28), Vector2(0.028, 0.32), Vector2(0, 0.32)], Vector3(0, drop - 0.16, 0), BRASS, Vector3.ZERO, 28)
		art.lathe([Vector2(0, 0.0), Vector2(0.155, 0.0), Vector2(0.185, -0.003)], Vector3(0, drop - 0.14, 0), "#2a2014 r0.8 m0.4", Vector3(180, 0, 0), 28)
		art.tube([Vector3(0, drop - 0.03, 0), Vector3(0, drop - 0.18, 0)], 0.009, "#3a3a3a r0.6 m0.6", 5)
		art.ball(Vector3.ONE * 0.065, Vector3(0, drop - 0.195, 0), "#3a3a3a r0.6 m0.6")
		art.tube([Vector3(0, drop - 0.21, 0), Vector3(0, drop - 0.42, 0)], 0.005, "#a8503f r0.9", 5)
		art.lathe([Vector2(0.036, 0), Vector2(0.026, 0.06), Vector2(0.01, 0.12)], Vector3(0, drop - 0.54, 0), "#a8503f r0.95", Vector3.ZERO, 8) # A tassel, to be seen by
		art.lathe([Vector2(0.036, 0), Vector2(0.036, 0.03), Vector2(0.02, 0.055)], Vector3(0, drop + 0.24, 0), "#3a3a3a r0.8 m0.4", Vector3.ZERO, 12)
		part(art.build(), Vector3.ZERO, hook)
		var bulb := part(Shapes.sphere(Vector3.ONE * 0.1, Blocks.material(LIT)), Vector3(0, drop + 0.2, 0), hook)
		bulb.visibility_range_end = 0.0
		_bulbs.append(bulb)
		_swing.append(hook)
		_lean.append(Vector2.ZERO)
		_push.append(Vector2.ZERO)


func _build_words() -> void:
	var board := pivot(Vector3(0, 0.66, 0.1))
	board.rotation.x = -0.12
	rounded(Vector3(0.52, 0.24, 0.018), 0.008, Vector3.ZERO, "#4a3422 r0.7", board)
	rounded(Vector3(0.49, 0.21, 0.018), 0.006, Vector3(0, 0, 0.003), "#cfc0a0 r0.8", board)
	words("TARGET KITE", 0.062, Vector3(0, 0.05, 0.0135), Color("a8503f"), "sign", board)
	words("RING ALL FIVE BELLS", 0.034, Vector3(0, -0.012, 0.0135), Color("2a3752"), "sign_light", board)
	_slate = words("", 0.042, Vector3(0, -0.065, 0.0135), Color("2a1c12"), "hand", board)


# --- Where things are ---

static func on_ball(at: Vector2, far := LINE) -> Vector3:
	return HANDS + Vector3(sin(at.x) * cos(at.y), sin(at.y), -cos(at.x) * cos(at.y)) * far


static func bell_at(i: int) -> Vector3:
	return on_ball(Vector2(deg_to_rad(BELLS[i].x), deg_to_rad(BELLS[i].y)))


## The way from the kite to a bell that is not rung yet, as `heading` counts it.
func way_to(i: int) -> float:
	var to := Vector2(deg_to_rad(BELLS[i].x), deg_to_rad(BELLS[i].y)) - spot
	return atan2(to.x * cos(spot.y), to.y)


# --- Flying ---

func _begin() -> void:
	is_up = false
	spot = Vector2(0, PARKED - 0.1)
	heading = 0.0
	time = 0.0
	_mouse = 0.0
	_pull = 0.0
	_said = -1
	_look = Vector3(0, 2.2, -6)
	_clear_bells()
	sound("pier_story_switch", FAN, -6.0)
	sound("pier_rusty_start", FAN, -14.0, 1.4)
	_hum.play()
	_flap.play()
	for hand: Node3D in _hands:
		hand.show()
	set_process(true)
	if best > 0.0:
		_station.say_hint(HINT + "      Best  %.1f s" % best)
	else:
		_station.say_hint(HINT)


func _end() -> void:
	is_up = false
	for hand: Node3D in _hands:
		hand.hide()
	_station.view.transform = Transform3D(Basis.looking_at(Vector3(0, 0.7, -6)), EYE - _station.position)


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var flying := _station.in_use()
	_spin = move_toward(_spin, 1.0 if flying else 0.0, delta * (0.9 if flying else 0.45))
	_blades.rotation.z = fposmod(_blades.rotation.z - _spin * _spin * 26.0 * delta, TAU)
	_glow.light_energy = 3.2 * _spin
	_hum.volume_db = linear_to_db(maxf(_spin, 0.01)) - 16.0
	_hum.pitch_scale = 0.7 + 0.6 * _spin
	_out = move_toward(_out, 1.0 if flying and _spin > 0.55 else 0.0, delta * (0.5 if flying else 0.75))
	if flying and not is_up and _out >= 1.0:
		is_up = true
	_steer(delta)
	if is_up:
		_fly(delta)
	_place_kite(delta)
	_swing_bells(delta)
	if flying:
		_place_view(delta)
	elif _out <= 0.0 and _spin <= 0.0:
		_hum.stop()
		_flap.stop()
		_hang()
		if not _is_swinging():
			set_process(false)


func _steer(delta: float) -> void:
	# The mouse pulls a line, and the arms come level again by themselves.
	_mouse = move_toward(_mouse, 0.0, delta * 1.3)
	var wanted := clampf(_mouse * 1.3 + _station.stick().x, -1.0, 1.0) if is_up else 0.0
	_pull = lerpf(_pull, wanted, 1.0 - exp(-11.0 * delta))
	_rush = lerpf(_rush, RUNNING if _station.is_held() else 1.0, 1.0 - exp(-6.0 * delta))


func _fly(delta: float) -> void:
	heading = wrapf(heading + _pull * TURN * delta * lerpf(1.0, 0.85, _rush - 1.0), -PI, PI)
	# The wind is weaker far to the side and near the ceiling, so the kite slows there and turns back.
	var side := smoothstep(0.72, 1.0, absf(spot.x) / SIDE)
	var high := smoothstep(TOP - 0.13, TOP, spot.y)
	var low := smoothstep(LOW + 0.13, LOW, spot.y)
	var outward := maxf(sin(heading) * signf(spot.x), 0.0) * side
	var upward := maxf(cos(heading), 0.0) * high
	var downward := maxf(-cos(heading), 0.0) * low
	var help := absf(_pull) < 0.4
	if outward > 0.02:
		heading = rotate_toward(heading, 0.0 if spot.y < PARKED else -signf(spot.x) * PI * 0.6, outward * 3.4 * delta)
	if downward > 0.02:
		heading = rotate_toward(heading, -signf(spot.x) * 0.5, downward * 6.0 * delta)
	if help and high <= 0.0 and absf(heading) < 0.5:
		heading = rotate_toward(heading, 0.0, 0.35 * delta) # Its nose finds the wind.
	var pace := SPEED * _rush * _spin * (1.0 - 0.8 * maxf(outward, downward)) * (1.0 - upward)
	var turned := absf(_pull) * 0.18
	pace *= 1.0 - turned
	var before := on_ball(spot)
	spot += Vector2(sin(heading) / cos(spot.y), cos(heading)) * pace * delta / LINE
	spot = Vector2(clampf(spot.x, -SIDE, SIDE), clampf(spot.y, LOW, TOP))
	var velocity := (on_ball(spot) - before) / delta
	if _pause > 0.0:
		_pause -= delta
		if _pause <= 0.0:
			_clear_bells()
			time = 0.0
			_said = -1
		return
	if rung.has(true) or absf(_pull) > 0.2 or time > 0.0:
		time += delta
	for i: int in BELLS.size():
		if on_ball(spot).distance_to(bell_at(i)) < REACH and not rung[i]:
			_ring(i, velocity)
	if int(time) != _said and time > 0.0 and _pause <= 0.0:
		_said = int(time)
		_station.say_hint("%d of 5 bells      %d s" % [rung.count(true), _said] + ("      Best  %.1f s" % best if best > 0.0 else ""))


func _ring(i: int, velocity: Vector3) -> void:
	rung[i] = true
	_bulbs[i].material_override = Blocks.material(DULL)
	_push[i] += Vector2(velocity.x, velocity.z) * 0.9 + Vector2(signf(velocity.x + 0.01) * 0.8, -0.8)
	sound("pier_throwing_bell", bell_at(i), 2.0, BELLS[i].z)
	if rung.has(false):
		return
	var record := best <= 0.0 or time < best
	if record:
		best = time
		_show_best()
	var won := 2
	for prize: Array in PRIZES:
		if time <= float(prize[0]):
			won = int(prize[1])
			break
	_station.say_hint("All five in %.1f seconds%s" % [time, ". That is the best yet." if record else "      Best  %.1f s" % best])
	Pier.pay(self, "kite", won)
	fact("pier_kite")
	_pause = 5.0
	for step: int in BELLS.size(): # They answer one after another.
		await get_tree().create_timer(0.16, false).timeout
		if not is_inside_tree():
			return
		_push[step] += Vector2(1.2 if step % 2 == 0 else -1.2, 0.6)
		sound("pier_throwing_bell", bell_at(step), -2.0, BELLS[step].z)


func _clear_bells() -> void:
	for i: int in BELLS.size():
		rung[i] = false
		_bulbs[i].material_override = null


func _show_best() -> void:
	_slate.text = "BEST  %.1f SECONDS" % best if best > 0.0 else "HOLD BOTH LINES"


# --- What is seen ---

func _place_kite(delta: float) -> void:
	var tied := smoothstep(0.0, 1.0, _out)
	var at := on_ball(spot, LINE * tied) if tied > 0.0 else PEG
	at = PEG.lerp(at, smoothstep(0.0, 0.35, _out))
	var right := Vector3(cos(spot.x), 0, sin(spot.x))
	var back := (HANDS - on_ball(spot)).normalized()
	var up := back.cross(right)
	var nose := (right * sin(heading) + up * cos(heading)).normalized()
	var across := nose.cross(back).normalized()
	var shake := 0.03 * _spin * sin(Time.get_ticks_msec() * 0.013)
	var facing := Basis(across, nose, back) * Basis.from_euler(Vector3(-0.18 + shake, _pull * 0.22, shake * 0.7))
	_kite.basis = _hung().slerp(facing.orthonormalized(), smoothstep(0.05, 0.6, _out))
	_kite.position = at
	_sail.set_shader_parameter(&"shiver", _spin * (0.55 + 0.45 * absf(_pull)) * smoothstep(0.0, 0.3, _out))
	_sail.set_shader_parameter(&"bank", _pull)
	_flap.volume_db = linear_to_db(maxf(_spin * _out, 0.01)) - 15.0 + 5.0 * (_rush - 1.0) + 4.0 * absf(_pull)
	_flap.pitch_scale = 0.9 + 0.35 * (_rush - 1.0) + 0.2 * absf(_pull)
	_trail(delta)
	_draw_lines()


func _hung() -> Basis:
	return Basis.from_euler(Vector3(0.06, PI * 0.5 - 1.2, 0.0))


func _hang() -> void:
	_kite.position = PEG
	_kite.basis = _hung()
	_sail.set_shader_parameter(&"shiver", 0.0)
	_sail.set_shader_parameter(&"bank", 0.0)
	_tail.clear()
	for i: int in TAIL: # Looped up over the peg.
		var down := _kite.transform * Vector3(0, -HALF.y, 0)
		_tail.append(down + Vector3(0.07 * sin(i * 1.3), -0.06 * i, 0.04 * cos(i * 0.9)))
	_was = _tail.duplicate()
	_draw_lines()


## The tail is a chain of points that the wind carries off and the kite pulls after it.
func _trail(delta: float) -> void:
	var blow := Vector3(spot.x * 1.5, -5.0, -6.0 * _spin * _out)
	for i: int in range(1, TAIL):
		var now := _tail[i]
		var wave := Vector3(sin(time * 9.0 - i * 0.9), 0.4 * sin(time * 7.0 - i * 0.7), 0) * 2.2 * _spin
		_tail[i] = now + (now - _was[i]) * 0.94 + (blow + wave) * delta * delta
		_was[i] = now
	_tail[0] = _kite.transform * Vector3(0, -HALF.y, 0)
	for turn: int in 4:
		for i: int in range(1, TAIL):
			var away := _tail[i] - _tail[i - 1]
			var long := maxf(away.length(), 0.001)
			var fix := away * ((long - TAIL_GAP) / long)
			if i == 1:
				_tail[i] -= fix
			else:
				_tail[i] -= fix * 0.6
				_tail[i - 1] += fix * 0.4


func _draw_lines() -> void:
	_lines.clear_surfaces()
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var eye := to_local(camera.global_position) if camera != null else EYE
	_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _ribbon_ink)
	for i: int in range(1, TAIL):
		_strip(_tail[i - 1], _tail[i], 0.009, eye)
	_lines.surface_end()
	if _out > 0.0:
		_lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _line_ink)
		for i: int in 2:
			var side := -1.0 if i == 0 else 1.0
			var from := to_local(_hands[i].global_position) if _station.in_use() else HANDS + Vector3(side * 0.1, 0, 0)
			var to := _kite.transform * Vector3(side * 0.16, 0.06, 0.24)
			var slack := 0.25 * (1.0 - _out) + 0.05 * maxf(-_pull * side, 0.0)
			var last := from
			for step: int in range(1, 11):
				var t := step / 10.0
				var next := from.lerp(to, t) + Vector3.DOWN * slack * 4.0 * t * (1.0 - t)
				_strip(last, next, 0.0018 + 0.004 * t, eye)
				last = next
		_lines.surface_end()
	for i: int in _bows.multimesh.instance_count:
		var a := _tail[i * 2 + 1]
		var b := _tail[i * 2 + 2]
		var down := (b - a).normalized()
		var side := down.cross(Vector3.BACK)
		side = side.normalized() if side.length_squared() > 0.001 else Vector3.RIGHT
		_bows.multimesh.set_instance_transform(i, Transform3D(Basis(side, -down, side.cross(-down)), b))


## A flat strip that faces the eye.
func _strip(from: Vector3, to: Vector3, half: float, eye: Vector3) -> void:
	var side := (to - from).cross(eye - from)
	side = side.normalized() * half if side.length_squared() > 1e-9 else Vector3.RIGHT * half
	_lines.surface_set_normal(Vector3.BACK)
	for corner: Vector3 in [from - side, from + side, to + side, from - side, to + side, to - side]:
		_lines.surface_add_vertex(corner)


func _swing_bells(delta: float) -> void:
	for i: int in _swing.size():
		if _lean[i] == Vector2.ZERO and _push[i] == Vector2.ZERO:
			continue
		var long := CEILING - bell_at(i).y
		_push[i] -= _lean[i] * 9.8 / long * delta
		_push[i] *= exp(-0.7 * delta)
		_lean[i] = (_lean[i] + _push[i] * delta / maxf(long, 1.0)).limit_length(0.7)
		if _lean[i].length() < 0.002 and _push[i].length() < 0.01:
			_lean[i] = Vector2.ZERO
			_push[i] = Vector2.ZERO
		_swing[i].rotation = Vector3(-_lean[i].y, 0, _lean[i].x)


func _is_swinging() -> bool:
	return _lean.any(func(lean: Vector2) -> bool: return lean != Vector2.ZERO)


func _place_view(delta: float) -> void:
	var goal := on_ball(Vector2(spot.x * 0.72, lerpf(PARKED * 0.8, spot.y, 0.55)))
	_look = _look.lerp(goal, 1.0 - exp(-3.2 * delta))
	_station.aim(global_transform * Transform3D(Basis.looking_at(_look - EYE), EYE))
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		var draw := maxf(_pull * side, 0.0)
		var both := _rush - 1.0
		_hands[i].position = Vector3(side * (0.17 + 0.02 * draw), -0.235 - 0.05 * draw - 0.05 * both, -0.5 + 0.14 * draw + 0.09 * both)
		_hands[i].rotation = Vector3(0.25 * draw, side * 0.1, -side * 0.15 - 0.2 * _pull)


## For pictures: the kite well up and turning, with two bells rung.
func show_off() -> void:
	_spin = 1.0
	_out = 1.0
	is_up = true
	spot = Vector2(-0.22, 0.27)
	heading = 1.9
	_look = on_ball(Vector2(-0.12, 0.2))
	_ring(1, Vector3(2, 0, 0))
	for i: int in 60:
		_mouse = 0.5
		_steer(0.02)
		_fly(0.02)
		_place_kite(0.02)
		_place_view(0.02)
