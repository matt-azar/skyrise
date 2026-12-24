class_name LabFilesSafe
extends Prop
## The colonel's safe. The diary on his desk says how he remembers the numbers: the hour the
## watch stopped, how far across the Article is, and how many of the staff stayed.

const ANSWER: Array[int] = [4, 31, 7]
const NUMBERS := 60

var is_locked := true
var is_open := false
var entered: Array[int] = []
var pointing := 0

var _door: Node3D
var _dial: Node3D
var _wheel: Node3D
var _counts: Array[Label3D] = []
var _station: PropStation
var _handle: Interactable
var _porch_switch: Interactable
var _lever: Node3D
var _papers: Array[Document] = []
var _held := 0.0
var _last := 0


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	remember()
	_door = pivot(Vector3(-0.255, 0.0, 0.265))
	var drab := "#68675a r0.45 m0.35"
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.51, 0.76, 0.05), 0.008, Vector3(0.255, 0.45, 0.0), drab)
	art.rounded(Vector3(0.43, 0.68, 0.03), 0.006, Vector3(0.255, 0.45, -0.035), "#4d4c42 r0.5 m0.4")
	for y: float in [0.2, 0.7]:
		art.cylinder(0.017, 0.1, Vector3(-0.004, y, 0.012), "#a9adae r0.3 m0.85", Vector3.ZERO, 14)
	for y: float in [0.25, 0.45, 0.65]: # The bolts
		art.cylinder(0.016, 0.05, Vector3(0.485, y, -0.036), "#c3c7c8 r0.2 m0.9", Vector3(0, 0, 90), 14)
	art.lathe([Vector2(0.074, 0.0), Vector2(0.08, 0.0), Vector2(0.08, 0.006), Vector2(0.074, 0.006)], Vector3(0.3, 0.56, 0.025), "#b08d4a r0.3 m0.85", Vector3(90, 0, 0), 40)
	art.prism(PackedVector2Array([Vector2(-0.007, 0.014), Vector2(0.007, 0.014), Vector2(0, 0)]), 0.004, Vector3(0.3, 0.633, 0.03), "#b32a20 r0.5")
	art.rounded(Vector3(0.17, 0.042, 0.012), 0.003, Vector3(0.3, 0.705, 0.028), "#26231d r0.4")
	art.text("TULL & SONS SAFE CO.  NO RELATION", 0.0125, Vector3(0.255, 0.79, 0.0262), "#d9b766 r0.4", "typed")
	part(art.build(), Vector3.ZERO, _door)
	for i: int in 3:
		_counts.append(words("--", 0.026, Vector3(0.246 + i * 0.054, 0.705, 0.0352), Color("e9e2cb"), "typed", _door))
	_dial = pivot(Vector3(0.3, 0.56, 0.03), _door)
	var face := LabFilesArt.new()
	face.lathe([Vector2(0.0, 0.0), Vector2(0.072, 0.0), Vector2(0.07, 0.01), Vector2(0.03, 0.013), Vector2(0.028, 0.034), Vector2(0.024, 0.037), Vector2(0.0, 0.037)], Vector3.ZERO, "#17150f r0.35", Vector3(90, 0, 0), 40)
	for i: int in NUMBERS:
		var a := TAU * i / NUMBERS
		var long := 0.011 if i % 5 == 0 else 0.006
		face.box(Vector3(0.0012, long, 0.0006), Vector3(sin(a) * (0.068 - long / 2), cos(a) * (0.068 - long / 2), 0.0112), "#e9e2cb r0.5", Vector3(0, 0, -rad_to_deg(a)))
		if i % 10 == 0:
			face.text(str(i), 0.011, Vector3(sin(a) * 0.049, cos(a) * 0.049, 0.0128), "#e9e2cb r0.5", "sign", Vector3(0, 0, -rad_to_deg(a)))
	for i: int in 14:
		face.box(Vector3(0.003, 0.003, 0.02), Vector3(sin(TAU * i / 14) * 0.0275, cos(TAU * i / 14) * 0.0275, 0.024), "#3a372e r0.4", Vector3(0, 0, -360.0 * i / 14))
	part(face.build(), Vector3.ZERO, _dial)
	_wheel = pivot(Vector3(0.3, 0.36, 0.03), _door)
	var spokes := LabFilesArt.new()
	spokes.cylinder(0.02, 0.05, Vector3(0, 0, 0.02), "#a9adae r0.3 m0.85", Vector3(90, 0, 0), 18)
	for i: int in 3:
		var a := TAU * i / 3
		spokes.tube([Vector3(0, 0, 0.036), Vector3(sin(a) * 0.075, cos(a) * 0.075, 0.042)], 0.0065, "#a9adae r0.3 m0.85", 8)
		spokes.ball(Vector3.ONE * 0.024, Vector3(sin(a) * 0.078, cos(a) * 0.078, 0.042), "#17150f r0.35", Vector3.ZERO, 12)
	part(spokes.build(), Vector3.ZERO, _wheel)
	_inside()
	_station = station("Turn the dial", "[A] [D]  Turn      [E]  Set the number      [Esc]  Step away", Vector3(0.18, 0.24, 0.07), Vector3(0.045, 0.6, 0.31), Vector3(0.03, 0.68, 0.66), Vector3(0.03, 0.62, 0.29))
	_station.pressed.connect(_press)
	_station.finished.connect(func() -> void: set_process(false))
	_station.began.connect(func() -> void: set_process(true))
	_handle = handle("", Vector3(0.2, 0.18, 0.1), Vector3(0.3, 0.36, 0.05), _pull, _door)
	_handle.name = "Handle"
	Blocks.add_shape(self, "Guard", Vector3(0.52, 0.78, 0.05), Vector3(0, 0.45, 0.25))
	set_process(false)
	_show()
	Blocks.light_from_probes(self)


