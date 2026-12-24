class_name HotelCloakCounter
extends Prop
## The cloakroom counter. Hand a ticket over and its coat comes along the rail.
##
## The guest's side is +Z. The rail comes in over the counter from behind.

const TOP := 1.04
const RAIL := 1.98
const HANG := Vector3(0, RAIL, -0.42)
const FAR := Vector3(0, RAIL, -4.2)

var out := 0 ## The number of the coat on the counter's rail, or 0.

var _coat: Node3D
var _use: Interactable
var _bell: Node3D
var _voice: Voice
var _searched := 0
var _busy := false


func _ready() -> void:
	_bell = pivot(Vector3(0.62, TOP, 0.12))
	lathe([Vector2(0.045, 0), Vector2(0.045, 0.008), Vector2(0.04, 0.012)], Vector3.ZERO, "hotel_walnut", _bell)
	lathe([Vector2(0.04, 0.014), Vector2(0.036, 0.034), Vector2(0.02, 0.05), Vector2(0.0001, 0.054)], Vector3.ZERO, "hotel_gold", _bell)
	cylinder(0.005, 0.012, Vector3(0, 0.06, 0), "chrome", _bell)
	handle("Ring the bell", Vector3(0.13, 0.12, 0.13), Vector3(0, 0.04, 0), func(_player: Player) -> void: ring(), _bell)
	_use = handle("Hand over a ticket", Vector3(0.5, 0.1, 0.4), Vector3(0, TOP + 0.05, 0.02), func(_player: Player) -> void: hand_over())
	_voice = Voice.add_to(self, Vector3(0, 1.4, -0.8), -4.0)


func ring() -> void:
	sound("order_bell", _bell.position, -6.0, 1.1)
	if Hands.has(self, "coat_ticket"):
		hand_over()
	elif out == 0 and not _busy:
		_voice.speak("hotel_ballroom/ticket_please")


func hand_over() -> void:
	if _busy:
		return
	var held := Hands.carried(self)
	if held == null or not String(held.id).begins_with("coat_ticket:"):
		_voice.speak("hotel_ballroom/ticket_please" if out == 0 else "hotel_ballroom/pockets")
		return
	var number := int(String(held.id).get_slice(":", 1))
	_hands().discard()
	sound("page", Vector3(0, TOP, 0), -10.0)
	fetch(number)


func fetch(number: int) -> void:
	_busy = true
	if _coat != null:
		await _send_back()
	out = number
	_searched = 0
	_coat = pivot(FAR)
	HotelCoat.hang(number, _coat)
	handle("Check the pockets", Vector3(0.5, 0.75, 0.3), Vector3(0, -0.5, 0.05), func(_player: Player) -> void: search(), _coat)
	sound("hotel_coat_rail", Vector3(0, RAIL, -1.5), -4.0)
	await _run(HANG)
	_busy = false
	var hotel := Hotel.of(self)
	if hotel != null:
		(hotel.memory.get_or_add("coats_fetched", []) as Array).append(number)
		hotel.tell(&"coat_ticket", {"number": number})
	fact("hotel_coat")
	if number == 17:
		_voice.speak("hotel_ballroom/your_coat")


## Each search finds the next thing.
func search() -> void:
	if _busy or _coat == null:
		return
	sound("hotel_coat", HANG + Vector3(0, -0.6, 0), -8.0)
	var kept: Dictionary = HotelCoat.KEPT.get(out, {"lines": ["Nothing."]})
	var finds: Array[Callable] = []
	for line: String in kept.lines:
		finds.append(func() -> void: Captions.say(self, line))
	if kept.has("read"):
		finds.append(func() -> void: _read(kept.read))
	if kept.has("give"):
		finds.append(func() -> void:
			var find := HotelCoat.make_find(kept.give)
			_hands().take(find)
			Captions.say(self, "%s. It was in the inside pocket." % find.title if kept.give == "key" else "An arcade token."))
	if _searched < finds.size():
		finds[_searched].call()
		_searched += 1
	else:
		Captions.say(self, "That is everything. The coat goes back on its rail.")
		_busy = true
		await _send_back()
		_busy = false


func _read(id: String) -> void:
	var note := Document.new()
	note.text = id
	add_child(note)
	note.position = Vector3(0, TOP + 0.01, 0.04)
	note.finished.connect(func() -> void:
		get_tree().create_timer(20.0, false).timeout.connect(note.queue_free))
	note.use(get_tree().get_first_node_in_group(&"player") as Player)


func _send_back() -> void:
	out = 0
	sound("hotel_coat_rail", Vector3(0, RAIL, -1.5), -8.0, 1.15)
	await _run(FAR)
	if _coat != null:
		_coat.queue_free()
		_coat = null


func _run(to: Vector3) -> void:
	var from := _coat.position
	var move := create_tween()
	move.tween_method(func(part_: float) -> void:
		_coat.position = from.lerp(to, smoothstep(0.0, 1.0, part_))
		_coat.rotation.x = sin(part_ * 21.0) * 0.07 * (1.0 - part_ * 0.6), 0.0, 1.0, 2.9)
	move.tween_property(_coat, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	await move.finished


func _hands() -> Hands:
	return Hands.of(get_tree().get_first_node_in_group(&"player") as Player)
