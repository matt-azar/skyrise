extends Prop
## A clipboard on a hook, with the makers' log on it.

func _ready() -> void:
	rounded(Vector3(0.25, 0.34, 0.012), 0.005, Vector3(0, -0.01, -0.008), "#5b4a38 r0.7")
	rounded(Vector3(0.1, 0.03, 0.02), 0.006, Vector3(0, 0.145, 0.004), WhiteRoomKit.PALE)
	var log_book := WhiteRoomLog.new()
	log_book.name = "Log"
	log_book.text = "white_room_behind/log"
	log_book.lying = false
	log_book.position = Vector3(0, -0.02, 0.001)
	add_child(log_book)
