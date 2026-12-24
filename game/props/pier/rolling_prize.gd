class_name PierRollingPrize
extends Held
## Something won on the midway: a toy out of the claw machine or a prize from the
## counter. Most of them do something in the hand.

## What the counter has, in the order it lies there. The small things are always
## restocked, and there is one of each of the others.
const PRIZES: Dictionary[String, Dictionary] = {
	"hat": {"title": "Paper hat", "price": 5, "verb": "Put on", "small": true, "size": Vector3(0.3, 0.15, 0.1), "words": "Folded from the evening paper of September 4, 1961."},
	"fish": {"title": "Fortune fish", "price": 5, "verb": "Ask", "small": true, "size": Vector3(0.1, 0.02, 0.06), "words": "Lay it on your palm. It knows."},
	"frog": {"title": "Jumping frog", "price": 8, "verb": "Set off", "small": true, "size": Vector3(0.07, 0.05, 0.08), "words": "Tin, with a good spring."},
	"whistle": {"title": "Tin whistle", "price": 8, "verb": "Blow", "small": true, "size": Vector3(0.1, 0.03, 0.1), "words": "As used by the lifeguard. There was never any water."},
	"kazoo": {"title": "Kazoo", "price": 10, "verb": "Play", "small": true, "size": Vector3(0.04, 0.035, 0.12), "words": "Look up for high notes and down for low ones."},
	"nose": {"title": "Clown nose", "price": 10, "verb": "Honk", "small": true, "size": Vector3(0.06, 0.06, 0.06), "words": "One size fits most."},
	"stars": {"title": "Glow stars", "price": 12, "verb": "Stick one up", "small": true, "size": Vector3(0.1, 0.03, 0.1), "words": "Twelve to a tin. They stick to anything."},
	"pinwheel": {"title": "Pinwheel", "price": 15, "verb": "Blow", "small": true, "size": Vector3(0.12, 0.3, 0.06), "words": "Turns when you run."},
	"yoyo": {"title": "Yo-yo", "price": 20, "verb": "Throw", "small": true, "size": Vector3(0.06, 0.06, 0.05), "words": "Maple, with a new string."},
	"gull": {"title": "Plush gull", "price": 30, "verb": "Squeeze", "size": Vector3(0.16, 0.2, 0.2), "words": "He wants whatever you are eating."},
	"globe": {"title": "Snow globe", "price": 35, "verb": "Shake", "size": Vector3(0.12, 0.15, 0.12), "words": "The tower, in winter."},
	"airship": {"title": "Tin airship", "price": 40, "verb": "Let it fly", "size": Vector3(0.12, 0.12, 0.28), "words": "Wind it up and it finds its own way back."},
	"music_box": {"title": "Music box", "price": 60, "verb": "Open", "size": Vector3(0.16, 0.1, 0.12), "words": "It plays the last waltz."},
	"bear": {"title": "The big bear", "price": 100, "verb": "Hug", "size": Vector3(0.42, 0.72, 0.42), "words": "He has sat here since 1931."},
}
const FORTUNES: Array[String] = [
	"The head curls up. You have somewhere to be.", "The tail moves. You will ride something twice.",
	"Both ends curl. You are fickle, or the fish is.", "It turns over. Somebody is thinking of you.",
	"It lies still. The fish does not like to say.", "It rolls right up. You will win a bear.",
]
const STARS := 12
const FLIGHT := 13.0 # Seconds.
const FLAKES := 46
const HAT_POSE := Transform3D(Vector3(1, 0, 0), Vector3(0, 0.98, -0.199), Vector3(0, 0.199, 0.98), Vector3(0.2, -0.3, -0.5))

var kind := ""
var head: Node3D # The bear's, which turns.

var _moving: Node3D # The part that spins, swings or flies.
var _string: MeshInstance3D
var _snow: MultiMeshInstance3D
var _flakes := PackedVector3Array()
var _drift := PackedVector3Array()
var _tune: AudioStreamPlayer3D
var _by: Player
var _time := -1.0 # Since it was set going, or below 0.
var _spin := 0.0
var _turned := 0.0
var _left := STARS


