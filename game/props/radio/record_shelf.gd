extends Prop
## A tall case packed with reference copies. The spines are one mesh. Pulling one
## slides out a sleeve and puts it back.

const SHELVES := &"radio_record_shelves"
const ROWS := 6
const FIRST := 0.105
const STEP := 0.375
const HALF := 0.955
const FACE := 0.15
const TALL := 0.312
const DEEP := 0.3
const DESIGNS := 64
const GAP_ROW := 3
const GAP_AT := -0.52
const GAP_WIDE := 0.02
const PAINTS: Array[String] = ["d8c9a6", "1f4a4c", "b8532a", "2a2521", "6d1f2f", "c08f3a", "33506b", "7a4c32", "b9ab8c",
		"56664e", "40304e", "a8361f", "1d1d1b", "c9b48a", "5f7378", "94653c", "173f44", "4a2a1c"]

## Which of the packed rows to show.
@export_range(0, 2) var fill := 0
## Leaves out exactly one record.
@export var gap := false
@export var sign_text := ""

static var _meshes: Dictionary[int, ArrayMesh] = {}
static var _paint: StandardMaterial3D
static var _titles: Array = []
static var _next := 0

var _pulled := false
var _looks := 0


func _ready() -> void:
	add_to_group(SHELVES)
	part(_spines(9 if gap else fill), Vector3.ZERO).name = "Spines"
	var reach := handle("Pull one out", Vector3(1.94, 2.24, 0.03), Vector3(0, 1.22, 0.19), _on_pull)
	reach.name = "Pull"
	if not sign_text.is_empty():
		words(sign_text, 0.036, Vector3(0, 2.4, 0.187), Color("e8dcc0"), "round")
	if gap:
		var y := FIRST + GAP_ROW * STEP
		box(Vector3(0.09, 0.024, 0.003), Vector3(GAP_AT, y - 0.013, 0.183), "#efe6d0 r0.8")
		words("RESERVED", 0.013, Vector3(GAP_AT, y - 0.013, 0.1855), Color("3a322a"), "typed")
		var here := handle("Look at the gap", Vector3(0.2, 0.34, 0.03), Vector3(GAP_AT, y + 0.16, 0.225), _on_gap)
		here.name = "Gap"


func _on_gap(player: Player) -> void:
	var held := Hands.of(player).item
	fact("radio.gap")
	if not RadioRecord.slug_of(held).is_empty():
		sound("radio_lib_sleeve", Vector3(GAP_AT, 1.4, 0.2), -8.0)
		Captions.say(self, ["It goes in halfway and stops. Not this one.", "Too wide, by nothing at all.", "It slides back out by itself. Gently."][_looks % 3])
	else:
		Captions.say(self, ["A gap, exactly one record wide.", "Every shelf here is dusty. The gap has been dusted.", "The records on both sides are leaning away, to keep it open.", "Still one record wide."][mini(_looks, 3)])
	_looks += 1


func _on_pull(player: Player) -> void:
	var from := to_local(player.camera.global_position)
	var way := global_basis.inverse() * -player.camera.global_basis.z
	pull_at(from + way * ((FACE - from.z) / minf(way.z, -0.05)))


## Slides out the record nearest a point, from the shelf's origin, and shows it.
func pull_at(point: Vector3) -> void:
	if _pulled:
		return
	_pulled = true
	if _titles.is_empty():
		_titles = RadioAir.data("library").get("shelf", []).duplicate()
		_titles.shuffle()
	var record: Dictionary = _titles[_next % _titles.size()]
	_next += 1
	var row := clampi(floori((point.y - FIRST) / STEP), 0, ROWS - 1)
	var shown := _sleeve(record)
	var x := clampf(point.x, -0.9, 0.9)
	var home := Vector3(x, FIRST + row * STEP, FACE - TALL / 2.0)
	shown.position = home
	shown.rotation.y = PI / 2.0
	sound("radio_lib_sleeve", home, -5.0)
	Captions.say(self, "\"%s\", %s, %d.  %s" % [record.title, record.artist, int(record.year), record.remark], 4.2)
	var out := home + Vector3(0, 0.0, 0.33)
	var turned := Vector3(clampf(x, -0.75, 0.75), out.y, 0.3)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(shown, "position", out, 0.35)
	move.tween_property(shown, "rotation:y", 0.0, 0.35)
	move.parallel().tween_property(shown, "position", turned, 0.35)
	move.tween_interval(2.6)
	move.tween_property(shown, "rotation:y", PI / 2.0, 0.35)
	move.parallel().tween_property(shown, "position", out, 0.35)
	move.tween_callback(sound.bind("radio_lib_sleeve", home, -8.0, 0.85))
	move.tween_property(shown, "position", home, 0.35)
	move.tween_callback(func() -> void:
		shown.queue_free()
		_pulled = false)


func _sleeve(record: Dictionary) -> Node3D:
	var made := pivot(Vector3.ZERO)
	made.name = "Pulled"
	box(Vector3(TALL, TALL, 0.005), Vector3(0, TALL / 2.0, 0), "%s r0.85" % record.colors[0], made)
	var sheet := SleeveArt.page_of(record, SleeveArt.Face.FRONT, 512)
	made.add_child(sheet)
	var material := StandardMaterial3D.new()
	material.roughness = 0.6
	material.albedo_texture = sheet.get_texture()
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * TALL
	quad.material = material
	part(quad, Vector3(0, TALL / 2.0, 0.0028), made)
	return made


