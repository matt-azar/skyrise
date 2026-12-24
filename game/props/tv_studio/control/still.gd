extends Prop
## A framed picture from one of the station's shows. The origin is the middle of
## the frame's back.

const SIZE := Vector2(0.62, 0.46)
const SHOWS: Dictionary[String, Array] = {
	"edition": ["EVENING EDITION", "Every night at six since anyone can remember."],
	"tuesday": ["CAPTAIN TUESDAY", "He flew on Tuesdays. Two seasons."],
	"lamplighters": ["THE LAMPLIGHTERS", "Eleven of them in the first season."],
	"supper": ["SUPPER FOR ONE", "The table is always set for two."],
	"east": ["A ROOM FACING EAST", "Movie of the week. The ending was never found."],
	"parade": ["THE HARBOR PARADE", "Live from Pier 45. Somebody is waving."],
}

@export var show_id := "edition"


func _ready() -> void:
	var sheet := SubViewport.new()
	sheet.size = Vector2i(620, 460)
	sheet.disable_3d = true
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(sheet)
	sheet.add_child(Picture.new(show_id))
	var quad := QuadMesh.new()
	quad.size = SIZE
	var print_paper := StandardMaterial3D.new()
	print_paper.albedo_texture = sheet.get_texture()
	print_paper.roughness = 0.35
	print_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = print_paper
	part(quad, Vector3(0, 0, 0.026))
	handle("Look at the picture", Vector3(SIZE.x, SIZE.y, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void:
		Captions.say(self, String(SHOWS[show_id][0]).capitalize() + ". " + String(SHOWS[show_id][1])))


## The photograph, drawn as a poster-flat still with the show's name under it.
class Picture extends Control:
	const NAVY := Color("#14213d")
	const NIGHT := Color("#0c1426")
	const ORANGE := Color("#c9652a")
	const MUSTARD := Color("#c79a3a")
	const TEAL := Color("#2f6f73")
	const CREAM := Color("#e2d8c2")
	const DARK := Color("#1b1c22")

	var id: String

	func _init(new_id: String) -> void:
		id = new_id
		size = Vector2(620, 460)

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 620, 460), CREAM)
		draw_set_transform(Vector2(30, 28))
		match id:
			"edition":
				draw_rect(Rect2(0, 0, 560, 340), NAVY)
				for i: int in 3:
					draw_arc(Vector2(280, 340), 300 - i * 34, PI, TAU, 80, [ORANGE, MUSTARD, TEAL][i], 34)
				_person(Vector2(280, 262), 1.25, DARK)
				draw_rect(Rect2(60, 262, 440, 78), Color("#6b4a30"))
				draw_rect(Rect2(60, 262, 440, 8), CREAM)
				draw_rect(Rect2(238, 246, 52, 16), CREAM)
			"tuesday":
				draw_rect(Rect2(0, 0, 560, 340), TEAL)
				for i: int in 7:
					draw_circle(Vector2(60 + i * 80, 320), 52, CREAM.darkened(0.08))
				draw_colored_polygon(PackedVector2Array([Vector2(230, 90), Vector2(330, 90), Vector2(470, 300), Vector2(180, 270)]), ORANGE)
				_person(Vector2(280, 250), 1.3, DARK)
				draw_circle(Vector2(280, 214), 26, MUSTARD)
				draw_string(Lettering.font("bold"), Vector2(262, 226), "T", HORIZONTAL_ALIGNMENT_CENTER, 36, 34, NAVY)
			"lamplighters":
				draw_rect(Rect2(0, 0, 560, 340), NIGHT)
				for i: int in 5:
					var x := 70.0 + i * 105.0
					for ring: int in 6:
						draw_circle(Vector2(x, 90), 66 - ring * 10, Color(MUSTARD, 0.08))
					draw_rect(Rect2(x - 3, 96, 6, 214), DARK.lightened(0.15))
					draw_circle(Vector2(x, 90), 13, Color("#ffe2a0"))
				for i: int in 4:
					_person(Vector2(122.0 + i * 105.0, 312), 0.8, DARK.lightened(0.05))
				draw_rect(Rect2(0, 306, 560, 34), DARK)
			"supper":
				draw_rect(Rect2(0, 0, 560, 340), Color("#5a2a1c"))
				draw_rect(Rect2(190, 30, 180, 130), NIGHT)
				draw_rect(Rect2(276, 30, 8, 130), CREAM)
				_person(Vector2(130, 250), 1.05, DARK)
				draw_colored_polygon(PackedVector2Array([Vector2(60, 240), Vector2(500, 240), Vector2(540, 340), Vector2(20, 340)]), CREAM)
				for x: float in [150.0, 410.0]:
					draw_circle(Vector2(x, 282), 34, CREAM.darkened(0.18))
					draw_circle(Vector2(x, 282), 24, CREAM.lightened(0.3))
				draw_rect(Rect2(276, 196, 8, 60), CREAM.lightened(0.3))
				draw_circle(Vector2(280, 188), 9, MUSTARD)
			"east":
				draw_rect(Rect2(0, 0, 560, 340), Color("#2a2220"))
				draw_rect(Rect2(170, 40, 220, 200), ORANGE)
				draw_circle(Vector2(280, 200), 46, Color("#f2c060"))
				draw_rect(Rect2(170, 200, 220, 40), NAVY)
				draw_rect(Rect2(275, 40, 10, 200), Color("#2a2220"))
				draw_rect(Rect2(170, 134, 220, 10), Color("#2a2220"))
				draw_colored_polygon(PackedVector2Array([Vector2(170, 250), Vector2(390, 250), Vector2(470, 340), Vector2(90, 340)]), Color(ORANGE, 0.35))
				draw_rect(Rect2(420, 210, 60, 100), DARK)
				draw_rect(Rect2(420, 150, 12, 160), DARK)
			"parade":
				draw_rect(Rect2(0, 0, 560, 340), MUSTARD.lightened(0.2))
				for i: int in 9:
					draw_rect(Rect2(i * 66.0, 150 - fmod(i * 47.0, 90.0), 52, 200), NAVY.lightened(0.08 * (i % 3)))
				for i: int in 6:
					draw_circle(Vector2(50 + i * 92, 84 + fmod(i * 37.0, 40.0)), 24, [ORANGE, TEAL, CREAM][i % 3])
					draw_line(Vector2(50 + i * 92, 108 + fmod(i * 37.0, 40.0)), Vector2(56 + i * 92, 260), DARK, 1.5)
				for i: int in 9:
					_person(Vector2(30.0 + i * 63.0, 336), 0.55, DARK)
				draw_line(Vector2(346, 268), Vector2(364, 236), DARK, 8)
		draw_set_transform(Vector2.ZERO)
		draw_string(Lettering.font("sign"), Vector2(30, 412), SHOWS[id][0], HORIZONTAL_ALIGNMENT_LEFT, 420, 27, NAVY)
		draw_string(Lettering.font("sign_light"), Vector2(400, 410), "Vesper Television", HORIZONTAL_ALIGNMENT_RIGHT, 190, 18, ORANGE)

	## Head and shoulders, or more of them if there is room.
	func _person(feet: Vector2, tall: float, color: Color) -> void:
		draw_circle(feet + Vector2(0, -128) * tall, 26 * tall, color)
		draw_rect(Rect2(feet + Vector2(-9, -108) * tall, Vector2(18, 20) * tall), color)
		var shoulders := PackedVector2Array()
		for i: int in 13:
			shoulders.append(feet + (Vector2(0, -50) + Vector2(cos(PI + i * PI / 12.0) * 52, sin(PI + i * PI / 12.0) * 46)) * tall)
		shoulders.append(feet + Vector2(44, 0) * tall)
		shoulders.append(feet + Vector2(-44, 0) * tall)
		draw_colored_polygon(shoulders, color)
