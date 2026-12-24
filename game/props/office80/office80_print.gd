class_name Office80Print
## Lettering printed on machines, as flat shapes. All the words of a panel are
## one mesh, shared by every copy, so many small labels cost little to draw. Use
## the fonts bold and sign: the others make heavy or broken shapes.

static var _made: Dictionary[String, ArrayMesh] = {}


## `words` is a list of [text, letter height, x, y] and, if wanted, "left" or
## "right". They lie facing +z.
static func add(parent: Node3D, at: Vector3, words: Array, paint: String, font := "bold", reach := 6.0) -> MeshInstance3D:
	var key := "%s %s %s" % [words, paint, font]
	if not _made.has(key):
		_made[key] = _make(words, paint, font)
	var node := MeshInstance3D.new()
	node.mesh = _made[key]
	node.position = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.visibility_range_end = reach
	parent.add_child(node)
	return node


static func _make(words: Array, paint: String, font: String) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for word: Array in words:
		if String(word[0]).strip_edges().is_empty():
			continue
		var text := TextMesh.new()
		text.text = word[0]
		text.font = Lettering.font(font)
		text.font_size = 32
		text.pixel_size = float(word[1]) / 32.0
		text.depth = 0.0
		text.curve_step = 2.0
		var side: String = word[4] if word.size() > 4 else ""
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side == "left" \
				else (HORIZONTAL_ALIGNMENT_RIGHT if side == "right" else HORIZONTAL_ALIGNMENT_CENTER)
		tool.append_from(Shapes.loose(text), 0, Transform3D(Basis.IDENTITY, Vector3(word[2], word[3], 0)))
	tool.set_material(Blocks.material(paint))
	return tool.commit()
