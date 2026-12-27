class_name MoonLabGolf
extends Prop
## Theo Lamb's golf tee: a sampling scoop on a six-iron's shaft, a bucket of balls, and three flags.
## Balls fly as they really would, with no air and a sixth of the weight, and stay where they stop.

const TEE := Vector3(0.32, 0.075, -0.1)
const FASTEST := 20.0 # Meters a second off the club, which goes 247 meters.
const LONGEST_BACK := 2.1 # Radians that the club goes back.
const DOWN_SECONDS := 0.42
const BACK_SECONDS := 2.2 # From the ball to the top of the backswing.
const SNAP := 0.16 # How long before the ball the second press counts.
const THEO := 214.0
const PINS: Array[Vector2] = [Vector2(36, -82), Vector2(56, -124), Vector2(-4, -226)]
const BOUNCE := 0.52
const MOST_BALLS := 60
const BALL := 0.036

enum { READY, BACK, DOWN, AWAY }

var best := 0.0
var closest := INF
## Where balls lie, from the middle of the floor.
var lying: Array[Vector3] = []
var state := READY
var power := 0.0

var _aim := 0.166
var _loft := 0.76
var _time := 0.0
var _pressed_at := -1.0
var _miss := 0.0
var _is_clean := false
var _at := Vector3.ZERO
var _speed := Vector3.ZERO
var _from := Vector3.ZERO
var _rolled := false
var _flown := 0.0
var _watch := 0.0

var _station: PropStation
var _frame: Node3D
var _swing: Node3D
var _racked: Node3D
var _tee_ball: MeshInstance3D
var _ball: MeshInstance3D
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
var _trail_points := PackedVector3Array()
var _line: MeshInstance3D
var _balls: MultiMeshInstance3D
var _dust: CPUParticles3D
var _sign: Label3D
var _near_sign: Label3D
var _lamps: MultiMeshInstance3D
var _said := ""
var _near: Interactable
var _near_which := -1
var _wait := 0.0


