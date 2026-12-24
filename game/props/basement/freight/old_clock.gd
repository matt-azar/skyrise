extends Prop
## The tall clock among the oversize goods, stopped at 9:40. Winding it makes it
## strike, once for every hour, and it stops again.


func _ready() -> void:
	handle("Wind the clock", Vector3(0.6, 1.3, 0.3), Vector3(0, 1.25, 0.2), func(_player: Player) -> void:
		sound("hotel_wind", Vector3(0, 1.6, 0.2), -8.0)
		var strikes := create_tween()
		strikes.tween_interval(1.6)
		for i: int in 3:
			strikes.tween_callback(func() -> void: sound("hotel_strike", Vector3(0, 1.4, 0), -6.0, 0.8))
			strikes.tween_interval(1.9)
		strikes.tween_callback(func() -> void: Captions.say(self, "It strikes three, and the hands stay at 9:40.")))