func _init(new_kind: String) -> void:
	kind = new_kind
	if PRIZES.has(kind):
		var about := PRIZES[kind]
		super(StringName("pier_" + kind), about.title, about.size)
		verb = about.verb
	else:
		super(StringName("pier_toy:" + kind), PierRollingToys.TITLES[kind], Vector3(0.13, 0.14, 0.13))
		verb = "Squeeze"
	on_use = _use
	pose = Transform3D(Basis(Vector3.UP, PI - 0.35), Vector3(0.19, -0.27, -0.46))
	_build()
	set_process(false)


func _build() -> void:
	match kind:
		"pinwheel":
			_build_pinwheel()
		"yoyo":
			_build_yoyo()
		"globe":
			_build_globe()
		"airship":
			_build_airship()
		"music_box":
			_build_music_box()
		"bear":
			_mesh(PierRollingToys.mesh("bear_body"), self)
			head = _pivot(Vector3(0, 0.43, 0.01))
			_mesh(PierRollingToys.mesh("bear_head"), head)
			pose = Transform3D(Basis(Vector3.UP, PI - 0.5), Vector3(0.27, -0.72, -0.72))
			mass = 1.2
		"hat":
			_mesh(PierRollingToys.mesh(kind), self)
			pose = HAT_POSE
		"nose", "whistle", "kazoo":
			_mesh(PierRollingToys.mesh(kind), self)
			pose.origin = Vector3(0.1, -0.15, -0.3)
			if kind != "nose":
				pose.basis = Basis(Vector3.UP, -0.5)
		"fish", "stars", "frog":
			_mesh(PierRollingToys.mesh(kind), self)
			pose = Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.RIGHT, 0.5), Vector3(0.13, -0.17, -0.34))
		_:
			_mesh(PierRollingToys.mesh(kind), self)


func _use(player: Player) -> void:
	_by = player
	match kind:
		"hat":
			_wear()
		"frog":
			_hop(player)
		"whistle":
			Sounds.play(self, "pier_rolling_whistle", Vector3.ZERO, -5.0)
		"kazoo":
			Sounds.play(self, "pier_rolling_kazoo_%d" % randi_range(0, 2), Vector3.ZERO, -4.0, clampf(pow(2.0, player.pitch * 0.9), 0.5, 2.0))
		"nose":
			Sounds.play(self, "pier_rolling_honk", Vector3.ZERO, -4.0, randf_range(0.95, 1.08))
			_pinch()
		"stars":
			_stick(player)
		"fish":
			Captions.say(self, FORTUNES.pick_random(), 4.0)
			Sounds.play(self, "pier_rolling_crackle", Vector3.ZERO, -8.0)
			_pinch()
		"pinwheel":
			_spin = 34.0
			Sounds.play(self, "pier_rolling_blow", Vector3.ZERO, -8.0)
			set_process(true)
		"yoyo":
			if _time < 0.0:
				_time = 0.0
				_string.show()
				Sounds.play(self, "pier_rolling_yoyo", Vector3.ZERO, -7.0)
				set_process(true)
		"globe":
			_shake()
		"airship":
			if _time < 0.0:
				_fly_off()
		"music_box":
			_play_or_stop()
		"gull":
			Sounds.play(self, "pier_rolling_squawk", Vector3.ZERO, -4.0, randf_range(1.05, 1.25))
			_pinch()
		"bear":
			Sounds.play(self, "pier_rolling_bear", Vector3.ZERO, -4.0)
			_pinch(0.9)
		_:
			Sounds.play(self, "pier_rolling_squeak", Vector3.ZERO, -7.0, randf_range(0.85, 1.2))
			_pinch()


func _process(delta: float) -> void:
	match kind:
		"pinwheel":
			_turn_pinwheel(delta)
		"yoyo":
			_drop_yoyo(delta)
		"globe":
			_let_it_snow(delta)
		"airship":
			_fly(delta)
		"music_box":
			_turned += delta * 1.1
			_moving.rotation.y = _turned
		_:
			set_process(false)


func _enter_tree() -> void:
	if kind == "music_box" and _tune != null: # Goes on playing on whatever it was put down on.
		_tune.play.call_deferred()


func _exit_tree() -> void:
	if kind == "airship" and _time >= 0.0:
		_land_airship()
	elif kind == "hat":
		verb = "Put on"
		pose = HAT_POSE


func _is_carried() -> bool:
	return get_parent() is Hands


