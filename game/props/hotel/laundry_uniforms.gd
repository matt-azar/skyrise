extends Prop
## Pressed uniforms on a rail, each with a name.

const NAMES: Array[String] = ["Alma", "Dorsey", "Mr. Finch", "Ruth", "NEW", "Odile", "Sal"]
const WORDS: Array[String] = [
	"Alma. Front desk. There is a pencil in the pocket.", "Dorsey. Porter. One glove is missing.",
	"Mr. Finch. Dining room.", "Ruth. Kitchen. There is flour on the sleeves.", "New. A porter's uniform. No name has been sewn in yet.",
	"Odile. Housekeeping. It smells of lavender.", "Sal. Night kitchen. There is a tomato stain on the cuff."]
const PAINTS: Array[String] = ["#6a1c28 r0.8", "#6a1c28 r0.8", "#1c1e24 r0.8", "#e8e2d2 r0.9", "#6a1c28 r0.8", "#1e4034 r0.8", "#e8e2d2 r0.9"]

var _coats: Array[Node3D] = []


func _ready() -> void:
	for i: int in NAMES.size():
		var coat := pivot(Vector3((i - 3) * 0.23, 1.68, 0))
		coat.rotation.y = 0.28 + 0.06 * sin(i * 3.0)
		_coats.append(coat)
		_make(coat, PAINTS[i])
		var tag := pivot(Vector3(0, -0.36, 0.115), coat)
		box(Vector3(0.1, 0.045, 0.002), Vector3.ZERO, "#f3ead2 r0.9", tag)
		words(NAMES[i], 0.022, Vector3(0, 0, 0.002), Color("2a241e"), "typed", tag)
		handle("Look at the uniform: " + NAMES[i], Vector3(0.16, 1.0, 0.44), Vector3(0, -0.5, 0), func(_player: Player) -> void: _hold_up(i), coat)
	Blocks.light_from_probes(self)


func _make(coat: Node3D, paint: String) -> void:
	tube([Vector3(0, 0.0, 0), Vector3(0.015, 0.045, 0), Vector3(0, 0.06, 0), Vector3(-0.015, 0.045, 0)], 0.003, "chrome", coat)
	# Seen from the side on a rail, so the shoulders run along x.
	var outline := PackedVector2Array([Vector2(-0.05, -0.02), Vector2(-0.19, -0.07), Vector2(-0.235, -0.16), Vector2(-0.25, -0.6), Vector2(-0.19, -0.61), Vector2(-0.175, -0.3), Vector2(-0.17, -0.74),
			Vector2(0.17, -0.74), Vector2(0.175, -0.3), Vector2(0.19, -0.61), Vector2(0.25, -0.6), Vector2(0.235, -0.16), Vector2(0.19, -0.07), Vector2(0.05, -0.02), Vector2(0, -0.09)])
	part(Shapes.prism(outline, 0.09, Blocks.material(paint)), Vector3.ZERO, coat).scale = Vector3(0.95, 1, 1)
	box(Vector3(0.25, 0.42, 0.05), Vector3(0, -0.94, 0), "#1c1e24 r0.8", coat)
	for i: int in 4:
		for side: float in [-1.0, 1.0]:
			ball(0.008, Vector3(side * 0.045, -0.3 - 0.11 * i, 0.048), "hotel_gold", coat)


func _hold_up(i: int) -> void:
	sound("page", Vector3(0, 1.4, 0), -12.0, 0.7)
	var lift := create_tween()
	lift.tween_property(_coats[i], "position:z", 0.16, 0.25).set_trans(Tween.TRANS_SINE)
	lift.tween_interval(1.2)
	lift.tween_property(_coats[i], "position:z", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	Captions.say(self, WORDS[i])
