extends Prop
## Pressed uniforms on a rail, each with a name. One has the player's size.

const NAMES: Array[String] = ["Alma", "Dorsey", "Mr. Finch", "Ruth", "NEW", "Odile", "Sal"]
const WORDS: Array[String] = [
	"Alma. Front desk. A pencil stub in the pocket.", "Dorsey. Porter. The gloves are missing. One glove is missing.",
	"Mr. Finch. Dining room. Very narrow shoulders.", "Ruth. Kitchen. Flour in every seam.", "",
	"Odile. Third floor. Smells of lavender.", "Sal. Night kitchen. There is still a tomato seed on the cuff."]
const PAINTS: Array[String] = ["#6a1c28 r0.8", "#6a1c28 r0.8", "#1c1e24 r0.8", "#e8e2d2 r0.9", "#6a1c28 r0.8", "#1e4034 r0.8", "#e8e2d2 r0.9"]
const YOURS := 4

var tried := 0

var _coats: Array[Node3D] = []
var _tag: Label3D


func _ready() -> void:
	remember()
	for i: int in NAMES.size():
		var coat := pivot(Vector3((i - 3) * 0.23, 1.68, 0))
		coat.rotation.y = 0.28 + 0.06 * sin(i * 3.0)
		_coats.append(coat)
		_make(coat, PAINTS[i])
		var tag := pivot(Vector3(0, -0.36, 0.115), coat)
		box(Vector3(0.1, 0.045, 0.002), Vector3.ZERO, "#f3ead2 r0.9", tag)
		var label := words(NAMES[i], 0.022, Vector3(0, 0, 0.002), Color("2a241e"), "typed", tag)
		if i == YOURS:
			_tag = label
		handle("Look at the uniform: " + NAMES[i] if i != YOURS else "Hold it up", Vector3(0.16, 1.0, 0.44), Vector3(0, -0.5, 0), func(_player: Player) -> void: _hold_up(i), coat)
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


func capture() -> Variant:
	return tried


func restore(state: Variant) -> void:
	tried = int(state)
	_tag.text = "NEW" if tried == 0 else "YOU"


func _hold_up(i: int) -> void:
	sound("page", Vector3(0, 1.4, 0), -12.0, 0.7)
	var lift := create_tween()
	lift.tween_property(_coats[i], "position:z", 0.16, 0.25).set_trans(Tween.TRANS_SINE)
	lift.tween_interval(1.2)
	lift.tween_property(_coats[i], "position:z", 0.0, 0.3).set_trans(Tween.TRANS_SINE)
	if i != YOURS:
		Captions.say(self, WORDS[i])
		return
	Captions.say(self, "The tag says New. It is exactly your size." if tried == 0 else "Your size. It is warm, as if you had just hung it up.")
	tried += 1
	if tried == 1:
		_rename.call_deferred()


## The name on the tag changes once nobody is reading it.
func _rename() -> void:
	var hotel := Hotel.of(self)
	while is_inside_tree() and hotel != null and hotel.is_watched(_tag.global_position):
		await get_tree().create_timer(2.0, false).timeout
	_tag.text = "YOU"
