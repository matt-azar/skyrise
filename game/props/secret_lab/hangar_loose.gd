class_name LabHangarLoose
extends Prop
## Everything in the hangar that nobody has tied down. When the lifting field comes
## up each thing rises, light ones first, and drifts and turns until the field lets
## go. Then it goes back to exactly where it was. A nudge moves anything at any time.
##
## The chair can be sat in. With the field up it takes its sitter once round the
## Article, and round again, for as long as they like.

const MIDDLE := Vector3(-9.0, 0, -8.6) # Of the Article, on the plan
const AROUND := Vector2(5.95, 5.55) # How far from it the chair travels
const GRAVITY := 5.0


## One loose thing.
class Thing:
	var title: String
	var body: Node3D
	var home: Transform3D
	var slot: Vector3 # Where it hangs with the field up
	var weight: float # The share of the field that lifts it
	var speed := Vector3.ZERO
	var spin := Vector3.ZERO
	var turning: Vector3 # How it likes to turn
	var push: Interactable
	var sound: String
	var is_up := false
	var phase: float


var things: Array[Thing] = []
var chair: Thing
var seat: Seat
var coffee: MeshInstance3D

var _console: LabHangarConsole
var _bolts: ShaderMaterial
var _clock := 0.0
var _awake := false
var _air: AudioStreamPlayer3D
var _swell := 0.0
var _way := 0.0
var _coils: Array[MeshInstance3D] = []
var _lift := 0.0


func _ready() -> void:
	remember()
	_make_ring()
	await FloorManager.breathe(self)
	_make_things()
	await FloorManager.breathe(self)
	_make_chair()
	_make_bolts()
	_air = loop("loop_lab_hangar_field", MIDDLE + Vector3(0, 1.5, 0), -10.0, 30.0)
	FloorManager.when_complete(func() -> void:
		_console = LabHangarConsole.on(self)
		if _console != null:
			_console.jumped.connect(snap))


func capture() -> Variant:
	return {"way": _way}


func restore(state: Variant) -> void:
	_way = float(state.get("way", 0.0))


func named(title: String) -> Thing:
	for one: Thing in things:
		if one.title == title:
			return one
	return null


## Highest any thing hangs over its own place now, for tests.
func highest() -> float:
	var most := 0.0
	for one: Thing in things:
		most = maxf(most, one.body.position.y - one.home.origin.y)
	return most


func is_settled() -> bool:
	return not _awake


## The coils of the lifting field, let into the floor round the Article.
func _make_ring() -> void:
	var still := BowlingAssembly.new()
	for i: int in 8:
		var way := deg_to_rad(i * 45.0 + 22.5)
		var at := MIDDLE + Vector3(sin(way) * 5.25, 0.004, -cos(way) * 5.25)
		var turn := Vector3(0, -rad_to_deg(way), 0)
		still.box(Vector3(1.5, 0.008, 0.36), at, LabHangarKit.STONE, turn)
		still.box(Vector3(1.3, 0.012, 0.2), at, "#a9712e r0.4 m0.8", turn)
		for x: float in [-0.69, 0.69]:
			for z: float in [-0.13, 0.13]:
				still.cylinder(0.018, 0.014, at + Basis.from_euler(turn * PI / 180.0) * Vector3(x, 0, z), LabHangarKit.STEEL, Vector3.ZERO, 6)
		var glow := box(Vector3(1.2, 0.002, 0.03), at + Vector3(0, 0.0075, 0), "#4a3412 r0.3")
		glow.rotation_degrees = turn
		_coils.append(glow)
	part(still.build(), Vector3.ZERO)


## Adds something loose: its name, where it lies, how it hangs, how much field it
## takes and what it sounds like when it comes down.
func _add(title: String, at: Vector3, turn: Vector3, hang: Vector3, weight: float, reach: Vector3, noise: String, made: BowlingAssembly) -> Thing:
	var one := Thing.new()
	one.title = title
	one.home = Transform3D(Basis.from_euler(turn * PI / 180.0), at)
	one.slot = at + hang
	one.weight = weight
	one.sound = noise
	one.phase = things.size() * 1.7
	one.turning = Vector3(sin(one.phase), cos(one.phase * 1.3), sin(one.phase * 2.1)) * (0.5 - weight * 0.4)
	one.body = pivot(at)
	one.body.transform = one.home
	part(made.build(), Vector3.ZERO, one.body)
	one.push = handle("Nudge the %s" % title, reach, Vector3(0, reach.y / 2.0, 0), nudge.bind(one), one.body)
	things.append(one)
	return one


