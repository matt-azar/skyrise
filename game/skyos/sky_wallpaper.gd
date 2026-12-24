class_name SkyWallpaper
extends Control
## The picture behind the windows: a skyline at dusk, different for each user,
## or one of their photos.

## Picks the skyline.
var seed_number := 1:
	set(value):
		seed_number = value
		queue_redraw()
var photo: Texture2D:
	set(value):
		photo = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _draw() -> void:
	if photo != null:
		var scaled := photo.get_size() * maxf(size.x / photo.get_width(), size.y / photo.get_height())
		draw_texture_rect(photo, Rect2((size - scaled) / 2.0, scaled), false)
		return
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_number * 7919
	var top := Color("0b1430")
	var low := Color("3d4a6b").lerp(Color("6b5560"), dice.randf())
	draw_polygon(
			PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]),
			PackedColorArray([top, top, low, low]))
	var glow := Vector2(size.x * dice.randf_range(0.3, 0.8), size.y * 0.95)
	for i: int in 14:
		draw_circle(glow, size.y * (0.75 - i * 0.045), Color(SkyLook.AMBER, 0.012), true, -1.0, true)
	for layer: int in 4:
		var near := layer / 3.0
		var color := Color("34415f").lerp(Color("0a1022"), near)
		var x := -dice.randf_range(0, 60)
		while x < size.x:
			var wide := dice.randf_range(44, 92) * (0.8 + near * 0.7)
			var tall := size.y * dice.randf_range(0.2, 0.62) * (1.05 - near * 0.45)
			var base := size.y - tall
			draw_rect(Rect2(x, base, wide, tall), color)
			if dice.randf() < 0.35:
				draw_rect(Rect2(x + wide * 0.2, base - 18, wide * 0.6, 18), color)
			if dice.randf() < 0.18:
				draw_line(Vector2(x + wide / 2, base - 70), Vector2(x + wide / 2, base), color, 2.0)
			if layer > 0:
				var row := base + 12
				while row < size.y - 60:
					var at := x + 8
					while at < x + wide - 10:
						if dice.randf() < 0.035:
							draw_rect(Rect2(at, row, 5, 8), Color(SkyLook.AMBER, 0.35 + near * 0.5))
						at += 11
					row += 16
			x += wide + dice.randf_range(-6, 14)
