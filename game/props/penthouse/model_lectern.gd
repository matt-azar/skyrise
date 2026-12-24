extends Prop
## The stand that holds the logbook open. The book's slope is part of the boxes.


func _ready() -> void:
	var book := PenthouseLogbook.new()
	book.name = "Logbook"
	book.text = "penthouse_model/logbook"
	add_child(book)
	book.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(24)), Vector3(0, 1.128, 0.0))
