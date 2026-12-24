class_name CasinoLoungeGriddle
extends Prop
## The griddle and the pass. Ring the bell and Cookie's voice calls an order for two eggs, in
## the old way. Crack them, turn them or don't, and put them up.
##
## The origin is on the floor under the middle of the griddle, whose cook stands at +Z.

signal put_up(right: bool)

const TOP := 0.93
const SPOTS := 3
## What the ticket says, whether they are turned, and how done the last side should be.
const ORDERS: Array[Array] = [
	["Adam and Eve, eyes open", false, 0.7, 1.6, "Two eggs, sunny side up"],
	["Two hen fruit, over easy", true, 0.25, 0.95, "Two eggs, turned, cooked briefly"],
	["Wreck a pair of tires", true, 1.0, 2.2, "Two eggs, turned, cooked hard"],
	["Blindfold a couple", false, 1.1, 2.0, "Two eggs, not turned, well done"],
]
const FIRST_SIDE := 7.0 # Seconds until a side is done.
const OTHER_SIDE := 6.0

var order := -1
var filled := 0
var eggs: Array[Dictionary] = [{}, {}, {}] ## {"done", "turned", "over"} for each pair on the heat.

var _nodes: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _looks: Array[String] = ["", "", ""]
var _sizzle: AudioStreamPlayer3D
var _ticket: Label3D
var _paper: Node3D
var _voice: Voice
var _bell: Node3D


func _ready() -> void:
	remember()
	for i: int in SPOTS:
		_nodes.append(pivot(Vector3(-0.52 + i * 0.52, TOP + 0.004, 0.02)))
		_handles.append(handle("Crack two eggs", Vector3(0.46, 0.14, 0.52), _nodes[i].position + Vector3(0, 0.06, 0), func(player: Player) -> void: work(i, player)))
	_bell = pivot(Vector3(1.0, TOP + 0.02, 0.18))
	lathe([Vector2(0, 0), Vector2(0.04, 0), Vector2(0.042, 0.006), Vector2(0.03, 0.03), Vector2(0.012, 0.042), Vector2(0, 0.043)], Vector3.ZERO, "chrome", _bell)
	cylinder(0.006, 0.014, Vector3(0, 0.048, 0), "pent_brass", _bell)
	handle("Ring for an order", Vector3(0.18, 0.16, 0.18), _bell.position + Vector3(0, 0.04, 0), func(_player: Player) -> void: ring())
	_paper = pivot(Vector3(0.62, 1.52, -0.3))
	box(Vector3(0.36, 0.2, 0.003), Vector3(0, 0, 0), "#f2ead2 r0.9 g0.15", _paper)
	_ticket = words("", 0.024, Vector3(0, 0, 0.003), Color("1b2340"), "typed", _paper)
	_ticket.width = 0.32 / _ticket.pixel_size
	_ticket.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sizzle = loop("loop_sizzle", Vector3(0, TOP, 0), -14.0, 9.0)
	_voice = Voice.add_to(self, Vector3(0, 1.8, -0.2))
	set_process(false)
	_show()


func capture() -> Variant:
	return {"order": order, "filled": filled, "eggs": eggs}


func restore(state: Variant) -> void:
	order = int(state.get("order", -1))
	filled = int(state.get("filled", 0))
	var old: Array = state.get("eggs", eggs)
	for i: int in SPOTS:
		eggs[i] = (old[i] as Dictionary).duplicate()
	_show()


func ring() -> void:
	sound("desk_bell", _bell.position, -4.0)
	if order < 0:
		order = (filled + 1) % ORDERS.size()
	_voice.speak("casino_lounge/order_%d" % (order + 1))
	_show()


