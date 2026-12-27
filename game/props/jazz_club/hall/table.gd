class_name LullHallTable
extends Prop
## A table in the hall, with its number, a coral lamp, somebody's drink and a telephone
## that calls the other tables. In a raid the cloth and the drink give way to tea, and
## the telephone is under a tea cozy.
##
## `LullHallExchange` lights whichever table's lamp is nearest, and keeps the calls that wait for the player.

const GROUP := &"jazz_hall_table"
const TOP := 0.728
const LINES := "jazz_hall/"
const RINGS := 5
const RING_SECONDS := 2.4
const HINT := "[0]-[9]  Dial a table      [Q]  Hang up"
## The tables where somebody picks up.
const ANSWERING: Array[int] = [1, 4, 8, 10, 11]
const CHECKERS: Array[int] = [2, 6]
const KNITTING: Array[int] = [4, 8, 11]
const PHONE := Transform3D(Basis(Vector3.UP, PI), Vector3(0.03, TOP + 0.008, -0.245))
const REST := Vector3(0, 0.112, -0.012)
const LIFTED := Transform3D(Basis(Vector3(0.25, 0.9, 0.35), Vector3(-0.92, 0.33, -0.2), Vector3(-0.3, -0.27, 0.9)), Vector3(0.19, 0.27, 0.14))
const LAMP_AT := Vector3(0.0, TOP + 0.008, 0.03)
const JEWEL_OFF := "#4a1c16 r0.2"
const JEWEL_ON := "#ff6a48 g4"
const PAINT := "#0d0c0f r0.18"

@export var number := 1

var lit := true
var is_ringing := false
var is_lifted := false
## Rows knitted here, for the tables that knit.
var rows := 0

var _night: Node3D
var _day: Node3D
var _phone: Node3D
var _handset: Node3D
var _jewel: MeshInstance3D
var _shade: MeshInstance3D
var _cord: MeshInstance3D
var _switch: Interactable
var _drink: Interactable
var _yarn: Interactable
var _checkers: VaultCheckers
var _station: PropStation
var _voice: Voice
var _message := ""
var _rings_left := 0
var _until_ring := 0.0
var _dialed := ""
var _dial_wait := 0.0
var _calling: LullHallTable
var _call := 0 # Counts calls, so that one hung up on stops talking.
var _hiding := false


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var serve := Marker3D.new() # Where the bar sets a glass.
	serve.name = "Serve"
	serve.position = Vector3(-0.22, TOP + 0.009, -0.14)
	add_child(serve)
	_night = pivot(Vector3.ZERO)
	BarMesh.once("jazz_hall_table_night", _night, _lay_night)
	_shade = part(BarMesh.shared("jazz_hall_shade", _make_shade), LAMP_AT + Vector3(0, 0.2, 0), _night)
	_shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var sides: Array[Transform3D] = [Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.004)), Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -0.004))]
	var plate := part(LullHallPrint.sheet(str(number), Vector2(0.1, 0.1), sides, true), Vector3(-0.17, TOP + 0.2, 0.17))
	plate.rotation.y = -rotation.y + PI * 0.75 # Read from the way in.
	plate.visibility_range_end = 20.0
	_phone = Node3D.new()
	_phone.transform = PHONE
	add_child(_phone)
	BarMesh.once("jazz_hall_phone", _phone, _make_phone)
	part(BarMesh.shared("jazz_hall_dial", func() -> Mesh: return LullHallPrint.sheet("dial", Vector2(0.088, 0.088), [Transform3D.IDENTITY], true)), Vector3(0, 0.0665, 0.0685), _phone).rotation.x = deg_to_rad(-48)
	_handset = pivot(REST, _phone)
	BarMesh.once("jazz_hall_handset", _handset, _make_handset)
	_jewel = part(BarMesh.shared("jazz_hall_jewel", func() -> Mesh: return Shapes.sphere(Vector3.ONE * 0.026, Blocks.material(JEWEL_OFF), 10)), Vector3(0, 0.2, 0), _phone)
	_jewel.visibility_range_end = 0.0
	_cord = part(BarMesh.shared("jazz_hall_cord", func() -> Mesh: return Shapes.tube(PackedVector3Array([Vector3(0.07, 0.02, -0.05), Vector3(0.13, 0.03, 0), Vector3(0.17, 0.09, 0.06), Vector3(0.18, 0.18, 0.1)]), 0.0035, Blocks.material(PAINT), 5)), Vector3.ZERO, _phone)
	_cord.visible = false
	_switch = handle("Switch off the lamp", Vector3(0.16, 0.3, 0.16), LAMP_AT + Vector3(0, 0.2, 0), func(_by: Player) -> void:
		light(not lit)
		sound("penthouse_bedroom_lamp_click", LAMP_AT, -8.0))
	_drink = handle("Take a sip", Vector3(0.09, 0.12, 0.09), Vector3(0.21, TOP + 0.06, 0.13), _sip)
	_station = station("Pick up the telephone", HINT, Vector3(0.2, 0.16, 0.18), PHONE.origin + Vector3(0, 0.08, 0), PHONE.origin + Vector3(0, 0.4, -0.34), PHONE.origin + Vector3(0, 0.07, 0))
	_station.rotation.y = PI
	_station.view.transform = _station.transform.affine_inverse() * Transform3D(Basis.looking_at(Vector3(0, -0.33, 0.34)), PHONE.origin + Vector3(0, 0.4, -0.34))
	_station.began.connect(_pick_up)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(_on_pressed)
	_voice = Voice.add_to(self, PHONE.origin + Vector3(0, 0.3, -0.2), -4.0)
	set_process(false)
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_on_raided)


