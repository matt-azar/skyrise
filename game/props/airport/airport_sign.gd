class_name AirportSign
extends Prop
## A lit sign from the sheet that tools/airport/art.py draws. `back` is what the other
## side says. Hanging signs have rods; others sit flat on a wall.

const LIP := "#5d5f60 r0.4 m0.55"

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
	var middle := 0.0 if hanging else deep / 2.0
	weld.box(Vector3(size.x + 0.05, size.y + 0.05, deep), Vector3(0, 0, middle), "#1a1b1c r0.45", Vector3.ZERO, 0.014)
	for side: float in ([-1.0, 1.0] if hanging else [1.0]): # A lip that holds the sheet in.
		var out := middle + side * deep / 2.0
		for edge: float in [-1.0, 1.0]:
			weld.box(Vector3(size.x + 0.03, 0.012, 0.012), Vector3(0, edge * (size.y / 2.0 + 0.006), out), LIP)
			weld.box(Vector3(0.012, size.y, 0.012), Vector3(edge * (size.x / 2.0 + 0.006), 0, out), LIP)
	if hanging:
		for side: float in [-1.0, 1.0]:
			var foot := Vector3(side * size.x * 0.36, size.y / 2.0, 0)
			weld.add(Shapes.lathe(PackedVector2Array([Vector2(0.028, 0.02), Vector2(0.028, 0.03), Vector2(0.012, 0.042), Vector2(0.006, 0.06), Vector2(0.006, rods - 0.05), Vector2(0.014, rods - 0.035), Vector2(0.032, rods - 0.008), Vector2(0.034, rods)]), Blocks.material(LIP), 12), foot)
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
