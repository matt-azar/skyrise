class_name DinerGrillWheel
extends Prop
## The order wheel over the pass. Every order hangs on it as a handwritten ticket, and
## Dot calls new ones out loud. The origin is the middle of the ring.

const RING := 0.17
const PLACES := 6
const TICKET := Vector2(0.1, 0.17)
const PAPER := "#dfead2 r0.9"

## The number of the order on each clip, or 0.
var clips: Array[int] = [0, 0, 0, 0, 0, 0]

var _wheel: Node3D
var _hung: Dictionary[int, Node3D] = {} # By order number
var _taken := 0
var _speed := 0.0
var _angle := 0.0
var _click := 0
var _voice: Voice
var _calls: Array[String] = []


func _ready() -> void:
	_wheel = pivot(Vector3.ZERO)
	var made := BowlingAssembly.new()
	const STEEL := "#c3c8cb r0.25 m0.9"
	var ring: Array[Vector3] = []
	for i: int in 33:
		ring.append(Vector3(sin(TAU * i / 32.0), 0, cos(TAU * i / 32.0)) * RING)
	made.tube(ring, 0.006, STEEL, 8)
	made.lathe([Vector2(0, -0.03), Vector2(0.026, -0.024), Vector2(0.034, 0.0), Vector2(0.026, 0.024), Vector2(0, 0.03)], Vector3.ZERO, "#c4202b r0.3")
	for i: int in PLACES:
		var a := TAU * i / PLACES
		var way := Vector3(sin(a), 0, cos(a))
		made.tube([way * 0.03, way * RING], 0.0035, STEEL, 6)
		made.box(Vector3(0.034, 0.022, 0.006), way * (RING + 0.004) + Vector3(0, -0.008, 0), STEEL, Vector3(0, rad_to_deg(a), 0))
	part(made.build(), Vector3.ZERO, _wheel)
	handle("Spin the wheel", Vector3(0.14, 0.16, 0.14), Vector3(0, 0.02, 0), func(_player: Player) -> void:
		_speed += 4.4
		sound("diner_grill_wheel", Vector3.ZERO, -8.0)
		set_process(true))
	_voice = Voice.add_to(self, Vector3(0, -0.3, 0.5), 2.0)
	_voice.earshot = 14.0
	_voice.said.connect(func(_line: String) -> void: _say_next())
	set_process(false)
	FloorManager.when_complete(_join)


func _join() -> void:
	var diner := Diner.of(self)
	if diner == null:
		return
	diner.changed.connect(show_orders)
	diner.restored.connect(show_orders)
	diner.ordered.connect(call_out)
	show_orders()


## "car:4" as "car 4".
static func place_name(place: String) -> String:
	return place.replace(":", " ").replace("_", " ")


## Hangs up new orders and takes down served ones.
func show_orders() -> void:
	var diner := Diner.of(self)
	if diner == null:
		return
	var waiting: Dictionary[int, Dictionary] = {}
	for order: Dictionary in diner.orders():
		waiting[int(order.number)] = order
	for number: int in _hung.keys():
		if not waiting.has(number):
			_hung[number].queue_free()
			_hung.erase(number)
			clips[clips.find(number)] = 0
			if _taken == number:
				_taken = 0
				var held := Hands.carried(self)
				if held != null and held.id == StringName("diner_ticket:%d" % number):
					held.title = "Ticket %d, served" % number
					var stamp := words("SERVED", 0.022, Vector3(0, 0.05, 0.003), Color("c4202b"), "bold", held)
					stamp.rotation.z = 0.3
					stamp.double_sided = false
					Hands.of(get_tree().get_first_node_in_group(&"player") as Player).describe()
	for number: int in waiting:
		if not _hung.has(number) and clips.has(0):
			var i := clips.find(0)
			clips[i] = number
			_hang(i, waiting[number])


func _hang(i: int, order: Dictionary) -> void:
	var number := int(order.number)
	var a := TAU * i / PLACES
	var spot := pivot(Vector3(sin(a), 0, cos(a)) * (RING + 0.009) + Vector3(0, -0.005, 0), _wheel)
	spot.rotation.y = a
	_hung[number] = spot
	var sheet := draw_ticket(order)
	sheet.name = "Sheet"
	spot.add_child(sheet)
	sheet.position.y = -TICKET.y / 2.0
	sheet.rotation.x = 0.06
	var use := handle("Take ticket %d, %s" % [number, place_name(order.place)], Vector3(TICKET.x, TICKET.y, 0.05), Vector3(0, -TICKET.y / 2.0, 0.01), func(player: Player) -> void: _take(number, player), spot)
	use.name = "Use"