func capture() -> Variant:
	return {"lit": lit, "rows": rows}


func restore(state: Variant) -> void:
	light(bool(state.get("lit", true)))
	rows = int(state.get("rows", 0))


## Switches the lamp. The exchange moves the hall's one live light to it.
func light(now: bool) -> void:
	lit = now
	_switch.prompt = "Switch off the lamp" if now else "Switch on the lamp"
	_shade.material_override = null if now else Blocks.material("#c8705a r0.8")


func shines() -> bool:
	return lit and not _hiding


# --- The telephone


## Rings until somebody answers or it gives up. `line` is what a caller says, or empty.
func ring(line := "", times := RINGS) -> void:
	if is_lifted or is_ringing:
		return
	is_ringing = true
	_message = line
	_rings_left = times
	_until_ring = 0.0
	if not line.is_empty():
		_station.prompt = "Answer the telephone"
	set_process(true)


func hush() -> void:
	is_ringing = false
	_jewel.material_override = null
	_station.prompt = _rest_prompt()
	_tell_exchange()


func _process(delta: float) -> void:
	if _dial_wait > 0.0:
		_dial_wait -= delta
		if _dial_wait <= 0.0:
			_place_call(_dialed.to_int())
	if is_ringing:
		_until_ring -= delta
		if _until_ring <= 0.0:
			if _rings_left <= 0:
				hush()
			else:
				_rings_left -= 1
				_until_ring = RING_SECONDS
				_shake()
	if not is_ringing and _dial_wait <= 0.0:
		set_process(false)


func _shake() -> void:
	sound("hotel_ring", PHONE.origin, -5.0, 1.18 + number * 0.013)
	_jewel.material_override = Blocks.material(JEWEL_ON)
	_tell_exchange()
	var shake := create_tween()
	for i: int in 16:
		shake.tween_property(_handset, "position", REST + Vector3(randf_range(-1, 1) * 0.0014, randf() * 0.002, 0), 0.05)
	shake.tween_property(_handset, "position", REST, 0.05)
	shake.tween_interval(0.5)
	shake.tween_callback(func() -> void:
		_jewel.material_override = null
		_tell_exchange())


func _tell_exchange() -> void:
	var exchange := LullHallExchange.of(self)
	if exchange != null:
		exchange.show_call(number, _jewel.material_override != null)


