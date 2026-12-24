extends Prop
## The switches behind the shoe counter, and the microphone. Things on the floor
## listen by joining a group: "bowling_cosmic" gets set_cosmic(on),
## "bowling_mirror_ball" gets set_mirror_ball(on) and "bowling_sign" gets
## set_sign(on). Loudspeakers join "bowling_pa".

const SWITCHES: Array[Dictionary] = [
	{"name": "COSMIC\nBOWLING", "what": "cosmic bowling", "color": "#4fe0d8", "group": &"bowling_cosmic", "method": &"set_cosmic"},
	{"name": "MIRROR\nBALL", "what": "the mirror ball", "color": "#ffb469", "group": &"bowling_mirror_ball", "method": &"set_mirror_ball"},
	{"name": "SIGN", "what": "the sign", "color": "#ff7a3c", "group": &"bowling_sign", "method": &"set_sign"},
]
const SLOPE := 0.4636 # The face leans back this far.
const FACE := Vector3(0, 0.112, 0.021)

@export var sign_starts_on := true

var on: Array[bool] = [false, false, true]

var _rockers: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []
var _face: Node3D
var _station: PropStation
var _sayings: Array[String] = ["time_up", "shoes", "walt", "league", "glove", "tenth"]
var _on_air: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	on[2] = sign_starts_on
	_face = pivot(FACE)
	_face.rotation.x = SLOPE - PI / 2.0
	var plate := BowlingAssembly.new()
	plate.rounded(Vector3(0.6, 0.235, 0.006), 0.003, Vector3(0, 0, 0), "#c9c2b2 r0.35 m0.5")
	for i: int in SWITCHES.size():
		var x := _x(i)
		plate.rounded(Vector3(0.066, 0.092, 0.012), 0.004, Vector3(x, -0.03, 0.004), "#23211f r0.5")
		plate.cylinder(0.013, 0.008, Vector3(x, 0.092, 0.005), "chrome", Vector3(90, 0, 0))
		var lines := String(SWITCHES[i].name).split("\n")
		for j: int in lines.size():
			plate.text(lines[j], 0.017, Vector3(x, 0.066 - j * 0.017 - (0.008 if lines.size() == 1 else 0.0), 0.0036), "#23211f r0.6", "bold")
	plate.cylinder(0.034, 0.012, Vector3(0.21, 0.0, 0.006), "#23211f r0.5", Vector3(90, 0, 0))
	plate.text("PUBLIC ADDRESS", 0.015, Vector3(0.21, -0.09, 0.0036), "#23211f r0.6", "bold")
	plate.cylinder(0.013, 0.008, Vector3(0.21, 0.092, 0.005), "chrome", Vector3(90, 0, 0))
	for x: float in [-0.288, 0.288]:
		for y: float in [-0.106, 0.106]:
			plate.cylinder(0.0045, 0.003, Vector3(x, y, 0.004), "chrome", Vector3(90, 0, 0), 8)
	part(plate.build(), Vector3.ZERO, _face)
	for i: int in SWITCHES.size():
		var rocker := pivot(Vector3(_x(i), -0.03, 0.01), _face)
		var body := BowlingAssembly.new()
		body.rounded(Vector3(0.05, 0.076, 0.02), 0.006, Vector3.ZERO, String(SWITCHES[i].color) + " r0.35")
		body.rounded(Vector3(0.026, 0.004, 0.004), 0.0015, Vector3(0, 0.024, 0.01), "#efe2c6 r0.5")
		part(body.build(), Vector3.ZERO, rocker)
		_rockers.append(rocker)
		_lamps.append(ball(0.01, Vector3(_x(i), 0.092, 0.01), "#302820 r0.2", _face))
		_handles.append(handle("", Vector3(0.09, 0.2, 0.05), Vector3(_x(i), 0.0, 0.02), func(_player: Player) -> void: flip(i, not on[i]), _face))
	_on_air = ball(0.01, Vector3(0.21, 0.092, 0.01), "#401010 r0.2", _face)
	var mic := BowlingAssembly.new()
	mic.tube([Vector3(0.21, 0.118, 0.028), Vector3(0.212, 0.18, 0.04), Vector3(0.215, 0.24, 0.02), Vector3(0.215, 0.285, -0.035)], 0.006, "chrome")
	mic.ball(Vector3(0.044, 0.044, 0.05), Vector3(0.215, 0.297, -0.058), "#8d9296 r0.4 m0.8")
	mic.cylinder(0.0225, 0.007, Vector3(0.215, 0.294, -0.052), "#d4622a r0.4", Vector3(65, 0, 0))
	mic.cylinder(0.013, 0.03, Vector3(0.215, 0.288, -0.036), "#23211f r0.5", Vector3(65, 0, 0))
	part(mic.build(), Vector3.ZERO)
	_station = station("Make an announcement", "[Esc]  Let go of the key", Vector3(0.12, 0.34, 0.24), Vector3(0.21, 0.2, 0.0), Vector3(0.1, 0.42, 0.5), Vector3(0.08, 0.14, -0.2))
	_station.began.connect(_offer)
	_station.finished.connect(func() -> void:
		if is_inside_tree():
			Captions.offer(self, []))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var which := Captions.picked(event)
		if which >= 0 and which < _sayings.size() and not _busy:
			_announce(which))
	_show()
	FloorManager.when_complete(_tell)


