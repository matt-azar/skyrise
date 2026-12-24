extends Prop
## The brass box by the auditorium door. It takes tickets and keeps count.

const HOUSE := 143 # One short of every seat.

var inside := HOUSE

var _count: Label3D
var _slot: Interactable


func _ready() -> void:
	remember()
	words("TICKETS", 0.045, Vector3(0, 0.88, 0.141), Color(0.1, 0.05, 0.03), "deco")
	words("IN THE HOUSE", 0.024, Vector3(0, 0.76, 0.141), Color(0.1, 0.05, 0.03), "typed")
	_count = words("", 0.062, Vector3(0, 0.695, 0.1425), Color(0.95, 0.9, 0.78), "typed")
	_slot = handle("", Vector3(0.32, 0.4, 0.32), Vector3(0, 0.92, 0), _use)
	Blocks.light_from_probes(self)
	_update()


func _use(player: Player) -> void:
	if not Hands.has(self, "ticket"):
		Captions.say(self, "Tickets, please." if inside == HOUSE else "The box has your ticket. It rattles.")
		return
	Hands.of(player).discard()
	Hands.of(player).take(TicketBooth.ticket(true))
	sound("splice", Vector3(0, 1.05, 0), -4.0)
	sound("foley_ratchet", Vector3(0, 0.7, 0), -14.0, 1.6)
	fact("ticket_torn")
	if inside == HOUSE:
		inside += 1
		Captions.say(self, "144 in the house. Every seat is taken.")
	_update()


func _update() -> void:
	_count.text = "%04d" % inside


func _process(_delta: float) -> void:
	_slot.prompt = "Put your ticket in the box" if Hands.has(self, "ticket") else "Ticket box"


func capture() -> Variant:
	return inside


func restore(state: Variant) -> void:
	inside = int(state)
	_update()
