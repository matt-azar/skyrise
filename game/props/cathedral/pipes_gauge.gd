class_name CathedralPipesGauge
extends Prop
## A bent glass tube of colored water on a board. The wind pushes one side down and the other up, and organ
## builders read their pressure off it in inches.

const HALF := 0.42 # From the middle to the top of the tube.
const APART := 0.055
const FULL := 0.14 # How far the water moves each way.

## The board's middle, over the prop's origin.
@export var at := Vector3(0, 1.45, 0.02)

var _sides: Array[MeshInstance3D] = []
var _level := 0.0
var _move: Tween


func _ready() -> void:
	const INK := "#8c1f2b r0.2"
	for side: float in [-APART, APART]:
		var water := cylinder(0.008, 1.0, Vector3.ZERO, INK)
		_sides.append(water)
	handle("Read the wind gauge", Vector3(0.3, 1.0, 0.1), at + Vector3(0, 0, 0.04), func(_player: Player) -> void:
		var inches := _level * 3.75
		Captions.say(self, "0 inches of water. There is no wind." if inches < 0.05 else "%.1f inches of water. %s" % [inches,
				"The pressure is normal." if inches > 3.4 else "The pressure is low." if inches > 0.8 else "The pressure is very low."], 3.5))
	_show(1.0)
	FloorManager.when_complete(func() -> void:
		var wind := CathedralPipesKit.wind(self)
		if wind != null:
			wind.air_changed.connect(_follow)
			_show(wind.air))


func _follow(air: float) -> void:
	var goal := minf(air / 0.35, 1.0) # The weights keep it steady until the reservoir is nearly down.
	if is_equal_approx(goal, _level):
		return
	if _move != null:
		_move.kill()
	_move = create_tween()
	_move.tween_method(_show, _level, goal, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _show(level: float) -> void:
	_level = level
	for i: int in 2:
		var high := HALF + (level * FULL if i == 1 else -level * FULL)
		_sides[i].scale.y = high
		_sides[i].position = at + Vector3(APART * (i * 2 - 1), -HALF + high / 2.0, 0.025)
