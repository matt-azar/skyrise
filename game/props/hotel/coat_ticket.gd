class_name HotelCoatTicket
extends Prop
## A coat ticket somebody left lying about. It is back in its place on another
## visit unless its coat has been fetched.

@export var number := 31


func _ready() -> void:
	HotelCoat.draw_ticket(self, number)
	var hold := handle("Take coat ticket %d" % number, Vector3(0.12, 0.05, 0.14), Vector3(0, 0.02, 0), _take)
	hold.name = "Hold"
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.restored.connect(_check)
		if hotel.is_restored:
			_check()


func _check() -> void:
	if (Hotel.of(self).memory.get("coats_fetched", []) as Array).any(func(done: Variant) -> bool: return int(done) == number):
		queue_free()


func _take(player: Player) -> void:
	Hands.of(player).take(HotelCoat.make_ticket(number))
	sound("page", Vector3.ZERO, -14.0, 1.3)
	queue_free()