func _take(number: int, player: Player) -> void:
	var hands := Hands.of(player)
	sound("diner_grill_ticket", Vector3(0, -0.1, 0), -8.0)
	var sheet := _hung[number].get_node(^"Sheet") as Node3D
	var use := _hung[number].get_node(^"Use") as Interactable
	if not sheet.visible: # Its place on the wheel
		if hands.item != null and hands.item.id == StringName("diner_ticket:%d" % number):
			hands.discard()
		_taken = 0
		sheet.show()
		use.prompt = "Take ticket %d, %s" % [number, place_name(_order(number).place)]
		return
	if _taken != 0 and _hung.has(_taken): # One at a time.
		(_hung[_taken].get_node(^"Sheet") as Node3D).show()
	if hands.item != null and String(hands.item.id).begins_with("diner_ticket"):
		hands.discard()
	_taken = number
	sheet.hide()
	use.prompt = "Hang ticket %d back up" % number
	var held := Held.new(StringName("diner_ticket:%d" % number), "Ticket %d" % number, Vector3(TICKET.x, 0.01, TICKET.y))
	var copy := draw_ticket(_order(number))
	copy.position.y = 0.0
	held.add_child(copy)
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.12, -0.12, 0.03)), Vector3(0.09, -0.07, -0.3))
	hands.take(held)


func _order(number: int) -> Dictionary:
	for order: Dictionary in Diner.of(self).orders():
		if int(order.number) == number:
			return order
	return {"number": number, "place": "", "items": [], "note": ""}


## A guest check, facing +Z, with its middle at the origin.
func draw_ticket(order: Dictionary) -> Node3D:
	var made := Node3D.new()
	var paper := BowlingAssembly.new()
	paper.box(Vector3(TICKET.x, TICKET.y, 0.0006), Vector3.ZERO, PAPER)
	paper.box(Vector3(TICKET.x - 0.01, 0.0008, 0.0002), Vector3(0, 0.055, 0.0005), "#c4202b r0.9")
	for i: int in 8:
		paper.box(Vector3(TICKET.x - 0.01, 0.0004, 0.0002), Vector3(0, 0.038 - i * 0.0135, 0.0005), "#9fbf9a r0.9")
	part(paper.build(), Vector3.ZERO, made)
	var lines := PackedStringArray()
	for item: String in order.items:
		lines.append(String(Diner.item(item).get("lingo", item)))
	if not String(order.get("note", "")).is_empty():
		lines.append("* " + String(order.note))
	var label := words("\n".join(lines), 0.0125, Vector3(-0.045, 0.051, 0.001), Color("23326b"), "hand", made)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.offset = Vector2.ZERO
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = 0.091 / label.pixel_size
	label.line_spacing = -6.0
	if lines.size() > 4:
		label.scale = Vector3.ONE * 0.78
		label.width /= 0.78
	var head := words(place_name(order.place).capitalize(), 0.017, Vector3(-0.045, 0.067, 0.001), Color("23326b"), "hand", made)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var number := words("%d" % int(order.number), 0.011, Vector3(0.045, 0.069, 0.001), Color("c4202b"), "typed", made)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for text: Label3D in [label, head, number]:
		text.double_sided = false
		text.visibility_range_end = 6.0
	return made


# --- Dot


func call_out(order: Dictionary) -> void:
	sound("diner_grill_ticket", Vector3.ZERO, -6.0)
	_speed += 1.2
	set_process(true)
	if _calls.size() > 8:
		return
	for item: String in order.items:
		if not Voice.text_of("diner_grill/call_" + item).is_empty():
			_calls.append("diner_grill/call_" + item)
	var place := "diner_grill/" + String(order.place).replace(":", "_")
	if not Voice.text_of(place).is_empty():
		_calls.append(place)
	if not _voice.is_speaking():
		_say_next()


func say(line: String) -> void:
	_calls.append("diner_grill/" + line)
	if not _voice.is_speaking():
		_say_next()


func _say_next() -> void:
	if not _calls.is_empty():
		_voice.speak(_calls.pop_front())


func _process(delta: float) -> void:
	_angle += _speed * delta
	_speed *= exp(-1.3 * delta)
	if _speed < 0.35: # It settles with a clip facing the cook.
		var home := roundf(_angle / (TAU / PLACES)) * TAU / PLACES
		_angle = lerpf(_angle, home, 1.0 - exp(-7.0 * delta))
		if absf(_angle - home) < 0.002:
			_angle = home
			_speed = 0.0
			set_process(false)
	_wheel.rotation.y = _angle
	var click := floori(_angle / (TAU / PLACES))
	if click != _click:
		_click = click
		sound("diner_grill_wheel", Vector3.ZERO, -16.0, 1.3)
	for number: int in _hung: # The tickets swing out.
		_hung[number].rotation.x = -minf(_speed * 0.09, 0.6)