## Gives under the hand, then springs back.
func _pinch(depth := 0.72) -> void:
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector3(1.0 / sqrt(depth), depth, 1.0 / sqrt(depth)), 0.07)
	tween.tween_property(self, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## On the head, only the peak shows at the top of what the player sees.
func _wear() -> void:
	var on := verb == "Put on"
	verb = "Take off" if on else "Put on"
	pose = Transform3D(Basis(Vector3.RIGHT, 0.25), Vector3(0, 0.155, -0.25)) if on else HAT_POSE
	transform = pose
	Sounds.play(self, "pier_rolling_crackle", Vector3.ZERO, -10.0)
	Hands.of(_by).describe()


## The frog leaves the hand and goes off across the floor.
func _hop(player: Player) -> void:
	var frog := Hands.of(player).put_down()
	if frog == null:
		return
	frog.angular_damp = 9.0
	frog.lock_rotation = true
	var way := Vector3(-sin(player.yaw), 0, -cos(player.yaw))
	frog.global_basis = Basis(Vector3.UP, player.yaw + PI)
	frog.linear_velocity = way * 0.6
	for i: int in 7:
		get_tree().create_timer(0.9 + i * 0.62, false).timeout.connect(_leap.bind(frog, way))


func _leap(frog: Hands.Dropped, way: Vector3) -> void:
	if is_instance_valid(frog) and frog.item == self and is_inside_tree():
		frog.sleeping = false
		frog.linear_velocity = way.rotated(Vector3.UP, randf_range(-0.7, 0.7)) * 0.75 + Vector3.UP * 2.1
		Sounds.play(self, "pier_rolling_frog", Vector3.ZERO, -4.0, randf_range(0.95, 1.1))


func _stick(player: Player) -> void:
	var from := player.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - player.camera.global_basis.z * 4.5, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or _left == 0:
		Captions.say(self, "The tin is empty." if _left == 0 else "Too far away.", 1.5)
		return
	_left -= 1
	var out: Vector3 = hit.normal
	var star := _mesh(PierRollingToys.mesh("star"), hit.collider as Node3D)
	star.add_to_group(&"pier_glow_stars")
	var up := Vector3.UP if absf(out.y) < 0.9 else Vector3.FORWARD
	star.global_transform = Transform3D(Basis.looking_at(-out, up) * Basis(Vector3.BACK, randf_range(-0.6, 0.6)), hit.position + out * 0.003)
	Sounds.play(star, "pier_rolling_stick", Vector3.ZERO, -8.0, randf_range(0.95, 1.15))
	title = "Glow stars (%d left)" % _left
	Hands.of(player).describe()


# --- Pinwheel

func _build_pinwheel() -> void:
	_mesh(PierRollingMold.new().rod(0.004, 0.24, Vector3.ZERO, "#b59a70 r0.8", Vector3.ZERO, 8).ball(Vector3.ONE * 0.009, Vector3(0, 0.238, 0.006), "#a8874a r0.3 m0.7", Vector3.ZERO, 8).mesh(), self)
	_moving = _pivot(Vector3(0, 0.238, 0.014))
	var mold := PierRollingMold.new()
	for i: int in 8:
		var angle := TAU * i / 8.0
		var paint := ["#b0584a r0.6", "#cfc0a0 r0.6", "#4b7f79 r0.6", "#c9a05a r0.6"][i % 4] as String
		var way := Vector3(sin(angle), cos(angle), 0)
		mold.prism([Vector2(-0.004, 0.0), Vector2(0.03, 0.022), Vector2(0.022, 0.06), Vector2(0.0, 0.066)], 0.0012, way * 0.004 + Vector3(0, 0, 0.004), paint, Vector3(0, 24, -rad_to_deg(angle)))
	mold.ball(Vector3(0.012, 0.012, 0.008), Vector3(0, 0, 0.008), "#a8874a r0.3 m0.7", Vector3.ZERO, 8)
	_mesh(mold.mesh(true), _moving)
	pose = Transform3D(Basis(Vector3.UP, -0.25), Vector3(0.17, -0.36, -0.46))
	set_process.call_deferred(true)


## Turns with the wind of walking.
func _turn_pinwheel(delta: float) -> void:
	if not _is_carried():
		if _spin < 0.05:
			return
	else:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null:
			_spin = maxf(_spin, player.velocity.length() * 5.5)
	_spin *= exp(-0.75 * delta)
	_moving.rotation.z += _spin * delta


# --- Yo-yo

func _build_yoyo() -> void:
	_moving = _pivot(Vector3(0, 0.028, 0))
	var mold := PierRollingMold.new()
	for side: float in [-1.0, 1.0]:
		mold.lathe([Vector2(0.006, 0.0), Vector2(0.024, 0.003), Vector2(0.028, 0.009), Vector2(0.024, 0.015), Vector2(0.012, 0.017), Vector2(0, 0.0165)], Vector3(0.0025 * side, 0, 0), "#8f3d31 r0.25", Vector3(0, 0, -90 * side), 18)
		mold.rod(0.011, 0.0012, Vector3(0.0188 * side, 0, 0), "#cfc0a0 r0.5", Vector3(0, 0, -90 * side), 14)
		mold.box(Vector3(0.0015, 0.018, 0.003), Vector3(0.0204 * side, 0, 0), "#2a3752 r0.6", Vector3.ZERO, 0.0005) # So that it can be seen to spin.
	mold.rod(0.005, 0.006, Vector3(0.003, 0, 0), "#cfc6b0 r1", Vector3(0, 0, 90), 8)
	_mesh(mold.mesh(true), _moving)
	_string = _mesh(PierRollingMold.new().rod(0.001, 1.0, Vector3.ZERO, "#d8cfb8 r1", Vector3(180, 0, 0), 5).mesh(), self)
	_string.hide()
	pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.17, -0.16, -0.5))


