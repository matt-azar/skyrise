class_name DinerSignsSwitches
extends Prop
## The box behind the sign tower, with a switch for each circuit of neon. It tells the
## diner's news `neon`: {"on": anything is lit, "tower", "roof", "eaves"}.

const CIRCUITS: Array[String] = ["tower", "roof", "eaves"]
const NAMES: Array[String] = ["TOWER", "ROOF", "EAVES"]

var lit: Array = [true, true, true]
var is_open := false

var _door: Node3D
var _door_handle: Interactable
var _levers: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.box(Vector3(0.44, 0.52, 0.02), Vector3(0, 0, 0.01), "#59605f r0.5 m0.4")
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(0.016, 0.52, 0.12), Vector3(side * 0.212, 0, 0.06), "#59605f r0.5 m0.4")
		made.box(Vector3(0.44, 0.016, 0.12), Vector3(0, side * 0.252, 0.06), "#59605f r0.5 m0.4")
	made.cylinder(0.018, 1.5, Vector3(0.12, 1.0, 0.04), "#8e9296 r0.4 m0.7")
	for i: int in 3:
		var x := (i - 1) * 0.125
		made.rounded(Vector3(0.09, 0.2, 0.03), 0.008, Vector3(x, 0.03, 0.035), "#17191d r0.4")
		made.box(Vector3(0.09, 0.034, 0.002), Vector3(x, -0.115, 0.022), "#f1e7d0 r0.6")
		made.text(NAMES[i], 0.026, Vector3(x, -0.115, 0.024), "#17191d r0.6", "bold")
	made.text("NEON 15,000 VOLTS", 0.034, Vector3(0, 0.19, 0.022), "#f3cf6b r0.5", "bold")
	made.text("Lights attract customers", 0.03, Vector3(0, -0.19, 0.022), "#f1e7d0 r0.5", "hand")
	part(made.build(), Vector3.ZERO)
	for i: int in 3:
		var lever := pivot(Vector3((i - 1) * 0.125, 0.03, 0.045))
		box(Vector3(0.024, 0.024, 0.07), Vector3(0, 0, 0.03), "#c3c8cb r0.28 m0.9", lever)
		ball(0.016, Vector3(0, 0, 0.068), "#c4202b r0.3", lever)
		_levers.append(lever)
		var handle_ := handle("", Vector3(0.1, 0.24, 0.1), Vector3((i - 1) * 0.125, 0.03, 0.07), func(_player: Player) -> void: throw(i))
		_handles.append(handle_)
	_door = pivot(Vector3(-0.215, 0, 0.124))
	rounded(Vector3(0.43, 0.52, 0.014), 0.005, Vector3(0.215, 0, 0), "#3fb5ac r0.4", _door)
	rounded(Vector3(0.03, 0.07, 0.02), 0.006, Vector3(0.4, 0, 0.012), "#c3c8cb r0.28 m0.9", _door)
	words("SIGNS", 0.07, Vector3(0.215, 0.09, 0.009), Color("f1e7d0"), "bold", _door)
	_door_handle = handle("", Vector3(0.43, 0.52, 0.04), Vector3(0.215, 0, 0), func(_player: Player) -> void: _swing(not is_open), _door)
	_swing(false, true)
	_show()
	FloorManager.when_complete(func() -> void:
		if Diner.of(self) != null:
			Diner.of(self).news.connect(_on_news))


## All the neon is out while the stars are out, and then goes back to how the switches stand.
func _on_news(what: StringName, about: Dictionary) -> void:
	if what == &"dark":
		for i: int in 3:
			get_tree().call_group(DinerSignsNeon.GROUP, &"switch", CIRCUITS[i], lit[i] and not about.on)


func throw(which: int) -> void:
	lit[which] = not lit[which]
	sound("breaker", Vector3(0, 0, 0.1), -8.0, 1.1)
	_show()
	get_tree().call_group(DinerSignsNeon.GROUP, &"switch", CIRCUITS[which], lit[which])
	if lit[which]:
		sound("bowling_bar_flicker", Vector3(0, 0.6, 0.1), -14.0)
	_tell()


func _tell() -> void:
	var diner := Diner.of(self)
	if diner != null:
		diner.tell(&"neon", {"on": true in lit, "tower": lit[0], "roof": lit[1], "eaves": lit[2]})


func _show() -> void:
	for i: int in 3:
		_levers[i].rotation.x = -0.6 if lit[i] else 0.6
		_handles[i].prompt = "Turn the %s neon %s" % [CIRCUITS[i], "off" if lit[i] else "on"]


func _swing(now: bool, at_once := false) -> void:
	is_open = now
	_door_handle.prompt = "Close the box" if now else "Open the sign box"
	for handle_: Interactable in _handles:
		handle_.enabled = now
		handle_.collision_layer = _door_handle.collision_layer if now else 0
	if at_once:
		_door.rotation.y = -2.0 if now else 0.0
		return
	sound("cupboard_open" if now else "cupboard_close", Vector3(0, 0, 0.1), -12.0, 1.3)
	create_tween().tween_property(_door, "rotation:y", -2.0 if now else 0.0, 0.35).set_trans(Tween.TRANS_SINE)


func capture() -> Dictionary:
	return {"lit": lit.duplicate(), "open": is_open}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("lit", lit)
	for i: int in 3:
		lit[i] = bool(kept[i])
	_swing(bool(state.get("open", false)), true)
	_show()
	FloorManager.when_complete(func() -> void:
		for i: int in 3:
			get_tree().call_group(DinerSignsNeon.GROUP, &"switch", CIRCUITS[i], lit[i], true)
		_tell())
