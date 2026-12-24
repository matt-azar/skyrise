extends Prop
## An elevator the children made from a cardboard box. The buttons are drawn on.

const LEVELS: Array[int] = [1, 12, 30, 45, 46, 100]

var _ride := 0
var _dial: Node3D
var _busy := false


func _ready() -> void:
	words("ELEVATER", 0.13, Vector3(-0.02, 1.61, 0.366), Color("c9502a"), "hand").rotation.z = 0.04
	words("NO GROWNUPS\n(cooper is ok)", 0.055, Vector3(0.46, 0.55, 0.366), Color("28365e"), "hand").rotation.z = -0.08
	for i: int in LEVELS.size():
		var at := Vector3(0.425 + 0.075 * (i % 2), 1.0 + 0.1 * floori(i / 2.0), 0.368)
		AtticKit.ring(self, 0.028, 0.0025, at, "#c9502a r1")
		words(str(LEVELS[i]), 0.03, at, Color("28365e"), "hand")
	_dial = pivot(Vector3(0, 1.45, 0.372))
	AtticKit.cut(_dial, [Vector2(-0.012, 0), Vector2(0.012, 0), Vector2(0, 0.075)], 0.004, Vector3.ZERO, "#c9502a r1")
	_dial.rotation.z = 1.2
	var buttons := handle("Press a button", Vector3(0.2, 0.34, 0.06), Vector3(0.46, 1.1, 0.39), func(_by: Player) -> void: ride())
	buttons.name = "Buttons"


func ride() -> void:
	if _busy:
		return
	_busy = true
	_ride += 1
	sound("button", Vector3(0.46, 1.1, 0.4), -6.0, 0.8)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_dial, "rotation:z", 1.2 - 2.4 * (_ride % LEVELS.size()) / (LEVELS.size() - 1.0), 1.6)
	await tween.finished
	_busy = false
	if not is_inside_tree():
		return
	sound("elevator_ding", Vector3(0, 1.4, 0.3), -10.0, 1.4)
	Captions.say(self, "Ding. Level %d." % LEVELS[_ride % LEVELS.size()] + (" You're already here." if LEVELS[_ride % LEVELS.size()] == 45 else ""), 2.5)
