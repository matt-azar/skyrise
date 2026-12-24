extends Prop
## The founder, in oils. The painting is drawn once by code.

const SIZE := Vector2(1.0, 1.35)


func _ready() -> void:
	var canvas := SubViewport.new()
	canvas.size = Vector2i(800, 1080)
	canvas.disable_3d = true
	canvas.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(canvas)
	canvas.add_child(Oils.new())
	var quad := QuadMesh.new()
	quad.size = SIZE
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = canvas.get_texture()
	paint.roughness = 0.45
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	part(quad, Vector3(0, 0, 0.022))
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.11, SIZE.y + 0.2, 0.06), 0.02, Vector3(side * (SIZE.x / 2.0 + 0.05), 0, 0.03), "#9a7434 r0.4 m0.7")
		rounded(Vector3(SIZE.x + 0.2, 0.11, 0.06), 0.02, Vector3(0, side * (SIZE.y / 2.0 + 0.05), 0.03), "#9a7434 r0.4 m0.7")
	box(Vector3(0.4, 0.06, 0.01), Vector3(0, -SIZE.y / 2.0 - 0.05, 0.063), "museum_brass")
	words("AUGUSTUS WEXCOMBE, 1866 - 1931", 0.0165, Vector3(0, -SIZE.y / 2.0 - 0.05, 0.07), Color("2a1c12"), "serif_bold")
	# A picture light over the frame.
	tube([Vector3(0, SIZE.y / 2.0 + 0.08, 0.05), Vector3(0, SIZE.y / 2.0 + 0.16, 0.12), Vector3(0, SIZE.y / 2.0 + 0.15, 0.2)], 0.009, "museum_brass")
	rounded(Vector3(0.42, 0.045, 0.045), 0.02, Vector3(0, SIZE.y / 2.0 + 0.14, 0.21), "museum_brass")
	lamp(Vector3(0, SIZE.y / 2.0 + 0.05, 0.42), Color(1.0, 0.84, 0.6), 0.7, 1.9)


