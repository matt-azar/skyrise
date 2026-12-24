extends Prop
## The coffee urn. It holds sixty cups and has never been seen to be filled.

var cups := 0

var _stream: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	_stream = cylinder(0.004, 0.1, Vector3(0, 0.13, 0.19), "#3a1c0c r0.1")
	_stream.hide()
	HotelFood.steam(self, Vector3(0, 0.62, 0), 0.04, 6, 0.14)
	handle("Draw a cup of coffee", Vector3(0.36, 0.6, 0.4), Vector3(0, 0.3, 0.04), _draw)


func capture() -> Variant:
	return {"cups": cups}


func restore(state: Variant) -> void:
	cups = int(state.get("cups", 0))


func _draw(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var cup := pivot(Vector3(0, 0.012, 0.19))
	HotelFood.draw_drink(cup, {"id": "cup"})
	_stream.show()
	sound("hotel_pour", Vector3(0, 0.1, 0.2), -8.0)
	await get_tree().create_timer(1.4, false).timeout
	_stream.hide()
	cup.queue_free()
	_busy = false
	cups += 1
	if is_instance_valid(player) and player.is_inside_tree():
		HotelFood.swap(player, HotelFood.held_drink("coffee"))
