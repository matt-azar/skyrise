class_name DinerYardShelf
extends Prop
## Store-room cartons that open, and say what is in them.

## One for each carton: "x,y,z,width,height|label|what is in it".
@export var cartons: PackedStringArray = []

var _open: Array[bool] = []
var _lids: Array[Node3D] = []
var _depth := 0.32


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	for i: int in cartons.size():
		var parts := cartons[i].split("|")
		var spot := parts[0].split_floats(",")
		var at := Vector3(spot[0], spot[1], spot[2])
		var size := Vector3(spot[3], spot[4], _depth)
		const CARD := "#b28d5c r0.9"
		for side: float in [-1.0, 1.0]:
			made.box(Vector3(0.006, size.y, size.z), at + Vector3(side * (size.x / 2.0 - 0.003), size.y / 2.0, 0), CARD)
			made.box(Vector3(size.x, size.y, 0.006), at + Vector3(0, size.y / 2.0, side * (size.z / 2.0 - 0.003)), CARD)
		made.box(Vector3(size.x - 0.01, 0.01, size.z - 0.01), at + Vector3(0, size.y * 0.7, 0), ["#e8e0cc r0.9", "#c9b58c r0.9", "#d8d4c8 r0.7", "#a8b8b4 r0.8"][i % 4])
		made.box(Vector3(size.x * 0.62, size.y * 0.42, 0.001), at + Vector3(0, size.y * 0.46, size.z / 2.0 + 0.0006), "#ece2c8 r0.9")
		var label := words(parts[1], minf(0.03, size.x * 0.9 / maxf(parts[1].length(), 6.0)), at + Vector3(0, size.y * 0.46, size.z / 2.0 + 0.002), Color("3a2a1c"), "typed")
		label.visibility_range_end = 6.0
		var flaps := pivot(at + Vector3(0, size.y, 0))
		for side: float in [-1.0, 1.0]:
			var hinge := pivot(Vector3(0, 0, side * (size.z / 2.0 - 0.002)), flaps)
			box(Vector3(size.x - 0.004, 0.004, size.z / 2.0 - 0.003), Vector3(0, 0, -side * size.z / 4.0), CARD, hinge)
		_lids.append(flaps)
		_open.append(false)
		handle("Open the carton", size, at + Vector3(0, size.y / 2.0, 0), func(_by: Player) -> void:
			lift(i, not _open[i])
			if _open[i]:
				Captions.say(self, parts[2])).name = "Carton%d" % (i + 1)
	part(made.build(), Vector3.ZERO)
	Blocks.light_from_probes(self)


func lift(i: int, up: bool, at_once := false) -> void:
	_open[i] = up
	(get_node("Carton%d" % (i + 1)) as Interactable).prompt = "Close the carton" if up else "Open the carton"
	if not at_once:
		sound("page", _lids[i].position, -8.0, 0.6)
	for side: int in 2:
		var hinge := _lids[i].get_child(side) as Node3D
		var to := (1.0 if side == 0 else -1.0) * (-1.9 if up else 0.0)
		if at_once:
			hinge.rotation.x = to
		else:
			create_tween().tween_property(hinge, ^"rotation:x", to, 0.3).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return _open


func restore(state: Variant) -> void:
	for i: int in mini((state as Array).size(), _open.size()):
		lift(i, bool(state[i]), true)