## Puts everything where the field would have it by now.
func snap() -> void:
	_lift = _console.power
	for one: Thing in things:
		var held := smoothstep(one.weight * 0.8, one.weight * 0.8 + 0.18, _console.power)
		if held > 0.0:
			one.is_up = true
			one.body.position = one.home.origin.lerp(one.slot, held)
			one.body.quaternion = Quaternion(one.turning.normalized(), held * 0.9) * one.home.basis.get_rotation_quaternion()
	_wake()


func nudge(player: Player, one: Thing) -> void:
	var away := one.body.global_position - player.global_position
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else -player.global_basis.z
	var is_free := one.is_up
	one.speed += away * (1.5 if is_free else 0.35) + Vector3.UP * (0.35 if is_free else 1.3)
	one.spin += Vector3(away.z, randf_range(-1, 1), -away.x) * (2.4 if is_free else 0.9)
	Sounds.play(one.body, one.sound, Vector3.ZERO, -12.0, 1.25)
	_wake()


func _wake() -> void:
	_awake = true


func _process(delta: float) -> void:
	if _console == null:
		return
	if _console.power <= 0.0 and not _awake:
		if _air.playing:
			_air.stop()
		return
	if not LabHangarKit.is_near(self, 40.0) or _is_far():
		if _air.playing:
			_air.stop()
		return
	delta = minf(delta, 0.05)
	_clock += delta
	_lift = lerpf(_lift, _console.power, 1.0 - exp(-1.5 * delta)) if _console.power > 0.0 or _lift > 0.002 else 0.0
	_bolts.set_shader_parameter(&"lift", _lift)
	_bolts.set_shader_parameter(&"clock", _clock)
	for i: int in _coils.size():
		LabHangarKit.light(_coils[i], _console.power > 0.03 + i * 0.02)
	if not _air.playing and _console.power > 0.0:
		_air.play()
	_air.volume_db = lerpf(-34.0, -9.0, sqrt(_lift))
	_air.pitch_scale = 0.8 + _lift * 0.25
	var any := _lift > 0.0
	for one: Thing in things:
		if _move(one, delta):
			any = true
	if coffee != null:
		_spill()
	_awake = any


## True when the player is in another part of the floor.
func _is_far() -> bool:
	var camera := get_viewport().get_camera_3d()
	var at := camera.global_position
	return at.x > 6.0 or at.z > 2.0 or at.y < global_position.y - 2.0 or at.y > global_position.y + 9.0