func _drop_yoyo(delta: float) -> void:
	const DOWN := 0.42
	const SLEEP := 1.15
	const UP := 0.4
	const LONG := 0.52
	_time += delta
	var out := 0.0
	if _time < DOWN:
		out = pow(_time / DOWN, 2.0)
	elif _time < SLEEP:
		out = 1.0 + 0.012 * sin((_time - DOWN) * 26.0) * exp(-(_time - DOWN) * 6.0)
	elif _time < SLEEP + UP:
		out = 1.0 - pow((_time - SLEEP) / UP, 1.6)
	else:
		_time = -1.0
		_string.hide()
		_moving.position.y = 0.028
		Sounds.play(self, "pier_rolling_catch", Vector3.ZERO, -8.0)
		set_process(false)
		return
	_moving.position.y = 0.028 - LONG * out
	_moving.rotation.x += delta * (30.0 + 60.0 * minf(out, 1.0))
	_string.position = Vector3(0, 0.03, 0)
	_string.scale = Vector3(1, maxf(LONG * out, 0.001), 1)


# --- Snow globe

func _build_globe() -> void:
	const GLASS := Vector3(0, 0.086, 0)
	var mold := PierRollingMold.new()
	mold.lathe([Vector2(0, 0), Vector2(0.052, 0), Vector2(0.054, 0.008), Vector2(0.046, 0.016), Vector2(0.044, 0.03), Vector2(0.039, 0.037), Vector2(0, 0.037)], Vector3.ZERO, "#5a3a26 r0.45", Vector3.ZERO, 24)
	mold.box(Vector3(0.036, 0.011, 0.002), Vector3(0, 0.023, 0.0455), "#a8874a r0.35 m0.7")
	mold.ball(Vector3(0.082, 0.024, 0.082), Vector3(0, 0.044, 0), "#d9dde0 r0.9", Vector3.ZERO, 16)
	# The tower among lower ones, with the pier's lights on near the top.
	mold.box(Vector3(0.019, 0.066, 0.019), Vector3(0, 0.083, 0), "#33404f r0.5", Vector3.ZERO, 0.001)
	mold.box(Vector3(0.013, 0.012, 0.013), Vector3(0, 0.12, 0), "#33404f r0.5", Vector3.ZERO, 0.001)
	mold.rod(0.0008, 0.012, Vector3(0, 0.125, 0), "#a9a294", Vector3.ZERO, 5)
	for i: int in 11:
		mold.box(Vector3(0.0194 if i % 3 else 0.0198, 0.0016, 0.0194 if i % 3 else 0.0198), Vector3(0, 0.056 + i * 0.0052, 0), "#ffd18a g0.9" if i == 8 or i == 9 else "#8a7a55 g0.12", Vector3.ZERO, 0.0004)
	for i: int in 7:
		var way := TAU * i / 7.0
		var tall := 0.016 + 0.012 * fposmod(i * 0.37, 1.0)
		mold.box(Vector3(0.011, tall, 0.011), Vector3(sin(way) * 0.024, 0.05 + tall / 2.0, cos(way) * 0.024), "#46505c r0.6", Vector3(0, i * 20, 0), 0.0008)
	_mesh(mold.mesh(true), self)
	_snow = PierRollingMold.crowd(PierRollingMold.new().ball(Vector3.ONE * 0.0022, Vector3.ZERO, "#f0f0ec r1 g0.06", Vector3.ZERO, 5).mesh(), FLAKES)
	_snow.position = GLASS
	add_child(_snow)
	var glass := Blocks.material("#c4d8de r0.04 a0.14") as StandardMaterial3D
	_mesh(Shapes.sphere(Vector3.ONE * 0.1, glass, 24), self).position = GLASS
	for i: int in FLAKES:
		var way := i * 2.39996
		var out := 0.037 * sqrt((i + 0.5) / FLAKES)
		_flakes.append(Vector3(sin(way) * out, -0.031 - 0.2 * out * out, cos(way) * out))
		_drift.append(Vector3.ZERO)
	_draw_flakes()
	pose.origin = Vector3(0.14, -0.2, -0.36)


