class_name AirportPass
extends AirportCard
## A boarding pass from the check-in printer. The reader at gate D4 takes it.

var ticket: Dictionary


func _init(new_ticket: Dictionary) -> void:
	ticket = new_ticket
	super(&"airport_pass", "Boarding pass", Vector2(0.2, 0.082), "#efeadb", [
		["ORDINARY AIR LINES", "sign", 0.011, Vector2(-0.05, 0.03), "7a2f2a"],
		["TO  " + String(ticket.to), "sign", 0.0145, Vector2(-0.03, 0.012), "1d1f22"],
		["FLIGHT %s     GATE D4     SEAT %s" % [ticket.flight, ticket.seat], "typed", 0.0082, Vector2(-0.03, -0.006), "1d1f22"],
		["BOARDS 3:40   DEPARTS 3:40   ARRIVES 3:40", "typed", 0.0068, Vector2(-0.03, -0.018), "1d1f22"],
		["PASSENGER: 1", "typed", 0.0068, Vector2(-0.062, -0.031), "1d1f22"],
		["D4", "sign", 0.03, Vector2(0.078, 0.008), "1d1f22"],
		["|||| ||| || |||||", "sign", 0.012, Vector2(0.078, -0.022), "1d1f22"]])
	Blocks.add_mesh(self, "Stripe", Blocks.box_mesh(Vector3(0.0016, 0.0012, 0.082), "#b9a98a"), Vector3(0.055, 0.0012, 0))