## Moves one thing for a frame. False once it lies still at home.
func _move(one: Thing, delta: float) -> bool:
	var held := smoothstep(one.weight * 0.8, one.weight * 0.8 + 0.18, _console.power)
	var at := one.body.position
	if held > 0.0:
		if not one.is_up:
			one.is_up = true
			if _clock - _swell > 0.7:
				_swell = _clock
				Sounds.play(one.body, "lab_hangar_swell", Vector3.ZERO, -16.0, 1.5 - one.weight * 0.8)
		var t := _clock * 0.23 + one.phase
		var goal := one.slot + Vector3(sin(t) * 0.35, sin(t * 1.7) * 0.16, cos(t * 0.8) * 0.35)
		if one == chair and seat.sitter != null:
			_way = wrapf(_way + delta * 0.15 * held, 0.0, TAU)
			goal = MIDDLE + Vector3(cos(_way) * AROUND.x, 2.75 + sin(_clock * 0.5) * 0.25, sin(_way) * AROUND.y)
		goal.y = lerpf(one.home.origin.y, goal.y, held)
		one.speed += ((goal - at) * 1.1 - one.speed * 1.25) * delta * held
		one.spin = one.spin.lerp(one.turning * held if one != chair or seat.sitter == null else Vector3.ZERO, 1.0 - exp(-0.5 * delta))
	else:
		var off := Vector2(one.home.origin.x - at.x, one.home.origin.z - at.z)
		var floor_now := one.home.origin.y + minf(maxf(off.length() - 0.05, 0.0) * 1.4, 1.2)
		if one.is_up or off.length() > 0.002 or at.y > one.home.origin.y + 0.002 or one.speed.length() > 0.01:
			one.is_up = one.is_up and at.y > one.home.origin.y + 0.02
			var wanted := off.normalized() * minf(off.length() * 2.2, 2.0)
			one.speed.x = lerpf(one.speed.x, wanted.x, 1.0 - exp(-4.0 * delta))
			one.speed.z = lerpf(one.speed.z, wanted.y, 1.0 - exp(-4.0 * delta))
			one.speed.y -= GRAVITY * delta
			if off.length() > 0.05 and at.y < floor_now + 0.25: # Still on its way: glide.
				one.speed.y = lerpf(one.speed.y, clampf((floor_now - at.y) * 2.0, -0.6, 1.2), 1.0 - exp(-8.0 * delta))
			one.speed.y = maxf(one.speed.y, -2.4)
		var goal_turn := one.home.basis.get_rotation_quaternion()
		var low := 1.0 - clampf((at.y - one.home.origin.y) / 1.2, 0.0, 1.0)
		one.spin *= exp(-(1.0 + low * 6.0) * delta)
		one.body.quaternion = one.body.quaternion.slerp(goal_turn, 1.0 - exp(-(0.6 + low * 5.0) * delta))
	at += one.speed * delta
	if held < 1.0 and at.y < one.home.origin.y:
		at.y = one.home.origin.y
		if one.speed.y < -0.5:
			Sounds.play(one.body, one.sound, Vector3.ZERO, clampf(-22.0 - one.speed.y * 8.0, -20.0, -3.0), randf_range(0.93, 1.08))
			one.speed.y *= -0.22
		else:
			one.speed.y = 0.0
	one.body.position = at
	if one.spin.length_squared() > 0.00001:
		one.body.quaternion = (Quaternion(one.spin.normalized(), one.spin.length() * delta) * one.body.quaternion).normalized()
	if one == chair and seat.sitter != null: # Never tips anybody out.
		var facing := MIDDLE - at
		var goal_yaw := atan2(facing.x, facing.z) if held > 0.0 else one.home.basis.get_euler().y
		var upright := Quaternion(Vector3.UP, goal_yaw) * Quaternion(Vector3.RIGHT, sin(_clock * 0.6) * 0.05 * held)
		one.body.quaternion = one.body.quaternion.slerp(upright, 1.0 - exp(-1.2 * delta))
	if held > 0.0:
		return true
	if at.distance_to(one.home.origin) < 0.004 and one.speed.length() < 0.06 and one.body.quaternion.angle_to(one.home.basis.get_rotation_quaternion()) < 0.03:
		one.body.transform = one.home
		one.speed = Vector3.ZERO
		one.spin = Vector3.ZERO
		one.is_up = false
		return false
	return true


## Coffee leaves its cup in one round piece, and goes back in.
func _spill() -> void:
	var cup := named("coffee cup")
	var out := clampf((cup.body.position.y - cup.home.origin.y - 0.3) / 0.7, 0.0, 1.0)
	var over := cup.body.position + cup.body.basis.y * 0.045
	var loose := cup.body.position + Vector3(sin(_clock * 0.31) * 0.16, 0.3 + sin(_clock * 0.5) * 0.05, cos(_clock * 0.27) * 0.16)
	coffee.position = over.lerp(loose, smoothstep(0.0, 1.0, out))
	var wobble := out * 0.16
	var flat := lerpf(0.12, 1.0, out)
	coffee.scale = Vector3(1.0 + sin(_clock * 2.3) * wobble, flat * (1.0 + sin(_clock * 2.9 + 1.0) * wobble), 1.0 + sin(_clock * 2.6 + 2.0) * wobble) * lerpf(0.95, 0.8, out)
	coffee.basis = coffee.basis if out > 0.5 else Basis(cup.body.quaternion) * Basis.from_scale(coffee.scale)


