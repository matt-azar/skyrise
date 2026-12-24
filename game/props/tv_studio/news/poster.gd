extends Prop
## A framed poster for one of the station's programs. No faces, only shapes.

@export var title := "Evening Edition"
@export var line := "At six."
@export var motif := "star"
@export var ground := "#14213d"
@export var ink := "#f3ead3"
@export var size := Vector2(0.6, 0.84)


func _ready() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(420, 588)
	view.disable_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	view.add_child(Print.new(self))
	add_child(view)
	var paper := StandardMaterial3D.new()
	paper.albedo_texture = view.get_texture()
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.roughness = 0.5
	var quad := QuadMesh.new()
	quad.size = size
	quad.material = paper
	part(quad, Vector3(0, 0, 0.022))
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.025, size.y + 0.05, 0.03), 0.004, Vector3(side * (size.x / 2.0 + 0.0125), 0, 0.017), "#b08a45 r0.3 m1")
		rounded(Vector3(size.x + 0.05, 0.025, 0.03), 0.004, Vector3(0, side * (size.y / 2.0 + 0.0125), 0.017), "#b08a45 r0.3 m1")
	handle("Look at the poster", Vector3(size.x, size.y, 0.04), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		Captions.say(self, "%s. %s" % [title, line], 4.0))


class Print extends Control:
	const ORANGE := Color("#d06a28")
	const MUSTARD := Color("#c79a3a")
	const TEAL := Color("#2f6f73")
	const CREAM := Color("#f3ead3")
	const NAVY := Color("#14213d")

	var _of: Node

	func _init(of: Node) -> void:
		_of = of
		size = Vector2(420, 588)

	func _draw() -> void:
		var ink := Color(String(_of.get(&"ink")))
		draw_rect(Rect2(Vector2.ZERO, size), Color(String(_of.get(&"ground"))))
		call("_" + String(_of.get(&"motif")))
		draw_rect(Rect2(28, 452, 364, 4), ink)
		var points := 50
		var font := Lettering.font("round")
		var heading := String(_of.get(&"title"))
		while font.get_string_size(heading, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > 364:
			points -= 2
		draw_string(font, Vector2(28, 505), heading, HORIZONTAL_ALIGNMENT_LEFT, 380, points, ink)
		draw_string(Lettering.font("sign_light"), Vector2(28, 540), String(_of.get(&"line")), HORIZONTAL_ALIGNMENT_LEFT, 380, 25, ink)
		draw_string(Lettering.font("round"), Vector2(28, 570), "VESPER 45", HORIZONTAL_ALIGNMENT_LEFT, 380, 15, ORANGE if ink != ORANGE else CREAM)

	func _bands(y: float) -> void:
		for i: int in 3:
			draw_rect(Rect2(0, y + i * 26, 420, 20), [ORANGE, MUSTARD, TEAL][i])

	func _star() -> void:
		draw_circle(Vector2(210, 250), 120, ORANGE)
		draw_rect(Rect2(0, 312, 420, 140), Color(String(_of.get(&"ground"))))
		draw_rect(Rect2(50, 306, 320, 10), CREAM)
		for i: int in 4:
			draw_rect(Rect2(120 + i * 22, 338 + i * 24, 180 - i * 44, 8), ORANGE)

	func _boat() -> void:
		draw_circle(Vector2(310, 120), 46, CREAM)
		draw_rect(Rect2(170, 160, 60, 90), ORANGE)
		draw_rect(Rect2(170, 178, 60, 18), CREAM)
		draw_rect(Rect2(120, 240, 170, 60), CREAM)
		for i: int in 3:
			draw_circle(Vector2(152 + i * 52, 270), 14, NAVY)
		draw_colored_polygon(PackedVector2Array([Vector2(50, 300), Vector2(370, 300), Vector2(330, 382), Vector2(100, 382)]), ORANGE)
		_waves(384)

	func _waves(y: float) -> void:
		for i: int in 8:
			draw_circle(Vector2(26 + i * 53, y + 26), 31, TEAL)
		draw_rect(Rect2(0, y + 26, 420, 452 - y - 26), TEAL)

	func _tower() -> void:
		for i: int in 9:
			var wide := 210.0 - i * 17.0
			draw_rect(Rect2(210 - wide / 2.0, 410 - i * 40, wide, 34), [ORANGE, MUSTARD, TEAL][i % 3])
		draw_string(Lettering.font("bold"), Vector2(140, 440), "?", HORIZONTAL_ALIGNMENT_CENTER, 140, 60, CREAM)
		draw_circle(Vector2(210, 58), 20, CREAM)

	func _soup() -> void:
		draw_circle(Vector2(210, 250), 150, ORANGE)
		draw_rect(Rect2(50, 96, 320, 154), Color(String(_of.get(&"ground"))))
		for i: int in 3:
			draw_arc(Vector2(140 + i * 70, 200), 24, PI * 0.5, PI * 1.5, 24, CREAM, 8)
			draw_arc(Vector2(140 + i * 70, 152), 24, -PI * 0.5, PI * 0.5, 24, CREAM, 8)
		draw_rect(Rect2(44, 244, 332, 22), CREAM)
		draw_rect(Rect2(120, 398, 180, 18), CREAM)

	func _lamp() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(120, 170), Vector2(300, 170), Vector2(400, 450), Vector2(20, 450)]), MUSTARD)
		draw_colored_polygon(PackedVector2Array([Vector2(180, 60), Vector2(240, 60), Vector2(306, 176), Vector2(114, 176)]), ORANGE)
		draw_rect(Rect2(203, 176, 14, 230), NAVY)
		draw_rect(Rect2(150, 400, 120, 18), NAVY)

	func _door() -> void:
		draw_rect(Rect2(96, 70, 228, 380), CREAM)
		draw_rect(Rect2(116, 92, 188, 358), TEAL)
		draw_circle(Vector2(276, 280), 12, MUSTARD)
		draw_string(Lettering.font("bold"), Vector2(116, 210), "13", HORIZONTAL_ALIGNMENT_CENTER, 188, 90, CREAM)
		draw_rect(Rect2(60, 436, 300, 14), ORANGE)

	func _seats() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(150, 40), Vector2(270, 40), Vector2(400, 260), Vector2(20, 260)]), MUSTARD)
		for row: int in 3:
			for i: int in 5 - row % 2:
				var at := Vector2(50 + i * 80 + (row % 2) * 40, 300 + row * 58)
				draw_circle(at, 34, ORANGE if (i + row) % 3 != 0 else TEAL)
				draw_rect(Rect2(at.x - 34, at.y, 68, 60), ORANGE if (i + row) % 3 != 0 else TEAL)
		draw_rect(Rect2(0, 452, 420, 136), Color(String(_of.get(&"ground"))))

	func _clock() -> void:
		draw_circle(Vector2(210, 240), 165, CREAM)
		draw_circle(Vector2(210, 240), 148, NAVY)
		for i: int in 12:
			var way := Vector2.UP.rotated(i * TAU / 12.0)
			draw_line(Vector2(210, 240) + way * 118, Vector2(210, 240) + way * 138, MUSTARD, 8)
		draw_line(Vector2(210, 240), Vector2(210, 240) + Vector2.UP.rotated(TAU * 59.0 / 60.0) * 112, ORANGE, 12)
		draw_line(Vector2(210, 240), Vector2(210, 240) + Vector2.DOWN * 74, CREAM, 14)
		draw_circle(Vector2(210, 240), 13, ORANGE)

	func _city() -> void:
		_bands(120)
		draw_circle(Vector2(300, 110), 60, MUSTARD)
		var tall := [170, 230, 140, 280, 200, 250, 150]
		for i: int in tall.size():
			draw_rect(Rect2(i * 60, 452 - tall[i], 56, tall[i]), NAVY)
			for floor_: int in int(tall[i] / 34.0):
				draw_rect(Rect2(i * 60 + 12, 462 - tall[i] + floor_ * 34, 12, 16), MUSTARD if i == 3 and floor_ == 1 else TEAL)
