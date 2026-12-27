class_name RomeTiberSwim
extends Prop
## Cassius's wager, at the end of the jetty: "Dar'st thou, Cassius, now / Leap in with me
## into this angry flood, / And swim to yonder point?"
##
## The player's eyes stay over the river in the room, inside a small globe on which
## tiber_swim.gdshader draws the Tiber as it is from the water. They swim by turns of
## the left and right arm, duck under great waves, hear Caesar cry out two thirds of
## the way across, and bring in his cloak and whatever is in it. Nobody drowns.

enum { IDLE, DARED, LEAPING, OUT, SEEKING, HOME, ASHORE }

const RIVER := preload("res://game/props/rome/tiber_swim.gdshader")
const CLOAK := preload("res://game/props/rome/tiber_cloak.gdshader")
const GLOBE := 1.4 # Meters, and nothing in the room may be nearer.
const POINT := Vector2(4.0, -100.0)
const HELP_AT := 38.0 # Meters from the point.
const REACHED := 4.0
const FLOAT_AT := 0.34 # The eyes above the water.
const BREATH := 2.2
const PULL := 1.5
const DRAG := 0.55
const COMMON := "[A] [D]  Swim, one arm and then the other      "

## The middle of the river in the room, from here.
@export var out := Vector3(4.1, 1.75, -1.2)

var seat: PropStation
var phase := IDLE
var at := Vector2.ZERO
var heading := 0.0
var speed := Vector2.ZERO
var strokes := 0
var carrying := false
## How many times Caesar has been brought to shore.
var rescues := 0

var _voice: Voice
var _globe: MeshInstance3D
var _river: ShaderMaterial
var _cloak: MeshInstance3D
var _cloth: ShaderMaterial
var _wet_cloak: Node3D
var _flood: AudioStreamPlayer3D
var _under: AudioStreamPlayer3D
var _clock := 0.0
var _phase_time := 0.0
var _last_side := 0
var _since_stroke := 9.0
var _spin := 0.0
var _roll := 0.0
var _bob := 0.0
var _duck := 0.0
var _breath := BREATH
var _wet := 0.0
var _bolt := 0.0
var _look := Vector2.ZERO
var _wakes: Array[Vector4] = []
var _next_wake := 0
var _wave_way := Vector2(1, 0)
var _wave_past := -99.0
var _wave_in := 9.0
var _hit := true
var _ducked := false
var _cloak_at := Vector2.ZERO
var _said: Dictionary[String, bool] = {}
var _veil: Veil
var _told := "" # The hint now shown.


func _ready() -> void:
	process_priority = -1 # Before the player's camera.
	seat = station("Take the dare", "", Vector3(1.1, 1.3, 0.5), Vector3(0, 0.95, -0.1), Vector3(0, 1.72, 0.15), Vector3(1.6, 0.9, -4.0))
	seat.pressed.connect(_on_pressed)
	seat.began.connect(_begin)
	seat.finished.connect(_end)
	_voice = Voice.add_to(self, Vector3(0, 1.6, 0))
	_voice.earshot = 20.0
	for i: int in 8:
		_wakes.append(Vector4(0, 0, 99, 0))
	_wet_cloak = _hang_cloak()
	_wet_cloak.visible = false
	set_process(false)
	remember()


## The river's height at a place. The same sums are in tiber_waves.gdshaderinc.
func river(p: Vector2) -> float:
	var past := (p - at).dot(_wave_way) - _wave_past
	return 0.62 * _billow(p.dot(Vector2(0.38, 0.22)) + _clock * 1.05) \
			+ 0.36 * _billow(p.dot(Vector2(-0.30, 0.66)) + _clock * 1.45 + 1.0) \
			+ 0.20 * _billow(p.dot(Vector2(1.10, -0.52)) + _clock * 2.0 + 2.3) \
			+ 0.10 * _billow(p.dot(Vector2(0.55, 1.75)) + _clock * 2.7 + 4.0) \
			+ 1.25 * exp(-past * past * (0.45 if past > 0.0 else 0.10))


