class_name AirportSign
extends Prop
## A lit sign from the sheet that tools/airport/art.py draws. `back` is what the other
## side says. Hanging signs have rods; others sit flat on a wall.

@export var front := "exits"
@export var back := ""
@export var hanging := false
@export var rods := 0.5
@export var glow := 1.0


func _ready() -> void:
	var signs := AirportKit.sheet("signs")
	var about: Dictionary = signs[front]
	var size := Vector2(about.size[0], about.size[1])
	var weld := Office80Weld.new()
	var deep := 0.12 if hanging else 0.06
	weld.box(Vector3(size.x + 0.05, size.y + 0.05, deep), Vector3(0, 0, 0 if hanging else deep / 2.0), "#1a1b1c r0.45", Vector3.ZERO, 0.01)
	if hanging:
		for side: float in [-1.0, 1.0]:
			weld.cylinder(0.009, rods, Vector3(side * size.x * 0.36, size.y / 2.0 + rods / 2.0, 0), AirportKit.STEEL)
	part(weld.done(), Vector3.ZERO)
	_face(front, size, Vector3(0, 0, deep / 2.0 + 0.002 if hanging else deep + 0.002), 0.0)
	if back != "":
		_face(back, size, Vector3(0, 0, -deep / 2.0 - 0.002), PI)


func _face(id: String, size: Vector2, at: Vector3, turn: float) -> void:
	var about: Dictionary = AirportKit.sheet("signs")[id]
	var fit := minf(size.x / float(about.size[0]), size.y / float(about.size[1]))
	var face := part(AirportKit.picture("signs", about.at, Vector2(about.size[0], about.size[1]) * fit, glow), at)
	face.rotation.y = turn
	face.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
