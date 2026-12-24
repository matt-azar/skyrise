class_name HauntedSubway
extends Prop
## Tiles from a station that was planned under Merrow Lane. Put an ear to them,
## and a train goes by where there is no line, and no ground.

const HOLE := Vector3(0.55, 0.54, 0.045)
const SECONDS := 11.0

var is_passing := false

var _train: AudioStreamPlayer3D
var _glow: MeshInstance3D
var _lamp: OmniLight3D


func _ready() -> void:
	words("MERROW LANE", 0.17, Vector3(0, 1.46, 0.052), Color("efe6cc"), "serif_bold").shaded = true
	_glow = box(Vector3(0.46, 0.36, 0.006), HOLE, "#fff0c0 g2")
	_glow.visible = false
	_lamp = lamp(HOLE + Vector3(0, 0, 0.25), Color(1, 0.9, 0.65), 0.0, 3.0)
	_lamp.visible = false
	_train = loop("loop_haunted_under_train", Vector3(0, 0.8, -0.5), 2.0, 16.0)
	handle("Listen at the tiles", Vector3(1.8, 1.5, 0.14), Vector3(0, 1.3, 0.08), func(_by: Player) -> void: listen())
	set_process(false)


func listen() -> void:
	if is_passing:
		return
	is_passing = true
	Captions.say(self, "A train. The last stop is a long way down from here.")
	_train.play()
	set_process(true)
	var house := HauntedHouse.of(self)
	await get_tree().create_timer(3.6).timeout
	_lamp.visible = true
	_glow.visible = true
	if house != null:
		house.gutter(global_position, 9.0, 4.0)
	for i: int in 14:
		var crumb := box(Vector3.ONE * randf_range(0.006, 0.018), Vector3(randf_range(-1.0, 1.0), 2.5, randf_range(0.3, 1.6)), "#8a8070 r1")
		var fall := crumb.create_tween()
		fall.tween_interval(i * 0.18)
		fall.tween_property(crumb, ^"position:y", 0.01, 0.65).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		fall.tween_interval(6.0)
		fall.tween_callback(crumb.queue_free)
	await get_tree().create_timer(SECONDS - 3.6).timeout
	_train.stop()
	_glow.visible = false
	_lamp.visible = false
	is_passing = false
	set_process(false)
	fact("haunted_subway")


## Lit windows going past behind the crack.
func _process(_delta: float) -> void:
	var bright := maxf(sin(Time.get_ticks_msec() * 0.021), 0.0)
	_glow.transparency = 1.0 - bright
	_lamp.light_energy = bright * 0.9