static func _billow(x: float) -> float:
	return exp(sin(x) - 1.0)


func goal() -> Vector2:
	return _cloak_at if phase == SEEKING else POINT


func left_to_go() -> float:
	return at.distance_to(goal())


func capture() -> Dictionary:
	return {"rescues": rescues}


func restore(state: Dictionary) -> void:
	rescues = int(state.get("rescues", rescues))
	_wet_cloak.visible = rescues > 0


func _begin() -> void:
	phase = DARED
	_phase_time = 0.0
	at = Vector2.ZERO
	heading = -0.04
	speed = Vector2.ZERO
	strokes = 0
	carrying = false
	_last_side = 0
	_since_stroke = 9.0
	_spin = 0.0
	_roll = 0.0
	_duck = 0.0
	_wet = 0.0
	_look = Vector2.ZERO
	_wave_past = -99.0
	_wave_in = 9.0
	_hit = true
	_said.clear()
	_told = ""
	seat.field_of_view = 0.0
	seat.view.position = Vector3(0, 1.72, 0.15) - seat.position
	seat.view.basis = Basis.looking_at(Vector3(1.6, -0.8, -4.0))
	seat.say_hint("[Space]  Leap in      [Esc]  Stay dry")
	_say("dare")
	var rome := Rome.of(self)
	if rome != null and not rome.lightning.is_connected(_on_lightning):
		rome.lightning.connect(_on_lightning)
	set_process(true)


func _end() -> void:
	set_process(false)
	var swam := phase >= OUT
	phase = IDLE
	if not _voice.is_inside_tree(): # The whole floor is going.
		return
	_voice.quiet()
	var rome := Rome.of(self)
	if rome != null and rome.lightning.is_connected(_on_lightning):
		rome.lightning.disconnect(_on_lightning)
	if _globe != null:
		_globe.queue_free()
		_cloak.queue_free()
		_flood.queue_free()
		_under.queue_free()
		_globe = null
	if is_instance_valid(_veil):
		_veil.lift()
	elif swam:
		_veil = Veil.over(self, 1.0)
		_veil.lift()


func _on_lightning(strength: float) -> void:
	_bolt = maxf(_bolt, strength)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion and phase >= OUT:
		var motion := event as InputEventMouseMotion
		_look -= motion.screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_look = Vector2(clampf(_look.x, -1.9, 1.9), clampf(_look.y, -0.6, 0.6))
	elif event.is_echo():
		return
	elif phase == DARED and event.is_action_pressed(&"fire") and _phase_time > 0.3:
		_leap()
	elif phase in [OUT, SEEKING, HOME]:
		if event.is_action_pressed(&"left"):
			stroke(-1)
		elif event.is_action_pressed(&"right"):
			stroke(1)


func _leap() -> void:
	phase = LEAPING
	_phase_time = 0.0
	seat.say_hint("")
	_voice.quiet()


## One pull of an arm: -1 is the left. A steady turn and turn about goes fastest, and
## one arm by itself turns the swimmer that way.
func stroke(side: int) -> void:
	if _duck > 0.4:
		return
	var steady := smoothstep(0.18, 0.75, _since_stroke)
	var worth := PULL * lerpf(0.22, 1.0, steady) * (0.72 if carrying else 1.0) * (0.6 if side == _last_side else 1.0)
	speed += _ahead() * worth
	_spin -= side * (0.62 if side == _last_side else 0.30)
	_roll = clampf(_roll + side * 0.10, -0.3, 0.3)
	_since_stroke = 0.0
	_last_side = side
	strokes += 1
	_look *= 0.6
	var beside := _ahead().rotated(PI / 2.0) * side # Right of the way ahead, for the right arm.
	_wake(at + beside * 0.55 + _ahead() * 0.75, 0.9)
	Sounds.play(seat.view, "rome_tiber_stroke_1" if randf() < 0.5 else "rome_tiber_stroke_2", Vector3(side * 0.3, -0.1, -0.2), -7.0, randf_range(0.85, 1.12))


