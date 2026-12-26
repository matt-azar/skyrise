class_name B13Weight
extends FinaleAct
## The weight that has nobody at it. The player leans into it and rolls it half round the hall,
## along a groove that is worn into the floor. On the other side another comes the other way,
## as fast, with nobody behind it. They strike in the north and break, the gold in them runs out,
## and the paving there sinks into a stair.
##
## Angles are degrees round the hall from the south, positive to the east.

const GROOVE := 21.0 # These five are the same as in tools/finale/land/b13.py.
const STAIR_TOP := -19.8
const STAIR_END := -28.5
const STAIR_DEEP := 4.9
const STAIR_WIDE := 1.8
const FROM := 14.0
const OTHER_FROM := -52.0 # The other waits there among the rest, until the player has come as far.
const MEET := 177.2
const SIZE := 1.1 # Low enough to look over.
const RADIUS := 1.04
const FAST := 1.5 ## Meters a second, once it rolls.
const GAINS := 0.42 # Speed it gains each second.
const LOSES := 1.5
const BUDGE := 0.7 # Seconds of leaning before it stirs.
const STEPS := 24
const RUN := preload("res://game/props/finale/inferno/b13_run.gdshader")

var at_angle := FROM
var speed := 0.0

var _hall: B13Hall
var _mine: AnimatableBody3D
var _other: AnimatableBody3D
var _handle: Interactable
var _rolls: Array[AudioStreamPlayer3D] = []
var _materials: Array[ShaderMaterial] = []
var _leaning := false # By the key, rather than by walking.
var _leaned := 0.0
var _struck := false
var _steps: Array[Node3D] = []
var _shade: StandardMaterial3D # At the foot of each step, once they are steps.
var _plank: AnimatableBody3D
var _shells: Array[Node3D] = []
var _spills: Array[Node3D] = []
var _runs: Array[ShaderMaterial] = []
var _after: Array[CollisionShape3D] = []


## A place in the groove.
static func on_groove(degrees: float, out := GROOVE) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(sin(a) * out, 0, cos(a) * out)


## The way along the groove from there, away from the south on the east side.
static func along(degrees: float) -> Vector3:
	var a := deg_to_rad(degrees)
	return Vector3(cos(a), 0, -sin(a))


func focus() -> Vector3:
	if is_done():
		return to_global(Vector3(0, -STAIR_DEEP + 1.4, -32.0))
	return to_global(on_groove(at_angle + (12.0 if speed > 0.1 else 0.0)) + Vector3.UP * 1.2)


func other_angle() -> float:
	return minf(OTHER_FROM, -at_angle)


func capture() -> Dictionary:
	return {"at": at_angle}


func restore(state: Dictionary) -> void:
	if not is_done():
		at_angle = clampf(state.get("at", FROM), FROM, MEET - 2.0)
		_place_weights(0.0)


func _build() -> void:
	remember()
	_hall = B13Hall.of(self)
	for i: int in 2:
		var weight := AnimatableBody3D.new()
		weight.sync_to_physics = false
		var solid := CollisionShape3D.new()
		var ball := SphereShape3D.new()
		ball.radius = RADIUS
		solid.shape = ball
		weight.add_child(solid)
		var material := _hall.stone(Color("#8a7d6a"), 1.0, 0.3)
		var rock := _hall.put("weight", material, Vector3.ZERO, weight)
		rock.name = "Rock"
		rock.scale = Vector3.ONE * SIZE
		add_child(weight)
		_materials.append(material)
		_rolls.append(loop("loop_b13_roll", Vector3.ZERO, -60.0, 60.0, weight))
		if i == 0:
			_mine = weight
		else:
			_other = weight
			rock.rotation = Vector3(1.0, 2.0, 0.5)
	_handle = handle("Lean into the boulder", Vector3(1.8, 1.5, 0.5), Vector3.ZERO, func(_player: Player) -> void: _leaning = not _leaning)
	_add_stair()
	_add_pieces()
	_place_weights(0.0)


