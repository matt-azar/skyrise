extends Prop
## The wall safe between the portraits. Its three numbers are the last years of
## the wardens who look at it, oldest first.

const NUMBERS: Array[int] = [24, 37, 69]
const MIDDLE := Vector3(0, 1.55, 0.0)
const SIZE := 0.5
const DEEP := 0.24
const RATE := 26.0 # Numbers a second, once the dial runs.
const KEY_FACT := "security.bird_key"

var unlocked := false
var door_open := false
var number := 0
var chosen: Array[int] = []

var _door: Node3D
var _door_handle: Interactable
var _dial: Node3D
var _wheel: Node3D
var _station: PropStation
var _key: Node3D
var _letter: Document
var _shown := 0.0
var _held := 0.0
var _run := 0.0


func _ready() -> void:
	remember()
	var steel := "#5f6b60 r0.45 m0.5"
	var half := SIZE / 2.0
	for side: float in [-1.0, 1.0]: # A steel case, set in the paneling.
		box(Vector3(0.035, SIZE, DEEP), MIDDLE + Vector3(side * (half - 0.0175), 0, DEEP / 2.0), steel)
		box(Vector3(SIZE, 0.035, DEEP), MIDDLE + Vector3(0, side * (half - 0.0175), DEEP / 2.0), steel)
		box(Vector3(0.05, SIZE + 0.14, DEEP * 0.6), MIDDLE + Vector3(side * (half + 0.03), 0, DEEP * 0.3), "pent_walnut")
		box(Vector3(SIZE, 0.05, DEEP * 0.6), MIDDLE + Vector3(0, side * (half + 0.03), DEEP * 0.3), "pent_walnut")
	box(Vector3(SIZE, SIZE, 0.02), MIDDLE + Vector3(0, 0, 0.03), "#1f3a30 r0.95")
	box(Vector3(SIZE - 0.07, 0.012, DEEP - 0.06), MIDDLE + Vector3(0, -0.02, DEEP / 2.0 + 0.01), steel)
	Blocks.add_shape(self, "Case", Vector3(SIZE, SIZE, 0.04), MIDDLE + Vector3(0, 0, 0.02))
	_make_door()
	_letter = Document.new()
	_letter.name = "Letter"
	_letter.text = "security_warden/ledger"
	_letter.lying = false
	_letter.scale = Vector3.ONE * 0.72
	_letter.rotation = Vector3(-0.2, 0.1, 0.05)
	_letter.position = MIDDLE + Vector3(-0.07, 0.093, 0.09)
	add_child(_letter)
	_key = pivot(MIDDLE + Vector3(0.05, -0.205, 0.13))
	make_key(_key)
	var take := handle("Take the brass key", Vector3(0.16, 0.12, 0.12), Vector3(0, 0.04, 0), _take_key, _key)
	take.name = "TakeKey"
	_station = station("Turn the dial", "[A] [D]  Turn     [Space]  Set the number", Vector3(SIZE, SIZE, 0.1), MIDDLE + Vector3(0, 0, DEEP + 0.03),
			MIDDLE + Vector3(0, 0.05, 0.78), MIDDLE + Vector3(0, 0.03, DEEP))
	_station.field_of_view = 45.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		chosen.clear()
		set_process(true)
		_say())
	set_process(false)
	_pose(true)


static func make_key(parent: Node3D) -> void:
	var brass := Blocks.material("hotel_brass")
	Blocks.add_mesh(parent, "Stem", Shapes.tube(PackedVector3Array([Vector3(0, 0.006, 0.05), Vector3(0, 0.006, -0.02)]), 0.005, brass), Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		var bow: PackedVector3Array = []
		for i: int in 9:
			bow.append(Vector3(side * (0.016 - cos(TAU * i / 8.0) * 0.016), 0.006, -0.034 + sin(TAU * i / 8.0) * 0.014))
		Blocks.add_mesh(parent, "Bow%d" % int(side + 1.0), Shapes.tube(bow, 0.004, brass), Vector3.ZERO)


func _make_door() -> void:
	_door = pivot(MIDDLE + Vector3(SIZE / 2.0, 0, DEEP))
	var middle := Vector3(-SIZE / 2.0, 0, 0)
	rounded(Vector3(SIZE - 0.01, SIZE - 0.01, 0.04), 0.008, middle + Vector3(0, 0, 0.012), "#6f7f70 r0.42 m0.2", _door)
	rounded(Vector3(SIZE - 0.09, SIZE - 0.09, 0.012), 0.005, middle + Vector3(0, 0, 0.034), "#617263 r0.42 m0.2", _door)
	for y: float in [-0.16, 0.16]:
		cylinder(0.014, 0.08, Vector3(0.006, y, 0.02), "hotel_brass", _door)
	box(Vector3(0.17, 0.03, 0.003), middle + Vector3(0, 0.178, 0.041), "hotel_brass", _door)
	words("HOLDFAST No. 9", 0.017, middle + Vector3(0, 0.178, 0.0435), Color("1c1408"), "serif_bold", _door)
	var rim := lathe([Vector2(0.088, 0), Vector2(0.1, 0), Vector2(0.098, 0.01), Vector2(0.09, 0.012)], middle + Vector3(0, 0.045, 0.04), "hotel_brass", _door)
	rim.rotation.x = PI / 2.0
	part(Shapes.prism(PackedVector2Array([Vector2(-0.007, 0.114), Vector2(0.007, 0.114), Vector2(0, 0.099)]), 0.004, Blocks.material("#d24a32 r0.4")), middle + Vector3(0, 0.045, 0.046), _door)
	_dial = pivot(middle + Vector3(0, 0.045, 0.042), _door)
	var plate := lathe([Vector2(0, 0), Vector2(0.087, 0), Vector2(0.084, 0.008), Vector2(0.045, 0.012), Vector2(0.036, 0.03), Vector2(0, 0.032)], Vector3.ZERO, "#141615 r0.3 m0.3", _dial)
	plate.rotation.x = PI / 2.0
	for i: int in 50:
		var turn := TAU * i / 50.0
		var tick := box(Vector3(0.0016, 0.01 if i % 5 == 0 else 0.006, 0.001), Vector3(sin(turn) * 0.079, cos(turn) * 0.079, 0.0095), "#efe8d2 r0.5", _dial)
		tick.rotation.z = -turn
	for i: int in 10:
		var turn := TAU * i / 10.0
		words(str(i * 10), 0.015, Vector3(sin(turn) * 0.062, cos(turn) * 0.062, 0.0125), Color("efe8d2"), "sign", _dial).rotation.z = -turn
	_wheel = pivot(middle + Vector3(0, -0.125, 0.045), _door)
	var hub := lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.016, 0.024), Vector2(0, 0.028)], Vector3.ZERO, "hotel_brass", _wheel)
	hub.rotation.x = PI / 2.0
	for i: int in 3:
		var way := Vector3.UP.rotated(Vector3.BACK, TAU * i / 3.0)
		tube([way * 0.01 + Vector3(0, 0, 0.018), way * 0.062 + Vector3(0, 0, 0.024)], 0.005, "hotel_brass", _wheel)
		ball(0.01, way * 0.064 + Vector3(0, 0, 0.024), "hotel_brass", _wheel)
	_door_handle = handle("", Vector3(SIZE, SIZE, 0.12), middle + Vector3(0, 0, 0.03), func(_player: Player) -> void: _swing(not door_open), _door)


