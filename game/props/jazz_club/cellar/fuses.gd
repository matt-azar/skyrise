class_name LullCellarFuses
extends Prop
## The fuse box. Three knife switches work the cellar's bulbs, and a fourth says DO NOT.

const GROUP := &"jazz_cellar_fuses"
const NAMES: Array[String] = ["STILL", "BARRELS", "WINE", "DO NOT"]
const CIRCUITS: Array[String] = ["still", "barrels", "wine", ""]
const DARED: Array[String] = ["Nothing happens, in a pointed way.", "Upstairs, the piano plays one note.", "A light goes off somewhere. Not here."]

var on: Array[bool] = [true, true, true, false]

var _blades: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _dared := 0


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	for i: int in NAMES.size():
		var at := Vector3(-0.27 + i * 0.18, 1.42, 0.075)
		var blade := pivot(at + Vector3(0, -0.06, 0))
		var weld := BowlingAssembly.new()
		for x: float in [-0.022, 0.022]:
			weld.box(Vector3(0.007, 0.13, 0.016), Vector3(x, 0.065, 0), "#c77a55 r0.25 m0.95")
		weld.box(Vector3(0.062, 0.014, 0.018), Vector3(0, 0.13, 0), "#1c1a1a r0.3")
		weld.lathe([Vector2(0, 0), Vector2(0.009, 0.004), Vector2(0.0125, 0.04), Vector2(0, 0.052)], Vector3(0, 0.133, 0), "#1c1a1a r0.25" if i < 3 else "#8a2f24 r0.3", Vector3.ZERO, 12)
		part(weld.build(), Vector3.ZERO, blade)
		_blades.append(blade)
		RomeStreet.paint(words(NAMES[i], 0.03, at + Vector3(0, -0.17, -0.012), Color("2a2520"), "typed"))
		_handles.append(handle("", Vector3(0.16, 0.34, 0.2), at + Vector3(0, 0.0, 0.05), func(_by: Player) -> void: throw(i)))
	for i: int in on.size():
		_set_blade(i, true)
	FloorManager.when_complete(_tell)


func throw(which: int) -> void:
	on[which] = not on[which]
	sound("jazz_cellar_switch", _blades[which].position, -4.0, randf_range(0.95, 1.05))
	_set_blade(which)
	if which == 3 and on[3]:
		Captions.say(self, DARED[_dared % DARED.size()])
		if _dared % DARED.size() == 1:
			var band := LullBand.of(self)
			if band != null:
				band.sound_note(&"piano", 60, 0.5)
		_dared += 1
	_tell()


func is_live(circuit: String) -> bool:
	var which := CIRCUITS.find(circuit)
	return which < 0 or on[which]


func _set_blade(which: int, instant := false) -> void:
	var turn := 0.0 if on[which] else 1.15
	_handles[which].prompt = ("Open" if on[which] else "Close") + " the switch: " + NAMES[which].to_lower()
	if instant:
		_blades[which].rotation.x = turn
	else:
		create_tween().tween_property(_blades[which], ^"rotation:x", turn, 0.12)


func _tell() -> void:
	if is_inside_tree():
		get_tree().call_group(LullCellarBulb.GROUP, &"follow", self)


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	for i: int in on.size():
		on[i] = bool((state as Array)[i])
		_set_blade(i, true)
	_tell()