## Hundreds of spines as one mesh. Every shelf with the same number shares it.
static func _spines(number: int) -> ArrayMesh:
	if _meshes.has(number):
		return _meshes[number]
	var dice := RandomNumberGenerator.new()
	dice.seed = 520 + number
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_spine_paint())
	for row: int in ROWS:
		for side: float in [-1.0, 1.0]:
			var x := -HALF - 0.008 if side < 0.0 else 0.022
			var end := x + HALF - 0.03
			var stop := end - (dice.randf_range(0.0, 0.2) if dice.randf() < 0.4 else 0.0)
			var y := FIRST + row * STEP
			var design := 0
			var copies := 0
			while x < stop:
				if copies <= 0: # Labels put out their records in sets that match.
					design = dice.randi_range(0, DESIGNS - 1)
					copies = dice.randi_range(1, 7) if dice.randf() < 0.6 else 1
				copies -= 1
				var wide := dice.randf_range(0.004, 0.0095)
				if number == 9 and row == GAP_ROW and side < 0.0 and x < GAP_AT + GAP_WIDE / 2.0 and x + wide > GAP_AT - GAP_WIDE / 2.0:
					x = GAP_AT + GAP_WIDE / 2.0
				var lean := 0.0
				if stop < end - 0.05 and x > stop - 0.035: # The last few lean on nothing.
					lean = (x - stop + 0.035) * 1.1
				_spine(tool, x, wide, y, lean, FACE - dice.randf_range(0.0, 0.007), design, dice.randf_range(0.66, 0.9))
				x += wide + 0.0006 + maxf(lean * 0.05, 0.0)
	_meshes[number] = tool.commit()
	return _meshes[number]


static func _spine(tool: SurfaceTool, x: float, wide: float, y: float, lean: float, z: float, design: int, shade: float) -> void:
	var u := float(design) / DESIGNS
	var step := 1.0 / DESIGNS
	var up := y + TALL - lean * lean * 0.5
	tool.set_color(Color(shade, shade, shade))
	var corners: Array[Vector3] = [Vector3(x, y, z), Vector3(x + wide, y, z), Vector3(x + wide + lean, up, z), Vector3(x + lean, up, z)]
	var spots: Array[Vector2] = [Vector2(u, 1), Vector2(u + step, 1), Vector2(u + step, 0), Vector2(u, 0)]
	for i: int in [0, 2, 1, 0, 3, 2]:
		tool.set_normal(Vector3(0, 0, 1))
		tool.set_uv(spots[i])
		tool.add_vertex(corners[i])
	# The top edge, seen from the ladder. Worn cardboard.
	var tops: Array[Vector3] = [corners[3], corners[2], corners[2] - Vector3(0, 0, DEEP), corners[3] - Vector3(0, 0, DEEP)]
	tool.set_color(Color(shade, shade, shade) * 0.45)
	for i: int in [0, 2, 1, 0, 3, 2]:
		tool.set_normal(Vector3.UP)
		tool.set_uv(Vector2(u + step / 2.0, 0.985))
		tool.add_vertex(tops[i])


## The spines' designs side by side: a color, a title that is only marks, bands.
static func _spine_paint() -> StandardMaterial3D:
	if _paint != null:
		return _paint
	var dice := RandomNumberGenerator.new()
	dice.seed = 1083
	var picture := Image.create_empty(DESIGNS * 16, 256, false, Image.FORMAT_RGB8)
	for i: int in DESIGNS:
		var base := Color(PAINTS[dice.randi_range(0, PAINTS.size() - 1)]).lightened(dice.randf_range(0.0, 0.1))
		var mark := base.lerp(Color("f3ead4") if base.get_luminance() < 0.42 else Color("26211c"), 0.5)
		var left := i * 16
		picture.fill_rect(Rect2i(left, 0, 16, 256), base)
		picture.fill_rect(Rect2i(left, 0, 1, 256), base.darkened(0.45))
		picture.fill_rect(Rect2i(left + 15, 0, 1, 256), base.darkened(0.45))
		for end: int in [0, 252]:
			picture.fill_rect(Rect2i(left, end, 16, 4), base.lerp(Color("cbb995"), 0.2))
		if dice.randf() < 0.35:
			var band := Color(PAINTS[dice.randi_range(0, PAINTS.size() - 1)])
			picture.fill_rect(Rect2i(left + 1, dice.randi_range(8, 30), 14, dice.randi_range(8, 26)), band)
		var y := dice.randi_range(40, 70)
		for word: int in dice.randi_range(2, 5):
			for letter: int in dice.randi_range(2, 7):
				var tall := dice.randi_range(2, 4)
				var in_from := dice.randi_range(0, 2)
				picture.fill_rect(Rect2i(left + 4 + in_from, y, 8 - in_from, tall), mark)
				y += tall + 1
			y += 5
			if y > 178:
				break
	picture.generate_mipmaps()
	_paint = StandardMaterial3D.new()
	_paint.albedo_texture = ImageTexture.create_from_image(picture)
	_paint.vertex_color_use_as_albedo = true
	_paint.roughness = 0.75
	_paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _paint
