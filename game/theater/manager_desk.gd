extends Prop
## The manager's side of the partner desk: seven drawers, some of them empty.

const DEEP := 0.34

var _open: Dictionary[int, bool] = {}
var _drawers: Array[Node3D] = []


func _ready() -> void:
	remember()
	_drawer(Vector2(0, 0.675), Vector2(0.88, 0.09))
	for side: float in [-1.0, 1.0]:
		_drawer(Vector2(side * 0.69, 0.645), Vector2(0.41, 0.13))
		_drawer(Vector2(side * 0.69, 0.48), Vector2(0.41, 0.17))
		_drawer(Vector2(side * 0.69, 0.245), Vector2(0.41, 0.27))
	_fill()
	Blocks.light_from_probes(self)


## A tray with a front, sliding toward +z.
func _drawer(at: Vector2, size: Vector2) -> void:
	var i := _drawers.size()
	var face := 0.402 if i == 0 else 0.432
	var drawer := pivot(Vector3(at.x, at.y, face))
	rounded(Vector3(size.x, size.y, 0.022), 0.006, Vector3(0, 0, 0.011), "walnut", drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(size.x - 0.05, 0.003, 0.002), Vector3(0, side * (size.y / 2.0 - 0.018), 0.0225), "brass", drawer)
		box(Vector3(0.01, size.y * 0.7, DEEP), Vector3(side * (size.x / 2.0 - 0.02), -size.y * 0.1, -DEEP / 2.0), "wood", drawer)
	box(Vector3(size.x - 0.04, 0.008, DEEP), Vector3(0, -size.y * 0.42, -DEEP / 2.0), "wood", drawer)
	box(Vector3(size.x - 0.04, size.y * 0.7, 0.01), Vector3(0, -size.y * 0.1, -DEEP), "wood", drawer)
	var knobs: Array[float] = [0.0]
	if i == 0:
		knobs = [-0.25, 0.25]
	for x: float in knobs:
		lathe([Vector2(0.018, 0), Vector2(0.018, 0.004), Vector2(0.008, 0.008), Vector2(0.008, 0.016), Vector2(0.016, 0.024), Vector2(0.012, 0.032), Vector2(0, 0.034)],
				Vector3(x, 0, 0.022), "brass", drawer).rotation.x = PI / 2.0
	ManagerParts.merge(drawer)
	var pull := Interactable.new()
	pull.prompt = "Open the drawer"
	pull.position.z = 0.02
	drawer.add_child(pull)
	Blocks.add_shape(pull, "Shape", Vector3(size.x, size.y, 0.06), Vector3.ZERO)
	pull.used.connect(func(_by: Player) -> void:
		_open[i] = not _open.get(i, false)
		pull.prompt = "Close the drawer" if _open[i] else "Open the drawer"
		sound("foley_door", drawer.position, -20.0, 1.9 if _open[i] else 1.6)
		create_tween().tween_property(drawer, "position:z", face + (DEEP - 0.04 if _open[i] else 0.0), 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT))
	pull.set_meta(&"face", face)
	_drawers.append(drawer)


func _fill() -> void:
	var memo := Document.new()
	memo.name = "Memo"
	memo.text = "theater/office_memo"
	memo.position = Vector3(-0.12, -0.028, -0.15)
	memo.rotation.y = 0.14
	_drawers[0].add_child(memo)
	var pens := pivot(Vector3(0.18, -0.026, -0.16), _drawers[0])
	for i: int in 4:
		var color: String = ["#0c0b0c r0.25", "#5c1016 r0.3", "#26352c r0.3", "brass"][i]
		tube([Vector3(-0.06 + i * 0.026, 0, 0.06), Vector3(-0.045 + i * 0.021, 0, -0.07)], 0.0045, color, pens)
	ManagerParts.merge(pens)
	# A roll of tickets. They are all the same one.
	var roll := pivot(Vector3(0, -0.02, -0.17), _drawers[4])
	var body := cylinder(0.055, 0.062, Vector3(0, 0.006, 0), "#e2b98a r0.9", roll)
	body.rotation.z = PI / 2.0
	for x: float in [-0.0312, 0.0312]:
		cylinder(0.016, 0.001, Vector3(x, 0.006, 0), "#5c1016 r0.8", roll).rotation.z = PI / 2.0
	ManagerParts.merge(roll)
	var loose := TicketBooth.ticket_model()
	loose.position = Vector3(0, -0.029, 0.045)
	roll.add_child(loose)
	handle("Tear off a ticket", Vector3(0.12, 0.12, 0.2), Vector3(0, 0, 0.03), func(player: Player) -> void:
		sound("splice", Vector3(0.69, 0.6, 0.6), -10.0, 1.2)
		Hands.of(player).take(TicketBooth.ticket()), roll)
	var bottle := pivot(Vector3(0.06, -0.09, -0.15), _drawers[3])
	var glass := pivot(Vector3.ZERO, bottle)
	lathe([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.036, 0.006), Vector2(0.036, 0.1), Vector2(0.013, 0.13), Vector2(0.013, 0.16), Vector2(0, 0.16)], Vector3.ZERO, "#3a1a08 r0.1", glass)
	cylinder(0.015, 0.018, Vector3(0, 0.166, 0), "#0c0b0c r0.4", glass)
	cylinder(0.0364, 0.055, Vector3(0, 0.055, 0), "#d8c79c r0.9", glass)
	ManagerParts.merge(glass)
	glass.rotation = Vector3(PI / 2.0, 0.5, 0)
	glass.position.y = 0.036
	handle("Read the bottle", Vector3(0.14, 0.09, 0.2), Vector3(0, 0.04, 0.05), func(_by: Player) -> void:
		Captions.say(self, "Dr. Lull's Throat Syrup. For managers who must announce things."), bottle)


func capture() -> Array:
	return _drawers.map(func(drawer: Node3D) -> bool: return _open.get(_drawers.find(drawer), false))


func restore(state: Array) -> void:
	for i: int in mini(state.size(), _drawers.size()):
		_open[i] = state[i]
		for node: Node in _drawers[i].get_children():
			if node.has_meta(&"face"):
				_drawers[i].position.z = float(node.get_meta(&"face")) + (DEEP - 0.04 if _open[i] else 0.0)
				(node as Interactable).prompt = "Close the drawer" if _open[i] else "Open the drawer"
