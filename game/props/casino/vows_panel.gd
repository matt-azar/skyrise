extends CasinoVowsProp
## The Apogee Suite's control panel: a button for everything a guest might want to work
## without getting up. Small lamps show what is on.

const BUTTONS: Array[Array] = [["CURTAINS", &"curtains", "#2fa39b r0.35"], ["LIGHTS", &"lights", "#ecdcb6 r0.35"], ["FIRE", &"fire", "#dd7a2c r0.35"], ["BED", &"bed", "#c8452f r0.35"],
	["MUSIC", &"music", "#2fa39b r0.35"], ["TELEVISION", &"tv", "#ecdcb6 r0.35"], ["BATH", &"bath", "#dd7a2c r0.35"], ["EVERYTHING", &"all", "#c8452f r0.35"]]
const OFF := "#33201a r0.4"

var _caps: Array[MeshInstance3D] = []
var _lamps: Array[MeshInstance3D] = []


func _ready() -> void:
	add_to_group(PANEL)
	var top := pivot(Vector3(0, 0.937, 0.01))
	top.rotation.x = 0.428
	rounded(Vector3(0.7, 0.012, 0.44), 0.005, Vector3(0, 0.004, 0), "#1b1512 r0.3", top)
	words("APOGEE CONTROL", 0.026, Vector3(0, 0.0125, -0.2), Color("ffd68a"), "sign", top).rotation.x = -PI / 2.0
	for i: int in BUTTONS.size():
		var at := Vector3(-0.255 + (i % 4) * 0.17, 0.02, -0.085 + (i / 4) * 0.175)
		_caps.append(rounded(Vector3(0.105, 0.026, 0.062), 0.011, at, BUTTONS[i][2], top))
		var label := words(BUTTONS[i][0], 0.017, at + Vector3(0, -0.0075, 0.05), Color("ffe9c0"), "sign", top)
		label.rotation.x = -PI / 2.0
		_lamps.append(ball(0.0075, at + Vector3(0, -0.006, -0.046), OFF, top))
		handle(String(BUTTONS[i][0]).capitalize(), Vector3(0.16, 0.06, 0.15), at + Vector3(0, 0.01, 0.005), func(_player: Player) -> void: press(i), top)
	FloorManager.when_complete(show_state)


func press(i: int) -> void:
	var cap := _caps[i]
	var tween := create_tween()
	tween.tween_property(cap, "position:y", 0.011, 0.06)
	tween.tween_property(cap, "position:y", 0.02, 0.12)
	sound("button", Vector3(0, 0.95, 0), -6.0, 0.9 + i * 0.03)
	fact("casino_vows_panel")
	var all: bool = BUTTONS[i][1] == &"all"
	var quiet := things().all(func(thing: CasinoVowsProp) -> bool: return thing.is_working() or thing.remote == &"bath")
	for thing: CasinoVowsProp in things():
		if all:
			if thing.remote != &"bath" and thing.is_working() == quiet: # Not the bath. It would run over.
				thing.work()
		elif thing.remote == BUTTONS[i][1]:
			thing.work()
	show_state()


func things() -> Array[CasinoVowsProp]:
	var found: Array[CasinoVowsProp] = []
	for node: Node in get_tree().get_nodes_in_group(REMOTE):
		found.append(node as CasinoVowsProp)
	return found


func show_state() -> void:
	var on := {}
	for thing: CasinoVowsProp in things():
		on[thing.remote] = thing.is_working()
	for i: int in BUTTONS.size():
		_lamps[i].material_override = Blocks.material("#ffb23a g3" if on.get(BUTTONS[i][1], false) else OFF)