func _ready() -> void:
	words("GOLF", 0.09, Vector3(-1.7, 1.505, -0.85), Color("f4efe2"), "sign")
	words("LONGEST DRIVE", 0.045, Vector3(-1.7, 1.37, -0.853), Color("2a2d2e"), "sign")
	words("T. LAMB      214 M", 0.062, Vector3(-1.7, 1.24, -0.853), Color("26345e"), "hand")
	_sign = words("", 0.062, Vector3(-1.7, 1.1, -0.853), Color("a8371f"), "hand")
	_near_sign = words("", 0.045, Vector3(-1.7, 0.965, -0.853), Color("a8371f"), "hand")
	_racked = pivot(Vector3(1.085, 0.02, -0.02))
	_racked.rotation = Vector3(-0.1, 0, 0.05)
	_make_club(_racked, Vector3(0, 0.95, 0))
	# A bucket of balls.
	lathe([Vector2(0, 0), Vector2(0.11, 0), Vector2(0.14, 0.24), Vector2(0.15, 0.25), Vector2(0.135, 0.245), Vector2(0.12, 0.12)], Vector3(1.0, 0, -0.75), "#b4b9bb r0.38 m0.75")
	for i: int in 11:
		ball(BALL, Vector3(1.0 + sin(i * 2.4) * 0.08 * (0.3 + 0.07 * i), 0.2 + 0.012 * (i % 4), -0.75 + cos(i * 2.4) * 0.08 * (0.3 + 0.07 * i)), "#f2f0e8 r0.4")
	cylinder(0.012, 0.045, TEE + Vector3(0, -0.05, 0), "#d2571e r0.5")
	_tee_ball = ball(BALL, TEE + Vector3(0, BALL * 0.6, 0), "#f2f0e8 r0.4")
	_frame = pivot(TEE)
	_swing = pivot(Vector3(-0.5, 0.98, 0.0), _frame)
	_make_club(_swing, Vector3.ZERO)
	_line = box(Vector3(0.012, 0.004, 0.5), Vector3(0, -0.03, -0.42), "#d2571e r0.5 g0.5", _frame)
	_ball = ball(BALL, Vector3.ZERO, "#ffffff r0.4 g0.9")
	_ball.top_level = true
	_ball.visibility_range_end = 0.0
	_ball.hide()
	_trail_mesh = ImmediateMesh.new()
	_trail = part(_trail_mesh, Vector3.ZERO)
	_trail.top_level = true
	_trail.visibility_range_end = 0.0
	_trail.custom_aabb = AABB(Vector3.ONE * -700.0, Vector3.ONE * 1400.0)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail.material_override = glow
	_make_pins()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Shapes.sphere(Vector3.ONE * BALL * 2.0, Blocks.material("#f2f0e8 r0.4"), 10)
	many.instance_count = MOST_BALLS
	many.visible_instance_count = 0
	_balls = MultiMeshInstance3D.new()
	_balls.multimesh = many
	_balls.top_level = true
	_balls.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	add_child(_balls)
	_dust = MoonLabThumper.make_dust(26, 1.1, 1.8)
	_dust.top_level = true
	add_child(_dust)
	_station = station("Take a swing", "", Vector3(0.9, 0.5, 0.9), Vector3(0.2, 0.28, 0.0), TEE + Vector3(0, 1.45, 2.3), TEE + Vector3(0, 0.6, -4.0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_step_up)
	_station.finished.connect(_step_down)
	_near = handle("Pick up the ball", Vector3.ONE * 0.4, Vector3.ZERO, _pick_up)
	_near.top_level = true
	_near.enabled = false
	_near.collision_layer = 0
	remember()
	MoonBase.outdoors(self)
	_swing.hide()
	_line.hide()
	_turn(0.0)
	_write()


## The club hangs from the hands down to the ball.
func _make_club(parent: Node3D, top: Vector3) -> void:
	var foot := top + (Vector3(0.5, -0.98, 0) if parent == _swing else Vector3(0, -0.93, 0))
	var along := (foot - top).normalized()
	tube([top - along * 0.12, top + along * 0.16], 0.019, "#2a2d2e r0.9", parent)
	tube([top + along * 0.16, foot], 0.009, "#b4b9bb r0.3 m0.8", parent)
	# The scoop, turned to hit with its back.
	var head := pivot(foot, parent)
	head.rotation.y = -0.1
	var blade := part(Shapes.prism(PackedVector2Array([Vector2(-0.03, -0.045), Vector2(0.075, -0.045), Vector2(0.085, -0.02), Vector2(0.075, 0.035), Vector2(-0.01, 0.01)]), 0.018, Blocks.material("#c9cdd0 r0.25 m0.9")), Vector3(0, 0.02, 0), head)
	blade.rotation.x = 0.35
	box(Vector3(0.09, 0.012, 0.045), Vector3(0.025, -0.022, 0.022), "#c9cdd0 r0.25 m0.9", head)


func _make_pins() -> void:
	for i: int in PINS.size():
		var at := MoonBase.middle + Vector3(PINS[i].x, 0, PINS[i].y)
		at.y = MoonGround.height(at)
		var pin := pivot(to_local(at))
		cylinder(0.02, 2.6, Vector3(0, 1.3, 0), "#e8e2d0 r0.5", pin)
		tube([Vector3(0, 2.58, 0), Vector3(0.7, 2.58, 0)], 0.008, "#b4b9bb r0.4 m0.6", pin) # Nothing else would hold it out.
		box(Vector3(0.68, 0.42, 0.01), Vector3(0.35, 2.36, 0), "#d2571e r0.7", pin)
		for face: float in [0.0, PI]:
			var number := words(str(i + 1), 0.34, Vector3(0.35, 2.36, 0.008 if face == 0.0 else -0.008), Color("f4efe2"), "sign", pin)
			number.rotation.y = face
			number.visibility_range_end = 90.0
		lathe([Vector2(0.17, 0.0), Vector2(0.21, 0.02), Vector2(0.2, 0.035), Vector2(0.17, 0.03), Vector2(0.16, 0.005)], Vector3.ZERO, "#b4b9bb r0.38 m0.75", pin)
		cylinder(0.165, 0.012, Vector3(0, 0.004, 0), "#101112 r1", pin)
		pin.rotation.y = 0.5 + i
	_lamps = MultiMeshInstance3D.new()
	_lamps.name = "FlagLamps"
	_lamps.multimesh = MultiMesh.new()
	_lamps.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_lamps.multimesh.mesh = QuadMesh.new()
	_lamps.multimesh.instance_count = PINS.size()
	for i: int in PINS.size():
		_lamps.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, to_local(MoonBase.middle + Vector3(PINS[i].x, MoonGround.height(MoonBase.middle + Vector3(PINS[i].x, 0, PINS[i].y)) - MoonBase.middle.y + 2.75, PINS[i].y))))
	var look := ShaderMaterial.new() # As on the landing pads: a flag this far off is only a speck.
	look.shader = load("res://game/props/moon/lander_halo.gdshader")
	look.set_shader_parameter(&"least", 0.075)
	look.set_shader_parameter(&"steady", 1.2)
	_lamps.material_override = look
	_lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lamps.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	_lamps.hide()
	add_child(_lamps)