func _inside() -> void:
	var art := LabFilesArt.new()
	art.rounded(Vector3(0.2, 0.004, 0.27), 0.001, Vector3(-0.02, 0.103, 0.03), "#7a2a22 r0.7", Vector3(0, 6, 0))
	art.rounded(Vector3(0.09, 0.05, 0.06), 0.008, Vector3(0.18, 0.49, 0.05), "#4d2a1c r0.5") # A ring box, empty. It held the porch light's first bulb.
	part(art.build(), Vector3.ZERO)
	var plate := LabFilesArt.new() # The switch is on the inside of the door.
	plate.rounded(Vector3(0.12, 0.17, 0.02), 0.005, Vector3(0.24, 0.6, -0.058), "#e4dfcd r0.4")
	plate.text("PORCH", 0.026, Vector3(0.24, 0.66, -0.0685), "#26241f r0.6", "sign", Vector3(0, 180, 0))
	plate.text("ON", 0.016, Vector3(0.24, 0.633, -0.0685), "#26241f r0.6", "sign", Vector3(0, 180, 0))
	plate.text("OFF", 0.016, Vector3(0.24, 0.542, -0.0685), "#26241f r0.6", "sign", Vector3(0, 180, 0))
	part(plate.build(), Vector3.ZERO, _door)
	_lever = pivot(Vector3(0.24, 0.587, -0.068), _door)
	box(Vector3(0.016, 0.044, 0.018), Vector3(0, 0, -0.012), "#26241f r0.4", _lever)
	var memo := LabFilesKit.document("safe_memo", Vector3(-0.02, 0.107, 0.03), self, 0.1)
	memo.scale = Vector3.ONE * 0.9
	var card := LabFilesKit.document("porch_card", Vector3(0.09, 0.468, 0.09), self, -0.15)
	_papers = [memo, card]
	_porch_switch = handle("Turn the porch light off", Vector3(0.14, 0.19, 0.05), Vector3(0.24, 0.6, -0.07), func(_player: Player) -> void:
		var porch := LabFilesPorch.of(self)
		if porch != null:
			sound("lab_files_lamp", Vector3(-0.3, 0.6, 0.5), -4.0, 0.8)
			porch.turn(not porch.is_on)
			_show(), _door)
	_porch_switch.name = "Porch"


