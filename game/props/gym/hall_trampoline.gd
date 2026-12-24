class_name GymHallTrampoline
extends Prop
## A trampoline that really throws the player. The bed is a spring that pushes
## back harder the deeper they sink. Space at the bottom of a bounce adds height,
## and Q in the air turns them over once if there is time.

const TOP := 0.55 ## How high the bed is.
const HALF := Vector2(1.7, 1.0)
const STIFF := 620.0
const KEPT := 0.78 ## Speed left after a bounce nobody helps.
const KICK := 2.5 ## Speed that perfect timing adds.
const FASTEST := 10.1 ## Up to 4.2 m, which leaves the head under the lamps.
const TIMING := 0.24 # Seconds either side of the bottom that still help.
const HOP := 3.4
const FLIP_SECONDS := 0.95

signal bounced(speed: float)

var streak := 0
var flips := 0
var highest := 0.0

var _bed: ShaderMaterial
var _flip: PropStation
var _player: Player
var _touching := false
var _fell := 0.0 # Speed when the feet met the bed.
var _bottom := 0.0
var _press := -9.0
var _clock := 0.0
var _flying := false # Since leaving the bed.
var _dent := 0.0
var _dent_speed := 0.0
var _dent_at := Vector2.ZERO
var _flip_time := 0.0
var _flip_way := 1.0
var _flip_yaw := 0.0
var _was := Vector3.ZERO
var _now := Vector3.ZERO
var _told := false


func _ready() -> void:
	var weave := PlaneMesh.new()
	weave.size = HALF * 2.0
	weave.subdivide_width = 33
	weave.subdivide_depth = 19
	_bed = ShaderMaterial.new()
	_bed.shader = load("res://game/props/gym/hall_trampoline_bed.gdshader") as Shader
	_bed.set_shader_parameter(&"half_size", HALF)
	weave.material = _bed
	part(weave, Vector3(0, TOP - 0.01, 0)).custom_aabb = AABB(Vector3(-HALF.x, -0.5, -HALF.y), Vector3(HALF.x * 2, 0.6, HALF.y * 2))
	_make_springs()
	_flip = station("", "", Vector3.ONE * 0.02, Vector3(0, 0.3, 1.38), Vector3(0, 2, 0), Vector3(0, 2, -1))
	_flip.enabled = false
	_flip.collision_layer = 0
	_flip.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			_press = _clock)
	_flip.finished.connect(func() -> void: _flip.enabled = false)
	set_process(false)