func _pick_up() -> void:
	is_lifted = true
	_call += 1
	_dialed = ""
	_cord.visible = true
	_move_handset(LIFTED)
	sound("hotel_receiver_up", PHONE.origin, -8.0)
	if is_ringing and not _message.is_empty():
		var line := _message
		hush()
		if LullHallExchange.of(self) != null:
			LullHallExchange.of(self).note_heard(line)
		_station.say_hint("[Q]  Hang up")
		fact("jazz_hall_call")
		_say_soon(line, 0.8)
		return
	hush()
	var exchange := LullHallExchange.of(self)
	if exchange == null or (not _hiding and exchange.greet()):
		_say_soon("op_raid" if _hiding else "op_hello", 0.7)
		return
	var waits := exchange.next_caller(_hiding)
	if not waits.is_empty():
		fact("jazz_hall_call")
	_say_soon(waits if not waits.is_empty() else "op_raid" if _hiding else "op_again", 0.7)


func _hang_up() -> void:
	is_lifted = false
	_call += 1
	_dial_wait = 0.0
	if get_tree().get_first_node_in_group(&"player") != null: # Not while the game is closing.
		_voice.quiet()
	_cord.visible = false
	if _calling != null:
		_calling.hush()
		_calling = null
	if is_inside_tree():
		_move_handset(Transform3D(Basis.IDENTITY, REST))
		sound("hotel_receiver_down", PHONE.origin, -8.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"extra"):
		_station.leave()
		return
	var digit := LullHallTable.digit_of(event)
	if digit >= 0:
		dial(digit)


static func digit_of(event: InputEvent) -> int:
	if event is InputEventKey and event.is_pressed() and not event.is_echo():
		var code := (event as InputEventKey).physical_keycode
		if code >= KEY_0 and code <= KEY_9:
			return code - KEY_0
		if code >= KEY_KP_0 and code <= KEY_KP_9:
			return code - KEY_KP_0
	return -1


## Turns the dial once. A 1 waits a moment, in case it is the start of 10, 11 or 12.
func dial(digit: int) -> void:
	if _calling != null or _dialed.length() >= 2 or (not _dialed.is_empty() and _dial_wait <= 0.0):
		return
	_voice.quiet()
	_call += 1
	_dialed += str(digit)
	Captions.say(self, _dialed, 2.0)
	sound("hotel_dial", PHONE.origin, -10.0, 1.7 - digit * 0.05)
	_dial_wait = 1.5 if _dialed == "1" else 0.8
	set_process(true)


func _place_call(to: int) -> void:
	_dialed = ""
	if to == 0:
		_say_soon("op_raid" if _hiding else "op_hello", 0.4)
		return
	if to == number:
		_say_soon("op_own", 0.4)
		return
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		if (node as LullHallTable).number == to:
			_calling = node as LullHallTable
	if _calling == null:
		_say_soon("op_none", 0.6)
		return
	_calling.ring("", 9)
	_station.say_hint("[Q]  Hang up")
	fact("jazz_hall_table_call")
	var call_ := _call
	sound("hotel_ringback", PHONE.origin + Vector3(0, 0.3, -0.2), -16.0)
	await get_tree().create_timer(RING_SECONDS * 2.0 - 0.4, false).timeout
	if call_ != _call or _calling == null:
		return
	_calling.hush()
	if to not in ANSWERING:
		_calling = null
		_station.say_hint(HINT)
		_say_soon("op_none", 0.4)
		return
	_calling.sound("hotel_receiver_up", PHONE.origin, -6.0)
	_calling = null
	_station.say_hint(HINT)
	_say_soon("table_%d" % to, 0.7)


func _say_soon(line: String, after: float) -> void:
	var call_ := _call
	await get_tree().create_timer(after, false).timeout
	if call_ == _call and is_lifted:
		_voice.speak(LINES + line)


func _move_handset(to: Transform3D) -> void:
	var from := _handset.transform
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(func(along: float) -> void:
		_handset.transform = from.interpolate_with(to, along), 0.0, 1.0, 0.35)


# --- What stands on it