func _wake(where: Vector2, big: float) -> void:
	_wakes[_next_wake] = Vector4(where.x, where.y, 0.0, big)
	_next_wake = (_next_wake + 1) % _wakes.size()


func _ahead() -> Vector2:
	return Vector2(-sin(heading), -cos(heading))


func _process(delta: float) -> void:
	_phase_time += delta
	_clock += delta
	_bolt = move_toward(_bolt, 0.0, delta * (1.2 + randf() * 2.5))
	match phase:
		LEAPING:
			_fly()
			return
		DARED:
			return
		ASHORE:
			if _phase_time > 1.6 and seat.in_use():
				seat.leave()
				return
	_swim(delta)
	_show(delta)


## Off the end of the jetty and down into the dark.
func _fly() -> void:
	var part := _phase_time / 0.85
	var eye := Vector3(0, 1.72, 0.15).lerp(Vector3(0.7, 1.72, -1.7), part) + Vector3.UP * (1.1 * part - 2.7 * part * part)
	seat.view.position = eye - seat.position
	seat.view.basis = Basis.looking_at(Vector3(0.8, -0.5 - part * 1.9, -2.2))
	if part >= 0.82 and not is_instance_valid(_veil):
		_veil = Veil.over(self, 0.0)
		sound("rome_tiber_plunge", Vector3(0.7, 0.2, -1.5), 2.0)
	if part >= 1.0:
		_dive()


func _dive() -> void:
	phase = OUT
	_phase_time = 0.0
	_globe = MeshInstance3D.new()
	_globe.name = "Flood"
	var ball_mesh := SphereMesh.new()
	ball_mesh.radius = GLOBE
	ball_mesh.height = GLOBE * 2.0
	_river = ShaderMaterial.new()
	_river.shader = RIVER
	_river.render_priority = 100
	ball_mesh.material = _river
	_globe.mesh = ball_mesh
	_globe.position = out
	_globe.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_globe)
	_cloth = ShaderMaterial.new()
	_cloth.shader = CLOAK
	var sheet := PlaneMesh.new()
	sheet.size = Vector2.ONE * 0.1
	sheet.subdivide_width = 26
	sheet.subdivide_depth = 34
	sheet.material = _cloth
	_cloak = MeshInstance3D.new()
	_cloak.name = "Cloak"
	_cloak.mesh = sheet
	_cloak.position = out
	_cloak.extra_cull_margin = 4.0
	_cloak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloak.visible = false
	add_child(_cloak)
	_flood = loop("loop_rome_tiber_flood", out, 2.0)
	_under = loop("loop_rome_tiber_under", out, -60.0)
	_flood.play()
	_under.play()
	_river.set_shader_parameter(&"globe_at", _globe.global_position)
	_river.set_shader_parameter(&"point_at", POINT)
	_cloth.set_shader_parameter(&"globe_at", _globe.global_position)
	_cloth.set_shader_parameter(&"light_at", Vector3(POINT.x, 4.2, POINT.y))
	var rome := Rome.of(self)
	_river.set_shader_parameter(&"storm", maxf(rome.storm, 0.45) if rome != null else 0.7)
	_duck = 1.0 # Coming up.
	_wet = 1.0
	_bob = -1.6
	speed = _ahead() * 1.5
	_wake(Vector2.ZERO, 1.5)
	seat.say_hint(COMMON + "[Space]  Duck under a wave      [Esc]  Give it up")
	_told = seat.hint
	if is_instance_valid(_veil):
		_veil.lift()
	Sounds.play(seat.view, "rome_tiber_gasp", Vector3.ZERO, -2.0)


