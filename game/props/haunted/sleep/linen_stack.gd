extends HauntedSleep
## Clean sheets to take one of, and to put one back on.

const LINES: Array[String] = ["Ironed linen, marked M & D."]

var _taken := 0


func _ready() -> void:
	handle("Take a sheet", Vector3(0.46, 0.3, 0.36), Vector3(0, 0.14, 0), func(player: Player) -> void:
		sound("hotel_sheet", Vector3(0, 0.2, 0), -14.0, 1.1)
		if Hands.has(self, "sheet"):
			Hands.of(player).discard()
			return
		Hands.of(player).take(HotelSupply.make("sheet"))
		say_next(LINES, _taken)
		_taken += 1)