func _sip(_by: Player) -> void:
	sound("bowling_bar_sip", _drink.position, -10.0)
	if _hiding:
		Captions.say(self, "Black tea.", 3.0)
		return
	Captions.say(self, ["A whiskey sour.", "A gin rickey.", "Gin and lemon.", "Ginger ale."][number % 4], 3.0)


func _knit(_by: Player) -> void:
	rows += 1
	for i: int in 3:
		sound("click", _yarn.position, -20.0, 2.0 + i * 0.1)
	Captions.say(self, "%d row%s." % [rows, "" if rows == 1 else "s"], 3.0)


func _rest_prompt() -> String:
	return "Reach under the tea cozy" if _hiding else "Pick up the telephone"


func _on_raided(hiding: bool) -> void:
	_hiding = hiding
	if hiding and _day == null: # Most nights nobody sees it, so it is laid the first time.
		_day = pivot(Vector3.ZERO)
		BarMesh.once("jazz_hall_table_day", _day, _lay_day)
		if number in CHECKERS:
			_checkers = VaultCheckers.new()
			_checkers.name = "Checkers"
			_checkers.position = Vector3(0.0, TOP + 0.006, 0.17)
			_day.add_child(_checkers)
		elif number in KNITTING:
			var wool := pivot(Vector3(0.02, TOP + 0.004, 0.2), _day)
			BarMesh.once("jazz_hall_knitting", wool, _lay_knitting)
			_yarn = handle("Knit a row", Vector3(0.26, 0.14, 0.18), Vector3(0.02, TOP + 0.07, 0.2), _knit)
	_night.visible = not hiding
	if _day != null:
		_day.visible = hiding
		_day.process_mode = Node.PROCESS_MODE_INHERIT if hiding else Node.PROCESS_MODE_DISABLED
	if _yarn != null:
		_yarn.collision_layer = Interactable.LAYER if hiding else 0
	if _checkers != null:
		for child: Node in _checkers.get_children():
			if child is PropStation:
				(child as PropStation).collision_layer = Interactable.LAYER if hiding else 0
	_switch.collision_layer = 0 if hiding else Interactable.LAYER
	_drink.prompt = "Drink the tea" if hiding else "Take a sip"
	_station.prompt = _rest_prompt()


# --- Shapes, made once and shared by all twelve


func _lay_night() -> void:
	part(_cloth(), Vector3(0, TOP + 0.004, 0), _night)
	# The lamp's foot and stem.
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.062, 0), Vector2(0.064, 0.008), Vector2(0.045, 0.016), Vector2(0.04, 0.024), Vector2(0.014, 0.036), Vector2(0.009, 0.06), Vector2(0.015, 0.1), Vector2(0.008, 0.14), Vector2(0.007, 0.25), Vector2(0, 0.25)]), Blocks.material("#c77a55 r0.3 m0.9"), 18), LAMP_AT, _night)
	ball(0.017, LAMP_AT + Vector3(0, 0.355, 0), "#c77a55 r0.3 m0.9", _night)
	_number_stand(_night)
	# Somebody's drink, half finished, on a paper mat.
	var glass := Vector3(0.21, TOP + 0.008, 0.13)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.05, 0.002), Vector2(0, 0.002)]), Blocks.material("#18203f r0.6"), 14), glass, _night)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.008), Vector2(0.027, 0.008), Vector2(0.03, 0.045), Vector2(0, 0.045)]), Blocks.material("#c9822e r0.08 a0.85"), 14), glass, _night)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.002), Vector2(0.029, 0.002), Vector2(0.035, 0.092)]), Blocks.material("#dfe6ea r0.05 a0.22"), 14), glass, _night)
	rounded(Vector3(0.022, 0.02, 0.022), 0.004, glass + Vector3(0.006, 0.043, 0.004), "#eef4f6 r0.1 a0.5", _night).rotation = Vector3(0.3, 0.6, 0.1)
	# An ashtray, with a matchbook standing in it.
	var tray := Vector3(0.24, TOP + 0.008, -0.08)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.052, 0.02), Vector2(0.044, 0.022), Vector2(0.038, 0.007), Vector2(0, 0.007)]), Blocks.material("#b8924e r0.32 m0.9"), 16), tray, _night)


