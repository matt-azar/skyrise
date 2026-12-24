class_name DinerHopRack
extends Prop
## Clean steel trays, on edge in their slots. Somebody always washes a few more.

const MOST := 8

var trays := MOST

var _shown: Array[MeshInstance3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	add_to_group(&"diner_hop_racks")
	for i: int in MOST:
		var one := BowlingAssembly.new()
		one.rounded(Vector3(DinerTray.SIZE.x, 0.012, DinerTray.SIZE.y), 0.005, Vector3.ZERO, "#c3c8cb r0.28 m0.9")
		for side: float in [-1.0, 1.0]:
			one.box(Vector3(DinerTray.SIZE.x, 0.018, 0.006), Vector3(0, 0.012, side * 0.178), "#d6dadc r0.22 m0.9")
			one.box(Vector3(0.006, 0.018, DinerTray.SIZE.y), Vector3(side * 0.258, 0.012, 0), "#d6dadc r0.22 m0.9")
		var node := part(one.build(), Vector3(0, 0.6, 0.052 * (i - 3.5)))
		node.rotation.x = deg_to_rad(80)
		_shown.append(node)
	_handle = handle("Take a tray", Vector3(0.62, 0.44, 0.5), Vector3(0, 0.64, 0), _use)
	DinerHopNear.watch(self, 3.0, _describe)
	_show()


func _describe(player: Player) -> void:
	var tray := Hands.of(player).item as DinerTray
	DinerHopStand.enable(_handle, "Take a tray" if tray == null else "Put the tray back" if tray.dishes().is_empty() else "")


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item is DinerTray:
		hands.discard()
		trays = mini(trays + 1, MOST)
	elif trays > 0:
		hands.take(DinerTray.new({}))
		trays -= 1
		if trays < 2:
			Diner.when_unseen(self, Vector3(0, 0.6, 0), func() -> void:
				trays = MOST - 2
				_show())
	sound("diner_hop_tray_up", Vector3(0, 0.6, 0), -8.0)
	_describe(player)
	_show()


## From the wash-up tub.
func add_clean() -> void:
	trays = mini(trays + 1, MOST)
	_show()


func _show() -> void:
	for i: int in MOST:
		_shown[i].visible = i < trays


func capture() -> Variant:
	return trays


func restore(state: Variant) -> void:
	trays = int(state)
	if trays < 2:
		trays = MOST - 2
	_show()
