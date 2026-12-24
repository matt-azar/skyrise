extends Prop
## An oak icebox: a block of ice above, and butter, cream and eggs below.

var open: Array[bool] = [false, false]

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _inside: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 2:
		var tall := 0.4 if i == 0 else 0.86
		var hinge := pivot(Vector3(-0.43, 1.0 if i == 0 else 0.11, 0.318))
		rounded(Vector3(0.86, tall, 0.04), 0.012, Vector3(0.43, tall / 2.0, 0), "rest_wood_loose", hinge)
		rounded(Vector3(0.7, tall - 0.14, 0.012), 0.005, Vector3(0.43, tall / 2.0, 0.022), "#a9c9bd r0.5", hinge)
		rounded(Vector3(0.03, 0.1, 0.03), 0.008, Vector3(0.8, tall / 2.0, 0.035), "#b8924a r0.3 m0.85", hinge)
		_doors.append(hinge)
		_handles.append(handle("", Vector3(0.86, tall, 0.09), Vector3(0.43, tall / 2.0, 0.01), func(_player: Player) -> void:
			open[i] = not open[i]
			sound("cupboard_open" if open[i] else "cupboard_close", hinge.position, -10.0, 0.8)
			_show(), hinge))
	_inside.append(handle("Touch the ice", Vector3(0.6, 0.32, 0.4), Vector3(0, 1.16, -0.02), func(_player: Player) -> void:
		sound("ice_drop", Vector3(0, 1.1, 0.1), -10.0)
		Captions.say(self, ["Cold enough to be interesting.", "It has not melted since the spring.", "There is a thumbprint in it already."].pick_random())))
	_inside.append(handle("Taste the cream", Vector3(0.4, 0.28, 0.3), Vector3(0.18, 0.66, -0.03), func(_player: Player) -> void:
		sound("penthouse_sip", Vector3(0.18, 0.7, 0.1), -10.0)
		Captions.say(self, ["Cream. A whole field of it.", "Bettine counts the spoons, not the cream."].pick_random())))
	_inside.append(handle("Count the eggs", Vector3(0.7, 0.2, 0.4), Vector3(0, 0.2, 0.02), func(_player: Player) -> void:
		Captions.say(self, "Nine. There will be nine tomorrow.")))
	Blocks.light_from_probes(self)
	_show(true)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	var was := state as Array
	for i: int in 2:
		open[i] = bool(was[i]) if i < was.size() else false
	_show(true)


func _show(at_once := false) -> void:
	for i: int in 2:
		_handles[i].prompt = "Close the icebox" if open[i] else ("Open the ice compartment" if i == 0 else "Open the icebox")
		var turn := -1.75 if open[i] else 0.0
		if at_once:
			_doors[i].rotation.y = turn
		else:
			create_tween().tween_property(_doors[i], "rotation:y", turn, 0.45).set_trans(Tween.TRANS_SINE)
	for i: int in 3:
		_inside[i].collision_layer = 2 if open[0 if i == 0 else 1] else 0
