extends Prop
## The card catalog. Each drawer slides out with its first card standing up to be
## read. Opening one closes the one before.

const DRAWERS: Array[Array] = [["A-B", "a"], ["C-D", "c"], ["E-F", "e"], ["G-H", "g"], ["I", "i"], ["J-K", "j"], ["L", "l"],
		["M", "m"], ["N-P", "n"], ["Q-R", "q"], ["S-T", "s"], ["U-Z", "v"]]
const ACROSS := 4
const FRONT := Vector3(0.246, 0.156, 0.02)
const OUT := 0.3
const WALNUT := "#6b4227 r0.45"

var open := -1

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in DRAWERS.size():
		_drawers.append(_drawer(i))
		_show(i)


func _drawer(i: int) -> Node3D:
	var made := pivot(Vector3((i % ACROSS - 1.5) * 0.258, 1.115 - (i / ACROSS) * 0.168, 0.232))
	made.name = "Drawer%d" % i
	rounded(FRONT, 0.005, Vector3.ZERO, WALNUT, made)
	rounded(Vector3(0.11, 0.045, 0.004), 0.001, Vector3(0, 0.032, 0.011), "#b08d57 r0.35 m0.9", made)
	box(Vector3(0.096, 0.032, 0.002), Vector3(0, 0.032, 0.0128), "#f1e8d2 r0.8", made)
	words(DRAWERS[i][0], 0.023, Vector3(0, 0.032, 0.0145), Color("2a2521"), "typed", made)
	lathe([Vector2(0, 0), Vector2(0.007, 0), Vector2(0.006, 0.012), Vector2(0.014, 0.02), Vector2(0.011, 0.028), Vector2(0, 0.03)],
			Vector3(0, -0.035, 0.01), "#b08d57 r0.3 m0.9", made).rotation.x = PI / 2.0
	var pull := handle("", Vector3(0.246, 0.156, 0.04), Vector3(0, 0, 0.02), func(_player: Player) -> void: slide(-1 if open == i else i), made)
	pull.name = "Pull"
	_handles.append(pull)
	return made


## Opens a drawer and closes the others. -1 closes them all.
func slide(which: int) -> void:
	var before := open
	open = which
	for i: int in [before, which]:
		if i < 0:
			continue
		if i == which:
			_fill(i)
		_show(i)
		sound("radio_lib_drawer", _drawers[i].position, -7.0, 1.0 if i == which else 0.88)
		var move := create_tween().set_trans(Tween.TRANS_SINE)
		move.tween_property(_drawers[i], "position:z", 0.232 + (OUT if i == which else 0.0), 0.4)
	fact("radio.catalog")


func _show(i: int) -> void:
	_handles[i].prompt = ("Close %s" if open == i else "Open %s") % DRAWERS[i][0]
	var card := _drawers[i].get_node_or_null(^"Card") as Document
	if card != null:
		card.enabled = open == i


## The tray and its cards, made the first time the drawer opens.
func _fill(i: int) -> void:
	var drawer := _drawers[i]
	if drawer.has_node(^"Card"):
		return
	box(Vector3(0.226, 0.008, 0.36), Vector3(0, -0.068, -0.19), "#a87c4f r0.7", drawer)
	for x: float in [-0.112, 0.112]:
		box(Vector3(0.008, 0.1, 0.36), Vector3(x, -0.02, -0.19), "#a87c4f r0.7", drawer)
	rounded(Vector3(0.17, 0.09, 0.2), 0.002, Vector3(0, -0.02, -0.26), "#e4d8bc r0.95", drawer)
	for tab: int in 5:
		box(Vector3(0.036, 0.02, 0.002), Vector3(-0.06 + tab * 0.03, 0.03, -0.34 + tab * 0.034), ["#d98a4a r0.9", "#e4d8bc r0.95", "#7fa09a r0.9"][tab % 3], drawer)
	var card := Document.new()
	card.name = "Card"
	card.text = "radio_library/drawer_" + String(DRAWERS[i][1])
	card.lying = false
	card.position = Vector3(0, 0.018, -0.135)
	card.rotation.x = -0.5
	drawer.add_child(card)
	Blocks.light_from_probes(drawer)
