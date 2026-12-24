class_name DinerYardTelephone
extends Prop
## A telephone with a dial. There are two: one in the alley's booth, which wants a
## dime and gives it back, and the diner's own on the wall by the register. Each can
## ring the other. The still parts are the prop's boxes.

const GROUP := &"diner_telephones"
const DIAL_AT := Vector3(0.0, 1.36, 0.128)
const HANG := Vector3(-0.17, 1.4, 0.09)
const EAR := Transform3D(Basis(Vector3(0.2, 0.95, 0.2), Vector3(-0.95, 0.24, -0.2), Vector3(-0.24, -0.15, 0.96)), Vector3(-0.3, 1.46, 0.36))
const RINGS := 7
## What answers each number. "booth" and "diner" ring the other telephone.
const NUMBERS: Dictionary[String, Array] = {
	"0": ["operator_1", "operator_2", "operator_3"], "8463": ["time"], "9328": ["weather_1", "weather_2"], "5665": ["look_1", "look_2", "look_3"],
	"6666": ["moon"], "2663": ["diner"], "7625": ["booth"], "7464": ["back"]}

## "booth" or "diner".
@export var place := "booth"

var digits := ""
var is_ringing := false
var station_: PropStation

var _handset: Node3D
var _wheel: Node3D
var _line: AudioStreamPlayer3D
var _clicks: AudioStreamPlayer3D
var _voice: Voice
var _paid := false
var _calls: Dictionary[String, int] = {}
var _visit := 0
var _turning: Tween
var _message := ""
var _rings := 0
var _call_back := false
var _cord: MeshInstance3D
var _shape: ImmediateMesh


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	const BLACK := "#0f1113 r0.22"
	_wheel = pivot(DIAL_AT)
	var face := BowlingAssembly.new()
	face.cylinder(0.062, 0.006, Vector3(0, 0, -0.003), "chrome", Vector3(90, 0, 0), 36)
	face.cylinder(0.056, 0.004, Vector3(0, 0, 0.0015), "#efeadb r0.5", Vector3(90, 0, 0), 36)
	for i: int in 10: # 1 at the upper right and round to 0, as on every dial.
		var angle := deg_to_rad(60.0 + 28.0 * i)
		face.text("1234567890"[i], 0.013, Vector3(cos(angle) * 0.0425, sin(angle) * 0.0425, 0.004), "#1a1a1a r0.8", "sign")
	part(face.build(), DIAL_AT)
	var wheel := BowlingAssembly.new()
	wheel.cylinder(0.027, 0.004, Vector3(0, 0, 0.009), "chrome", Vector3(90, 0, 0), 30)
	wheel.cylinder(0.02, 0.0015, Vector3(0, 0, 0.0118), "#efeadb r0.5", Vector3(90, 0, 0), 24)
	for i: int in 10: # Finger holes, as rings.
		var angle := deg_to_rad(60.0 + 28.0 * i)
		wheel.add(Shapes.lathe(PackedVector2Array([Vector2(0.0098, -0.002), Vector2(0.0124, -0.002), Vector2(0.0124, 0.002), Vector2(0.0098, 0.002), Vector2(0.0098, -0.002)]), null, 12), Vector3(cos(angle) * 0.0425, sin(angle) * 0.0425, 0.009), BLACK, Vector3(90, 0, 0))
	wheel.lathe([Vector2(0.0535, -0.002), Vector2(0.0575, -0.002), Vector2(0.0575, 0.002), Vector2(0.0535, 0.002)], Vector3(0, 0, 0.009), BLACK, Vector3(90, 0, 0), 36)
	part(wheel.build(), Vector3.ZERO, _wheel)
	words("ORION 5", 0.0065, DIAL_AT + Vector3(0, 0.004, 0.014), Color("23262c"), "sign").visibility_range_end = 2.0
	words({"booth": "7625", "diner": "2663"}[place], 0.009, DIAL_AT + Vector3(0, -0.006, 0.014), Color("a5332b"), "sign").visibility_range_end = 2.0
	_handset = pivot(HANG)
	var hand := BowlingAssembly.new()
	hand.tube([Vector3(0, -0.085, 0.012), Vector3(0, -0.05, 0.03), Vector3(0, 0, 0.034), Vector3(0, 0.05, 0.03), Vector3(0, 0.085, 0.012)], 0.0135, BLACK, 12)
	for side: float in [-1.0, 1.0]:
		hand.lathe([Vector2(0, -0.018), Vector2(0.027, -0.018), Vector2(0.03, -0.012), Vector2(0.024, 0.01), Vector2(0.012, 0.022), Vector2(0, 0.024)], Vector3(0, side * 0.092, 0.002), BLACK, Vector3(90, 0, 0), 22)
	part(hand.build(), Vector3.ZERO, _handset)
	_shape = ImmediateMesh.new()
	_cord = part(_shape, Vector3.ZERO)
	_cord.custom_aabb = AABB(Vector3(-0.6, 0.6, -0.1), Vector3(1.0, 1.1, 0.8))
	_line = loop("loop_phone_dial", DIAL_AT, -22.0, 3.0)
	_clicks = loop("diner_yard_dial", DIAL_AT, -12.0, 6.0)
	_voice = Voice.add_to(self, DIAL_AT, -6.0)
	_voice.earshot = 2.5
	station_ = station("Use the telephone", "", Vector3(0.5, 0.66, 0.2), Vector3(-0.04, 1.38, 0.1), Vector3(0, 1.5, 0.62), Vector3(-0.02, 1.38, 0.1))
	station_.name = "Telephone"
	station_.began.connect(_lift)
	station_.finished.connect(_hang_up)
	station_.pressed.connect(_on_pressed)
	_draw_cord()
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return _calls


