class_name AirportPoster
extends Prop
## A lit advertisement in a steel frame, from the sheet that tools/airport/art.py draws.

@export var picture := "ordinary"
@export var height := 1.5


func _ready() -> void:
	var size := Vector2(height * 2.0 / 3.0, height)
	var weld := Office80Weld.new()
	weld.box(Vector3(size.x + 0.1, size.y + 0.1, 0.07), Vector3(0, 0, 0.035), AirportKit.STEEL, Vector3.ZERO, 0.012)
	part(weld.done(), Vector3.ZERO)
	part(AirportKit.picture("posters", AirportKit.sheet("posters")[picture], size, 0.8), Vector3(0, 0, 0.0725))
