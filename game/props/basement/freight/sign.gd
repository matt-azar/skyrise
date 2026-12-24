extends Prop
## A stenciled sign for a wall, facing +Z, or with `hangs` a two-sided one on
## chains from the ceiling. Its origin is the middle of the board.

@export var text := "MAIL"
@export var small := ""
@export var width := 1.6
@export var height := 0.36
@export var board := "#d9cfae r0.7"
@export var ink := "2f4a38"
@export var hangs := 0.0
@export var font := "bold"
## Painted straight on the wall, with no board.
@export var painted := false


func _ready() -> void:
	collision_layer = 0
	if not painted:
		var m := FreightMesh.new()
		m.look(0.1, 0.6).box(Vector3(width, height, 0.018), Vector3(0, -height / 2.0, 0), board.get_slice(" ", 0))
		m.box(Vector3(width - 0.05, 0.012, 0.0195), Vector3(0, height / 2.0 - 0.035, 0), "#" + ink).box(Vector3(width - 0.05, 0.012, 0.0195), Vector3(0, -height / 2.0 + 0.023, 0), "#" + ink)
		if hangs > 0.0:
			for side: float in [-1.0, 1.0]:
				m.look(0.6, 0.5).box(Vector3(0.008, hangs, 0.008), Vector3(side * (width / 2.0 - 0.08), height / 2.0, 0), "#4c5449")
		part(m.mesh(), Vector3.ZERO)
	for side: int in (2 if hangs > 0.0 else 1):
		var face := pivot(Vector3.ZERO)
		face.rotation.y = side * PI
		var lift := 0.0 if small.is_empty() else height * 0.12
		var big := words(text, height * (0.5 if small.is_empty() else 0.42), Vector3(0, lift, 0.0115), Color(ink), font, face)
		_fit(big)
		if not small.is_empty():
			_fit(words(small, height * 0.17, Vector3(0, -height * 0.24, 0.0115), Color(ink), "sign", face))


func _fit(label: Label3D) -> void:
	label.visibility_range_end = clampf(label.get_aabb().size.y * 130.0, 7.0, 45.0)
	var wide := label.get_aabb().size.x
	if wide > width * 0.92:
		label.pixel_size *= width * 0.92 / wide