func _make_things() -> void:
	var steel := LabHangarKit.STEEL
	var red := "#7a2b22 r0.5"
	var made := BowlingAssembly.new()
	# On the trolley by the gallery, 0.86 m up
	made.lathe([Vector2(0.026, 0), Vector2(0.031, 0.004), Vector2(0.036, 0.03), Vector2(0.041, 0.09), Vector2(0.044, 0.092), Vector2(0.041, 0.092), Vector2(0.036, 0.05), Vector2(0.03, 0.012), Vector2(0, 0.01)], Vector3.ZERO, "#e9e4d2 r0.25", Vector3.ZERO, 20)
	made.tube([Vector3(0.038, 0.075, 0), Vector3(0.066, 0.07, 0), Vector3(0.068, 0.035, 0), Vector3(0.036, 0.024, 0)], 0.006, "#e9e4d2 r0.25", 6)
	_add("coffee cup", Vector3(-1.62, 0.862, -8.75), Vector3(0, 40, 0), Vector3(-0.7, 0.95, 0.5), 0.12, Vector3(0.16, 0.14, 0.14), "clink", made)
	coffee = ball(0.036, Vector3(-1.62, 0.9, -8.75), "#2a160b r0.12")
	made = BowlingAssembly.new()
	made.box(Vector3(0.3, 0.028, 0.032), Vector3(0, 0.02, 0), "#a7834f r0.7")
	made.cylinder(0.016, 0.12, Vector3(0.15, 0.022, 0), steel, Vector3(90, 0, 0), 12)
	made.box(Vector3(0.03, 0.03, 0.05), Vector3(0.15, 0.022, 0), steel)
	_add("hammer", Vector3(-1.25, 0.862, -8.52), Vector3(0, -25, 0), Vector3(0.1, 1.5, -0.8), 0.34, Vector3(0.36, 0.1, 0.16), "lab_hangar_clank_0", made)
	made = BowlingAssembly.new()
	made.lathe([Vector2(0.05, 0), Vector2(0.055, 0.004), Vector2(0.055, 0.09), Vector2(0.03, 0.11), Vector2(0.01, 0.13), Vector2(0.006, 0.23), Vector2(0, 0.23)], Vector3.ZERO, "#4f5a4e r0.4 m0.3", Vector3.ZERO, 16)
	_add("oil can", Vector3(-1.3, 0.862, -8.92), Vector3.ZERO, Vector3(0.5, 2.1, 0.7), 0.2, Vector3(0.14, 0.24, 0.14), "lab_hangar_clank_1", made)
	made = BowlingAssembly.new()
	made.ball(Vector3(0.2, 0.15, 0.22), Vector3(0, 0.05, 0), "#5d6b78 r0.9")
	made.prism(PackedVector2Array([Vector2(-0.09, 0), Vector2(0.09, 0), Vector2(0.07, 0.1), Vector2(0, 0.13), Vector2(-0.07, 0.1)]), 0.008, Vector3(0, 0.035, 0.05), "#4b5864 r0.9", Vector3(82, 0, 0))
	_add("cap", Vector3(-3.0, 0.0, -4.95), Vector3(0, 60, 0), Vector3(0.7, 2.0, 0.3), 0.08, Vector3(0.26, 0.16, 0.3), "lab_hangar_cloth", made)
	# On the floor round the hall
	made = BowlingAssembly.new()
	made.box(Vector3(0.44, 0.016, 0.045), Vector3(0, 0.01, 0), steel)
	for x: float in [-0.24, 0.24]:
		made.prism(PackedVector2Array([Vector2(-0.05, -0.045), Vector2(0.02, -0.05), Vector2(0.06, -0.03), Vector2(0.01, -0.02), Vector2(0.01, 0.02), Vector2(0.06, 0.03), Vector2(0.02, 0.05), Vector2(-0.05, 0.045)]), 0.02, Vector3(x, 0.011, 0), steel, Vector3(-90, 0 if x > 0 else 180, 0))
	_add("wrench", Vector3(-3.3, 0, -10.9), Vector3(0, 35, 0), Vector3(0.6, 1.6, -0.2), 0.4, Vector3(0.6, 0.1, 0.16), "lab_hangar_clank_0", made)
	made = BowlingAssembly.new()
	made.rounded(Vector3(0.52, 0.2, 0.24), 0.012, Vector3(0, 0.1, 0), red)
	made.prism(PackedVector2Array([Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0.05, 0.08), Vector2(-0.05, 0.08)]), 0.52, Vector3(0, 0.2, 0), red, Vector3(0, 90, 0))
	made.tube([Vector3(-0.1, 0.27, 0), Vector3(-0.09, 0.32, 0), Vector3(0.09, 0.32, 0), Vector3(0.1, 0.27, 0)], 0.009, LabHangarKit.BAKELITE, 6)
	for x: float in [-0.15, 0.15]:
		made.box(Vector3(0.05, 0.05, 0.012), Vector3(x, 0.19, 0.125), LabHangarKit.ALUMINUM)
	_add("toolbox", Vector3(-15.55, 0, -7.0), Vector3(0, 70, 0), Vector3(-0.6, 1.5, 0.5), 0.72, Vector3(0.56, 0.36, 0.3), "lab_hangar_clank_2", made)
	made = BowlingAssembly.new()
	made.rounded(Vector3(0.26, 0.17, 0.12), 0.01, Vector3(0, 0.085, 0), "#2e3b45 r0.4 m0.3")
	made.cylinder(0.06, 0.26, Vector3(0, 0.17, 0), "#2e3b45 r0.4 m0.3", Vector3(0, 0, 90), 16)
	made.tube([Vector3(-0.05, 0.228, 0), Vector3(-0.05, 0.255, 0), Vector3(0.05, 0.255, 0), Vector3(0.05, 0.228, 0)], 0.006, LabHangarKit.ALUMINUM, 6)
	made.text("P. ROURKE", 0.024, Vector3(0, 0.09, 0.0615), "#d8cfa8 r0.8", "hand")
	_add("lunch pail", Vector3(-2.75, 0, -7.2), Vector3(0, -120, 0), Vector3(-0.9, 1.4, -0.4), 0.3, Vector3(0.3, 0.28, 0.18), "lab_hangar_clank_1", made)
	made = BowlingAssembly.new()
	made.lathe([Vector2(0.1, 0), Vector2(0.105, 0.005), Vector2(0.14, 0.28), Vector2(0.148, 0.285), Vector2(0.138, 0.285), Vector2(0.125, 0.2), Vector2(0, 0.2)], Vector3.ZERO, "#8e9294 r0.45 m0.6", Vector3.ZERO, 20)
	made.tube([Vector3(-0.142, 0.27, 0), Vector3(-0.11, 0.38, 0.04), Vector3(0, 0.42, 0.06), Vector3(0.11, 0.38, 0.04), Vector3(0.142, 0.27, 0)], 0.005, steel, 6)
	_add("bucket", Vector3(-3.05, 0, -13.05), Vector3(0, 20, 0), Vector3(0.7, 1.9, 0.7), 0.3, Vector3(0.32, 0.42, 0.32), "lab_hangar_clank_2", made)
	made = BowlingAssembly.new()
	made.cylinder(0.013, 1.25, Vector3(0.1, 0.03, 0), "#a7834f r0.75", Vector3(0, 0, 90), 10)
	made.box(Vector3(0.1, 0.05, 0.36), Vector3(-0.56, 0.03, 0), "#8a5a35 r0.8")
	made.box(Vector3(0.1, 0.045, 0.34), Vector3(-0.64, 0.028, 0), "#c9b177 r0.95")
	_add("push broom", Vector3(-15.0, 0, -13.75), Vector3(0, 15, 0), Vector3(0.9, 2.3, 1.6), 0.25, Vector3(1.4, 0.12, 0.4), "lab_hangar_thump", made)
	made = BowlingAssembly.new()
	for i: int in 5:
		made.add(_loop_of(0.19 - i % 2 * 0.016, 0.019), Vector3(0, 0.019 + i * 0.03, 0), "#b39a63 r0.95", Vector3(0, i * 40, 0))
	_add("coil of rope", Vector3(-15.75, 0, -13.1), Vector3.ZERO, Vector3(-0.2, 2.6, 1.2), 0.3, Vector3(0.44, 0.18, 0.44), "lab_hangar_thump", made)
	made = BowlingAssembly.new()
	made.lathe([Vector2(0.2, -0.07), Vector2(0.25, -0.085), Vector2(0.285, -0.06), Vector2(0.295, 0), Vector2(0.285, 0.06), Vector2(0.25, 0.085), Vector2(0.2, 0.07), Vector2(0.17, 0.03), Vector2(0, 0.03)], Vector3(0, 0.086, 0), LabHangarKit.RUBBER, Vector3.ZERO, 24)
	made.lathe([Vector2(0.17, 0), Vector2(0.17, 0.012), Vector2(0.09, 0.02), Vector2(0.05, 0.045), Vector2(0, 0.045)], Vector3(0, 0.115, 0), LabHangarKit.SAND, Vector3.ZERO, 20)
	_add("spare wheel", Vector3(-0.75, 0, -3.35), Vector3.ZERO, Vector3(-0.4, 1.3, -1.3), 0.82, Vector3(0.6, 0.18, 0.6), "lab_hangar_thump", made)
	made = BowlingAssembly.new()
	made.box(Vector3(0.22, 0.012, 0.31), Vector3(0, 0.006, 0), "#7d5b38 r0.8")
	made.box(Vector3(0.2, 0.004, 0.27), Vector3(0, 0.014, 0.01), "#e6dfc9 r0.9")
	made.box(Vector3(0.09, 0.016, 0.03), Vector3(0, 0.018, -0.135), LabHangarKit.ALUMINUM)
	for i: int in 7:
		made.box(Vector3(0.15 - i % 3 * 0.02, 0.0006, 0.004), Vector3(-0.012, 0.0165, -0.09 + i * 0.03), "#4a4a48 r0.9")
	_add("clipboard", Vector3(-15.25, 0, -5.05), Vector3(0, -30, 0), Vector3(-0.3, 1.45, 0.5), 0.14, Vector3(0.26, 0.06, 0.34), "lab_hangar_thump", made)
	made = BowlingAssembly.new()
	made.lathe([Vector2(0.075, 0), Vector2(0.08, 0.005), Vector2(0.105, 0.15), Vector2(0.115, 0.15), Vector2(0.115, 0.18), Vector2(0.1, 0.18), Vector2(0.095, 0.16), Vector2(0, 0.16)], Vector3.ZERO, "#a5603c r0.85", Vector3.ZERO, 18)
	for i: int in 11:
		var way := TAU * i / 11.0
		var tall := 0.3 + (i * 7 % 5) * 0.03
		made.tube([Vector3(0, 0.15, 0), Vector3(sin(way) * 0.05, tall, cos(way) * 0.05), Vector3(sin(way) * 0.12, tall + 0.05, cos(way) * 0.12)], 0.004, "#4f7040 r0.8", 5)
		made.ball(Vector3(0.09, 0.02, 0.08), Vector3(sin(way) * 0.13, tall + 0.05, cos(way) * 0.13), "#557a43 r0.8", Vector3(20, i * 33, 0), 8)
	for i: int in 3:
		var way := TAU * (i + 0.3) / 3.0
		made.tube([Vector3(0, 0.2, 0), Vector3(sin(way) * 0.03, 0.42, cos(way) * 0.03)], 0.004, "#4f7040 r0.8", 5)
		made.ball(Vector3(0.09, 0.07, 0.09), Vector3(sin(way) * 0.03, 0.44, cos(way) * 0.03), "#c25a3a r0.8", Vector3.ZERO, 10)
	_add("geranium", Vector3(-19.6, 0.92, -8.68), Vector3.ZERO, Vector3(1.0, 0.95, -0.4), 0.45, Vector3(0.3, 0.45, 0.3), "office80_ceramic", made)
	made = BowlingAssembly.new()
	made.cylinder(0.035, 0.19, Vector3(0, 0.036, 0), LabHangarKit.ALUMINUM, Vector3(0, 0, 90), 14)
	made.lathe([Vector2(0.035, 0), Vector2(0.052, 0.03), Vector2(0.052, 0.045), Vector2(0.04, 0.045), Vector2(0, 0.036)], Vector3(0.095, 0.036, 0), LabHangarKit.ALUMINUM, Vector3(0, 0, -90), 14)
	made.cylinder(0.038, 0.002, Vector3(0.138, 0.036, 0), "#fff0c8 g2", Vector3(0, 0, 90), 14)
	_add("flashlight", Vector3(-14.6, 0, -4.1), Vector3(0, 150, 0), Vector3(0.0, 1.5, 0.35), 0.22, Vector3(0.3, 0.12, 0.13), "lab_hangar_clank_1", made)
	made = BowlingAssembly.new()
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.12, 0.12]:
			made.box(Vector3(0.03, 0.5, 0.03), Vector3(x, 0.24, z * 1.3), LabHangarKit.WOOD, Vector3(-9 if z > 0 else 9, 0, 0))
	made.box(Vector3(0.5, 0.03, 0.26), Vector3(0, 0.49, 0), LabHangarKit.WOOD)
	_add("step stool", Vector3(-15.6, 0, -8.9), Vector3(0, 95, 0), Vector3(-0.9, 1.9, 0.3), 0.5, Vector3(0.5, 0.52, 0.4), "lab_hangar_thump", made)
	made = BowlingAssembly.new()
	made.lathe([Vector2(0.27, 0), Vector2(0.285, 0.01), Vector2(0.285, 0.28), Vector2(0.295, 0.29), Vector2(0.285, 0.3), Vector2(0.285, 0.58), Vector2(0.295, 0.59), Vector2(0.285, 0.6), Vector2(0.285, 0.86), Vector2(0.27, 0.87), Vector2(0.255, 0.855), Vector2(0, 0.855)], Vector3.ZERO, LabHangarKit.SAND, Vector3.ZERO, 24)
	made.cylinder(0.03, 0.012, Vector3(0.16, 0.86, 0), steel, Vector3.ZERO, 10)
	made.text("EMPTY", 0.1, Vector3(0, 0.44, 0.292), "#2b2a27 r0.9", "bold")
	_add("empty drum", Vector3(-0.35, 0, -12.3), Vector3(0, -60, 0), Vector3(-1.4, 1.3, 1.3), 0.9, Vector3(0.6, 0.88, 0.6), "lab_hangar_clank_2", made)


