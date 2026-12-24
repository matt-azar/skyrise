class_name HauntedSoulScale
extends Prop
## A platform scale. Step on it. After you step off, it goes on weighing
## something for a while.

const DIAL := Vector3(0, 1.36, -0.21)
const SOUL := "21 g"

var _needle: Node3D
var _paper: Label3D
var _on := false
var _area: Area3D
var _tween: Tween


func _ready() -> void:
	_needle = pivot(DIAL + Vector3(0, 0, 0.055))
	box(Vector3(0.007, 0.15, 0.003), Vector3(0, 0.055, 0), "#8a1c1c r0.4", _needle)
	cylinder(0.013, 0.01, Vector3.ZERO, "haunted_brass", _needle).rotation.x = PI / 2.0
	for i: int in 9:
		var angle := deg_to_rad(120.0 - i * 30.0)
		words(str(i * 40), 0.027, DIAL + Vector3(-sin(angle) * 0.135, cos(angle) * 0.135, 0.05), Color("1c1610"), "serif_bold")
	_paper = words("", 0.04, DIAL + Vector3(0, -0.07, 0.051), Color("7a2420"), "typed")
	_needle.rotation.z = deg_to_rad(120.0)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 0xFFFFFFFF
	Blocks.add_shape(_area, "Shape", Vector3(0.44, 0.5, 0.4), Vector3(0, 0.3, 0.12))
	add_child(_area)
	_area.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			step_on())
	_area.body_exited.connect(func(body: Node3D) -> void:
		if body is Player:
			step_off())
	handle("Read the scale", Vector3(0.42, 0.42, 0.14), DIAL, func(_by: Player) -> void:
		Captions.say(self, "You, with your coat on. And 21 grams of something else." if _on else "It reads nothing, to the nearest soul."))


func step_on() -> void:
	if _on:
		return
	_on = true
	sound("haunted_lab_scale", Vector3.ZERO, -8.0)
	_swing(120.0 - 158.0 / 40.0 * 30.0, 1.2)
	_paper.text = "158 lb"
	get_tree().create_timer(2.6).timeout.connect(func() -> void:
		if _on:
			_paper.text = "158 lb + 21 g"
			sound("haunted_lab_dial", DIAL, -12.0))


func step_off() -> void:
	if not _on:
		return
	_on = false
	sound("haunted_lab_scale", Vector3.ZERO, -10.0, 1.2)
	_swing(118.4, 0.9)
	_paper.text = SOUL
	Captions.say(self, "You stepped off. It still reads 21 grams.")
	get_tree().create_timer(5.0).timeout.connect(func() -> void:
		if _on:
			return
		_paper.text = ""
		_swing(120.0, 0.4)
		sound("haunted_lab_scale", Vector3.ZERO, -16.0, 1.5)
		var house := HauntedHouse.of(self)
		if house != null:
			house.gutter(global_position, 5.0))


func _swing(to: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_needle, ^"rotation:z", deg_to_rad(to), seconds).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
