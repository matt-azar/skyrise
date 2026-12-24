class_name HotelBarberHair
extends Prop
## Hair on the floor. Sweep it up with the broom. Some more turns up later, when
## nobody has been in the chair.

@export var seed_number := 1

const COLORS: Array[String] = ["#3a2616 r0.8", "#8a8680 r0.8", "#a05a24 r0.8", "#141210 r0.8"]
const SWEEPS := 4
const REGROW := 90.0

var left := SWEEPS

var _hair: MultiMeshInstance3D
var _handle: Interactable
var _alone := 0.0
var _round := 0
var _timer: Timer


func _ready() -> void:
	remember()
	_hair = MultiMeshInstance3D.new()
	_hair.multimesh = MultiMesh.new()
	_hair.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_hair.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hair.visibility_range_end = 9.0
	add_child(_hair)
	_handle = handle("Sweep up the hair", Vector3(0.75, 0.05, 0.65), Vector3(0, 0.025, 0), _sweep)
	_timer = Timer.new()
	_timer.wait_time = 5.0
	_timer.timeout.connect(_wait)
	add_child(_timer)
	_scatter()


func capture() -> Variant:
	return [left, _round]


func restore(state: Variant) -> void:
	left = int(state[0])
	_round = int(state[1])
	_scatter()


func _scatter() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number * 31 + _round
	var curl: Array[Vector3] = []
	for i: int in 5:
		curl.append(Vector3((i - 2) * 0.009, 0, sin(i * 0.8) * 0.007))
	var color := COLORS[(seed_number + _round) % COLORS.size()]
	_hair.multimesh.instance_count = 0
	_hair.multimesh.mesh = Shapes.tube(PackedVector3Array(curl), 0.0011, Blocks.material(color), 3)
	_hair.multimesh.instance_count = 190
	for i: int in 190:
		var out := absf(dice.randfn(0.0, 0.16))
		var angle := dice.randf() * TAU
		var turn := Basis.from_euler(Vector3(dice.randf_range(-0.2, 0.2), dice.randf() * TAU, 0)).scaled(Vector3.ONE * dice.randf_range(0.7, 1.7))
		_hair.multimesh.set_instance_transform(i, Transform3D(turn, Vector3(cos(angle) * out * 1.3, 0.003 + dice.randf() * 0.008, sin(angle) * out)))
	_show()


func _show() -> void:
	_hair.multimesh.visible_instance_count = 190 * left / SWEEPS
	_handle.enabled = left > 0
	_handle.collision_layer = Interactable.LAYER if left > 0 else 0
	if left == 0:
		_alone = 0.0
		_timer.start()
	else:
		_timer.stop()


func _sweep(_player: Player) -> void:
	if not Hands.has(self, "broom"):
		Captions.say(self, "Hair, freshly cut. The broom is in the corner.")
		return
	left -= 1
	sound("hotel_lib_sweep", Vector3.ZERO, -4.0, randf_range(0.9, 1.1))
	var broom := Hands.carried(self)
	var tween := broom.create_tween()
	tween.tween_property(broom, "rotation:z", 0.45, 0.16)
	tween.tween_property(broom, "rotation:z", -0.25, 0.2)
	tween.tween_property(broom, "rotation:z", 0.0, 0.16)
	create_tween().tween_property(_hair, "position", _hair.position + Vector3(0.07, 0, 0.03) if left > 0 else Vector3.ZERO, 0.3)
	_show()
	if left == 0:
		Captions.say(self, "All swept up.")


func _wait() -> void:
	var hotel := Hotel.of(self)
	if hotel == null or hotel.is_watched(global_position + Vector3.UP * 0.1):
		return
	_alone += _timer.wait_time
	if _alone >= REGROW:
		_round += 1
		left = SWEEPS
		_hair.position = Vector3.ZERO
		_scatter()