## A man turned three quarters away, looking at the ammonite in his hand.
class Oils extends Control:
	func _init() -> void:
		size = Vector2(800, 1080)

	func _draw() -> void:
		for i: int in 54: # A brown dusk, lighter behind his shoulder.
			draw_rect(Rect2(0, i * 20, 800, 21), Color("2b2118").lerp(Color("14100d"), i / 53.0))
		for i: int in 26:
			draw_circle(Vector2(560, 330), 430.0 - i * 15.0, Color(0.55, 0.4, 0.22, 0.018))
		# A shelf of jars and a window into the dark.
		draw_rect(Rect2(40, 420, 190, 10), Color("3b2a1c"))
		for i: int in 4:
			draw_rect(Rect2(52 + i * 44, 352 + (i % 2) * 14, 32, 68 - (i % 2) * 14), Color(0.42, 0.46, 0.34, 0.35))
			draw_rect(Rect2(52 + i * 44, 344 + (i % 2) * 14, 32, 9), Color("6b4c2a"))
		_blob([Vector2(210, 1080), Vector2(228, 800), Vector2(300, 660), Vector2(392, 606), Vector2(500, 612), Vector2(610, 690), Vector2(668, 850), Vector2(690, 1080)], Color("191a1d"))
		_blob([Vector2(590, 690), Vector2(642, 780), Vector2(668, 1080), Vector2(622, 1080), Vector2(604, 830)], Color("2c2e33"))
		# Shirt, collar and tie.
		_blob([Vector2(392, 604), Vector2(478, 606), Vector2(452, 760), Vector2(424, 762)], Color("c8bda2"))
		_blob([Vector2(428, 628), Vector2(456, 628), Vector2(454, 756), Vector2(434, 760)], Color("4a1f1c"))
		_blob([Vector2(384, 612), Vector2(424, 770), Vector2(400, 860), Vector2(338, 660)], Color("25272b"))
		_blob([Vector2(486, 612), Vector2(452, 770), Vector2(480, 860), Vector2(546, 660)], Color("2f3238"))
		# Neck and head, lit from the right.
		_blob([Vector2(398, 540), Vector2(486, 540), Vector2(484, 622), Vector2(438, 640), Vector2(394, 614)], Color("8a6246"))
		draw_set_transform(Vector2(444, 440), -0.06, Vector2(0.78, 1.0))
		draw_circle(Vector2.ZERO, 136, Color("9a7050"))
		draw_circle(Vector2(38, -4), 98, Color("b58a64"))
		draw_circle(Vector2(56, -12), 60, Color("c69c74"))
		draw_set_transform(Vector2.ZERO)
		# Hair, brow, nose, beard.
		_blob([Vector2(330, 450), Vector2(332, 350), Vector2(392, 288), Vector2(480, 288), Vector2(540, 340), Vector2(520, 356), Vector2(440, 340), Vector2(386, 372), Vector2(366, 440)], Color("6f675c"))
		_blob([Vector2(346, 470), Vector2(372, 540), Vector2(430, 520), Vector2(500, 522), Vector2(534, 500), Vector2(520, 590), Vector2(462, 650), Vector2(396, 622), Vector2(352, 548)], Color("7d7468"))
		_blob([Vector2(428, 512), Vector2(470, 498), Vector2(520, 514), Vector2(496, 530), Vector2(446, 532)], Color("938a7c"))
		_blob([Vector2(486, 408), Vector2(506, 470), Vector2(498, 486), Vector2(470, 484)], Color("aa7f5a"))
		for eye: Vector2 in [Vector2(446, 420), Vector2(516, 416)]:
			draw_line(eye + Vector2(-24, -14), eye + Vector2(18, -18), Color("5d5449"), 9.0, true)
			_blob([eye + Vector2(-20, 2), eye + Vector2(0, -6), eye + Vector2(18, 2), eye + Vector2(0, 7)], Color("3a271b"))
			draw_arc(eye + Vector2(0, 2), 25, 0, TAU, 40, Color("a8843e"), 3.0, true)
		draw_line(Vector2(470, 420), Vector2(492, 418), Color("a8843e"), 3.0, true)
		# The hand and what it holds.
		_blob([Vector2(250, 1080), Vector2(290, 930), Vector2(400, 880), Vector2(440, 920), Vector2(380, 1000), Vector2(370, 1080)], Color("202226"))
		_blob([Vector2(396, 884), Vector2(470, 850), Vector2(530, 866), Vector2(540, 900), Vector2(470, 930), Vector2(424, 928)], Color("a87c59"))
		var coil := PackedVector2Array()
		draw_circle(Vector2(486, 810), 74, Color("8d7148"))
		for i: int in 90:
			var turn := i * 0.21
			coil.append(Vector2(486, 810) + Vector2(cos(turn), sin(turn)) * 72.0 * exp(-0.1 * turn))
		draw_polyline(coil, Color("4c3a22"), 6.0, true)
		for i: int in 22:
			var turn := TAU * i / 22.0
			var way := Vector2(cos(turn), sin(turn))
			draw_line(Vector2(486, 810) + way * 46, Vector2(486, 810) + way * 71, Color(0.86, 0.72, 0.48, 0.5), 4.0, true)
		# Old varnish: brush marks and a dark edge.
		var random := RandomNumberGenerator.new()
		random.seed = 1931
		for i: int in 900:
			var at := Vector2(random.randf() * 800, random.randf() * 1080)
			var light := 1.0 if random.randf() < 0.5 else 0.0
			draw_line(at, at + Vector2(random.randf_range(8, 46), random.randf_range(-12, 12)), Color(light, light * 0.85, light * 0.6, 0.035), random.randf_range(3, 9))
		for i: int in 20:
			draw_rect(Rect2(i * 5, i * 5, 800 - i * 10, 1080 - i * 10), Color(0.05, 0.03, 0.02, 0.09), false, 6.0)

	func _blob(corners: Array[Vector2], color: Color) -> void:
		var curve := Curve2D.new()
		for i: int in corners.size() + 1:
			var here := corners[i % corners.size()]
			var before := corners[posmod(i - 1, corners.size())]
			var after := corners[(i + 1) % corners.size()]
			var bend := (after - before) * 0.13
			curve.add_point(here, -bend, bend)
		draw_colored_polygon(curve.get_baked_points().slice(0, -1), color)
