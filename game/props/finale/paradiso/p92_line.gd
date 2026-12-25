class_name P92Line
extends Node3D
## The word on the empty line of the page, in raised gold. It lies on the ground, readable from the south.

const DEEP := 0.09

var _mesh := TextMesh.new()
var _body := MeshInstance3D.new()
var _paint: ShaderMaterial
var _book: P92Book
var _room := Vector2(50, 5.6)
var _end := Vector3.ZERO
var _new := 0.0


func set_up(book: P92Book, room: Vector2) -> void:
	_book = book
	_room = room
	_paint = book.metal(Color("#f0a63c"))
	_mesh.font_size = 128
	_mesh.depth = DEEP
	_mesh.curve_step = 1.5
	_mesh.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_body.mesh = _mesh
	_body.material_override = _paint
	_body.rotation.x = -PI / 2.0
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_body)


## The letters of the page itself, unless they lack one or the word is all capitals, which nobody can read in them.
static func font_for(text: String) -> Font:
	var gothic := Lettering.font("cathedral_school_black")
	var capitals := 0
	for i: int in text.length():
		var letter := text[i]
		if letter != " " and not gothic.has_char(text.unicode_at(i)):
			return Lettering.font("garamond")
		if letter.to_lower() != letter:
			capitals += 1
	return Lettering.font("garamond") if capitals > 1 and capitals * 2 >= text.length() else gothic


func show_text(text: String, fresh := false) -> void:
	_body.visible = not text.strip_edges().is_empty()
	var font := font_for(text)
	_mesh.font = font
	_mesh.text = text
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _mesh.font_size)
	# From the foot of the letters to the top of the highest is about as much as the font's ascent.
	var tall := font.get_ascent(_mesh.font_size)
	_mesh.pixel_size = minf(_room.y / tall, _room.x / maxf(size.x, 1.0))
	_mesh.depth = DEEP
	var wide := size.x * _mesh.pixel_size
	_body.position = Vector3(0, DEEP * 0.5, font.get_descent(_mesh.font_size) * _mesh.pixel_size)
	_end = Vector3(wide / 2.0, 0, 0) if _body.visible else Vector3(-_room.x * 0.10, 0, 0)
	if fresh:
		_new = 1.0


## Where the pen is, at the end of what is written.
func end() -> Vector3:
	return _end


func glow(amount: float) -> void:
	_paint.set_shader_parameter(&"glow", Color(1.0, 0.72, 0.34) * amount * 1.6)


func _process(delta: float) -> void:
	if _new <= 0.0:
		return
	_new = maxf(_new - delta * 0.9, 0.0)
	var at := to_global(_end + Vector3(-1.2, 0, -1.4))
	_paint.set_shader_parameter(&"lit_at", Vector4(at.x, at.y, at.z, _new * 1.4))