func _make_chair() -> void:
	var made := BowlingAssembly.new()
	for i: int in 5:
		var way := TAU * i / 5.0
		made.box(Vector3(0.036, 0.03, 0.28), Vector3(sin(way) * 0.14, 0.075, cos(way) * 0.14), LabHangarKit.STEEL, Vector3(0, rad_to_deg(way), 0))
		made.cylinder(0.027, 0.02, Vector3(sin(way) * 0.27, 0.028, cos(way) * 0.27), LabHangarKit.RUBBER, Vector3(0, 0, 90), 12)
	made.cylinder(0.022, 0.34, Vector3(0, 0.25, 0), LabHangarKit.STEEL, Vector3.ZERO, 12)
	made.rounded(Vector3(0.44, 0.07, 0.42), 0.028, Vector3(0, 0.445, 0.02), "#6d7a5c r0.7")
	made.box(Vector3(0.05, 0.34, 0.012), Vector3(0, 0.56, -0.23), LabHangarKit.STEEL, Vector3(6, 0, 0))
	made.rounded(Vector3(0.4, 0.26, 0.05), 0.022, Vector3(0, 0.79, -0.215), "#6d7a5c r0.7", Vector3(-6, 0, 0))
	chair = _add("chair", Vector3(-1.9, 0, -10.25), Vector3(0, -110, 0), Vector3(-0.5, 0.35, 0.2), 0.42, Vector3(0.1, 0.1, 0.1), "lab_hangar_thump", made)
	chair.push.collision_layer = 0
	chair.push.enabled = false
	seat = Seat.new()
	seat.name = "Seat"
	seat.size = Vector3(0.6, 1.0, 0.6)
	seat.position = Vector3(0, 0.48, 0.02)
	chair.body.add_child(seat)
	seat.used.connect(func(_player: Player) -> void:
		_way = atan2((chair.body.position.z - MIDDLE.z) / AROUND.y, (chair.body.position.x - MIDDLE.x) / AROUND.x)
		sound("creak", chair.body.position, -16.0))


