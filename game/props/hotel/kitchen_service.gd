class_name HotelService
extends Prop
## The rail where room service tickets wait. It also looks after trays left
## outside guest rooms: once nobody is looking, somebody eats what is on them.

signal changed

const GROUP := &"hotel_service"
const PLACES := 6
const SPACING := 0.17
const EATEN_AFTER := 45.0
const QUIET_AFTER := 200.0
const KEEP := 8
const THANKS: Dictionary[String, String] = {
	"2401": "It was hot.\nSee you soon.", "2402": "Ding dong.\nThank you.", "2403": "Leave the next one\nin the dark, please.",
	"2404": "Lovely.\nStill in the bath.", "2405": "Perfect.\nIVY", "2406": "Nobody is in this room.\nThank you.",
	"2407": "Both forks were used.", "2501": "Ta-da.", "2502": "Four minutes.\nThank you.", "2503": "Just right.\nNothing on it.",
	"2504": ".uoy knahT", "2505": "They woke up\nfor the cake.", "2506": "The same as tomorrow.", "2508": "You were hungry.", "2513": "Something small\nate the crusts.",
}

var tickets: Array[Dictionary] = []
var served := 0

var _trays: Array[Dictionary] = []
var _stands: Array[Node3D] = []
var _slips: Node3D
var _asked := 0
var _quiet := 0.0
var _arriving: Array[Dictionary] = []
var _held_back := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_slips = pivot(Vector3.ZERO)
	for i: int in 3:
		_ask()
	var timer := Timer.new()
	timer.autostart = true
	timer.timeout.connect(_tick)
	add_child(timer)
	FloorManager.when_complete(_connect)
	_show()


func _connect() -> void:
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"ordered":
				var dish := String(about.get("dish", ""))
				order(String(about.get("room", "")), dish, HotelFood.drink_in(dish)))


func capture() -> Variant:
	return {"tickets": tickets + _arriving, "served": served, "trays": _trays, "asked": _asked}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	tickets.assign((saved.tickets as Array).slice(0, PLACES).map(func(ticket: Dictionary) -> Dictionary: return ticket.duplicate(true)))
	_arriving.clear()
	served = int(saved.served)
	_asked = int(saved.asked)
	for stand: Node3D in _stands:
		stand.queue_free()
	_stands.clear()
	_trays.clear()
	for tray: Dictionary in saved.trays:
		_trays.append(tray.duplicate(true))
		_stand(_trays[-1])
	_show()


# --- Tickets


## Sends for something. The ticket turns up on the rail a moment later.
func order(room: String, dish: String, drink := "", words := "") -> void:
	var known := HotelFood.dish_in(dish)
	if known.is_empty():
		known = "eggs" if dish.is_empty() else dish
	if tickets.size() + _arriving.size() < PLACES + 2:
		_arriving.append({"room": room, "dish": known, "drink": drink, "words": words if not words.is_empty() else "By telephone."})


## The next thing on the usual list.
func ask_next() -> Dictionary:
	var want := HotelFood.WANTED[_asked % HotelFood.WANTED.size()].duplicate()
	_asked += 1
	return want


func _ask() -> void:
	tickets.append(ask_next())


func hang(ticket: Dictionary) -> bool:
	if tickets.size() >= PLACES:
		return false
	tickets.append(ticket)
	_show()
	return true


func _show() -> void:
	for slip: Node in _slips.get_children():
		slip.queue_free()
	for i: int in tickets.size():
		var ticket := tickets[i]
		var slip := pivot(Vector3((i - (PLACES - 1) / 2.0) * SPACING, 0, 0.02), _slips)
		slip.rotation = Vector3(0, 0, [0.02, -0.03, 0.01, 0.03, -0.015, 0.0][i])
		HotelFood.draw_ticket(slip, ticket)
		handle("Take the ticket for room " + String(ticket.room), Vector3(0.15, 0.21, 0.05), Vector3(0, -0.095, 0.0), func(player: Player) -> void:
			var carried := Hands.of(player).item
			if carried is HotelTray:
				if carried.data.has("ticket"):
					Captions.say(self, "That tray has a ticket.")
					return
				carried.data["ticket"] = ticket
				(carried as HotelTray).load_up()
				Hands.of(player).describe()
			else:
				Hands.of(player).take(HotelFood.held_ticket(ticket))
			tickets.erase(ticket)
			sound("page", _slips.position, -14.0, 1.4)
			_show.call_deferred(), slip)
	if tickets.size() < PLACES:
		handle("Hang the ticket up", Vector3(0.15, 0.2, 0.05), Vector3((tickets.size() - (PLACES - 1) / 2.0) * SPACING, -0.09, 0.02), func(player: Player) -> void:
			if Hands.has(self, "ticket") and hang(Hands.of(player).item.data.ticket):
				Hands.of(player).discard()
				sound("page", _slips.position, -14.0, 1.2)
			else:
				Captions.say(self, "Room for another ticket."), _slips)
	Blocks.light_from_probes(_slips)
	changed.emit()