func _physics_process(delta: float) -> void:
	if player_at().y < -9.0 or player_at().y > 30.0:
		player().place(to_global(on_groove(at_angle - 6.0 if not is_done() else 165.0) + Vector3.UP * 0.4))
	if _struck or is_done():
		return
	var pushing := _is_pushing()
	_leaned = _leaned + delta if pushing else 0.0
	if pushing and _leaned > BUDGE:
		speed = move_toward(speed, FAST, GAINS * delta)
	else:
		speed = move_toward(speed, 0.0, LOSES * delta)
	if pushing:
		_hold_player(delta)
	var went := minf(speed * delta / GROOVE, deg_to_rad(MEET - at_angle))
	at_angle += rad_to_deg(went)
	if speed > 0.0:
		_place_weights(went)
		if at_angle >= MEET - 0.01:
			_strike()
	for i: int in 2:
		var loud := speed / FAST if i == 0 or -other_angle() > -OTHER_FROM + 0.1 else 0.0
		_rolls[i].volume_db = lerpf(-40.0, -3.0 if i == 0 else 0.0, sqrt(loud))
		_rolls[i].pitch_scale = lerpf(0.6, 1.0 if i == 0 else 0.92, loud)
		if loud > 0.0 and not _rolls[i].playing:
			_rolls[i].play()
		elif loud == 0.0 and _rolls[i].playing:
			_rolls[i].stop()
	player().rumble = 0.006 * speed / FAST if pushing else 0.0
	if speed == 0.0 and pushing and _leaned < BUDGE:
		(_mine.get_node(^"Rock") as Node3D).position = Vector3.ONE * 0.004 * sin(_leaned * 70.0)


## Whether the player stands behind it and walks against it, or holds on to it.
func _is_pushing() -> bool:
	var who := player()
	var away := on_groove(at_angle) - Vector3(player_at().x, 0, player_at().z)
	var ahead := along(at_angle)
	var near := away.length() < RADIUS + Player.RADIUS + (1.6 if _leaning else 0.35) and away.dot(ahead) > 0.75 * away.length() and absf(player_at().y) < 1.0
	if not near or who.frozen or who.station != null:
		_leaning = false
		return false
	var input := Input.get_vector(&"left", &"right", &"forward", &"back")
	if input != Vector2.ZERO:
		var wish := global_basis.inverse() * Vector3(input.x, 0, input.y).rotated(Vector3.UP, who.yaw)
		if wish.normalized().dot(ahead) > 0.55:
			return true
		_leaning = false
	return _leaning


## Keeps the player behind it, and turns them as the groove turns.
func _hold_player(delta: float) -> void:
	var who := player()
	var ahead := along(at_angle)
	var aim := on_groove(at_angle) - ahead * (RADIUS + Player.RADIUS + 0.06)
	var off := aim - Vector3(player_at().x, 0, player_at().z)
	var side := off - ahead * off.dot(ahead)
	var step := side * minf(1.0, 5.0 * delta)
	if _leaning:
		step = off.limit_length(3.0 * delta)
	who.move_and_collide(global_basis * step)
	who.yaw += speed * delta / GROOVE


func _place_weights(went: float) -> void:
	for i: int in 2:
		var weight := _mine if i == 0 else _other
		var angle := at_angle if i == 0 else other_angle()
		if i == 1 and -angle <= -OTHER_FROM + 0.001 and went > 0.0:
			continue
		var sunk := 0.2 * (1.0 - smoothstep(170.0, 174.0, absf(angle)))
		weight.position = on_groove(angle) + Vector3.UP * (RADIUS - sunk - 0.06)
		var ahead := along(angle) * (1.0 if i == 0 else -1.0)
		var rock := weight.get_node(^"Rock") as Node3D
		rock.basis = (Basis(Vector3.UP.cross(ahead).normalized(), went * GROOVE / RADIUS) * rock.basis).orthonormalized().scaled(Vector3.ONE * SIZE)
		rock.position = Vector3.ZERO
		_materials[i].set_shader_parameter(&"seen", Vector2(_hall.light_on_groove(angle), 0))
	_handle.position = _mine.position - along(at_angle) * (RADIUS - 0.1) + Vector3.UP * 0.1
	_handle.rotation.y = atan2(-along(at_angle).x, -along(at_angle).z)


