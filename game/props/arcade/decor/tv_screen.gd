class_name TVScreen
extends ArcadeStation
## A cartridge game on the old television. Each game keeps its own scores.

const BACK := 1.75 # How far to sit, so that some of the set stays in view.


func station_key() -> String:
	return super() + "/" + machine


func _place_view(field: float) -> void:
	super(field)
	view.position.z *= BACK
