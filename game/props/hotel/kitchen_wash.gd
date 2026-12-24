extends Prop
## Where finished trays go. Leave one by the suds, and when nobody is looking
## the dishes end up clean on the rack.

var waiting := 0
var clean := 5

var _pile: Node3D
var _rack: Node3D


func _ready() -> void:
	remember()
	_pile = pivot(Vector3(-0.42, 0, 0))
	_rack = pivot(Vector3(0.42, 0.02, 0))
	for i: int in 13:
		tube([Vector3(0.12 + i * 0.05, 0.02, -0.12), Vector3(0.12 + i * 0.05, 0.1, -0.06), Vector3(0.12 + i * 0.05, 0.02, 0.0)], 0.003, "chrome")
	tube([Vector3(0.1, 0.018, -0.13), Vector3(0.74, 0.018, -0.13), Vector3(0.74, 0.018, 0.13), Vector3(0.1, 0.018, 0.13), Vector3(0.1, 0.018, -0.13)], 0.005, "chrome")
	handle("Dirty dishes", Vector3(0.62, 0.35, 0.45), Vector3(-0.42, 0.17, 0), func(player: Player) -> void:
		var held := Hands.of(player).item
		if held is HotelTray or (held != null and (held.id == &"cup" or held.id == &"plate" or held.id == &"bowl")):
			var thanks := String(held.data.get("thanks", ""))
			Hands.of(player).discard()
			waiting = mini(waiting + 1, 6)
			sound("hotel_china", _pile.position, -4.0, 0.9)
			Captions.say(self, "Leave them. Somebody always does them." if thanks.is_empty() else "The note goes on the board with the others.")
			_show()
		else:
			Captions.say(self, "Dirty dishes go here. They never stay long."))
	handle("Clean dishes", Vector3(0.68, 0.3, 0.4), Vector3(0.42, 0.15, 0), func(player: Player) -> void:
		if clean <= 0:
			Captions.say(self, "All put away.")
			return
		clean -= 1
		Hands.of(player).take(HotelSupply.make("plate"))
		sound("hotel_china", _rack.position, -12.0)
		_show())
	var timer := Timer.new()
	timer.wait_time = 8.0
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var hotel := Hotel.of(self)
		if waiting > 0 and hotel != null and not hotel.is_watched(global_position + Vector3.UP * 0.1):
			waiting -= 1
			clean = mini(clean + 2, 12)
			sound("hotel_china", Vector3.ZERO, -16.0, 1.2)
			_show())
	add_child(timer)
	_show()


func capture() -> Variant:
	return {"waiting": waiting, "clean": clean}


func restore(state: Variant) -> void:
	waiting = int((state as Dictionary).waiting)
	clean = int((state as Dictionary).clean)
	_show()


func _show() -> void:
	for old: Node in _pile.get_children() + _rack.get_children():
		old.queue_free()
	for i: int in waiting * 2 + 2:
		var plate := pivot(Vector3(0.012 * sin(i * 2.4), 0.02 * i, 0.012 * cos(i * 1.9)), _pile)
		plate.rotation = Vector3(0.03 * sin(i), i, 0.03 * cos(i))
		HotelFood.draw(plate, {"id": ["eggs", "cake", "toast"][i % 3], "eaten": true})
	for i: int in clean:
		var plate := pivot(Vector3(-0.29 + 0.05 * i, 0.115, -0.03), _rack)
		plate.rotation.z = PI / 2.0 - 0.12
		HotelFood.plate(plate)
	Blocks.light_from_probes(self)