## The flag that the aim points nearest to, from 0, or -1 where there is none.
func flag_ahead() -> int:
	var found := -1
	var least := 0.12
	for i: int in PINS.size():
		var way := global_basis.inverse() * (MoonBase.middle + Vector3(PINS[i].x, 0, PINS[i].y) - to_global(TEE))
		var off := absf(angle_difference(atan2(-way.x, -way.z), _aim))
		if off < least:
			least = off
			found = i
	return found


func distance_to(flag: int) -> float:
	var tee := to_global(TEE) - MoonBase.middle
	return PINS[flag].distance_to(Vector2(tee.x, tee.z))


## How far from the tee a clean swing comes down first, on level ground.
func carry(strength: float) -> float:
	return pow(FASTEST * strength, 2.0) * sin(2.0 * _loft) / MoonBase.GRAVITY


func _describe() -> void:
	var flag := flag_ahead()
	var text := "[A] [D]  Aim     [W] [S]  Loft: %d°     [Hold Space]  Swing back     [Esc]  Step back" % roundi(rad_to_deg(_loft))
	if state == BACK:
		text = "Release [Space] to swing. Press it again at the ball.      Lands at %d m" % (roundi(carry(power) / 5.0) * 5)
	if flag >= 0:
		text += "      Flag %d: %d m" % [flag + 1, roundi(distance_to(flag))]
	if text != _said:
		_said = text
		_station.say_hint(text)


func _step_up() -> void:
	_lamps.show()
	_swing.show()
	_racked.hide()
	_line.show()
	_tee_up()


func _step_down() -> void:
	_lamps.hide()
	_swing.hide()
	_racked.show()
	_line.hide()
	_station.field_of_view = 0.0
	if state != AWAY:
		state = READY


func _tee_up() -> void:
	state = READY
	power = 0.0
	_time = 0.0
	_pressed_at = -1.0
	_swing.basis = _pose(0.0)
	_tee_ball.show()
	_station.field_of_view = 0.0
	_turn(0.0)
	_said = ""
	_describe()


## The club turned back by some radians, around the hands.
func _pose(back: float) -> Basis:
	var shaft := Vector3(0.5, -0.98, 0).normalized()
	return Basis(shaft.cross(Vector3.FORWARD).normalized(), -back)


