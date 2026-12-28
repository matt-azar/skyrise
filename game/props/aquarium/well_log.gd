extends Prop
## The keepers' log for the Well, on its clipboard and stand.


func _ready() -> void:
	var log_book := Document.new()
	log_book.name = "Log"
	log_book.text = "aquarium_well/log"
	log_book.position = Vector3(0, 1.0505, 0.018)
	log_book.rotation.x = deg_to_rad(28.0)
	add_child(log_book)