## Whatever the next thing is for the eggs on this part of the griddle.
func work(i: int, player: Player) -> void:
	var pair := eggs[i]
	if pair.is_empty():
		eggs[i] = {"done": 0.0, "turned": false, "over": 0.0}
		sound("crack", _nodes[i].position, -6.0)
		sound("crack", _nodes[i].position, -8.0, 1.15)
	elif _can_turn(pair):
		pair.turned = true
		sound("casino_lounge_scoop", _nodes[i].position, -8.0, 1.3)
	elif not pair.turned and float(pair.done) < 0.55:
		Captions.say(self, "The eggs are not ready to turn yet.", 3.0)
	else:
		_plate(i, player)
	_show()


## Eggs can be turned once they let go. When nobody has ordered, not turning them soon leaves them sunny.
func _can_turn(pair: Dictionary) -> bool:
	if pair.turned or float(pair.done) < 0.55:
		return false
	return float(pair.done) < 0.85 if order < 0 else bool(ORDERS[order][1])


func _plate(i: int, player: Player) -> void:
	var pair := eggs[i]
	if CasinoLoungePlate.in_hand(player) != null:
		if CasinoLoungePlate.add(player, "eggs", self):
			eggs[i] = {}
		return
	if order < 0:
		Captions.say(self, "You need a plate for these, or an order. Ring the bell for an order.")
		return
	var wanted: Array = ORDERS[order]
	var done := float(pair.over if pair.turned else pair.done)
	var right: bool = bool(pair.turned) == bool(wanted[1]) and done >= float(wanted[2]) and done <= float(wanted[3])
	eggs[i] = {}
	sound("desk_bell", _bell.position, -8.0, 1.1)
	if right:
		filled += 1
		order = -1
		Casino.pay(self, 3)
		_voice.speak("casino_lounge/order_up_%d" % (1 + filled % 2))
		Casino.book(self, "lounge")["orders"] = filled
	else:
		Captions.say(self, "The order was sent back: %s" % ("the eggs should have been turned." if bool(wanted[1]) and not pair.turned else "the eggs should not have been turned." if pair.turned and not bool(wanted[1]) else "the eggs were undercooked." if done < float(wanted[2]) else "the eggs were overcooked."))
	put_up.emit(right)


func _show() -> void:
	var frying := false
	for i: int in SPOTS:
		var pair := eggs[i]
		var look := ""
		if not pair.is_empty():
			frying = true
			look = "%s %.1f" % [pair.turned, float(pair.over if pair.turned else pair.done)]
		if look != _looks[i]:
			_looks[i] = look
			for old: Node in _nodes[i].get_children():
				old.queue_free()
			for k: int in 0 if pair.is_empty() else 2:
				var egg := HotelFood.egg(_nodes[i], minf(float(pair.done), 1.9))
				egg.position = Vector3(0.07 * (k * 2 - 1), 0.0, 0.02 * k)
				egg.scale = Vector3.ONE * 1.15
				if pair.turned:
					egg.rotation.x = PI
					egg.position.y = 0.012
			Blocks.light_from_probes(_nodes[i])
		var words_now := "Crack two eggs"
		if not pair.is_empty():
			if pair.turned:
				words_now = "Put them up: %s" % ("barely set" if float(pair.over) < 0.95 else "hard" if float(pair.over) < 2.2 else "very hard")
			elif float(pair.done) < 0.55:
				words_now = "Eggs, still running"
			elif _can_turn(pair):
				words_now = "Turn them"
			else:
				words_now = "Put them up: %s" % ("sunny" if float(pair.done) < 1.1 else "well done" if float(pair.done) < 2.0 else "very brown")
		_handles[i].prompt = words_now
	if frying != _sizzle.playing:
		if frying:
			_sizzle.play()
		else:
			_sizzle.stop()
	set_process(frying)
	_paper.visible = order >= 0
	if order >= 0:
		_ticket.text = "\"%s\"\n%s" % [ORDERS[order][0], ORDERS[order][4]]


func _process(delta: float) -> void:
	for pair: Dictionary in eggs:
		if pair.is_empty():
			continue
		if pair.turned:
			pair.over = minf(float(pair.over) + delta / OTHER_SIDE, 3.0)
		else:
			pair.done = minf(float(pair.done) + delta / FIRST_SIDE, 3.0)
	_show()
