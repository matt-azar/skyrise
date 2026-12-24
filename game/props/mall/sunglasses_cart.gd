extends Prop
## A cart of sunglasses. Each pair changes how the mall looks while worn.

const LAYER := "Sunglasses"
const PAIRS: Array[Array] = [
	["Rose tinted", "ff8fb0", 0.42, "Everything is going to be fine."],
	["Night drivers", "ffc030", 0.42, "The city looks like four in the afternoon."],
	["Deep ends", "2090c0", 0.5, "You feel as though you should hold your breath."],
	["The Executives", "101014", 0.72, "Nobody can tell where you are looking. Nobody is."],
	["Lime signals", "80e030", 0.36, "The plants look delighted."],
	["Clear, no lens", "ffffff", 0.0, "It looks exactly the same. You feel better, though."],
]

var _pairs: Array[Node3D] = []
var _worn := -1


func _ready() -> void:
	for i: int in PAIRS.size():
		var at := Vector3((i % 3 - 1) * 0.36, 1.12 + (i / 3) * 0.3, 0.27)
		var pair := pivot(at)
		var tint := String(PAIRS[i][1])
		for side: float in [-1.0, 1.0]:
			rounded(Vector3(0.062, 0.05, 0.012), 0.006, Vector3(side * 0.036, 0, 0), "#18181c r0.2", pair)
			rounded(Vector3(0.05, 0.038, 0.014), 0.006, Vector3(side * 0.036, 0, 0.001), "#%s r0.05 g0.3" % tint, pair)
			box(Vector3(0.006, 0.008, 0.12), Vector3(side * 0.069, 0.012, -0.06), "#18181c r0.2", pair)
		_pairs.append(pair)
		handle("Try on " + String(PAIRS[i][0]).to_lower(), Vector3(0.26, 0.2, 0.12), at, _wear.bind(i))
	handle("Take the sunglasses off", Vector3(0.3, 0.3, 0.1), Vector3(0, 1.78, 0.2), func(_player: Player) -> void: _take_off())


func _exit_tree() -> void:
	_take_off()


func _wear(player: Player, which: int) -> void:
	var again := which == _worn
	_take_off()
	if again:
		return
	_worn = which
	_pairs[which].hide()
	sound("click", _pairs[which].position, -14.0, 1.5)
	var layer := CanvasLayer.new()
	layer.name = LAYER
	layer.layer = -1 # Under the words on the screen.
	var glass := ColorRect.new()
	glass.set_anchors_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.color = Color.WHITE.lerp(Color(String(PAIRS[which][1])), PAIRS[which][2])
	var blend := CanvasItemMaterial.new()
	blend.blend_mode = CanvasItemMaterial.BLEND_MODE_MUL
	glass.material = blend
	layer.add_child(glass)
	player.add_child(layer)
	Captions.say(self, PAIRS[which][3])
	fact("mall.sunglasses")


func _take_off() -> void:
	if _worn >= 0 and is_instance_valid(_pairs[_worn]):
		_pairs[_worn].show()
	_worn = -1
	var tree := get_tree() if is_inside_tree() else null
	var player := tree.get_first_node_in_group(&"player") if tree != null else null
	var layer := player.get_node_or_null(LAYER) if player != null else null
	if layer != null:
		player.remove_child(layer)
		layer.queue_free()