func _shake() -> void:
	Sounds.play(self, "pier_rolling_globe", Vector3.ZERO, -8.0)
	for i: int in FLAKES:
		_drift[i] = Vector3(randf_range(-0.24, 0.24), randf_range(0.05, 0.3), randf_range(-0.24, 0.24))
	_time = 0.0
	set_process(true)
	var tween := create_tween()
	for i: int in 4:
		tween.tween_property(self, "rotation:z", 0.35 if i % 2 == 0 else -0.35, 0.09)
	tween.tween_property(self, "rotation:z", 0.0, 0.12)


func _let_it_snow(delta: float) -> void:
	delta = minf(delta, 0.05)
	_time += delta
	for i: int in FLAKES:
		var at := _flakes[i]
		var goal := Vector3(sin(_time * 1.1 + i) * 0.009 + at.z * 0.6, -0.009 - 0.004 * (i % 4), cos(_time * 0.9 + i * 1.3) * 0.009 - at.x * 0.6)
		_drift[i] = _drift[i].lerp(goal, 1.0 - exp(-3.2 * delta))
		at += _drift[i] * delta
		if at.length() > 0.0465:
			at = at.normalized() * 0.0465
		var ground := -0.031 - 0.2 * (at.x * at.x + at.z * at.z) # Snow on the snow.
		if at.y < ground:
			at.y = ground
			_drift[i] = Vector3.ZERO if _time > 3.0 else _drift[i] * Vector3(0.5, -0.3, 0.5)
			at.x = _flakes[i].x
			at.z = _flakes[i].z
		_flakes[i] = at
	_draw_flakes()
	if _time > 14.0:
		_time = -1.0
		set_process(false)


func _draw_flakes() -> void:
	for i: int in FLAKES:
		_snow.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, _flakes[i]))


# --- Airship