func _tick() -> void:
	if tickets.size() < 3 and _arriving.is_empty():
		_quiet += 1.0
		if _quiet > QUIET_AFTER:
			_quiet = 0.0
			_arriving.append(ask_next())
	if not _arriving.is_empty() and tickets.size() < PLACES:
		_held_back += 1.0
		var hotel := Hotel.of(self)
		if _held_back > 10.0 or hotel == null or not hotel.is_watched(global_position + Vector3.DOWN * 0.1):
			_held_back = 0.0
			tickets.append(_arriving.pop_front())
			sound("order_bell", Vector3.ZERO, -6.0)
			_show()
	for i: int in _trays.size():
		_mind(i)


# --- Trays outside doors


## Called by a tray that was put down and lies still.
func set_down(tray: HotelTray, lying: Node3D) -> void:
	var hotel := Hotel.of(self)
	var room := HotelTray.room_at(hotel, lying.global_position)
	if room.is_empty() or tray.is_empty():
		return
	var ticket: Dictionary = tray.data.get("ticket", {})
	if not ticket.is_empty() and ticket.room != room:
		Captions.say(tray, "The ticket says %s. This is %s." % [ticket.room, room])
		return
	if not tray.data.has("dish") and not tray.data.has("drink"):
		return
	var at := to_local(lying.global_position)
	var record := {"at": [at.x, at.y, at.z], "yaw": lying.global_rotation.y - global_rotation.y, "data": tray.data, "room": room, "left": EATEN_AFTER}
	lying.queue_free()
	_trays.append(record)
	_stand(record)
	served += 1
	sound_at("hotel_china", lying.global_position)
	Captions.say(tray, "Room service for %s." % room)
	if hotel != null:
		hotel.tell(&"delivered", {"room": room, "dish": String((tray.data.get("dish", tray.data.get("drink")) as Dictionary).id)})
	fact("room_service")
	changed.emit()


func sound_at(id: String, point: Vector3) -> void:
	sound(id, to_local(point), -8.0)


func _stand(record: Dictionary) -> void:
	var stand := pivot(Vector3(record.at[0], record.at[1], record.at[2]))
	stand.rotation.y = record.yaw
	_stands.append(stand)
	var tray := HotelTray.new(record.data)
	stand.add_child(tray)
	Blocks.light_from_probes(tray)
	var take := handle("Pick up the finished tray" if tray.is_eaten() else "Take the tray back", Vector3(0.54, 0.16, 0.37), Vector3(0, 0.08, 0), func(player: Player) -> void:
		var which := _stands.find(stand)
		if which < 0:
			return
		var data: Dictionary = _trays[which].data
		_trays.remove_at(which)
		_stands.remove_at(which)
		stand.queue_free()
		if not data.get("eaten", false):
			served = maxi(served - 1, 0)
			changed.emit()
		var taken := HotelTray.new(data)
		Hands.of(player).take(taken)
		sound_at("hotel_china", stand.global_position)
		if taken.is_eaten():
			Captions.say(self, String(data.get("thanks", "Thank you.")).replace("\n", " ")), stand)
	take.name = "Take"


## Time passes for one tray. It is only eaten behind the player's back.
func _mind(which: int) -> void:
	var record := _trays[which]
	if record.data.get("eaten", false):
		return
	record.left = float(record.left) - 1.0
	var hotel := Hotel.of(self)
	var stand := _stands[which]
	if record.left > 0.0 or hotel == null or hotel.is_watched(stand.global_position + Vector3.UP * 0.1) or HotelFood.is_near(stand, 4.0):
		return
	finish(which)


## Somebody has eaten it. The tray stays, with a note.
func finish(which: int) -> void:
	var record := _trays[which]
	record.data["thanks"] = _thanks(record.data, record.room)
	record.data["eaten"] = true
	_stands[which].queue_free()
	_stands.remove_at(which)
	_trays.remove_at(which)
	_trays.append(record)
	_stand(record)
	if _trays.size() > KEEP and _trays[0].data.get("eaten", false):
		_trays.pop_front()
		(_stands.pop_front() as Node3D).queue_free()
	changed.emit()


func trays() -> Array[Dictionary]:
	return _trays


func stand_of(which: int) -> Node3D:
	return _stands[which]


static func _thanks(data: Dictionary, room: String) -> String:
	var ticket: Dictionary = data.get("ticket", {})
	var dish: Dictionary = data.get("dish", {})
	var done := float(dish.get("done", 1.0))
	if ticket.is_empty():
		return "We did not order this.\nThank you."
	if HotelFood.DISHES.has(ticket.dish) and dish.get("id", "") != ticket.dish:
		return "Not what we asked for.\nIt was better."
	if room == "2405" and dish.id == "toast":
		return "Just right.\nIVY" if done > 1.3 else "Browner next time.\nIVY"
	if done > 1.45:
		return "Very brown.\nWe like it brown."
	if done < 0.75:
		return "A little early.\nSo were we."
	if HotelFood.DRINKS.has(ticket.drink) and (data.get("drink", {}) as Dictionary).get("id", "") != ticket.drink:
		return "The wrong cup.\nThe right idea."
	if not data.get("cover", false) and dish.id != "plate":
		return "It came without\nits hat. Thank you."
	if not data.get("garnish", false) and dish.id != "plate":
		return "We missed the parsley.\nThank you."
	return THANKS.get(room, "Thank you.")