func _swim(delta: float) -> void:
	_since_stroke += delta
	var here := river(at)
	# The river carries the swimmer down and a little across, whatever they do.
	var carried := Vector2(0.28, 0.0) + (goal() - at).normalized() * (0.35 if phase != ASHORE else 0.0)
	speed *= exp(-DRAG * delta)
	at += (speed + carried) * delta
	at.x = clampf(at.x, -26.0, 34.0)
	at.y = clampf(at.y, POINT.y + 1.5, 4.0)
	var across := Vector2(cos(heading), -sin(heading))
	var side_slope := (river(at + across * 0.5) - river(at - across * 0.5))
	var way := goal() - at
	var off := wrapf(atan2(-way.x, -way.y) - heading, -PI, PI)
	_spin += (-side_slope * 0.35 + clampf(off, -0.6, 0.6) * 0.16) * delta
	_spin *= exp(-1.7 * delta)
	heading = wrapf(heading + _spin * delta * 1.5, -PI, PI)
	_roll = lerpf(_roll, clampf(side_slope * 0.45, -0.3, 0.3), 1.0 - exp(-2.2 * delta))
	_run_waves(delta)
	# Ducking, for as long as a breath lasts.
	var wants := seat.is_held() and _breath > 0.0 and phase != ASHORE
	if wants:
		_breath -= delta
	elif not seat.is_held():
		_breath = move_toward(_breath, BREATH, delta * 1.5)
	var was_under := _duck > 0.4
	_duck = move_toward(_duck, 1.0 if wants else 0.0, delta * (3.6 if wants else 1.5))
	if was_under and _duck <= 0.4:
		_wet = 1.0
		Sounds.play(seat.view, "rome_tiber_gasp", Vector3.ZERO, -4.0, randf_range(0.94, 1.06))
	_bob = lerpf(_bob, here, 1.0 - exp(-7.0 * delta))
	_wet = move_toward(_wet, 0.0, delta * 0.45)
	_tell_story()
	_guide()


func _run_waves(delta: float) -> void:
	if phase == ASHORE:
		return
	_wave_in -= delta
	if _hit and _wave_in <= 0.0:
		_wave_way = Vector2.from_angle(randf_range(-0.6, 0.6)) # From upstream.
		_wave_past = -34.0
		_hit = false
		_ducked = false
		_wave_in = randf_range(12.0, 17.0)
		Sounds.play(seat.view, "rome_tiber_breaker", Vector3(-6, 0, 0), 3.0, 0.8)
	if _wave_past < 40.0:
		_wave_past += delta * 7.0
		if _wave_past > -2.0 and _duck > 0.55:
			_ducked = true
		if not _hit and _wave_past > 0.3:
			_hit = true
			if not _ducked:
				speed = speed * 0.35 + _wave_way * 2.2
				_spin += (0.9 if randf() < 0.5 else -0.9)
				_roll = 0.28 * signf(_spin)
				_wet = 1.0
				_wake(at, 1.6)
				Sounds.play(seat.view, "rome_tiber_plunge", Vector3.ZERO, -5.0, 1.25)


func _tell_story() -> void:
	match phase:
		OUT:
			if _phase_time > 2.0:
				_say_once("plunged")
			if left_to_go() < 66.0 and not _voice.is_speaking():
				_say_once("torrent")
			if left_to_go() < HELP_AT:
				phase = SEEKING
				_phase_time = 0.0
				var side := -1.0 if at.x > 6.0 else 1.0
				_cloak_at = at - Vector2(0, -1) * 7.0 + Vector2(side * 7.0, 0.0)
				_cloak.visible = true
				_voice.quiet()
				_say("help")
				_flash()
		SEEKING:
			_cloak_at += Vector2(0.15, 0.0) * get_process_delta_time()
			if _phase_time > 9.0 and not _voice.is_speaking() and not _said.has("again"):
				_said["again"] = true
				_say("help")
				_flash()
			if left_to_go() < 1.7:
				phase = HOME
				_phase_time = 0.0
				carrying = true
				speed *= 0.3
				_say("aeneas")
				_wake(_cloak_at, 1.3)
				Sounds.play(seat.view, "rome_tiber_plunge", Vector3.ZERO, -8.0, 1.4)
		HOME:
			if left_to_go() < REACHED:
				_land()