## Turns the dial, one number for each press, or on and on while the key is down.
func turn(by: int) -> void:
	if not is_locked:
		return
	pointing = posmod(pointing + by, NUMBERS)
	sound("lab_files_dial", _dial.position + Vector3(-0.25, 0, 0.3), -10.0, randf_range(0.97, 1.03))
	_show()


## Sets the number it points at. The third one tries the bolts.
func enter() -> void:
	if not is_locked:
		return
	entered.append(pointing)
	sound("lab_files_pip", Vector3(0, 0.6, 0.3), -10.0, 0.8)
	_show()
	if entered.size() < 3:
		return
	if entered == ANSWER:
		is_locked = false
		sound("lab_files_bolts", Vector3(0, 0.5, 0.3), -2.0)
		_station.leave()
		_show()
		Captions.say(self, "Four, thirty-one, seven. It opens.")
	else:
		sound("lab_files_stuck", Vector3(0, 0.5, 0.3), -5.0)
		await get_tree().create_timer(0.7, false).timeout
		entered.clear()
		_show()


func _press(event: InputEvent) -> void:
	if event.is_action_pressed(&"left"):
		_last = -1
		_held = 0.0
		turn(-1)
	elif event.is_action_pressed(&"right"):
		_last = 1
		_held = 0.0
		turn(1)
	elif event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire"):
		if entered.size() < 3:
			enter()


func _process(delta: float) -> void:
	var way := _station.stick().x
	if absf(way) < 0.5:
		_held = 0.0
		return
	_held += delta
	if _held > 0.4: # Then ten a second
		_held -= 0.09
		turn(1 if way > 0.0 else -1)


func _pull(_player: Player) -> void:
	if is_locked:
		sound("lab_files_stuck", Vector3(0, 0.4, 0.3), -6.0)
		create_tween().tween_property(_wheel, "rotation:z", 0.0, 0.3).from(-0.12)
		Captions.say(self, "Locked. Three numbers. He would have written down a way to remember them.")
		return
	is_open = not is_open
	sound("office80_safe_door" if is_open else "lab_files_bolts", Vector3(0, 0.4, 0.3), -6.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_wheel, "rotation:z", -TAU / 3 if is_open else 0.0, 0.4)
	tween.tween_property(_door, "rotation:y", deg_to_rad(-118.0) if is_open else 0.0, 0.9)
	tween.tween_callback(_show)


func _show() -> void:
	_dial.rotation.z = TAU * pointing / NUMBERS
	for i: int in 3:
		_counts[i].text = "%02d" % (entered[i] if is_locked else ANSWER[i]) if i < entered.size() or not is_locked else "--"
	LabFilesKit.allow(_station, is_locked)
	_handle.prompt = "Close the safe" if is_open else "Open the safe"
	(get_node(^"Guard") as CollisionShape3D).disabled = is_open
	for paper: Document in _papers:
		LabFilesKit.allow(paper, is_open)
		paper.visible = is_open
	LabFilesKit.allow(_porch_switch, is_open)
	if not is_inside_tree():
		return
	var porch := LabFilesPorch.of(self)
	var on := porch == null or porch.is_on
	_porch_switch.prompt = "Turn the porch light off" if on else "Turn the porch light on"
	_lever.rotation.x = -0.45 if on else 0.45


## Opens it at once, for tests and pictures.
func open_now() -> void:
	is_locked = false
	is_open = true
	_door.rotation.y = deg_to_rad(-118.0)
	_show()


func capture() -> Variant:
	return {"locked": is_locked, "open": is_open}


func restore(state: Variant) -> void:
	is_locked = bool(state.locked)
	is_open = bool(state.open)
	_door.rotation.y = deg_to_rad(-118.0) if is_open else 0.0
	_show()
	FloorManager.when_complete(_show)