func _strike() -> void:
	_struck = true
	_leaning = false
	speed = 0.0
	_handle.enabled = false
	_handle.collision_layer = 0
	for roll: AudioStreamPlayer3D in _rolls:
		roll.stop()
	var place := Vector3(0, 1.0, -GROOVE)
	sound("b13_strike", place, 6.0)
	var who := player()
	who.velocity = global_basis * (-along(at_angle) * 5.0)
	who.rumble = 0.05
	create_tween().tween_property(who, "rumble", 0.0, 2.2)
	# Fortune's wheel stops for a moment.
	var wheel := create_tween()
	wheel.tween_property(_hall, "going", 0.0, 0.12)
	wheel.tween_interval(3.4)
	wheel.tween_property(_hall, "going", 1.0, 3.0).set_trans(Tween.TRANS_SINE)
	_burst(place)
	_mine.hide()
	_other.hide()
	for weight: AnimatableBody3D in [_mine, _other]:
		(weight.get_child(0) as CollisionShape3D).disabled = true
	for i: int in 4:
		var shell := _shells[i]
		var rest := shell.transform
		shell.show()
		var start := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * SIZE), Vector3((1.0 if i < 2 else -1.0) * RADIUS, 0.98, -GROOVE))
		shell.transform = start
		var falls := create_tween()
		falls.tween_interval(0.35)
		falls.tween_method(func(t: float) -> void:
			shell.transform = start.interpolate_with(rest, t)
			shell.position.y += sin(t * PI) * 0.5, 0.0, 1.0, 0.9).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		falls.tween_callback(sound.bind("cathedral_crypt_rock", rest.origin, 0.0, 0.7 + 0.1 * i))
	var pours := create_tween().set_parallel()
	for spill: Node3D in _spills:
		spill.show()
		pours.tween_property(spill, "position:y", 0.0, 3.5).from(-0.66).set_delay(0.7)
	var gold := loop("loop_b13_gold", Vector3(0, 0, -23.5), -4.0, 40.0)
	gold.play()
	for run: ShaderMaterial in _runs:
		pours.tween_property(run, "shader_parameter/strength", 1.0, 1.2).from(0.0).set_delay(1.4)
	pours.tween_method(_light_stair, 0.0, 1.0, 4.5).set_delay(1.6)
	pours.tween_method(_sink, 0.0, 1.0, 5.0).set_delay(1.6)
	pours.tween_callback(sound.bind("b13_stair", Vector3(0, 0, -24), 2.0)).set_delay(1.5)
	pours.chain().tween_callback(func() -> void:
		_open_ways()
		finish())
	pours.chain().tween_interval(3.0)
	pours.chain().tween_property(gold, "volume_db", -14.0, 6.0)
	for run: ShaderMaterial in _runs:
		pours.parallel().tween_property(run, "shader_parameter/strength", 0.55, 8.0)


func _show_done() -> void:
	_struck = true
	_handle.enabled = false
	_handle.collision_layer = 0
	for weight: AnimatableBody3D in [_mine, _other]:
		weight.hide()
		(weight.get_child(0) as CollisionShape3D).disabled = true
	for shown: Node3D in _shells + _spills:
		shown.show()
	for run: ShaderMaterial in _runs:
		run.set_shader_parameter(&"strength", 0.55)
	loop("loop_b13_gold", Vector3(0, 0, -23.5), -14.0, 40.0).play()
	_light_stair(1.0)
	_sink(1.0)
	_open_ways()


func _open_ways() -> void:
	for solid: CollisionShape3D in _after:
		solid.disabled = false