## Says what matters now: a great wave, or which way to swim.
func _guide() -> void:
	var text := COMMON
	if not _hit and _wave_past > -20.0:
		text = "A great wave is coming. Hold [Space] as it reaches you."
	elif phase == SEEKING:
		text += "Caesar is %s." % _bearing(_cloak_at)
	elif phase == HOME:
		text += "Bring him to the fire."
	elif phase == OUT and _phase_time > 6.0:
		text += "Swim to the fire."
	else:
		return
	if text != _told:
		_told = text
		seat.say_hint(text)


## Where a place lies from the way the swimmer faces.
func _bearing(place: Vector2) -> String:
	var way := place - at
	var off := wrapf(atan2(-way.x, -way.y) - heading, -PI, PI)
	if absf(off) < 0.5:
		return "ahead"
	if absf(off) > 2.4:
		return "behind you"
	return "to the left" if off > 0.0 else "to the right"


func _flash() -> void:
	var rome := Rome.of(self)
	if rome != null:
		rome.strike(0.9)
	_bolt = 1.0


func _land() -> void:
	phase = ASHORE
	_phase_time = 0.0
	rescues += 1
	seat.say_hint("")
	_wet_cloak.visible = true
	_veil = Veil.over(self, 0.0, 1.3)
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["caesar_saved"] = rescues
		rome.tell(&"swim", {"rescues": rescues})
	get_tree().create_timer(2.9, false).timeout.connect(func() -> void:
		if phase == IDLE:
			_say("god")
			Rome.play(self, "1.2"))


func _say(id: String) -> void:
	_said[id] = true
	_voice.speak("rome_tiber/" + id)


func _say_once(id: String) -> void:
	if not _said.has(id):
		_say(id)


func _show(delta: float) -> void:
	for i: int in _wakes.size():
		_wakes[i].z += delta
	var rise := FLOAT_AT + 0.10 * sin(_clock * 2.3) - _duck * 1.5 - (0.06 if carrying else 0.0)
	var eye := Vector3(at.x, _bob + rise, at.y)
	if _duck < 0.3: # A steep little wave never drowns the view.
		eye.y = maxf(eye.y, river(at) + 0.13)
	var ahead := _ahead()
	var slope := river(at + ahead) - river(at - ahead)
	var pitch := clampf(slope * 0.22, -0.2, 0.2) + 0.03 + _look.y - _duck * 0.12
	var pad := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_look.x = clampf(_look.x + pad.x * delta * 2.0, -1.9, 1.9)
	seat.view.global_transform = Transform3D(Basis(Vector3.UP, heading + _look.x) * Basis(Vector3.RIGHT, pitch) * Basis(Vector3.BACK, -_roll), _globe.global_position)
	for material: ShaderMaterial in [_river, _cloth]:
		material.set_shader_parameter(&"eye", eye)
		material.set_shader_parameter(&"clock", _clock)
		material.set_shader_parameter(&"bolt", _bolt)
		material.set_shader_parameter(&"breaker", Vector3(_wave_way.x, _wave_way.y, _wave_past))
	_river.set_shader_parameter(&"wakes", PackedVector4Array(_wakes))
	_river.set_shader_parameter(&"wet", _wet)
	_river.set_shader_parameter(&"flash", _bolt)
	_river.set_shader_parameter(&"flash_at", at + ahead * 6.0)
	if _cloak.visible:
		if carrying: # He is towed at the right side, by the collar.
			var beside := at + ahead * 1.25 + ahead.rotated(PI / 2.0) * 0.85
			_cloak_at = _cloak_at.lerp(beside, 1.0 - exp(-4.0 * delta))
			_cloth.set_shader_parameter(&"held", minf(_phase_time, 1.0))
			_cloth.set_shader_parameter(&"turn", heading + 0.25 * sin(_clock * 0.8))
		else:
			_cloth.set_shader_parameter(&"held", 0.0)
			_cloth.set_shader_parameter(&"turn", 0.7 + _clock * 0.06)
		_cloth.set_shader_parameter(&"at", Vector3(_cloak_at.x, 0, _cloak_at.y))
	var deep := eye.y < river(at)
	_flood.volume_db = lerpf(_flood.volume_db, -26.0 if deep else 2.0, 1.0 - exp(-9.0 * delta))
	_under.volume_db = lerpf(_under.volume_db, 2.0 if deep else -60.0, 1.0 - exp(-7.0 * delta))


