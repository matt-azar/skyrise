extends Prop
## The menu board: what is on tonight, and how many trays have gone up.

var _count: Label3D
var _names: Label3D


func _ready() -> void:
	var chalk := Color("ece4d0")
	words("TONIGHT", 0.13, Vector3(0, 0.56, 0.032), Color("e0b860"), "deco")
	words("Fried eggs, any number\nToast, any color\nMushroom soup, always\nChocolate cake\nOne warm plate", 0.066, Vector3(-0.32, 0.17, 0.032), chalk, "hand")
	words("Coffee\nTea\nMilk", 0.066, Vector3(0.5, 0.26, 0.032), chalk, "hand")
	words("Parsley on everything.", 0.05, Vector3(-0.32, -0.2, 0.032), Color("9ac088"), "hand")
	_count = words("", 0.07, Vector3(0.0, -0.36, 0.032), Color("e0b860"), "hand")
	_names = words("", 0.05, Vector3(0.0, -0.5, 0.032), chalk, "hand")
	FloorManager.when_complete(_connect)


func _connect() -> void:
	var services := get_tree().get_nodes_in_group(HotelService.GROUP)
	if services.is_empty():
		return
	var service := services[0] as HotelService
	service.changed.connect(func() -> void: _show(service))
	_show(service)


func _show(service: HotelService) -> void:
	_count.text = "Trays up tonight:  %d" % service.served
	_names.text = "Waiting:  " + ", ".join(service.tickets.map(func(ticket: Dictionary) -> String: return ticket.room)) if not service.tickets.is_empty() else "Nobody waiting. Sit down."