func _build_airship() -> void:
	const HULL := "#a5a08f r0.35 m0.6"
	_moving = _pivot(Vector3.ZERO)
	var mold := PierRollingMold.new()
	mold.lathe([Vector2(0, 0), Vector2(0.018, 0.012), Vector2(0.034, 0.045), Vector2(0.041, 0.095), Vector2(0.041, 0.14), Vector2(0.033, 0.195), Vector2(0.017, 0.238), Vector2(0, 0.252)], Vector3(0, 0.07, -0.126), HULL, Vector3(90, 0, 0), 14)
	mold.ring(0.0415, 0.0016, Vector3(0, 0.07, 0.0), "#8f3d31 r0.5", Vector3(90, 0, 0), 18)
	mold.ring(0.035, 0.0016, Vector3(0, 0.07, 0.062), "#8f3d31 r0.5", Vector3(90, 0, 0), 18)
	mold.ring(0.0345, 0.0016, Vector3(0, 0.07, -0.076), "#8f3d31 r0.5", Vector3(90, 0, 0), 18)
	for i: int in 4:
		mold.box(Vector3(0.0022, 0.044, 0.04), Vector3(0, 0.07, -0.112) + Basis(Vector3.BACK, PI / 2.0 * i) * Vector3(0, 0.026, 0), "#8f3d31 r0.5", Vector3(0, 0, 90 * i), 0.0008)
	mold.box(Vector3(0.022, 0.018, 0.075), Vector3(0, 0.02, 0.02), "#4a4238 r0.5 m0.3", Vector3.ZERO, 0.004)
	mold.box(Vector3(0.0226, 0.006, 0.062), Vector3(0, 0.022, 0.02), "#ffd18a g0.7", Vector3.ZERO, 0.001)
	for z: float in [-0.005, 0.045]:
		mold.rod(0.0012, 0.012, Vector3(0, 0.026, z), "#4a4238")
	mold.rod(0.0075, 0.012, Vector3(0, 0.071, -0.142), "#a8874a r0.3 m0.8", Vector3(90, 0, 0), 10)
	_mesh(mold.mesh(true), _moving)
	var screw := _mesh(PierRollingMold.new().box(Vector3(0.056, 0.007, 0.0015), Vector3.ZERO, "#a8874a r0.3 m0.8", Vector3(12, 0, 0), 0.0006).box(Vector3(0.007, 0.056, 0.0015), Vector3.ZERO, "#a8874a r0.3 m0.8", Vector3(0, 12, 0), 0.0006).mesh(), _moving)
	screw.name = "Screw"
	screw.position = Vector3(0, 0.071, -0.145)
	pose = Transform3D(Basis(Vector3.UP, PI / 2.0 + 0.4), Vector3(0.17, -0.25, -0.48))


func _fly_off() -> void:
	var from := _moving.global_transform
	_time = 0.0
	_moving.top_level = true
	_moving.global_transform = from
	_tune = _speaker("loop_pier_rolling_airship", -14.0, _moving)
	_tune.play()
	verb = "Call it back"
	Hands.of(_by).describe()
	set_process(true)


## Round the player's head and home again. Put down, it is home at once.
func _fly(delta: float) -> void:
	_time += delta
	if not _is_carried() or _by == null:
		_land_airship()
		return
	var home := global_transform
	var middle := _by.camera.global_position + Vector3.UP * (0.18 + 0.05 * sin(_time * 0.8))
	var angle := _time * 1.15 - _by.yaw
	var ring := middle + Vector3(sin(angle), 0, -cos(angle)) * 0.95
	var out := smoothstep(0.0, 2.0, _time) * (1.0 - smoothstep(FLIGHT - 1.8, FLIGHT, _time))
	var goal := home.origin.lerp(ring, out)
	var going := goal - _moving.global_position
	_moving.global_position = goal
	if going.length() > 0.0005 and out > 0.05 and absf(going.normalized().y) < 0.95:
		var facing := Basis.looking_at(-going.normalized(), Vector3.UP) * Basis(Vector3.BACK, -0.16)
		_moving.global_basis = _moving.global_basis.orthonormalized().slerp(facing.orthonormalized(), 1.0 - exp(-5.0 * delta))
	elif out <= 0.05:
		_moving.global_basis = _moving.global_basis.orthonormalized().slerp(home.basis.orthonormalized(), 1.0 - exp(-9.0 * delta))
	(_moving.get_node(^"Screw") as Node3D).rotation.z += delta * 40.0
	if _time >= FLIGHT:
		_land_airship()


func _land_airship() -> void:
	_time = -1.0
	set_process(false)
	_moving.top_level = false
	_moving.transform = Transform3D.IDENTITY
	verb = PRIZES.airship.verb
	if _tune != null:
		_tune.queue_free()
		_tune = null
	if _is_carried() and is_inside_tree() and is_instance_valid(_by):
		Hands.of(_by).describe()


# --- Music box