## What stays on the jetty afterwards: his cloak thrown over the tall post, wet through.
func _hang_cloak() -> Node3D:
	var hung := pivot(Vector3(-0.70, 0, -0.27))
	const AROUND := 72
	const DOWN := 16
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j: int in DOWN + 1:
		for i: int in AROUND + 1:
			tool.set_uv(Vector2(i / float(AROUND) * 3.0, j / float(DOWN) * 2.0))
			tool.add_vertex(_drape(TAU * i / AROUND, j / float(DOWN)))
	for j: int in DOWN:
		for i: int in AROUND:
			var k := j * (AROUND + 1) + i
			for corner: int in [k, k + 1, k + AROUND + 1, k + 1, k + AROUND + 2, k + AROUND + 1]:
				tool.add_index(corner)
	tool.generate_normals()
	var wool := StandardMaterial3D.new()
	wool.albedo_color = Color(0.22, 0.018, 0.026)
	wool.roughness = 0.42
	wool.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(wool)
	Blocks.light_from_probes(part(tool.commit(), Vector3.ZERO, hung))
	var pool := cylinder(0.27, 0.004, Vector3(0.12, 0.004, 0.10), "#0b0d10 r0.05 a0.5", hung)
	pool.scale.z = 0.7
	return hung


## The cloak at an angle round the post, from its top (0) to its hem (1).
static func _drape(angle: float, down: float) -> Vector3:
	var fall := maxf(down - 0.12, 0.0) / 0.88
	var wide := 0.095 * smoothstep(0.0, 0.16, down) + 0.075 * fall
	wide += fall * (0.030 * sin(angle * 5.0 + 0.6) + 0.020 * sin(angle * 9.0 + 2.0 + fall)) + 0.012 * fall * sin(angle * 14.0)
	var long := 0.66 + 0.13 * sin(angle + 0.8) + 0.07 * sin(angle * 2.0 + 2.2) + 0.02 * sin(angle * 5.0)
	return Vector3(cos(angle) * wide, 1.085 - 0.03 * smoothstep(0.0, 0.16, down) - long * fall, sin(angle) * wide)


## Black water over the eyes, between the room and the river.
class Veil extends CanvasLayer:
	var _dark := ColorRect.new()
	var _to := 1.0
	var _seconds := 0.12

	static func over(from: Node, start: float, seconds := 0.12) -> Veil:
		var made := Veil.new()
		made._dark.color.a = start
		made._seconds = seconds
		var player := from.get_tree().get_first_node_in_group(&"player")
		(player.get_parent() if player != null else from.get_tree().root as Node).add_child(made)
		return made

	func _init() -> void:
		name = "Veil"
		layer = 5
		_dark.color = Color(0.004, 0.010, 0.012, 0.0)
		_dark.set_anchors_preset(Control.PRESET_FULL_RECT)
		_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_dark)

	func lift() -> void:
		_to = -0.5 # Black a moment longer than it takes to fade.
		_seconds = 0.8
		_dark.color.a = maxf(_dark.color.a, 1.0)

	func _process(delta: float) -> void:
		_dark.color.a = move_toward(_dark.color.a, _to, delta / _seconds)
		if _dark.color.a <= 0.0 and _to < 0.0:
			queue_free()