func _turn(by: float) -> void:
	_aim = clampf(_aim + by, -0.9, 1.1)
	_frame.rotation.y = _aim
	if state == READY and _station != null and _station.in_use():
		_describe()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion and state == READY:
		_turn(-(event as InputEventMouseMotion).screen_relative.x * 0.0008)
	elif event.is_action_pressed(&"fire"):
		if state == DOWN and _pressed_at < 0.0:
			_pressed_at = _time
		elif state == AWAY and _flown > 1.0 and _station.is_held():
			_settle_early()


## Another ball while the last one is still up: it is set down where it was going to land.
func _settle_early() -> void:
	for i: int in 4000:
		if not _step_ball(1.0 / 60.0):
			break


func _physics_process(delta: float) -> void:
	if state == AWAY:
		_fly(delta)
	if not _station.in_use():
		_look_for_balls(delta)
		return
	match state:
		READY:
			var stick := _station.stick()
			_turn(-stick.x * delta * 0.5)
			if stick.y != 0.0:
				_loft = clampf(_loft - stick.y * delta * 0.4, 0.26, 1.13)
				_describe()
			if _station.is_held():
				state = BACK
				_time = 0.0
		BACK:
			_time += delta
			power = 1.0 - absf(1.0 - fmod(_time / BACK_SECONDS, 2.0)) # Up to the top, and slowly down again.
			_swing.basis = _pose(power * LONGEST_BACK)
			_describe()
			if not _station.is_held():
				if power < 0.06:
					_tee_up()
					return
				state = DOWN
				_time = 0.0
				sound("moon_lab_swish", TEE, -10.0)
		DOWN:
			_time += delta
			var t := _time / DOWN_SECONDS
			_swing.basis = _pose(power * LONGEST_BACK * (1.0 - t * t))
			if t >= 1.0:
				_hit()
	_follow(delta)


