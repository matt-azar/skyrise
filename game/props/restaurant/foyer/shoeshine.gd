extends Prop
## The shoe-shine throne. Sit, put your shoes on the bronze soles, and work through the
## three things in the box: wax, brush and cloth.

const BOX := Vector3(0.31, 0.395, 0.34)
const TOOLS: Array[Dictionary] = [
	{"id": "wax", "prompt": "Rub in the wax", "sound": "hotel_wipe", "line": "Black wax, from a tin with a peacock on it."},
	{"id": "brush", "prompt": "Brush your shoes", "sound": "bowling_brush", "line": "Quick, light strokes. The leather begins to wake up."},
	{"id": "cloth", "prompt": "Snap the cloth", "sound": "airport_cloth", "line": "You can see the ceiling in them. It can see you."},
]

## How far along the shine is, from 0 to 3.
var shine := 0

var _tools: Array[Node3D] = []


func _ready() -> void:
	remember()
	var paints: Array[String] = ["#14565c r0.3 m0.4", "rest_wood_loose", "#a03a30 r0.9"]
	for i: int in 3:
		var root := pivot(BOX + Vector3(-0.055 + i * 0.055, 0.0, 0.0))
		match i:
			0:
				cylinder(0.024, 0.016, Vector3(0, 0.012, 0), paints[0], root)
				cylinder(0.021, 0.004, Vector3(0, 0.021, 0), "#17130f r0.3", root)
			1:
				rounded(Vector3(0.036, 0.022, 0.12), 0.008, Vector3(0, 0.03, 0), paints[1], root)
				box(Vector3(0.03, 0.02, 0.11), Vector3(0, 0.012, 0), "#1a1512 r1", root)
			2:
				rounded(Vector3(0.045, 0.016, 0.12), 0.006, Vector3(0, 0.01, 0), paints[2], root)
				rounded(Vector3(0.044, 0.014, 0.1), 0.006, Vector3(0.002, 0.024, 0.004), paints[2], root).rotation.y = 0.12
		_tools.append(root)
	for i: int in 3:
		handle(TOOLS[i].prompt, Vector3(0.056, 0.09, 0.15), _tools[i].position + Vector3(0, 0.03, 0), func(_player: Player) -> void: _work(i))
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return shine


func restore(state: Variant) -> void:
	shine = int(state)


func _work(i: int) -> void:
	var home := BOX + Vector3(-0.055 + i * 0.055, 0.0, 0.0)
	var stroke := create_tween().set_trans(Tween.TRANS_SINE)
	for k: int in 6: # To and fro over the soles.
		stroke.tween_property(_tools[i], "position", Vector3(0.13 if k < 3 else -0.13, 0.56, 0.2 + 0.16 * (k % 2)), 0.16)
	stroke.tween_property(_tools[i], "position", home, 0.3)
	for k: int in 3:
		get_tree().create_timer(0.16 + k * 0.32, false).timeout.connect(func() -> void: sound(TOOLS[i].sound, Vector3(0, 0.5, 0.3), -9.0, randf_range(0.92, 1.1)))
	if shine >= 3 and i != 0:
		Captions.say(self, "They cannot get any shinier. It would be rude to the silver.")
	elif i == 0:
		shine = 1
		Captions.say(self, TOOLS[0].line)
	elif shine < i:
		Captions.say(self, "Wax first, then the brush, then the cloth. There is an order to these things.", 4.0)
	else:
		shine = maxi(shine, i + 1)
		Captions.say(self, TOOLS[i].line, 4.0)