func capture() -> Variant:
	return {"on": on, "sayings": _sayings}


func restore(state: Variant) -> void:
	on.assign(state.on)
	_sayings.assign(state.sayings)
	_show()
	FloorManager.when_complete(_tell)


func flip(which: int, now: bool) -> void:
	on[which] = now
	sound("bowling_switch", FACE + Vector3(_x(which), 0, 0), -4.0, 1.0 if now else 0.9)
	_show()
	get_tree().call_group(SWITCHES[which].group, SWITCHES[which].method, now)


func _tell() -> void:
	if is_inside_tree():
		for i: int in SWITCHES.size():
			get_tree().call_group(SWITCHES[i].group, SWITCHES[i].method, on[i])


func _show() -> void:
	for i: int in SWITCHES.size():
		_rockers[i].rotation.x = -0.16 if on[i] else 0.16
		_lamps[i].material_override = Blocks.material(String(SWITCHES[i].color) + " g2.5" if on[i] else "#302820 r0.2")
		_handles[i].prompt = "Turn %s %s" % ["off" if on[i] else "on", SWITCHES[i].what]


func _x(which: int) -> float:
	return -0.225 + which * 0.125


func _offer() -> void:
	Captions.offer(self, _sayings.map(func(id: String) -> String: return Voice.text_of("bowling/" + id).get_slice(". ", 0).trim_suffix(".") + "."))


func _announce(which: int) -> void:
	_busy = true
	var id := _sayings[which]
	_on_air.material_override = Blocks.material("#ff3020 g3")
	sound("bowling_switch", Vector3(0.21, 0.1, 0.05), -10.0, 1.3)
	if get_tree().get_nodes_in_group(&"bowling_pa").is_empty():
		var voice := get_node_or_null(^"Voice") as Voice
		(voice if voice != null else Voice.add_to(self, Vector3(0, 1.5, 0))).speak("bowling/" + id)
	else:
		sound("bowling_chime", Vector3(0, 1.5, 0), -12.0)
		await get_tree().create_timer(1.5, false).timeout
		get_tree().call_group(&"bowling_pa", &"announce", "bowling/" + id, global_position)
	await get_tree().create_timer(2.0 + Voice.text_of("bowling/" + id).length() * 0.075, false).timeout
	_on_air.material_override = null
	_busy = false
	# Said once, it seemed unkind.
	if id == "time_up":
		_sayings[which] = "take_time"
		if _station.in_use():
			_offer()
