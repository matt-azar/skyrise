extends Prop
## The Palm Court's sideboard. Its four drawers slide open.

const DRAWER := Vector3(0.52, 0.17, 0.32)

var _open: Array[bool] = [false, false, false, false]
var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 4:
		var drawer := pivot(Vector3(-0.87 + i * 0.58, 0.735, 0.252))
		_drawers.append(drawer)
		rounded(Vector3(DRAWER.x, DRAWER.y, 0.018), 0.005, Vector3(0, 0, 0.006), "hotel_walnut", drawer)
		box(Vector3(DRAWER.x - 0.05, 0.006, 0.02), Vector3(0, 0.06, 0.008), "hotel_gold", drawer)
		lathe([Vector2(0, 0), Vector2(0.008, 0), Vector2(0.008, 0.012), Vector2(0.018, 0.02), Vector2(0.012, 0.03), Vector2(0, 0.032)], Vector3(0, 0, 0.014), "hotel_brass", drawer).rotation.x = PI / 2.0
		var inside := pivot(Vector3(0, 0, -DRAWER.z / 2.0), drawer)
		box(Vector3(DRAWER.x - 0.04, 0.008, DRAWER.z), Vector3(0, -0.07, 0), "hotel_velvet_green", inside)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.012, 0.11, DRAWER.z), Vector3(side * (DRAWER.x / 2.0 - 0.02), -0.025, 0), "hotel_walnut", inside)
		_fill(i, inside)
		_handles.append(handle("Open the drawer", Vector3(DRAWER.x, DRAWER.y, 0.06), Vector3(0, 0, 0.03), _slide.bind(i), drawer))
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	var saved: Array = state
	for i: int in mini(saved.size(), 4):
		_set_open(i, bool(saved[i]))
		_drawers[i].position.z = 0.252 + (0.26 if _open[i] else 0.0)


func _set_open(i: int, now: bool) -> void:
	_open[i] = now
	_handles[i].prompt = "Close the drawer" if now else "Open the drawer"


func _slide(_player: Player, i: int) -> void:
	_set_open(i, not _open[i])
	sound("door_open" if _open[i] else "door_close", _drawers[i].position, -18.0, 1.6)
	if i == 0:
		sound("hotel_silver", _drawers[i].position, -22.0, 1.4)
	create_tween().tween_property(_drawers[i], "position:z", 0.252 + (0.26 if _open[i] else 0.0), 0.4).set_trans(Tween.TRANS_SINE)
	if _open[i]:
		Captions.say(self, ["Forks. An odd number of them.", "Napkins, all still warm from the iron.", "Dinner candles. None has been lit.", "Place cards, written in advance. They are all for table four."][i])


func _fill(i: int, inside: Node3D) -> void:
	match i:
		0:
			for j: int in 9:
				var x := -0.2 + j * 0.05
				box(Vector3(0.007, 0.004, 0.16), Vector3(x, -0.062, 0.02), "chrome", inside)
				box(Vector3(0.022, 0.004, 0.05), Vector3(x, -0.06, -0.08), "chrome", inside)
		1:
			for j: int in 3:
				for k: int in 4:
					rounded(Vector3(0.14, 0.016, 0.2), 0.006, Vector3(-0.155 + j * 0.155, -0.057 + k * 0.017, 0.0), "hotel_linen", inside)
		2:
			for j: int in 11:
				cylinder(0.011, 0.24, Vector3(-0.2 + j * 0.04, -0.053 + (j % 2) * 0.004, 0), "#f3ead2 r0.55", inside).rotation.x = PI / 2.0
		3:
			for j: int in 16:
				var card := box(Vector3(0.1, 0.06, 0.0015), Vector3(-0.12 if j % 2 == 0 else 0.1, -0.03, -0.12 + j * 0.016), "#f2ead6 r0.9", inside)
				card.rotation.x = -0.35
				if j > 13:
					words("Table 4", 0.018, Vector3(0, 0.008, 0.001), Color("25304a"), "script", card)
