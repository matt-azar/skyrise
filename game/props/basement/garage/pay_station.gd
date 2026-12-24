extends Prop
## Pays for a ticket, facing +Z. What it asks for keeps growing.

const TicketMachine := preload("res://game/props/basement/garage/ticket_machine.gd")
const SINCE := 315532800 # January 1, 1980.

var _screen: Label3D
var _paying := false


func _ready() -> void:
	rounded(Vector3(0.72, 1.62, 0.42), 0.04, Vector3(0, 0.81, 0), "#b3482a r0.5")
	box(Vector3(0.76, 0.08, 0.46), Vector3(0, 0.04, 0), "#2a2a2a r0.8")
	box(Vector3(0.6, 0.2, 0.02), Vector3(0, 1.44, 0.21), "#f2e6c6 r0.5")
	words("PAY HERE", 0.12, Vector3(0, 1.44, 0.222), Color("b3230f"), "bold")
	box(Vector3(0.52, 0.17, 0.02), Vector3(0, 1.2, 0.21), "#0b120c r0.2")
	_screen = words("", 0.042, Vector3(0, 1.2, 0.223), Color("ffb03a"), "terminal")
	box(Vector3(0.15, 0.02, 0.02), Vector3(-0.15, 1.0, 0.21), "#0b0b0b r0.8")
	words("TICKET", 0.026, Vector3(-0.15, 1.035, 0.213), Color("f2e6c6"), "sign")
	cylinder(0.05, 0.012, Vector3(0.16, 1.01, 0.212), "chrome").rotation.x = PI / 2.0
	box(Vector3(0.006, 0.05, 0.02), Vector3(0.16, 1.01, 0.216), "#0b0b0b r0.8")
	words("QUARTERS", 0.026, Vector3(0.16, 1.085, 0.213), Color("f2e6c6"), "sign")
	box(Vector3(0.3, 0.16, 0.03), Vector3(0.12, 0.6, 0.2), "#0b0b0b r0.7")
	Blocks.add_shape(self, "Body", Vector3(0.72, 1.62, 0.42), Vector3(0, 0.81, 0))
	handle("Put the ticket in", Vector3(0.6, 0.6, 0.12), Vector3(0, 1.1, 0.23), _on_used)
	Blocks.light_from_probes(self)
	Basement.of(self).power_changed.connect(func(_on: bool) -> void: _idle())
	_idle()


func _idle() -> void:
	_screen.text = "INSERT TICKET" if Basement.of(self).power() else ""


func _on_used(player: Player) -> void:
	if _paying or not Basement.of(self).power():
		return
	var held := Hands.carried(self)
	if held == null or held.id != TicketMachine.TICKET:
		sound("garage_click", Vector3(0, 1.0, 0.2), -8.0)
		Captions.say(self, "It wants a ticket. The machine is by the street ramp.")
		return
	if held.data.get("paid", false):
		_screen.text = "PAID. GOOD NIGHT"
		return
	_paying = true
	sound("garage_ticket", Vector3(0, 1.0, 0.2), -4.0)
	var hours := maxi(int(Time.get_unix_time_from_system() - SINCE) / 3600, 1)
	_screen.text = "%s HOURS" % _grouped(hours)
	await get_tree().create_timer(1.6).timeout
	_screen.text = "$ %s.95" % _grouped(int(hours * 1.4))
	await get_tree().create_timer(2.2).timeout
	sound("garage_coins", Vector3(0.1, 0.6, 0.2), -2.0)
	_screen.text = "OR ONE QUARTER"
	await get_tree().create_timer(1.6).timeout
	_screen.text = "THANK YOU, IVY"
	held.data["paid"] = true
	if is_instance_valid(player) and Hands.of(player).item == held:
		held.title = "Paid parking ticket"
		Hands.of(player).describe()
	fact("garage/paid")
	await get_tree().create_timer(2.4).timeout
	_paying = false
	_idle()


static func _grouped(number: int) -> String:
	var digits := str(number)
	var made := ""
	for i: int in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			made += ","
		made += digits[i]
	return made
