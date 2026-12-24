class_name HotelTray
extends Held
## A silver tray and everything on it. `load_up` draws what `data` says:
## {"dish": {...}, "drink": {...}, "garnish": bool, "cover": bool, "ticket": {...}}.
## Set down by a guest's door, it counts as delivered.

const DOOR_REACH := 2.3

var _things: Node3D
var _cover: Node3D
var _checked := Vector3.INF


func _init(contents: Dictionary = {}) -> void:
	super(&"tray", "Tray", Vector3(0.54, 0.05, 0.37))
	pose = Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(0, -0.33, -0.56))
	mass = 1.2
	data = contents
	HotelFood.soft(self, Vector3(0.5, 0.008, 0.34), 0.004, Vector3(0, 0.006, 0), "#cfcbbf r0.22 m0.65")
	var half := Vector2(0.255, 0.175)
	HotelFood.bar(self, [Vector3(-half.x, 0.014, -half.y + 0.03), Vector3(-half.x + 0.03, 0.014, -half.y), Vector3(half.x - 0.03, 0.014, -half.y), Vector3(half.x, 0.014, -half.y + 0.03),
			Vector3(half.x, 0.014, half.y - 0.03), Vector3(half.x - 0.03, 0.014, half.y), Vector3(-half.x + 0.03, 0.014, half.y), Vector3(-half.x, 0.014, half.y - 0.03), Vector3(-half.x, 0.014, -half.y + 0.03)], 0.007, "#cfcbbf r0.22 m0.65")
	for side: float in [-1.0, 1.0]:
		HotelFood.bar(self, [Vector3(side * 0.255, 0.016, -0.07), Vector3(side * 0.285, 0.024, -0.05), Vector3(side * 0.285, 0.024, 0.05), Vector3(side * 0.255, 0.016, 0.07)], 0.007, "hotel_gold")
	load_up()


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.autostart = true
	timer.timeout.connect(_look_around)
	add_child(timer)


func is_empty() -> bool:
	return not data.has("dish") and not data.has("drink") and not data.has("ticket")


func is_eaten() -> bool:
	return data.get("eaten", false)


## Draws the tray again after `data` changed.
func load_up() -> void:
	if _things != null:
		_things.free()
	_things = Node3D.new()
	add_child(_things)
	_cover = null
	var eaten := is_eaten()
	var napkin := HotelFood.soft(_things, Vector3(0.055, 0.006, 0.16) if not eaten else Vector3(0.09, 0.03, 0.08), 0.003 if not eaten else 0.014, Vector3(-0.2, 0.014, 0.02) if not eaten else Vector3(-0.17, 0.02, 0.09), "#ece5d6 r0.95")
	napkin.rotation.y = 0.0 if not eaten else 0.7
	for i: int in 2:
		var fork := HotelFood.box(_things, Vector3(0.008 + 0.006 * i, 0.002, 0.15), Vector3(-0.208 + 0.018 * i, 0.019, 0.02) if not eaten else Vector3(-0.05 + 0.03 * i, 0.03, 0.02), "#dcd8cc r0.2 m0.6")
		fork.rotation.y = 0.0 if not eaten else 0.5 + 0.2 * i
	if data.has("dish"):
		var spot := Node3D.new()
		spot.position = Vector3(-0.035, 0.011, 0)
		_things.add_child(spot)
		HotelFood.draw(spot, (data.dish as Dictionary).merged({"eaten": eaten}))
		if data.get("garnish", false) and not eaten:
			HotelFood.parsley(spot, Vector3(0.07, 0.016, -0.055))
		if data.get("garnish", false) and eaten: # Nobody eats the parsley.
			HotelFood.parsley(spot, Vector3(0.05, 0.014, 0.05))
	if data.has("drink"):
		var spot := Node3D.new()
		spot.position = Vector3(0.18, 0.011, -0.085)
		_things.add_child(spot)
		HotelFood.draw_drink(spot, (data.drink as Dictionary).merged({"eaten": eaten}))
	if data.has("ticket"):
		var spot := Node3D.new()
		spot.transform = Transform3D(Basis(Vector3.UP, -0.12) * Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0.175, 0.013, -0.02)).scaled_local(Vector3.ONE * 0.85)
		_things.add_child(spot)
		if eaten:
			HotelFood.box(spot, Vector3(0.15, 0.1, 0.0012), Vector3(0, -0.11, 0), "#f6f0de r0.95")
			HotelFood.paper(spot, String(data.get("thanks", "Thank you.")), 0.013, Vector3(0, -0.11, 0.0012), Color("2c3a72"), "hand")
		else:
			HotelFood.draw_ticket(spot, data.ticket)
	if data.get("cover", false):
		_cover = Node3D.new()
		_cover.position = Vector3(-0.035, 0.012, 0)
		_things.add_child(_cover)
		cover_mesh(_cover)
		if eaten: # Set aside, leaning on its rim.
			_cover.position = Vector3(0.17, 0.012, 0.03)
			_cover.scale = Vector3.ONE * 0.75
	_name()
	if is_inside_tree():
		Blocks.light_from_probes(_things)


