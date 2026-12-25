extends Prop
## A bench with the keepers' boots under it. One of the black pair is missing.

const FOUND: Array[String] = [
	"Water runs out. It is salt water.",
	"There is a shell in the toe.",
	"There is only one boot here.",
	"These are dry.",
	"There is sand in them, and a small crab.",
]

## The color of each pair, and how it is turned. The third has lost one boot.
const PAIRS: Array[Array] = [["#3f7f50", 0.0], ["#e0b030", 0.0], ["#2c2f33", 6.0], ["#3f7f50", 0.0], ["#e0b030", -5.0]]

var _crab: Node3D
var _puddle: MeshInstance3D


func _ready() -> void:
	var places: Array[Transform3D] = []
	var colors: Array[Color] = []
	for i: int in PAIRS.size():
		for side: int in ([-1] if i == 2 else [-1, 1]):
			var turn := deg_to_rad(float(PAIRS[i][1]) + 3.0 * side + 2.0 * sin(i * 5.0 + side))
			places.append(Transform3D(Basis(Vector3.UP, turn), Vector3(-0.56 + i * 0.28 + side * 0.056, 0.126, -0.05)))
			colors.append(Color(String(PAIRS[i][0])))
	add_child(Sculpted.crowd("hung_coats", "boot", places, colors))
	for i: int in FOUND.size():
		var look := handle("Tip out the boots", Vector3(0.24, 0.32, 0.34), Vector3(-0.56 + i * 0.28, 0.27, 0.04), func(_player: Player) -> void: tip(i))
		look.name = "Boots%d" % (i + 1)
	_puddle = lathe([Vector2(0.15, 0.0003), Vector2(0.14, 0.002), Vector2(0, 0.002)], Vector3(-0.56, 0.001, 0.36), "#0c1a1c r0.02 a0.5")
	_puddle.hide()
	_crab = pivot(Vector3(0.56, 0, 0.3))
	var shell := "#b5563a r0.4"
	var parts: Array[Array] = [[Shapes.sphere(Vector3(0.036, 0.014, 0.026), Blocks.material(shell), 12), Vector3(0, 0.011, 0)]]
	for side: float in [-1.0, 1.0]:
		for i: int in 3:
			var z := (i - 1) * 0.008
			parts.append([KeepersKit.tube([Vector3(side * 0.014, 0.011, z), Vector3(side * 0.027, 0.016, z * 1.6), Vector3(side * 0.034, 0.001, z * 2.0)], 0.0017, shell, 5), Vector3.ZERO])
		parts.append([Shapes.sphere(Vector3(0.012, 0.007, 0.016), Blocks.material(shell), 8), Vector3(side * 0.019, 0.011, 0.018)])
		parts.append([Shapes.sphere(Vector3.ONE * 0.0045, Blocks.material("#0c0c0c r0.1"), 6), Vector3(side * 0.006, 0.02, 0.011)])
	part(KeepersKit.join(parts), Vector3.ZERO, _crab)
	_crab.hide()


func tip(which: int) -> void:
	Captions.say(self, FOUND[which])
	var at := Vector3(-0.56 + which * 0.28, 0.2, 0.2)
	sound("splat" if which == 0 else "click", at, -12.0, 0.8)
	if which == 0:
		_puddle.show()
		_puddle.scale = Vector3(0.1, 1, 0.1)
		create_tween().tween_property(_puddle, "scale", Vector3.ONE, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	elif which == FOUND.size() - 1 and not _crab.visible:
		# It walks out sideways, stops, and goes back.
		_crab.show()
		_crab.position = Vector3(0.56, 0, 0.2)
		var walk := create_tween()
		walk.tween_property(_crab, "position", Vector3(0.68, 0, 0.34), 1.2)
		walk.tween_property(_crab, "rotation:y", 0.7, 0.3)
		walk.tween_interval(1.4)
		walk.tween_property(_crab, "position", Vector3(0.44, 0, 0.36), 1.6)
		walk.tween_interval(0.8)
		walk.tween_property(_crab, "position", Vector3(0.5, 0, 0.1), 1.2)
		walk.tween_callback(_crab.hide)