func _hit() -> void:
	var early := DOWN_SECONDS - _pressed_at if _pressed_at >= 0.0 else INF
	_is_clean = early <= SNAP
	_miss = 0.0 if _is_clean else randf_range(-1.0, 1.0) * (0.11 if _pressed_at >= 0.0 else 0.06)
	launch(power * (1.0 if _is_clean else 0.86), _aim + _miss)
	_station.say_hint("[Space]  Next ball     [Esc]  Step back")
	create_tween().tween_method(func(back: float) -> void: _swing.basis = _pose(back), 0.0, -power * 1.7, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


## For pictures: a ball some seconds into its flight.
func jump(seconds: float) -> void:
	launch(0.95, _aim)
	for i: int in roundi(seconds * 60.0):
		_fly(1.0 / 60.0)
	_follow(0.0)
	_draw_trail()
	set_physics_process(false)


## Sends a ball off with some part of a full swing.
func launch(strength: float, way: float) -> void:
	state = AWAY
	_flown = 0.0
	_rolled = false
	_watch = 0.0
	_tee_ball.hide()
	_from = to_global(TEE + Vector3(0, BALL * 0.6, 0))
	_at = _from
	var ahead := global_basis * Vector3(-sin(way), 0, -cos(way))
	_speed = (ahead * cos(_loft) + Vector3.UP * sin(_loft)) * FASTEST * strength
	_trail_points = PackedVector3Array([_from])
	_ball.show()
	sound("moon_lab_golf", TEE, 0.0)
	MoonBase.enter(self, "golf")


func _fly(delta: float) -> void:
	_flown += delta
	if not _rolled and not _step_ball(delta):
		return
	_ball.global_position = _at
	var camera := get_viewport().get_camera_3d()
	if camera != null: # Never smaller than a speck.
		_ball.scale = Vector3.ONE * maxf(1.0, camera.global_position.distance_to(_at) * tan(deg_to_rad(camera.fov / 2.0)) * 0.075)
	if _trail_points[-1].distance_to(_at) > 0.6:
		_trail_points.append(_at)
		_draw_trail()
	if _rolled:
		_watch += delta
		if _watch > 2.6:
			_ball.hide()
			_trail_mesh.clear_surfaces()
			if _station.in_use():
				_tee_up()
			else:
				state = READY
				_tee_ball.show()


## One step of the ball. False once it lies still.
func _step_ball(delta: float) -> bool:
	if _rolled:
		return false
	_speed.y -= MoonBase.GRAVITY * delta
	var next := _at + _speed * delta
	var ground := MoonGround.height(next) + BALL
	if next.y <= ground:
		next.y = ground
		var up := MoonGround.normal(next)
		var into := _speed.dot(up)
		if into < 0.0:
			var along := _speed - up * into
			if into < -0.8:
				_puff(next, -into)
			_speed = along * (0.72 if into < -0.35 else 1.0 - 1.4 * delta) - up * into * (BOUNCE if into < -0.35 else 0.0)
	_at = next
	if _speed.length() < 0.25 and _at.y - ground < 0.02 and (MoonGround.normal(_at).y > 0.96 or _flown > 40.0) or _flown > 60.0:
		_stop()
		return false
	return true


func _puff(at: Vector3, speed: float) -> void:
	_dust.global_position = at
	_dust.restart()
	var base := MoonBase.of(self)
	if base != null:
		base.tell(&"thump", {"at": at, "size": clampf(speed / 200.0, 0.01, 0.08)})


func _stop() -> void:
	_rolled = true
	var flat := Vector2(_at.x - _from.x, _at.z - _from.z).length()
	var here := _at - MoonBase.middle
	var said := "The ball went %d meters." % roundi(flat)
	var pin := 0
	var off := INF
	for i: int in PINS.size():
		var d := PINS[i].distance_to(Vector2(here.x, here.z))
		if d < off:
			off = d
			pin = i
	var is_in := off < 0.6
	if is_in:
		said = "The ball is in hole %d. The distance was %d meters." % [pin + 1, roundi(flat)]
		sound("moon_lab_cup", TEE, -4.0)
	else:
		lying.append(here)
		if lying.size() > MOST_BALLS:
			lying.pop_front()
		_show_balls()
		if off < 45.0:
			said += " " + _missed_by(pin, here)
	if flat > best:
		best = flat
	if not _is_clean and _station.in_use() and not is_in:
		said += " You pressed [Space] too early for a straight shot." if _pressed_at >= 0.0 else " Press [Space] again as the club meets the ball."
	closest = minf(closest, off)
	_write()
	Captions.say(self, said, 7.0)


## Where the ball lies from a flag, as seen from the tee.
func _missed_by(pin: int, here: Vector3) -> String:
	var tee := to_global(TEE) - MoonBase.middle
	var way := (PINS[pin] - Vector2(tee.x, tee.z)).normalized()
	var off := Vector2(here.x, here.z) - PINS[pin]
	if off.length() < 3.0:
		return "It is %.1f meters from flag %d." % [off.length(), pin + 1]
	var along := roundi(off.dot(way))
	var side := roundi(off.dot(Vector2(-way.y, way.x)))
	var parts := PackedStringArray()
	if along != 0:
		parts.append("%d meters %s" % [absi(along), "past" if along > 0 else "short of"])
	if side != 0:
		parts.append("%d meters to the %s of" % [absi(side), "right" if side > 0 else "left"])
	return "It is %s flag %d." % [" and ".join(parts), pin + 1]


func _write() -> void:
	_near_sign.text = "NEAREST A FLAG      %.1f M" % closest if closest < 1000.0 else ""
	_sign.text = "YOU      %s" % ("%d M" % roundi(best) if best > 0.0 else "______")


## A ribbon turned to the camera, about two dots wide however far away it is.
func _draw_trail() -> void:
	_trail_mesh.clear_surfaces()
	var camera := get_viewport().get_camera_3d()
	var n := _trail_points.size()
	if n < 2 or camera == null:
		return
	_trail.global_transform = Transform3D.IDENTITY
	var eye := camera.global_position
	var dot := tan(deg_to_rad(camera.fov / 2.0)) / 420.0
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in n:
		var along := _trail_points[mini(i + 1, n - 1)] - _trail_points[maxi(i - 1, 0)]
		var away := _trail_points[i] - eye
		var side := along.cross(away).normalized() * maxf(away.length() * dot, 0.004)
		_trail_mesh.surface_set_color(Color(1.0, 0.55, 0.22, lerpf(0.12, 1.0, float(i) / n)))
		_trail_mesh.surface_add_vertex(_trail_points[i] - side)
		_trail_mesh.surface_set_color(Color(1.0, 0.55, 0.22, lerpf(0.12, 1.0, float(i) / n)))
		_trail_mesh.surface_add_vertex(_trail_points[i] + side)
	_trail_mesh.surface_end()


## The camera stands behind the ball, and then watches it go through ever longer glass.
func _follow(_delta: float) -> void:
	var eye := to_global(TEE) + (global_basis * Basis(Vector3.UP, _aim)) * Vector3(0.05, 1.35, 2.2)
	var goal := to_global(TEE) + (global_basis * Basis(Vector3.UP, _aim)) * Vector3(0.0, 1.0 if state == AWAY else 0.75, -3.5)
	var field := 0.0
	if state == AWAY:
		var away := eye.distance_to(_at)
		goal = goal.lerp(_at, smoothstep(0.1, 1.1, _flown))
		field = lerpf(Settings.field_of_view, clampf(rad_to_deg(2.0 * atan(14.0 / away)), 7.0, Settings.field_of_view), smoothstep(0.8, 3.0, _flown))
	_station.field_of_view = field
	var way := (goal - eye).normalized()
	_station.aim(Transform3D(Basis.looking_at(way, Vector3.UP if absf(way.y) < 0.98 else Vector3.BACK), eye))


func _show_balls() -> void:
	_balls.multimesh.visible_instance_count = lying.size()
	for i: int in lying.size():
		_balls.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, lying[i] + MoonBase.middle))


