extends KitchenProp
## Sixteen snacks and no coin slot. Point at one, or type its number on the
## keypad. Sometimes one catches on its coil and wants a shove.

const COLUMNS := 4
const ROWS := 4
const FIRST := Vector2(-0.345, 1.45) # The first slot, seen from the front.
const STEP := Vector2(0.17, 0.29)
const FRONT := 0.24
const DEEP := 0.13
const GLASS := 0.36
const TRAY := Vector3(-0.09, 0.235, 0.27)
const ROOM_FOR := 3
const STICKS_EVERY := 6
const KEYS: Array[String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "C", "0", "OK"]
const PAD := Vector3(0.405, 1.2, 0.386)
const KEY := Vector2(0.036, 0.036)

var tray: Array[Held] = []
var stuck: Held
var busy := false
var typed := ""

var _shown: Array[Array] = [] # The two snacks in each slot, front first.
var _screen: Label3D
var _station: PropStation
var _finger: MeshInstance3D
var _at_key := 0
var _bought := 0
var _tray_handle: Interactable
var _flap: Node3D
var _shove: Interactable
var _motor: AudioStreamPlayer3D
var _slots: Array[Interactable] = []


func _ready() -> void:
	remember()
	watch(3.2, Vector3(0, 1, 0.6))
	var snacks: Array = Kitchen.data().vending
	for i: int in ROWS * COLUMNS:
		var pair := []
		for back: int in 2:
			pair.append(_add_snack(snacks[i], _slot(i) + Vector3(0, 0, -DEEP * back)))
		_shown.append(pair)
		var made := handle("", Vector3(0.16, 0.25, 0.02), Vector3(_slot(i).x, _slot(i).y + 0.1, GLASS), func(_player: Player) -> void: vend(i))
		made.prompt = "%s  %s" % [code(i), _spec(i).name]
		made.name = "Slot%d" % i
		_slots.append(made)
	add_child(Kitchen.model("vending_tags", _build_tags))
	add_child(Kitchen.model("vending_coils", _build_coils))
	var light := lamp(Vector3(-0.09, 1.72, 0.3), Color(1.0, 0.93, 0.82), 0.8, 1.7)
	light.omni_attenuation = 0.7
	light.distance_fade_begin = 14.0
	_screen = words("FREE", 0.034, Vector3(0.405, 1.34, 0.392), Color("ffae42"), "terminal")
	_motor = loop("loop_vend", Vector3(0, 1, 0.1), -9.0, 12.0)
	_flap = pivot(Vector3(TRAY.x, 0.38, 0.375))
	box(Vector3(0.66, 0.17, 0.008), Vector3(0, -0.085, 0), "#101214 r0.15 a0.8", _flap)
	words("PUSH", 0.03, Vector3(0, -0.085, 0.006), Color("d8d4c8"), "sign", _flap)
	_tray_handle = handle("", Vector3(0.66, 0.2, 0.05), Vector3(TRAY.x, 0.29, 0.38), collect)
	_shove = handle("Give it a shove", Vector3(0.74, 1.2, 0.03), Vector3(-0.09, 1.1, GLASS + 0.03), func(_player: Player) -> void: shove())
	_shove.enabled = false
	(_shove.get_child(0) as CollisionShape3D).disabled = true
	_station = station("Use the keypad", "Type a number      [A] [D] [W] [S]  Move   [Space]  Press   [Esc]  Step back",
			Vector3(0.17, 0.32, 0.03), PAD + Vector3(0, 0.03, 0), PAD + Vector3(-0.1, 0.1, 0.42), PAD + Vector3(-0.04, 0.03, 0))
	_station.pressed.connect(_on_pressed)
	_finger = box(Vector3(KEY.x, KEY.y, 0.002), PAD, "#ffb550 r0.4 g1.6 a0.55")
	_finger.hide()
	add_child(Kitchen.model("vending_keys", _build_keys))
	_station.began.connect(func() -> void:
		typed = ""
		_finger.show()
		_point(0))
	_station.finished.connect(func() -> void:
		_finger.hide()
		_say("FREE"))


