extends SceneTree
## Draws the sheets of covers and posters in art/mall/ with game/props/mall/video/art.gd.
##   godot --path . -s tools/mall/video_pictures.gd
## Needs a window, or xvfb-run. Run scripts/generate afterward to import them.

const Art := preload("res://game/props/mall/video/art.gd")
const FOLDER := "res://art/mall/"
const FINE := 2 # Drawn this much larger, then shrunk.


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var video := Building.read_json("res://data/mall_video.json")
	var travel := Building.read_json("res://data/mall_travel.json")
	var salon := Building.read_json("res://data/mall_salon.json")
	var tapes: Array = video.tapes
	await _sheet("video_covers", tapes, Vector2i(128, 192), 12, Art.cover)
	var chosen := ["patient_snail", "moon_office", "escalator", "forklift", "canoe", "potato", "denise", "elevator", "toast", "goose_unit"]
	await _sheet("video_posters", chosen.map(func(id: String) -> Dictionary: return tapes.filter(func(tape: Dictionary) -> bool: return tape.id == id)[0]),
			Vector2i(288, 432), 5, Art.cover.bind(true))
	await _sheet("travel_posters", travel.places, Vector2i(288, 432), 5, Art.travel_poster)
	await _sheet("salon_styles", salon.styles, Vector2i(288, 432), 5, Art.hairdo)
	quit()


func _sheet(id: String, things: Array, one: Vector2i, columns: int, paint: Callable) -> void:
	var rows := ceili(things.size() / float(columns))
	var sheet := Image.create_empty(one.x * columns, one.y * rows, false, Image.FORMAT_RGB8)
	for i: int in things.size():
		var viewport := SubViewport.new()
		viewport.size = one * FINE
		viewport.disable_3d = true
		viewport.msaa_2d = Viewport.MSAA_4X
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
		root.add_child(viewport)
		var canvas := Node2D.new()
		viewport.add_child(canvas)
		var area := Rect2(Vector2.ZERO, one * FINE)
		canvas.draw.connect(func() -> void: paint.call(canvas, things[i], area))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var picture := viewport.get_texture().get_image()
		viewport.queue_free()
		picture.convert(Image.FORMAT_RGB8)
		picture.resize(one.x, one.y, Image.INTERPOLATE_LANCZOS)
		sheet.blit_rect(picture, Rect2i(Vector2i.ZERO, one), Vector2i(i % columns, i / columns) * one)
	sheet.save_webp(ProjectSettings.globalize_path(FOLDER + id + ".webp"), true, 0.88)
	print(id, " ", sheet.get_size())