## A round cloth, falling in folds.
func _cloth() -> ArrayMesh:
	const AROUND := 56
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(Blocks.material("#e6dabd r0.85"))
	var rings: Array[PackedVector3Array] = []
	for level: int in 5:
		var ring_ := PackedVector3Array()
		for i: int in AROUND + 1:
			var angle := TAU * i / AROUND
			var fold: float = cos(angle * 9.0) * [0.0, 0.002, 0.012, 0.022, 0.03][level] + cos(angle * 4.0 + 1.0) * [0.0, 0.0, 0.004, 0.01, 0.014][level]
			var out: float = [0.405, 0.423, 0.432, 0.442, 0.452][level] + fold
			ring_.append(Vector3(sin(angle) * out, [0.003, -0.006, -0.08, -0.18, -0.27][level] - (absf(sin(angle * 2.0)) * 0.05 if level == 4 else 0.0), cos(angle) * out))
		rings.append(ring_)
	var normal_of := func(level: int, i: int) -> Vector3:
		var along := rings[level][(i + 1) % AROUND] - rings[level][(i - 1 + AROUND) % AROUND]
		var down := rings[mini(level + 1, 4)][i] - rings[maxi(level - 1, 0)][i]
		return down.cross(along).normalized() if level > 0 else Vector3.UP
	for i: int in AROUND:
		for point: Vector3 in [Vector3(0, 0.003, 0), rings[0][i + 1], rings[0][i]]:
			tool.set_normal(Vector3.UP)
			tool.add_vertex(point)
		for level: int in 4:
			for corner: Array in [[level, i], [level, i + 1], [level + 1, i], [level + 1, i], [level, i + 1], [level + 1, i + 1]]:
				tool.set_normal(normal_of.call(corner[0], corner[1] % AROUND))
				tool.add_vertex(rings[corner[0]][corner[1]])
	return tool.commit()


func _number_stand(parent: Node3D) -> void:
	var at := Vector3(-0.17, TOP + 0.008, 0.17)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0), Vector2(0.028, 0.006), Vector2(0.004, 0.012), Vector2(0.003, 0.145), Vector2(0, 0.145)]), Blocks.material("#c77a55 r0.3 m0.9"), 12), at, parent)


func _make_shade() -> Mesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0.092, 0), Vector2(0.1, 0.0), Vector2(0.094, 0.03), Vector2(0.074, 0.075), Vector2(0.05, 0.115), Vector2(0.034, 0.135), Vector2(0.03, 0.14), Vector2(0, 0.142)]), Blocks.material("#e0502e g1.1"), 20)


func _make_phone() -> void:
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.098, 0), Vector2(0.1, 0.012), Vector2(0.088, 0.02), Vector2(0.066, 0.055), Vector2(0.046, 0.085), Vector2(0.034, 0.092), Vector2(0, 0.092)]), Blocks.material(PAINT), 20), Vector3.ZERO, _phone)
	var face := cylinder(0.047, 0.012, Vector3(0, 0.06, 0.062), PAINT, _phone)
	face.rotation.x = deg_to_rad(42)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.02, 0.085, -0.012), Vector3(side * 0.045, 0.1, -0.012), Vector3(side * 0.048, 0.118, -0.012)] as Array[Vector3], 0.006, "#c77a55 r0.3 m0.9", _phone)
	tube([Vector3(0, 0.085, -0.05), Vector3(0, 0.15, -0.055), Vector3(0, 0.19, 0)] as Array[Vector3], 0.004, "#c77a55 r0.3 m0.9", _phone)