func _build_music_box() -> void:
	const WALNUT := "#5a3a26 r0.35"
	var mold := PierRollingMold.new()
	mold.box(Vector3(0.15, 0.056, 0.1), Vector3(0, 0.028, 0), WALNUT, Vector3.ZERO, 0.005)
	mold.box(Vector3(0.138, 0.002, 0.088), Vector3(0, 0.0565, 0), "#7a3a36 r1", Vector3.ZERO, 0.0008)
	mold.box(Vector3(0.09, 0.002, 0.004), Vector3(0, 0.03, 0.0505), "#a8874a r0.35 m0.7", Vector3.ZERO, 0.0008)
	mold.ring(0.008, 0.0015, Vector3(0.082, 0.03, 0), "#a8874a r0.35 m0.7", Vector3(0, 0, 0), 10)
	mold.rod(0.022, 0.002, Vector3(0, 0.0572, 0), "#b9b3a4 r0.1 m0.9", Vector3.ZERO, 18)
	_mesh(mold.mesh(true), self)
	var lid := _pivot(Vector3(0, 0.057, -0.05))
	lid.name = "Lid"
	_mesh(PierRollingMold.new().box(Vector3(0.15, 0.012, 0.1), Vector3(0, 0.006, 0.05), WALNUT, Vector3.ZERO, 0.004).box(Vector3(0.12, 0.001, 0.07), Vector3(0, -0.0006, 0.05), "#aeb8b8 r0.08 m0.9", Vector3.ZERO, 0.0003)
			.box(Vector3(0.05, 0.0012, 0.03), Vector3(0, 0.0125, 0.05), "#a8874a r0.4 m0.6", Vector3(0, 45, 0), 0.0004).mesh(true), lid)
	# A girl with a balloon, who goes round.
	_moving = _pivot(Vector3(0, 0.059, 0))
	var girl := PierRollingMold.new()
	girl.lathe([Vector2(0.0105, 0), Vector2(0.0085, 0.008), Vector2(0.004, 0.017), Vector2(0.003, 0.021)], Vector3(0, 0.003, 0), "#a8503f r0.5", Vector3.ZERO, 12)
	girl.ball(Vector3.ONE * 0.0085, Vector3(0, 0.0275, 0), "#d3ab8c r0.5", Vector3.ZERO, 10)
	girl.ball(Vector3(0.0095, 0.009, 0.0085), Vector3(0, 0.0288, -0.0012), "#3d2a1c r0.6", Vector3.ZERO, 10)
	girl.tube([Vector3(0.003, 0.021, 0), Vector3(0.0085, 0.024, 0.001), Vector3(0.0095, 0.04, 0.001)], 0.0006, "#d3ab8c", 5)
	girl.ball(Vector3(0.0105, 0.0125, 0.0105), Vector3(0.0095, 0.0455, 0.001), "#4b7f79 r0.3", Vector3.ZERO, 10)
	_mesh(girl.mesh(true), _moving)
	_moving.scale = Vector3(1, 0.02, 1) # Folded flat under the lid.
	_moving.hide()
	pose = Transform3D(Basis(Vector3.UP, 0.35) * Basis(Vector3.RIGHT, 0.3), Vector3(0.13, -0.21, -0.36))


func _play_or_stop() -> void:
	var lid := get_node(^"Lid") as Node3D
	var opens := _tune == null
	var tween := create_tween().set_parallel()
	tween.tween_property(lid, "rotation:x", -1.75 if opens else 0.0, 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_moving, "scale:y", 1.0 if opens else 0.02, 0.4)
	if opens:
		_moving.show()
		_tune = _speaker("loop_pier_rolling_music_box", -4.0, self)
		_tune.play()
	else:
		tween.chain().tween_callback(_moving.hide)
		_tune.queue_free()
		_tune = null
		Sounds.play(self, "pier_rolling_catch", Vector3.ZERO, -12.0, 0.8)
	verb = "Close" if opens else "Open"
	set_process(opens)
	Hands.of(_by).describe()


func _speaker(id: String, volume_db: float, parent: Node3D) -> AudioStreamPlayer3D:
	Sounds.set_up()
	var speaker := AudioStreamPlayer3D.new()
	speaker.stream = Sounds.stream(id)
	speaker.bus = Sounds.ROOM_BUS
	speaker.volume_db = volume_db
	speaker.max_distance = 14.0
	parent.add_child(speaker)
	return speaker


func _mesh(shape: Mesh, parent: Node3D) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	made.mesh = shape
	made.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	if kind != "bear":
		made.visibility_range_end = 13.0
	parent.add_child(made)
	return made


func _pivot(at: Vector3) -> Node3D:
	var made := Node3D.new()
	made.position = at
	add_child(made)
	return made
