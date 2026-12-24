class_name CasinoVowsPhotos
extends CasinoVowsProp
## The wall of happy couples in the passage. The newest photograph taken in the chapel
## hangs in the middle, and is saved.

const GROUP := &"casino_vows_photos"
const PIXELS := 320
const OTHERS: Array[Array] = [ # Where, what is in it, and the words under it.
	[Vector2(-1.2, 1.72), "lamp", "No. 9,204. The lamps from 6114."], [Vector2(-0.72, 1.3), "shoes", "No. 10,377. They came in separately."],
	[Vector2(-0.68, 1.95), "chips", "No. 8,850. A pair of fives. Never split."], [Vector2(0.72, 1.95), "cactus", "No. 10,931. Neither would be hugged."],
	[Vector2(0.68, 1.3), "cups", "No. 11,002. It started with a refill."], [Vector2(1.2, 1.72), "stars", "No. 9,999. Both say it was the comet."],
]

var _newest: MeshInstance3D
var _caption: Label3D


func _ready() -> void:
	add_to_group(GROUP)
	var frames := pivot(Vector3.ZERO)
	_frame(frames, Vector2(0, 1.68), Vector2(0.62, 0.72))
	for one: Array in OTHERS:
		_frame(frames, one[0], Vector2(0.36, 0.42))
		_draw_couple(frames, one[1], Vector3((one[0] as Vector2).x, (one[0] as Vector2).y + 0.025, 0.036))
	merge_parts(frames)
	for one: Array in OTHERS:
		var spot: Vector2 = one[0]
		var line := words(one[2], 0.0125, Vector3(spot.x, spot.y - 0.155, 0.0365), Color("3a2a20"), "hand")
		line.visibility_range_end = 6.0
	words("THE NEWLYWEDS", 0.11, Vector3(0, 2.42, 0.02), Color("ffd68a"), "sign")
	_newest = part(QuadMesh.new(), Vector3(0, 1.72, 0.037))
	(_newest.mesh as QuadMesh).size = Vector2(0.46, 0.46)
	_newest.hide()
	_caption = words("THIS SPACE IS YOURS", 0.03, Vector3(0, 1.42, 0.038), Color("3a2a20"), "hand")
	when_restored(show_newest)


## The picture itself is in the chapel's shared notes, which the casino keeps.
func show_newest() -> void:
	var saved := String(notes(self).get("photo", ""))
	var picture := Image.new()
	if saved.is_empty() or picture.load_jpg_from_buffer(Marshalls.base64_to_raw(saved)) != OK:
		_newest.hide()
		_caption.text = "THIS SPACE IS YOURS"
		return
	_newest.material_override = paper(picture)
	_newest.show()
	_caption.text = String(notes(self).get("photo_words", ""))
	var wide := _caption.get_aabb().size.x
	_caption.pixel_size = 0.03 / 64.0 * minf(0.5 / maxf(wide * 0.03 / 64.0 / _caption.pixel_size, 0.001), 1.0)


static func paper(picture: Image) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_texture = ImageTexture.create_from_image(picture)
	made.roughness = 0.35
	made.emission_enabled = true
	made.emission_texture = made.albedo_texture
	made.emission_energy_multiplier = 0.3
	return made


func _frame(root: Node3D, at: Vector2, size: Vector2) -> void:
	rounded(Vector3(size.x + 0.05, size.y + 0.05, 0.03), 0.008, Vector3(at.x, at.y, 0.015), GOLD, root)
	box(Vector3(size.x, size.y, 0.006), Vector3(at.x, at.y, 0.031), "#f3ead2 r0.6", root)


## A small cut-paper picture: two of a kind on a colored card.
func _draw_couple(root: Node3D, what: String, at: Vector3) -> void:
	box(Vector3(0.28, 0.28, 0.003), at, {"lamp": "#12595c r0.8", "shoes": "#d98a70 r0.8", "chips": "#1d5a3c r0.8", "cactus": "#e7b45a r0.8", "cups": "#8e2630 r0.8", "stars": "#0f1830 r0.8"}[what], root)
	for side: float in [-1.0, 1.0]:
		var spot := at + Vector3(side * 0.062, -0.02, 0.003)
		match what:
			"lamp":
				_cut([[-0.045, 0.02], [0.045, 0.02], [0.025, 0.09], [-0.025, 0.09]], "#ffe2a4 g0.6", spot, root)
				_cut([[-0.006, -0.07], [0.006, -0.07], [0.006, 0.02], [-0.006, 0.02]], GOLD, spot, root)
				_cut([[-0.035, -0.08], [0.035, -0.08], [0.02, -0.06], [-0.02, -0.06]], GOLD, spot, root)
			"shoes":
				_cut([[-0.05, -0.05], [0.05, -0.05], [0.052, -0.03], [0.02, -0.01], [0.0, 0.04], [-0.05, 0.05]], "#8e2630 r0.4" if side < 0.0 else "#23456a r0.4", spot, root)
			"chips":
				_cut(_ring(0.05), "#c8452f r0.5", spot, root)
				_cut(_ring(0.032), "#f3ead2 r0.5", spot + Vector3(0, 0, 0.002), root)
			"cactus":
				_cut([[-0.018, -0.08], [0.018, -0.08], [0.018, 0.08], [-0.018, 0.08]], "#2f7a4c r0.8", spot, root)
				_cut([[0.018, -0.01], [0.048, -0.01], [0.048, 0.045], [0.034, 0.045], [0.034, 0.006], [0.018, 0.006]], "#2f7a4c r0.8", spot, root)
			"cups":
				_cut([[-0.035, -0.05], [0.035, -0.05], [0.045, 0.04], [-0.045, 0.04]], WHITE, spot, root)
				_cut([[0.043, 0.02], [0.064, 0.02], [0.06, -0.02], [0.04, -0.03], [0.041, -0.018], [0.05, -0.012], [0.052, 0.008], [0.042, 0.008]], WHITE, spot, root)
			"stars":
				var points: Array = []
				for i: int in 10:
					var far := 0.055 if i % 2 == 0 else 0.022
					points.append([sin(i * TAU / 10.0) * far, cos(i * TAU / 10.0) * far])
				_cut(points, "#ffd68a g0.7", spot + Vector3(0, side * 0.03, 0), root)
	_cut(Array(heart(0.05)).map(func(point: Vector2) -> Array: return [point.x, point.y]), "#ff5f7e r0.5", at + Vector3(0, 0.095, 0.004), root)


func _ring(radius: float) -> Array:
	return range(20).map(func(i: int) -> Array: return [cos(TAU * i / 20.0) * radius, sin(TAU * i / 20.0) * radius])


func _cut(points: Array, material: String, at: Vector3, root: Node3D) -> void:
	var outline := PackedVector2Array()
	for point: Array in points:
		outline.append(Vector2(point[0], point[1]))
	part(Shapes.prism(outline, 0.003, Blocks.material(material)), at, root)