func _make_handset() -> void:
	part(Shapes.tube(PackedVector3Array([Vector3(-0.08, 0, 0), Vector3(-0.045, 0.014, 0), Vector3(0.045, 0.014, 0), Vector3(0.08, 0, 0)]), 0.011, Blocks.material(PAINT), 8), Vector3.ZERO, _handset)
	for side: float in [-1.0, 1.0]:
		part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.022), Vector2(0.025, -0.024), Vector2(0.028, -0.016), Vector2(0.012, 0.014)]), Blocks.material(PAINT), 14), Vector3(side * 0.086, -0.006, 0), _handset).rotation.z = side * 0.3


func _lay_day() -> void:
	const CHINA := "#e9e4d6 r0.25"
	const GREEN := "#5f7f6a r0.9"
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.3, 0), Vector2(0.31, 0.002), Vector2(0, 0.003)]), Blocks.material("#ded6c0 r0.95"), 12), Vector3(0, TOP, 0), _day)
	_number_stand(_day)
	# The teapot, two cups, and a plate of plain biscuits.
	var pot := Vector3(0.19, TOP + 0.003, -0.02)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.07, 0.03), Vector2(0.074, 0.06), Vector2(0.055, 0.095), Vector2(0.03, 0.105), Vector2(0.026, 0.112), Vector2(0.009, 0.118), Vector2(0.012, 0.13), Vector2(0, 0.136)]), Blocks.material(CHINA), 18), pot, _day)
	tube([pot + Vector3(0, 0.05, 0.06), pot + Vector3(0, 0.07, 0.1), pot + Vector3(0, 0.1, 0.12)] as Array[Vector3], 0.01, CHINA, _day)
	tube([pot + Vector3(0, 0.085, -0.06), pot + Vector3(0, 0.09, -0.1), pot + Vector3(0, 0.05, -0.11), pot + Vector3(0, 0.03, -0.065)] as Array[Vector3], 0.006, CHINA, _day)
	for at: Vector3 in [Vector3(0.22, TOP + 0.003, 0.14), Vector3(-0.2, TOP + 0.003, -0.02)]:
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.068, 0.01), Vector2(0.04, 0.006), Vector2(0, 0.006)]), Blocks.material(CHINA), 16), at, _day)
		part(Shapes.lathe(PackedVector2Array([Vector2(0.02, 0.006), Vector2(0.036, 0.03), Vector2(0.042, 0.055), Vector2(0.039, 0.055), Vector2(0.034, 0.042), Vector2(0, 0.042)]), Blocks.material(CHINA), 16), at, _day)
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.043), Vector2(0.033, 0.043), Vector2(0.034, 0.044), Vector2(0, 0.045)]), Blocks.material("#8a4a1e r0.1"), 14), at, _day)
	# The cozy: ribbed wool, with a bobble.
	for i: int in 16:
		var way := Vector3(sin(TAU * i / 16.0), 0, cos(TAU * i / 16.0))
		var bar: Array[Vector3] = []
		for step: Vector2 in [Vector2(0.125, 0.0), Vector2(0.13, 0.05), Vector2(0.12, 0.13), Vector2(0.085, 0.2), Vector2(0.03, 0.235)]:
			bar.append(PHONE.origin + Vector3(way.x * step.x, step.y, way.z * step.x))
		tube(bar, 0.026, GREEN if i % 2 == 0 else "#ded6c0 r0.95", _day)
	ball(0.03, PHONE.origin + Vector3(0, 0.27, 0), GREEN, _day)


func _lay_knitting() -> void:
	const WOOL := "#7d5a86 r1"
	var parent := _day.get_child(_day.get_child_count() - 1) as Node3D
	ball(0.042, Vector3(0.1, 0.042, 0.02), WOOL, parent)
	for i: int in 7:
		tube([Vector3(-0.1, 0.012 + 0.003 * (i % 2), -0.05 + i * 0.016), Vector3(0.0, 0.02, -0.05 + i * 0.016), Vector3(0.05, 0.012, -0.05 + i * 0.016)] as Array[Vector3], 0.0095, WOOL, parent)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(-0.1, 0.03, side * 0.07), Vector3(0.09, 0.045, side * -0.05)] as Array[Vector3], 0.003, "#d8c8a0 r0.3", parent)