## The paving over the stair, one beam for each step. They sink until they are one. Until then
## they look like the rest of the ground, with the same coins trodden into them.
func _add_stair() -> void:
	var ground := FinaleGround.of(self).material_of("b13")
	for i: int in STEPS:
		_steps.append(_hall.put("tread_%d" % i, ground, Vector3.ZERO, self))
	_shade = StandardMaterial3D.new()
	_shade.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shade.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shade.vertex_color_use_as_albedo = true
	_shade.disable_fog = true
	_shade.cull_mode = BaseMaterial3D.CULL_DISABLED
	var strip := _foot_shade()
	for i: int in range(1, STEPS):
		var dark := MeshInstance3D.new()
		dark.mesh = strip
		dark.material_override = _shade
		dark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_steps[i].add_child(dark)
	_plank = AnimatableBody3D.new()
	_plank.sync_to_physics = false
	var solid := CollisionShape3D.new()
	var board := BoxShape3D.new()
	board.size = Vector3(STAIR_WIDE * 2.0 + 0.3, 0.4, 10.6)
	solid.shape = board
	solid.position = Vector3(0, -0.2, -5.3)
	_plank.add_child(solid)
	_plank.position = Vector3(0, 0, STAIR_TOP)
	add_child(_plank)
	_sink(0.0)


## The shade that a step throws on the one below it, and a dark band behind its own edge, which is
## what somebody going down sees. Without them the coins hide where each begins.
func _foot_shade() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := (STAIR_TOP - STAIR_END) / STEPS / 2.0
	var rows: Array[Vector2] = [Vector2(half + 0.05, 0.9), Vector2(half - 0.05, 0.72), Vector2(half - 0.13, 0.3), Vector2(half - 0.22, 0.1), Vector2(-half + 0.11, 0.22), Vector2(-half + 0.05, 0.78), Vector2(-half + 0.03, 0.0)] # Where, and how dark.
	for i: int in rows.size() - 1:
		for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1), Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1)] as Array[Vector2i]:
			var row := rows[i + corner.y]
			tool.set_color(Color(0.02, 0.014, 0.006, row.y))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(Vector3((corner.x * 2.0 - 1.0) * (STAIR_WIDE + 0.1), 0.012, row.x))
	return tool.commit()


## How far the steps have gone down, from 0 to 1.
func _sink(t: float) -> void:
	var slope := STAIR_DEEP / (STAIR_TOP - STAIR_END)
	for i: int in STEPS:
		var share := (i + 0.5) / STEPS
		# Each a little after the one before it, but all of them arrive.
		var mine := clampf(t * 1.25 - share * 0.25, 0.0, 1.0)
		mine = mine * mine * (3.0 - 2.0 * mine)
		_steps[i].position = Vector3(0, -STAIR_DEEP * (i + 1.0) / STEPS * mine, lerpf(STAIR_TOP, STAIR_END, share))
	_shade.albedo_color.a = smoothstep(0.1, 0.7, t)
	for i: int in range(1, STEPS):
		(_steps[i].get_child(0) as Node3D).visible = t > 0.1
	var whole := clampf(t * 1.1, 0.0, 1.0)
	_plank.rotation.x = -atan(slope * whole * whole * (3.0 - 2.0 * whole))


func _light_stair(t: float) -> void:
	FinaleGround.of(self).shine("key_b", Color("#ffc264"), 5.5 * t)


## The broken weights, the gold that came out of them, and what is in the player's way there.
func _add_pieces() -> void:
	var material := _hall.stone(Color("#8a7d6a"), 1.0, 0.0, 0.0, Vector2(0.55, 0.35))
	for side: float in [1.0, -1.0]:
		for north: bool in [true, false]:
			var shell := _hall.put("shell_a" if north else "shell_b", material, Vector3(side * (4.1 if north else 3.5), 0.66, -24.4 if north else -17.4), self)
			# The hollow looks up, and a little toward the stair.
			var hollow := Vector3(-side * 0.75, 0.8, -0.1 if north else -0.45).normalized()
			var from := Vector3.LEFT if north else Vector3.RIGHT
			shell.basis = Basis(Quaternion(from, hollow)).scaled(Vector3.ONE * SIZE)
			shell.hide()
			_shells.append(shell)
			var solid := CollisionShape3D.new()
			var ball := SphereShape3D.new()
			ball.radius = 0.95
			solid.shape = ball
			solid.position = shell.position
			solid.disabled = true
			add_child(solid)
			_after.append(solid)
		var spill := pivot(Vector3(0, 0, -23.8))
		spill.scale.x = side
		var coins := _hall.put("spill", FinaleGround.of(self).material_of("b13"), Vector3.ZERO, spill)
		coins.name = "Coins"
		spill.hide()
		_spills.append(spill)
		var run := MeshInstance3D.new()
		run.mesh = _curtain(side)
		var gold := ShaderMaterial.new()
		gold.shader = RUN
		gold.set_shader_parameter(&"coins", load("res://art/textures/finale_coins/color.jpg"))
		gold.set_shader_parameter(&"strength", 0.0)
		run.material_override = gold
		run.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(run)
		_runs.append(gold)


