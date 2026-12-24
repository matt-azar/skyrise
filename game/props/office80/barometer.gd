extends Prop
## A brass barometer. Tap the glass and the needle makes up its mind.

const WORDS: Array[Array] = [["STORM", 2.0], ["RAIN", 1.2], ["CHANGE", 0.0], ["FAIR", -1.2], ["DRY", -2.0], ["STAY", -2.75]]

var _needle: Node3D
var _goal := 0.0
var _speed := 0.0
var _taps := 0


func _ready() -> void:
	cylinder(0.088, 0.003, Vector3(0, 0, 0.026), "#efe6cc r0.5").rotation.x = PI / 2.0
	for entry: Array in WORDS:
		var line := words(entry[0], 0.0125, Vector3(0, 0.062, 0.0285).rotated(Vector3.BACK, entry[1]), Color("a03020") if entry[0] == "STAY" else Office80Brandt.INK, "serif_bold")
		line.rotation.z = entry[1]
	var marks := pivot(Vector3(0, 0, 0.0278))
	for i: int in 45:
		var angle := lerpf(-2.9, 2.6, i / 44.0)
		box(Vector3(0.0012, 0.008 if i % 4 == 0 else 0.005, 0.0004), Vector3(0, 0.078, 0).rotated(Vector3.BACK, angle), "#2a2622 r0.6", marks).rotation.z = angle
	Office80Brandt.fuse(marks)
	words("FAIRHOLT", 0.009, Vector3(0, -0.032, 0.0285), Office80Brandt.INK, "serif")
	_needle = pivot(Vector3(0, 0, 0.0315))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.002, -0.028), Vector2(0.002, -0.028), Vector2(0.0012, 0.05), Vector2(0, 0.07), Vector2(-0.0012, 0.05)]), 0.001, Blocks.material("#15110e r0.4")), Vector3.ZERO, _needle)
	cylinder(0.006, 0.004, Vector3.ZERO, Office80Brandt.BRASS, _needle).rotation.x = PI / 2.0
	_needle.rotation.z = 0.12
	var pane := cylinder(0.09, 0.001, Vector3(0, 0, 0.037), "glass")
	pane.rotation.x = PI / 2.0
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	handle("Tap the glass", Vector3(0.24, 0.34, 0.06), Vector3(0, -0.02, 0.03), func(_player: Player) -> void: _tap())
	set_process(false)


func _tap() -> void:
	_taps += 1
	sound("office80_desk_glass_tap", Vector3(0, 0, 0.03), -5.0)
	var pick: Array = WORDS[5] if _taps % 5 == 0 else WORDS[[2, 3, 1, 2][_taps % 4]]
	_goal = float(pick[1]) + randf_range(-0.08, 0.08)
	_speed += randf_range(-7.0, 7.0)
	set_process(true)


func _process(delta: float) -> void:
	_speed += (110.0 * (_goal - _needle.rotation.z) - 5.0 * _speed) * delta
	_needle.rotation.z += _speed * delta
	if absf(_speed) < 0.01 and absf(_goal - _needle.rotation.z) < 0.003:
		set_process(false)
