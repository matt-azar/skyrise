class_name CasinoKenoChair
extends CasinoKenoDesk
## An armchair of the keno lounge. The writing arm has blank tickets and a crayon, and the
## cord beside it starts the next game.


func _ready() -> void:
	super()
	handle("Call the next game", Vector3(0.1, 0.16, 0.1), Vector3(0.42, 0.86, -0.18), func(_player: Player) -> void:
		sound("button", Vector3(0.42, 0.86, -0.18), -8.0)
		var house := parlor()
		if house != null:
			house.call_game())
