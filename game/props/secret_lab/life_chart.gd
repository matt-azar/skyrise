extends LabLife
## The wall chart of what is known about Specimen 9.


func _ready() -> void:
	part(card(Vector2(0.8, 1.0), Rect2(0, 0, 1, 1), paper("facts.webp")), Vector3(0, 0, 0.0215))
	handle("Look at the chart", Vector3(0.84, 1.04, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		say("Buttons taken: 41. The last number has been rubbed out and written in again, many times.", 5.0))
