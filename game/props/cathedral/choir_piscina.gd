extends Prop
## The basin beside the altar. Whoever dresses it washes first. The water drains
## into the wall, and from there into the earth, or did when there was earth.

var _water: MeshInstance3D
var _times := 0


func _ready() -> void:
	# A small jug on the shelf above the bowl
	lathe([Vector2(0, 0), Vector2(0.035, 0), Vector2(0.037, 0.01), Vector2(0.052, 0.045), Vector2(0.045, 0.08), Vector2(0.026, 0.11), Vector2(0.032, 0.135), Vector2(0.027, 0.135), Vector2(0, 0.10)], Vector3(0.10, 0.955, 0.06), "#b9b6ab r0.3 m0.8")
	tube([Vector3(0.127, 1.075, 0.06), Vector3(0.165, 1.06, 0.06), Vector3(0.155, 1.0, 0.06)], 0.005, "#b9b6ab r0.3 m0.8")
	_water = cylinder(0.115, 0.003, Vector3(0, 0.90, 0.20), "#6f8794 r0.05 m0.3")
	_water.hide()
	handle("Rinse your hands", Vector3(0.44, 0.5, 0.34), Vector3(0, 1.08, 0.2), func(_player: Player) -> void: _pour())


func _pour() -> void:
	if _water.visible:
		return
	_times += 1
	sound("cathedral_choir_water", Vector3(0, 0.95, 0.2), -4.0)
	Captions.say(self, ["Cold enough to be from the island.", "It runs away into the wall and does not come out anywhere on 75. People have looked.", "Clean."][mini(_times - 1, 2)])
	_water.show()
	_water.position.y = 0.905
	var tween := create_tween()
	tween.tween_interval(1.2)
	tween.tween_property(_water, ^"position:y", 0.865, 1.6)
	tween.tween_callback(_water.hide)
