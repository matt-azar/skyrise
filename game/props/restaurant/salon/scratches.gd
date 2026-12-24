class_name RestSalonScratches
## Lines cut in glass with a diamond: thin, bright and a little uneven. Points are in
## meters, from the middle of the glass's lower edge.

const DATA := "res://data/restaurant/salon_mirror.json"


## One mesh of every stroke. `cut` is how fresh it looks, from 0 to 1.
static func mesh(strokes: Array[PackedVector2Array], wide: float, cut: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	for stroke: PackedVector2Array in strokes:
		for i: int in stroke.size() - 1:
			var way := (stroke[i + 1] - stroke[i]).normalized() * wide * 0.4
			var from := stroke[i] - way
			var to := stroke[i + 1] + way
			var side := way.orthogonal().normalized() * wide * dice.randf_range(0.35, 0.65)
			# It catches the light in some places and not in others.
			var color := Color(0.86, 0.95, 0.98, clampf(cut * dice.randf_range(0.55, 1.15), 0.0, 1.0))
			for at: Vector2 in [from - side, to - side, to + side, from - side, to + side, from + side]:
				points.append(Vector3(at.x, at.y, 0))
				colors.append(color)
	var made := ArrayMesh.new()
	if points.is_empty():
		return made
	var surface := []
	surface.resize(Mesh.ARRAY_MAX)
	surface[Mesh.ARRAY_VERTEX] = points
	surface[Mesh.ARRAY_COLOR] = colors
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface)
	made.surface_set_material(0, _paint())
	return made


static func _paint() -> StandardMaterial3D:
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.vertex_color_use_as_albedo = true
	return paint


## Words in the stroke alphabet, from an entry of the data: text, at, height and turn.
static func write(letters: Dictionary, entry: Dictionary) -> Array[PackedVector2Array]:
	var made: Array[PackedVector2Array] = []
	var dice := RandomNumberGenerator.new()
	dice.seed = String(entry.text).hash()
	var size := float(entry.height) / 6.0
	var home := Vector2(float(entry.at[0]), float(entry.at[1]))
	var turn := deg_to_rad(float(entry.get("turn", 0.0)))
	var along := 0.0
	for letter: String in String(entry.text):
		if letter == " ":
			along += 3.4
			continue
		var lift := dice.randf_range(-0.35, 0.35) # Nobody rules lines on a mirror.
		for stroke: PackedVector2Array in strokes(String(letters.get(letter, ""))):
			var placed := PackedVector2Array()
			for point: Vector2 in stroke:
				var off := Vector2(dice.randf_range(-0.22, 0.22), dice.randf_range(-0.22, 0.22) + lift)
				placed.append(home + ((point + off + Vector2(along, 0)) * size).rotated(turn))
			made.append(placed)
		along += (2.2 if letter in ["I", "1", "'", "."] else 5.2) + dice.randf_range(-0.3, 0.3)
	return made


## "0,0 2,6|1,2 3,2" as strokes.
static func strokes(text: String) -> Array[PackedVector2Array]:
	var made: Array[PackedVector2Array] = []
	for part: String in text.split("|", false):
		var stroke := PackedVector2Array()
		for point: String in part.split(" ", false):
			stroke.append(Vector2(point.get_slice(",", 0).to_float(), point.get_slice(",", 1).to_float()))
		made.append(stroke)
	return made
