extends Prop
## The card index: six drawers, each with a card standing up to be read. Opening
## one closes the one before.

const DRAWERS: Array[Array] = [["CHAIRS", "chairs"], ["DOORS", "doors"], ["LIGHTS", "lights"], ["WEATHER", "weather"], ["DELIVERIES", "ivy"], ["OTHER", "other"]]
const FRONT := Vector3(0.385, 0.156, 0.02)
const SHUT := 0.232

var open := -1

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in DRAWERS.size():
		var made := pivot(Vector3((i % 2 - 0.5) * 0.4, 1.02 - (i / 2) * 0.168, SHUT))
		made.name = "Drawer%d" % i
		rounded(FRONT, 0.005, Vector3.ZERO, "office80_oak", made)
		box(Vector3(0.15, 0.036, 0.003), Vector3(0, 0.032, 0.011), "#f1e8d2 r0.8", made)
		words(DRAWERS[i][0], 0.024, Vector3(0, 0.032, 0.0135), Color("2a2521"), "typed", made)
		rounded(Vector3(0.09, 0.014, 0.022), 0.005, Vector3(0, -0.03, 0.02), "#b08d57 r0.3 m0.9", made)
		var pull := handle("", FRONT + Vector3(0, 0, 0.02), Vector3(0, 0, 0.02), func(_player: Player) -> void: slide(-1 if open == i else i), made)
		pull.name = "Pull"
		_handles.append(pull)
		_drawers.append(made)
		_show(i)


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
		sound("drawer_open" if i == which else "drawer_close", _drawers[i].position, -8.0)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawers[i], "position:z", SHUT + (0.3 if i == which else 0.0), 0.4)


func _show(i: int) -> void:
	_handles[i].prompt = ("Close %s" if open == i else "Open %s") % String(DRAWERS[i][0]).capitalize()
	var card := _drawers[i].get_node_or_null(^"Card") as Document
	if card != null:
		card.enabled = open == i


func _fill(i: int) -> void:
	var drawer := _drawers[i]
	if drawer.has_node(^"Card"):
		return
	box(Vector3(0.36, 0.008, 0.36), Vector3(0, -0.068, -0.19), "#a87c4f r0.7", drawer)
	for x: float in [-0.18, 0.18]:
		box(Vector3(0.008, 0.1, 0.36), Vector3(x, -0.02, -0.19), "#a87c4f r0.7", drawer)
	rounded(Vector3(0.3, 0.09, 0.2), 0.002, Vector3(0, -0.02, -0.26), "#e4d8bc r0.95", drawer)
	var card := Document.new()
	card.name = "Card"
	card.text = "security_tapes/card_" + String(DRAWERS[i][1])
	card.lying = false
	card.position = Vector3(0, 0.03, -0.135)
	card.rotation.x = -0.5
	drawer.add_child(card)
	Blocks.light_from_probes(drawer)
