extends Prop
## Two heavy switches by the door for the big lamps. Facing +Z from the wall.


func _ready() -> void:
	for bank: int in 2:
		var x := -0.055 + bank * 0.11
		var toggle := pivot(Vector3(x, 1.24, 0.03))
		box(Vector3(0.022, 0.05, 0.03), Vector3(0, 0, 0.012), "#1d1f24 r0.4", toggle)
		words(["NORTH", "SOUTH"][bank], 0.015, Vector3(x, 1.315, 0.0265), Color("1c2b4a"), "bold")
		var use := handle("", Vector3(0.1, 0.2, 0.08), Vector3(x, 1.24, 0.04), Callable(self, &"_flip").bind(bank, toggle))
		use.name = ["North", "South"][bank]
	words("BIG LAMPS\nThey take a minute to warm up.", 0.013, Vector3(0, 1.155, 0.0265), Color("1c2b4a"), "bold")
	FloorManager.when_complete(_show)


func _lamps() -> GymCourtLamps:
	return get_tree().get_first_node_in_group(&"gym_court_lamps") as GymCourtLamps


func _flip(_player: Player, bank: int, _toggle: Node3D) -> void:
	var lamps := _lamps()
	if lamps == null:
		return
	lamps.switch(bank)
	sound("switch", Vector3(0, 1.24, 0.03), 0.0, 0.8)
	_show()


func _show() -> void:
	var lamps := _lamps()
	if lamps == null:
		return
	var toggles := get_children().filter(func(node: Node) -> bool: return node.get_class() == "Node3D")
	for bank: int in 2:
		(toggles[bank] as Node3D).rotation.x = -0.5 if lamps.lit[bank] else 0.5
		(get_node(["North", "South"][bank]) as Interactable).prompt = "%s lamps %s" % [["North", "South"][bank], "off" if lamps.lit[bank] else "on"]