func _make_bolts() -> void:
	var shapes := BowlingAssembly.new()
	shapes.cylinder(0.014, 0.01, Vector3(0, 0, 0), LabHangarKit.STEEL, Vector3.ZERO, 6)
	shapes.cylinder(0.007, 0.05, Vector3(0, 0.03, 0), LabHangarKit.STEEL, Vector3.ZERO, 6)
	var mesh := shapes.build()
	_bolts = ShaderMaterial.new()
	_bolts.shader = load("res://game/props/secret_lab/hangar_bolts.gdshader") as Shader
	_bolts.set_shader_parameter(&"middle", global_transform * MIDDLE)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = mesh
	many.instance_count = 110
	var dice := RandomNumberGenerator.new()
	dice.seed = 1947
	for i: int in many.instance_count:
		var way := dice.randf() * TAU
		var out := 5.75 + dice.randf() * dice.randf() * 1.2
		var at := MIDDLE + Vector3(cos(way) * out, 0.013, sin(way) * minf(out, 6.0))
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, dice.randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0), at))
		many.set_instance_custom_data(i, Color(dice.randf(), dice.randf(), dice.randf(), dice.randf()))
	many.custom_aabb = AABB(Vector3(-17, 0, -15), Vector3(16, 5.5, 13))
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	node.material_override = _bolts
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _loop_of(radius: float, thick: float) -> ArrayMesh:
	var path := PackedVector3Array()
	for i: int in 19:
		path.append(Vector3(cos(TAU * i / 18.0) * radius, 0, sin(TAU * i / 18.0) * radius))
	return Shapes.tube(path, thick, null, 6)