func _make_springs() -> void:
	var coil := MultiMesh.new()
	coil.transform_format = MultiMesh.TRANSFORM_3D
	coil.mesh = Blocks.cylinder_mesh(Vector3(0.016, 0.13, 0.016), "chrome")
	(coil.mesh as CylinderMesh).radial_segments = 6
	var places: Array[Transform3D] = []
	for side: float in [-1.0, 1.0]:
		for i: int in 34:
			places.append(Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-1.65 + 0.1 * i, TOP - 0.02, side * (HALF.y + 0.05))))
		for i: int in 20:
			places.append(Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(side * (HALF.x + 0.05), TOP - 0.02, -0.95 + 0.1 * i)))
	coil.instance_count = places.size()
	for i: int in places.size():
		coil.set_instance_transform(i, places[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = coil
	node.visibility_range_end = 12.0
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)


func _unhandled_input(event: InputEvent) -> void:
	if _player == null or _player.station != null:
		return
	if event.is_action_pressed(&"fire"):
		_press = _clock
	elif event.is_action_pressed(&"extra") and Hands.of(_player).item == null:
		flip(-1.0 if Input.is_action_pressed(&"forward") else 1.0)


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	var over := absf(at.x) < HALF.x + 0.06 and absf(at.z) < HALF.y + 0.06 and at.y > -0.2 and at.y < 7.5
	if not over and _player == null:
		return
	if over and _player == null:
		_player = player
		_press = -9.0
		_now = player.global_position
		set_process(true)
		if at.y < 0.8 and _player.station == null:
			player.hint_changed.emit("[Space]  Jump")
	_clock += delta
	_was = _now
	_now = player.global_position
	if over and at.y < TOP and (player.station == null or player.station == _flip) and not player.frozen:
		_push(player, at, delta)
	elif _touching:
		_throw(player)
	if _flying:
		highest = maxf(highest, at.y - TOP)
		if player.is_on_floor():
			_miss(player)
	if not over and not _flying:
		_player = null


func _push(player: Player, at: Vector3, delta: float) -> void:
	if not _touching:
		_touching = true
		_flying = false
		_fell = maxf(-player.velocity.y, 0.0)
		_bottom = _clock + PI / 2.0 / sqrt(STIFF)
		if _fell > 1.4:
			sound("gym_hall_bed_down", Vector3(at.x, TOP, at.z), linear_to_db(clampf(_fell / 9.0, 0.1, 1.0)), randf_range(0.95, 1.05))
		else:
			streak = 0 if _fell < 0.4 else streak
	var deep := TOP - at.y
	if _fell < 1.4 and _clock - _press < 0.1 and _clock > _bottom: # Standing on it, a hop to begin.
		_press = -9.0
		_touching = false
		_flying = true
		player.velocity.y = HOP
		sound("gym_hall_bed_up", Vector3(at.x, TOP, at.z), -12.0)
		if not _told:
			_told = true
			player.hint_changed.emit("Press [Space] as you sink in to go higher")
	else:
		player.velocity.y += STIFF * deep * delta
		if _fell < 1.4: # Come to rest.
			player.velocity.y *= exp(-9.0 * delta)
	_dent = deep
	_dent_speed = 0.0
	_dent_at = Vector2(at.x, at.z)


func _throw(player: Player) -> void:
	_touching = false
	if _fell < 1.4:
		player.velocity.y = minf(player.velocity.y, 0.6)
		return
	var off := absf(_press - _bottom)
	var help := KICK * clampf(1.25 - off / TIMING, 0.0, 1.0)
	if off < TIMING * 1.25:
		streak += 1
	elif streak > 0:
		_end_streak(player)
	_press = -9.0
	var speed := minf(_fell * KEPT + help, FASTEST)
	player.velocity.y = speed
	_flying = true
	bounced.emit(speed)
	sound("gym_hall_bed_up", Vector3(_dent_at.x, TOP, _dent_at.y), linear_to_db(clampf(speed / 9.0, 0.1, 1.0)), 0.9 + speed * 0.015)
	if streak >= 2:
		var words_now := "%d" % streak
		if streak == 3:
			words_now += "     [Q]  Turn over in the air"
		player.hint_changed.emit(words_now)


## They came down somewhere that is not the bed.
func _miss(player: Player) -> void:
	_flying = false
	sound("gym_hall_mat", to_local(player.global_position), -4.0)
	_end_streak(player)


func _end_streak(player: Player) -> void:
	if streak >= 2:
		var is_best := GymClub.post(self, "trampoline", streak)
		player.hint_changed.emit("%d bounces in a row%s" % [streak, ".  Your best." if is_best else ""])
		fact("gym_trampoline")
	streak = 0


## Turns the player over once, backward or forward, if there is time to.
func flip(way: float) -> bool:
	if not _flying or _flip.in_use() or _player == null:
		return false
	var up := _player.velocity.y
	var high := maxf(to_local(_player.global_position).y - TOP, 0.0)
	var left := (up + sqrt(maxf(up * up + 2.0 * Player.GRAVITY * high, 0.0))) / Player.GRAVITY
	if left < 0.8:
		return false
	_flip_time = 0.0
	_flip_way = way
	_flip_yaw = _player.yaw
	_flip.view.global_transform = _player.camera.global_transform
	_flip.enabled = true
	_flip.use(_player)
	flips += 1
	sound("gym_hall_whoosh", to_local(_player.global_position), -8.0)
	return true


func _process(delta: float) -> void:
	if _flip.in_use():
		_flip_time += delta
		var share := clampf(_flip_time / FLIP_SECONDS, 0.0, 1.0)
		var angle := TAU * (share * share * (3.0 - 2.0 * share) * 0.35 + share * 0.65) * _flip_way
		var between := _was.lerp(_now, Engine.get_physics_interpolation_fraction())
		var way := Basis(Vector3.UP, _flip_yaw)
		_flip.aim(Transform3D(way * Basis(Vector3.RIGHT, angle), between + Vector3.UP * 1.67))
		if share >= 1.0 or (_touching and _flip_time > 0.3):
			_player.pitch = 0.0
			_flip.leave()
	if not _touching:
		_dent_speed += (-_dent * 900.0 - _dent_speed * 7.0) * delta
		_dent += _dent_speed * delta
		if _player == null and absf(_dent) < 0.002 and absf(_dent_speed) < 0.02:
			_dent = 0.0
			set_process(false)
	_bed.set_shader_parameter(&"dent", Vector3(_dent_at.x, _dent_at.y, _dent))