func restore(state: Variant) -> void:
	for number: String in state:
		_calls[number] = int(state[number])


func other() -> DinerYardTelephone:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		var phone := node as DinerYardTelephone
		if phone != self:
			return phone
	return null


## Rings until somebody answers, who then hears a line.
func ring(line := "answer") -> void:
	if is_ringing or station_.in_use():
		return
	is_ringing = true
	_message = line
	_rings = RINGS
	station_.prompt = "Answer the telephone"
	_ring_once()


func hush() -> void:
	is_ringing = false
	station_.prompt = "Use the telephone"


func _ring_once() -> void:
	if not is_ringing or not is_inside_tree():
		return
	if _rings <= 0:
		hush()
		return
	_rings -= 1
	sound("diner_yard_bell", DIAL_AT, -3.0, 1.0 if place == "booth" else 0.93)
	var shake := create_tween()
	for i: int in 24:
		shake.tween_property(_handset, ^"position", HANG + Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * 0.0012, 0.04)
	shake.tween_property(_handset, ^"position", HANG, 0.04)
	get_tree().create_timer(5.6, false).timeout.connect(_ring_once)


func _lift() -> void:
	_visit += 1
	digits = ""
	sound("diner_yard_hook", HANG, -8.0, 1.1)
	_move(EAR)
	if is_ringing:
		hush()
		_paid = true
		station_.say_hint("[Esc]  Hang up")
		var visit := _visit
		get_tree().create_timer(0.8, false).timeout.connect(func() -> void:
			if visit == _visit:
				_voice.speak("diner_yard/" + _message))
		return
	_paid = place == "diner"
	if _paid:
		_play("loop_phone_dial")
	station_.say_hint(_hint())


func _hint() -> String:
	return "[0]-[9]  Dial      [Esc]  Hang up" if _paid else "[Space]  Drop a dime      [Esc]  Hang up"


func _hang_up() -> void:
	_visit += 1
	if not is_inside_tree():
		return
	_line.stop()
	_voice.quiet()
	sound("diner_yard_hook", HANG, -7.0, 0.85)
	_move(Transform3D(Basis.IDENTITY, HANG))
	var far := other()
	if far != null and far.is_ringing and far._message == "from_other":
		far.hush()
	if _paid and place == "booth" and not digits.is_empty():
		sound("diner_yard_coin", Vector3(0.05, 1.02, 0.12), -12.0, 0.85)
		Captions.say(self, "The dime comes back.")
	if _call_back:
		_call_back = false
		get_tree().create_timer(4.0, false).timeout.connect(ring.bind("back_" + str(1 + int(_calls.get("7464", 0)) % 2)))