static func code(slot: int) -> String:
	return "%d%d" % [slot / COLUMNS + 1, slot % COLUMNS + 1]


func _spec(slot: int) -> Dictionary:
	return Kitchen.data().food[Kitchen.data().vending[slot]]


func _slot(i: int) -> Vector3:
	return Vector3(FIRST.x + (i % COLUMNS) * STEP.x, FIRST.y - floorf(i / float(COLUMNS)) * STEP.y, FRONT)


func _key_at(i: int) -> Vector3:
	return PAD + Vector3((i % 3 - 1) * 0.046, 0.04 - floorf(i / 3.0) * 0.044, 0)


func _add_snack(id: String, at: Vector3) -> Held:
	var held := Kitchen.make("food:" + id)
	add_child(held)
	held.position = at
	Blocks.light_from_probes(held)
	return held


func _build_tags(root: Node3D) -> void:
	Kitchen.print_on(root, "HELP YOURSELF", 0.085, Vector3(0, 1.79, 0.3855), "#1a1a1c r0.6", "bold", 0.8)
	for i: int in ROWS * COLUMNS:
		var at := _slot(i)
		Kitchen.box(root, Vector3(0.05, 0.026, 0.003), Vector3(at.x, at.y - 0.022, 0.312), "#f2efe6 r0.7")
		Kitchen.print_on(root, code(i), 0.02, Vector3(at.x, at.y - 0.022, 0.3145), "#202224 r0.7")


func _build_coils(root: Node3D) -> void:
	for i: int in ROWS * COLUMNS:
		var at := _slot(i)
		var path: Array[Vector3] = []
		for j: int in 41:
			var angle := TAU * j / 10.0
			path.append(at + Vector3(cos(angle) * 0.05, 0.052 + sin(angle) * 0.05, -0.036 - j * 0.0075))
		Kitchen.pipe(root, path, 0.0017, "chrome", 4)


func _build_keys(root: Node3D) -> void:
	for i: int in KEYS.size():
		Kitchen.soft_box(root, Vector3(KEY.x, KEY.y, 0.008), 0.003, _key_at(i), "#d9d8d2 r0.5")
		Kitchen.print_on(root, KEYS[i], 0.02 if KEYS[i].length() == 1 else 0.014, _key_at(i) + Vector3(0, 0, 0.0045), "#202224 r0.7")


# The keypad