func _take_key(player: Player) -> void:
	_key.hide()
	(_key.get_node(^"TakeKey") as Interactable).collision_layer = 0
	var held := Held.new(&"warden_bird_key", "Brass key", Vector3(0.08, 0.02, 0.1))
	var turned := Node3D.new()
	turned.rotation = Vector3(0.9, 0.5, 0)
	held.add_child(turned)
	make_key(turned)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.14, -0.14, -0.36))
	sound("security_gate_key", _key.position, -12.0)
	Hands.of(player).take(held)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"fire") and _station.is_held():
		set_number()
	elif event.is_action_pressed(&"left"):
		turn(-1)
	elif event.is_action_pressed(&"right"):
		turn(1)


func turn(by: int) -> void:
	number = posmod(number + by, 100)
	sound("security_warden_tick", MIDDLE, -10.0, randf_range(0.95, 1.05))
	_say()


## Keeps the number under the mark. The third one tries the lock.
func set_number() -> void:
	chosen.append(number)
	sound("security_warden_catch", MIDDLE, -8.0)
	if chosen.size() < NUMBERS.size():
		_say()
		return
	if chosen != NUMBERS:
		chosen.clear()
		_say()
		sound("office80_safe_locked", MIDDLE, -4.0)
		var budge := create_tween()
		budge.tween_property(_wheel, "rotation:z", -0.15, 0.08)
		budge.tween_property(_wheel, "rotation:z", 0.0, 0.18)
		Captions.say(self, "The safe is still locked.")
		return
	unlocked = true
	Facts.put("security.warden_safe")
	sound("security_warden_bolts", MIDDLE)
	var spin := create_tween().set_trans(Tween.TRANS_SINE)
	spin.tween_property(_wheel, "rotation:z", -TAU / 3.0, 0.7)
	spin.tween_callback(func() -> void:
		_station.leave()
		_swing(true))


func _say() -> void:
	var kept := "  ".join(chosen.map(func(one: int) -> String: return "%02d" % one))
	_station.say_hint("%02d     [A] [D]  Turn     [Space]  Set%s" % [number, "" if kept.is_empty() else "     Set so far:  " + kept])


func _process(delta: float) -> void:
	var push := _station.stick().x
	if absf(push) > 0.5:
		_held += delta
		if _held > 0.35:
			_run += delta * minf(RATE, 6.0 + (_held - 0.35) * 16.0)
			while _run >= 1.0:
				_run -= 1.0
				turn(signi(roundi(push)))
	else:
		_held = 0.0
		_run = 0.0
	_shown = lerp_angle(_shown, number / 100.0 * TAU, 1.0 - exp(-24.0 * delta))
	_dial.rotation.z = _shown
	if not _station.in_use():
		set_process(false)


func _swing(now: bool) -> void:
	door_open = now
	sound("office80_safe_door", MIDDLE, -6.0)
	_pose()


func _pose(instant := false) -> void:
	_allow(_station, not unlocked)
	_allow(_door_handle, unlocked)
	_allow(_letter, door_open)
	var has_key := not Facts.has(KEY_FACT)
	_key.visible = has_key
	_allow(_key.get_node(^"TakeKey") as Interactable, door_open and has_key)
	_door_handle.prompt = "Close the safe" if door_open else "Open the safe"
	var to := 1.9 if door_open else 0.0
	if instant:
		_door.rotation.y = to
	else:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_door, "rotation:y", to, 1.1)


func _allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


func capture() -> Dictionary:
	return {"unlocked": unlocked, "open": door_open}


func restore(state: Dictionary) -> void:
	unlocked = bool(state.get("unlocked", false))
	door_open = unlocked and bool(state.get("open", false))
	_pose(true)