## The sheet that gold runs down on one side of the stair.
func _curtain(side: float) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := 14
	var down := 12
	for i: int in wide:
		for k: int in down:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)] as Array[Vector2i]:
				var u := (i + corner.x) / float(wide)
				var v := (k + corner.y) / float(down)
				var z := lerpf(-21.4, -26.4, u)
				var deep := STAIR_DEEP * (STAIR_TOP - z) / (STAIR_TOP - STAIR_END) + 0.25
				var fallen := maxf(v * 1.12 - 0.12, 0.0) * deep
				var over := 0.22 * (1.0 - smoothstep(0.0, 0.12, v))
				tool.set_uv(Vector2(u * 5.0, fallen - over))
				tool.set_uv2(Vector2(u, v))
				tool.set_normal(Vector3(-side, 0.35, 0).normalized())
				tool.add_vertex(Vector3(side * (STAIR_WIDE - 0.08 + over - 0.10 * sin(minf(v * 5.0, 1.0) * PI * 0.5) - 0.12 * v), 0.06 - fallen, z))
	return tool.commit()


## Coins and dust at the blow.
func _burst(at: Vector3) -> void:
	var coins := CPUParticles3D.new()
	coins.mesh = B13Hall.thing("coin_big")
	coins.material_override = _hall.stone(Color("#6d5026"), 0.0, 0.9, 1.0, Vector2(1, 0.4))
	coins.amount = 170
	coins.lifetime = 2.6
	coins.explosiveness = 0.92
	coins.one_shot = true
	coins.position = at
	coins.direction = Vector3.UP
	coins.spread = 75.0
	coins.initial_velocity_min = 2.0
	coins.initial_velocity_max = 7.5
	coins.angular_velocity_min = -500.0
	coins.angular_velocity_max = 500.0
	coins.particle_flag_rotate_y = false
	coins.angle_max = 360.0
	coins.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	coins.emission_sphere_radius = 0.9
	coins.gravity = Vector3.DOWN * 9.8
	var dust := CPUParticles3D.new()
	var puff := QuadMesh.new()
	puff.size = Vector2.ONE * 2.6
	dust.mesh = puff
	var soft := StandardMaterial3D.new()
	soft.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	soft.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	soft.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	soft.vertex_color_use_as_albedo = true
	var round_ := GradientTexture2D.new()
	round_.fill = GradientTexture2D.FILL_RADIAL
	round_.fill_from = Vector2(0.5, 0.5)
	round_.fill_to = Vector2(0.5, 0.0)
	round_.gradient = Gradient.new()
	round_.gradient.set_color(0, Color.WHITE)
	round_.gradient.set_color(1, Color(1, 1, 1, 0))
	soft.albedo_texture = round_
	dust.material_override = soft
	dust.amount = 46
	dust.lifetime = 5.5
	dust.explosiveness = 0.85
	dust.one_shot = true
	dust.position = at + Vector3.DOWN * 0.5
	dust.spread = 180.0
	dust.initial_velocity_min = 0.8
	dust.initial_velocity_max = 3.2
	dust.damping_min = 1.0
	dust.damping_max = 1.8
	dust.gravity = Vector3.UP * 0.12
	dust.scale_amount_min = 0.7
	dust.scale_amount_max = 1.9
	var fade := Gradient.new()
	fade.set_color(0, Color(0.46, 0.31, 0.12, 0.26))
	fade.set_color(1, Color(0.34, 0.22, 0.08, 0.0))
	dust.color_ramp = fade
	for cloud: CPUParticles3D in [coins, dust]:
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
		cloud.emitting = true
		cloud.finished.connect(cloud.queue_free)