func _on_pressed(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var key := (event as InputEventKey).physical_keycode
		if key >= KEY_KP_0 and key <= KEY_KP_9:
			key = (key - KEY_KP_0 + KEY_0) as Key
		if key >= KEY_0 and key <= KEY_9:
			_point(KEYS.find(str(key - KEY_0)))
			press_key(str(key - KEY_0))
			return
	var step := Vector2i(int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left")),
			int(event.is_action_pressed(&"back")) - int(event.is_action_pressed(&"forward")))
	if step != Vector2i.ZERO:
		_point(posmod(_at_key % 3 + step.x, 3) + 3 * posmod(_at_key / 3 + step.y, 4))
	elif event.is_action_pressed(&"fire"):
		press_key(KEYS[_at_key])


func _point(key: int) -> void:
	_at_key = key
	_finger.position = _key_at(key) + Vector3(0, 0, 0.006)


func press_key(key: String) -> void:
	sound("beep", PAD, -16.0, 1.0 + 0.05 * KEYS.find(key))
	if key == "C":
		typed = ""
	elif key != "OK" and typed.length() < 2:
		typed += key
	_say(typed + "_" if typed.length() < 2 else typed)
	if typed.length() < 2:
		return
	var slot := (typed.left(1).to_int() - 1) * COLUMNS + typed.right(1).to_int() - 1
	var wanted := typed
	typed = ""
	if slot >= 0 and slot < ROWS * COLUMNS and code(slot) == wanted:
		vend(slot)
	else:
		_say("NO " + wanted)
		sound("wrong", PAD, -16.0, 1.4)


func _say(text: String) -> void:
	_screen.text = text


# Selling, if that is the word

func _busy() -> bool:
	return busy


func vend(slot: int) -> void:
	if busy:
		return
	if stuck != null:
		_say("STUCK")
		sound("wrong", PAD, -16.0, 1.4)
		return
	if tray.size() >= ROOM_FOR:
		_say("TAKE IT")
		sound("wrong", PAD, -16.0, 1.4)
		return
	busy = true
	_bought += 1
	_say(code(slot))
	fact("vended:" + String(Kitchen.data().vending[slot]))
	sound("button", PAD, -12.0)
	_motor.play()
	var falling: Held = _shown[slot][0]
	var next: Held = _shown[slot][1]
	var catches := _bought % STICKS_EVERY == 0
	var turn := create_tween().set_parallel()
	turn.tween_property(falling, "position:z", FRONT + (0.035 if catches else 0.075), 1.1)
	turn.tween_property(next, "position:z", FRONT, 1.1)
	await turn.finished
	_motor.stop()
	var behind := _add_snack(Kitchen.data().vending[slot], _slot(slot) + Vector3(0, 0, -DEEP))
	_shown[slot] = [next, behind]
	if catches:
		stuck = falling
		next.position.z -= 0.02
		create_tween().tween_property(falling, "rotation:x", 0.3, 0.25)
		sound("click", _slot(slot), -8.0, 0.6)
		_say("OOPS")
		busy = false
		_allow_shove(true)
		return
	await _drop(falling)
	busy = false


func shove() -> void:
	if stuck == null or busy:
		return
	busy = true
	_allow_shove(false)
	sound("thud", Vector3(0, 1.0, 0.3), -2.0, 0.8)
	var falling := stuck
	stuck = null
	var rock := create_tween()
	for lean: float in [0.012, -0.008, 0.004, 0.0]:
		rock.tween_property(falling, "rotation:z", lean * 14.0, 0.06)
	await rock.finished
	await _drop(falling)
	busy = false


## While something is stuck, the whole window is for shoving.
func _allow_shove(now: bool) -> void:
	_shove.enabled = now
	(_shove.get_child(0) as CollisionShape3D).disabled = not now
	for slot: Interactable in _slots:
		slot.enabled = not now


func _drop(falling: Held) -> void:
	var rest := TRAY + Vector3((tray.size() - 1) * 0.17, 0, 0)
	tray.append(falling)
	var height := falling.position.y - rest.y
	var fall := create_tween().set_parallel()
	var seconds := sqrt(2.0 * height / 9.8)
	fall.tween_property(falling, "position:y", rest.y + falling.size.z / 2.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	fall.tween_property(falling, "position:x", rest.x, seconds)
	fall.tween_property(falling, "position:z", rest.z - falling.size.y * 0.1, seconds)
	fall.tween_property(falling, "rotation", Vector3(-PI / 2.0, randf_range(-0.3, 0.3), 0), seconds)
	await fall.finished
	sound("thud", TRAY, -5.0, randf_range(1.0, 1.2))
	_say("ENJOY")
	_describe()


func collect(player: Player) -> void:
	sound("click", TRAY, -8.0, 0.6)
	var push := create_tween()
	push.tween_property(_flap, "rotation:x", 0.8, 0.12)
	push.tween_property(_flap, "rotation:x", 0.0, 0.3)
	if tray.is_empty() or busy:
		return
	var held: Held = tray.pop_back()
	remove_child(held)
	Hands.of(player).take(held)
	_describe()


func _process(_delta: float) -> void:
	_describe()


func _describe() -> void:
	_tray_handle.prompt = "Push the flap" if tray.is_empty() or busy else "Take " + tray.back().title


func capture() -> Variant:
	return {"bought": _bought, "tray": tray.map(func(held: Held) -> String: return String(held.id))}


func restore(state: Variant) -> void:
	_bought = int(state.get("bought", 0))
	for held: Held in tray:
		held.queue_free()
	tray.clear()
	for id: String in state.get("tray", []):
		var held := _add_snack(id.get_slice(":", 1), TRAY + Vector3((tray.size() - 1) * 0.17, 0, 0))
		held.position.y += held.size.z / 2.0
		held.rotation.x = -PI / 2.0
		tray.append(held)
	_describe()