func _on_pressed(event: InputEvent) -> void:
	if not _paid:
		if event.is_action_pressed(&"fire"):
			_paid = true
			sound("diner_yard_coin", Vector3(0, 1.55, 0.1), -8.0)
			_play("loop_phone_dial")
			station_.say_hint(_hint())
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
	if code >= KEY_0 and code <= KEY_9:
		dial(code - KEY_0)
	elif code >= KEY_KP_0 and code <= KEY_KP_9:
		dial(code - KEY_KP_0)


## Turns the wheel for one digit, and lets it run home.
func dial(digit: int) -> void:
	if not _paid or digits.length() >= 4 or digits == "0" or _voice.is_speaking() or (_turning != null and _turning.is_running()):
		return
	digits += str(digit)
	_line.stop()
	Captions.say(self, "ORION 5 -  " + digits, 6.0)
	var turn := deg_to_rad(80.0 + 28.0 * ((digit + 9) % 10))
	_turning = create_tween()
	_turning.tween_property(_wheel, ^"rotation:z", -turn, 0.12 + turn * 0.05).set_trans(Tween.TRANS_SINE)
	_turning.tween_callback(_clicks.play)
	_turning.tween_property(_wheel, ^"rotation:z", 0.0, turn * 0.19)
	_turning.tween_callback(_clicks.stop)
	if digits.length() == 4 or digits == "0":
		_turning.tween_interval(0.6)
		_turning.tween_callback(_connect.bind(_visit))


func _connect(visit: int) -> void:
	if visit != _visit:
		return
	var number := digits
	var lines: Array = NUMBERS.get(number, ["wrong"])
	var times := int(_calls.get(number, 0))
	_calls[number] = times + 1
	fact("diner_call_" + number)
	if lines[0] == place:
		_play("loop_phone_busy")
		Captions.say(self, "Busy. It's this telephone.")
		return
	if lines[0] == "back":
		_call_back = true
		_play("loop_phone_busy")
		Captions.say(self, "A click, and a tone that means hang up.")
		return
	_play("loop_phone_ringback")
	var far := other() if lines[0] in ["diner", "booth"] else null
	if far != null:
		far.ring("from_other")
	await get_tree().create_timer(9.5 if far != null else 4.2, false).timeout
	if visit != _visit:
		return
	if far != null:
		far.hush()
	_line.stop()
	sound("diner_yard_hook", DIAL_AT, -18.0, 1.3)
	await get_tree().create_timer(0.5, false).timeout
	if visit == _visit:
		var told: Array = ["hold_1", "hold_2"] if lines[0] == "diner" else ["alley_1"] if lines[0] == "booth" else lines
		_voice.speak("diner_yard/" + String(told[times % told.size()]))


func _play(id: String) -> void:
	_line.stream = Sounds.stream(id)
	_line.play()


func _move(to: Transform3D) -> void:
	var from := _handset.transform.orthonormalized()
	to = to.orthonormalized()
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(share: float) -> void:
		_handset.transform = from.interpolate_with(to, share)
		_draw_cord(), 0.0, 1.0, 0.35)


## A cloth cord that hangs from the box to the handset.
func _draw_cord() -> void:
	var from := Vector3(-0.09, 1.19, 0.05)
	var to := _handset.transform * Vector3(0, -0.105, 0.0)
	var low := (from + to) / 2.0 + Vector3(0, -0.42, 0.05)
	var points: Array[Vector3] = []
	for i: int in 13:
		var t := i / 12.0
		points.append(from.lerp(low, t).lerp(low.lerp(to, t), t))
	_shape.clear_surfaces()
	_shape.surface_begin(Mesh.PRIMITIVE_TRIANGLES, Blocks.material("#2a1c16 r0.9"))
	for i: int in 12:
		var way := (points[i + 1] - points[i]).normalized()
		var side := way.cross(Vector3(0.3, 0.1, 0.9)).normalized()
		var up := side.cross(way)
		for j: int in 5:
			for corner: Array in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var out := side * cos(TAU * int(corner[1]) / 5.0) + up * sin(TAU * int(corner[1]) / 5.0)
				_shape.surface_set_normal(out)
				_shape.surface_add_vertex(points[corner[0]] + out * 0.0045)
	_shape.surface_end()
