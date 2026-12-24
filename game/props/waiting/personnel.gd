extends Prop
## Who is in. Everybody is in. A window whose name is moved to OUT stops answering.

const ROW := 0.098

var _pegs: Array[Node3D] = []
var _names: Array = []


func _ready() -> void:
	words("ON DUTY", 0.05, Vector3(-0.42, 1.015, 0.035), Color("efe7d0"), "sign")
	words("IN", 0.036, Vector3(0.33, 1.015, 0.035), Color("d9b98a"), "sign")
	words("OUT", 0.036, Vector3(0.55, 1.015, 0.035), Color("d9b98a"), "sign")
	_names = (WaitingKit.data().clerks as Array).duplicate()
	_names.append({"window": 9, "name": "VISITOR", "job": ""})
	var plates: Array = []
	for i: int in _names.size():
		var y := 0.93 - i * ROW
		plates.append([Blocks.box_mesh(Vector3(0.82, 0.07, 0.006), "#e0d6ba r0.6"), WaitingKit.at(-0.23, y, 0.036)])
		plates.append([Blocks.box_mesh(Vector3(0.36, 0.012, 0.004), "#0f0d0b r0.9"), WaitingKit.at(0.44, y, 0.0345)])
		var label := words("%s%s" % [_names[i].name, "" if String(_names[i].job).is_empty() else "    " + _names[i].job] if not String(_names[i].name).is_empty() else "                    Typing", 0.034, Vector3(-0.61, y, 0.0395), WaitingKit.INK, "sign")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var peg := pivot(Vector3(0.33, y, 0.04))
		cylinder(0.021, 0.014, Vector3.ZERO, "#c9743a r0.4", peg).rotation.x = PI / 2.0
		_pegs.append(peg)
		handle("Slide the peg", Vector3(0.42, ROW * 0.94, 0.06), Vector3(0.44, y, 0.05), _slide.bind(i))
	part(WaitingKit.join(plates), Vector3.ZERO)
	FloorManager.when_complete(_place)


func _out() -> Array:
	var bureau := WaitingBureau.of(self)
	return bureau.memory.get_or_add("out", []) if bureau != null else []


func _is_out(window: int) -> bool:
	return _out().any(func(one: Variant) -> bool: return int(one) == window)


func _place() -> void:
	for i: int in _pegs.size():
		_pegs[i].position.x = 0.55 if _is_out(int(_names[i].window)) else 0.33


func _slide(_player: Player, i: int) -> void:
	var window := int(_names[i].window)
	var out := _out()
	if _is_out(window):
		for one: Variant in out.duplicate():
			if int(one) == window:
				out.erase(one)
	else:
		out.append(window)
	sound("waiting_bead", _pegs[i].position, -10.0, 0.8)
	create_tween().tween_property(_pegs[i], "position:x", 0.55 if _is_out(window) else 0.33, 0.22).set_trans(Tween.TRANS_SINE)
	if window == 9:
		Captions.say(self, "(You're still here.)" if _is_out(9) else "(Welcome back.)")
	elif window == 7 and _is_out(7):
		Captions.say(self, "(The typing goes on.)")