## A ball that somebody walks up to can be picked up.
func _look_for_balls(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or lying.is_empty():
		return
	_wait = 0.3
	var base := MoonBase.of(self)
	if base == null or base.player() == null:
		return
	var here := base.player().global_position - MoonBase.middle
	_near_which = -1
	for i: int in lying.size():
		if lying[i].distance_to(here) < 2.6 and (_near_which < 0 or lying[i].distance_to(here) < lying[_near_which].distance_to(here)):
			_near_which = i
	_near.enabled = _near_which >= 0
	_near.collision_layer = Interactable.LAYER if _near.enabled else 0
	if _near.enabled:
		_near.global_position = lying[_near_which] + MoonBase.middle


func _pick_up(player: Player) -> void:
	if _near_which < 0 or _near_which >= lying.size():
		return
	lying.remove_at(_near_which)
	_near_which = -1
	_wait = 0.0
	_near.enabled = false
	_near.collision_layer = 0
	_show_balls()
	var item := Held.new(&"golf_ball", "Golf ball", Vector3.ONE * BALL * 2.0)
	ball(BALL, Vector3(0, BALL, 0), "#f2f0e8 r0.4", item)
	Hands.of(player).take(item)
	sound("clink", Vector3.ZERO, -14.0)


func capture() -> Variant:
	return {"best": best, "closest": closest if closest < INF else -1.0, "balls": lying.map(func(at: Vector3) -> Array: return [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)])}


func restore(saved: Variant) -> void:
	best = float(saved.get("best", 0.0))
	closest = float(saved.get("closest", -1.0))
	if closest < 0.0:
		closest = INF
	lying.clear()
	for at: Array in saved.get("balls", []):
		lying.append(Vector3(at[0], at[1], at[2]))
	_show_balls()
	_write()