static func cover_mesh(root: Node3D) -> void:
	HotelFood.turned(root, [0.142, 0.0, 0.146, 0.003, 0.139, 0.008, 0.136, 0.05, 0.115, 0.088, 0.075, 0.112, 0.0, 0.122], Vector3.ZERO, "#d8d4c8 r0.16 m0.65", 40)
	HotelFood.turned(root, [0.006, 0.12, 0.006, 0.13, 0.016, 0.138, 0.012, 0.15, 0.0, 0.153], Vector3.ZERO, "hotel_gold", 16)


func _name() -> void:
	var on_it: String = HotelFood.title_of(data.dish).to_lower() if data.has("dish") else ""
	if is_eaten():
		title = "Finished tray"
		verb = "Read the note"
	else:
		title = "Tray" if on_it.is_empty() else "Tray, " + on_it
		verb = "Look under the cover" if _cover != null else "Read the ticket" if data.has("ticket") else ""
	on_use = _use


func _use(player: Player) -> void:
	if is_eaten():
		Captions.say(player, String(data.get("thanks", "Thank you.")).replace("\n", " "))
		return
	if _cover != null:
		var under: String = HotelFood.title_of(data.dish) if data.has("dish") else "Nothing"
		Sounds.play(player.camera, "hotel_cloche", Vector3(0, -0.2, -0.4), -12.0)
		Captions.say(player, under + "." + (" For room %s." % data.ticket.room if data.has("ticket") else ""))
		var lift := create_tween()
		lift.tween_property(_cover, "position", Vector3(0.03, 0.17, -0.06), 0.3).set_trans(Tween.TRANS_SINE)
		lift.parallel().tween_property(_cover, "rotation:x", 0.5, 0.3)
		lift.tween_interval(1.4)
		lift.tween_property(_cover, "position", Vector3(-0.035, 0.012, 0), 0.3).set_trans(Tween.TRANS_SINE)
		lift.parallel().tween_property(_cover, "rotation:x", 0.0, 0.3)
	elif data.has("ticket"):
		Captions.say(player, HotelFood.ticket_words(data.ticket))


## Lying still outside a guest room, the tray has been delivered.
func _look_around() -> void:
	var lying := get_parent() as RigidBody3D
	if lying == null or is_eaten() or lying.linear_velocity.length() > 0.05 or _checked.distance_to(lying.global_position) < 0.05:
		return
	_checked = lying.global_position
	var services := get_tree().get_nodes_in_group(HotelService.GROUP)
	if not services.is_empty():
		(services[0] as HotelService).set_down(self, lying)


## The number of the guest room this point is in or in front of, or "".
static func room_at(hotel: Hotel, point: Vector3) -> String:
	if hotel == null:
		return ""
	var inside := hotel.place_of(point + Vector3.UP * 0.1).trim_prefix("room_")
	if Hotel.data().rooms.has(inside):
		return inside
	for number: String in Hotel.data().rooms:
		var door := hotel.get_parent().get_node_or_null(NodePath("Generated/Walls/" + String(Hotel.room(number).get("door", "-")))) as Node3D
		if door != null and absf(door.global_position.y - point.y) < 1.4 and Vector2(door.global_position.x - point.x, door.global_position.z - point.z).length() < DOOR_REACH:
			return number
	return ""
