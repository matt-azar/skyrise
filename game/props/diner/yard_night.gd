class_name DinerYardNight
extends Prop
## What the night sounds like: crickets and a far highway outdoors, the cooler and
## the lamps indoors, a freight train every few minutes, somebody's dog. Also the
## fireflies over the grass. Stands at the floor's origin.

const OUT_DB := -13.0
const IN_DB := -25.0
const TRAIN_EVERY := Vector2(200.0, 300.0)
const FLIES := 26

var is_outside := false
var is_hushed := false

var _night: AudioStreamPlayer
var _inside: AudioStreamPlayer
var _far: AudioStreamPlayer
var _waits: Dictionary[String, float] = {"train": 70.0, "dog": 40.0, "highway": 12.0}
var _fade: Tween


func _ready() -> void:
	add_to_group(&"diner_night")
	Sounds.set_up()
	_night = _bed("loop_diner_yard_night")
	_inside = _bed("loop_diner_yard_inside")
	_far = AudioStreamPlayer.new()
	_far.bus = Sounds.ROOM_BUS
	add_child(_far)
	_build_flies()
	var watch := Timer.new()
	watch.wait_time = 0.5
	watch.autostart = true
	watch.timeout.connect(_listen.bind(0.5))
	add_child(watch)
	FloorManager.when_complete(_move.bind(true))


func _bed(id: String) -> AudioStreamPlayer:
	var made := AudioStreamPlayer.new()
	made.stream = Sounds.stream(id)
	made.volume_db = -60.0
	made.autoplay = true
	add_child(made)
	return made


## True for a point under the painted sky, from the floor's origin.
static func is_open(at: Vector3) -> bool:
	if at.x > 5.0 or (absf(at.x) < 2.6 and at.z > -3.0 and at.z < 1.3):
		return false
	return not (at.x > -15.5 and at.x < -7.5 and at.z > 11.4)


func _listen(delta: float) -> void:
	_move(false)
	for id: String in _waits:
		_waits[id] -= delta
		if _waits[id] <= 0.0:
			hear(id)


func _move(at_once: bool) -> void:
	var player := DinerYard.player_of(self)
	if player == null or not is_inside_tree():
		return
	var out := is_open(to_local(player.camera.global_position))
	if out == is_outside and not at_once:
		return
	is_outside = out
	if _fade != null:
		_fade.kill()
	_fade = create_tween().set_parallel()
	var seconds := 0.05 if at_once else 0.8
	_fade.tween_property(_night, ^"volume_db", -60.0 if is_hushed else OUT_DB if out else OUT_DB - 21.0, seconds)
	_fade.tween_property(_inside, ^"volume_db", -50.0 if out else IN_DB, seconds)
	_fade.tween_property(_far, ^"volume_db", _far_level(), seconds)


## The switch in the store room.
func hush_crickets(quiet: bool) -> void:
	is_hushed = quiet
	_move(true)


func _far_level() -> float:
	return -13.0 if is_outside else -27.0


## Something far away: "train", "dog" or "highway". Only one is heard at a time.
func hear(id: String) -> void:
	_waits[id] = randf_range(TRAIN_EVERY.x, TRAIN_EVERY.y) if id == "train" else randf_range(55.0, 140.0) if id == "dog" else randf_range(25.0, 60.0)
	if _far.playing:
		if id != "train":
			return
		_far.stop()
	_far.stream = Sounds.stream("diner_yard_" + id)
	_far.volume_db = _far_level() - (5.0 if id == "highway" else 0.0)
	_far.pitch_scale = randf_range(0.96, 1.04)
	_far.play()


## They keep to the yard's grass. The same few points of light as on the pier.
func _build_flies() -> void:
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/pier/food_fireflies.gdshader")
	paint.set_shader_parameter(&"loose", 1.0)
	paint.set_shader_parameter(&"middle", Vector3(1.0, 0.75, -9.4))
	paint.set_shader_parameter(&"reach", Vector3(3.9, 0.65, 5.6))
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	quad.material = paint
	var flies := MultiMesh.new()
	flies.transform_format = MultiMesh.TRANSFORM_3D
	flies.use_custom_data = true
	flies.mesh = quad
	flies.instance_count = FLIES
	flies.custom_aabb = AABB(Vector3(-3.6, 0, -15), Vector3(9, 2.6, 12.5))
	for i: int in FLIES:
		flies.set_instance_transform(i, Transform3D.IDENTITY)
		flies.set_instance_custom_data(i, Color(fposmod(i * 0.618, 1.0), fposmod(i * 0.7548777, 1.0), fposmod(i * 0.5698403, 1.0), float(i) / FLIES))
	var shown := MultiMeshInstance3D.new()
	shown.name = "Fireflies"
	shown.multimesh = flies
	shown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shown)
