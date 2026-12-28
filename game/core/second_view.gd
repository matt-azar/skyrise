class_name SecondView
## Settings for anything that draws the building a second time, such as a security
## monitor, a mirror or a photograph.


## Gives a picture the screen's smoothing. The graphics card keeps every material ready
## for one kind of smoothing, so with another kind the first picture would wait until
## everything in sight had been made ready again.
static func like_the_screen(picture: SubViewport) -> void:
	var screen := (Engine.get_main_loop() as SceneTree).root
	picture.msaa_3d = screen.msaa_3d
	picture.screen_space_aa = screen.screen_space_aa
	start_dark(picture)


## Until its first picture, a viewport shows whatever the graphics card's memory held
## before, such as a page of a book. This makes one that starts with UPDATE_DISABLED
## black instead, which costs next to nothing, as nothing is drawn.
static func start_dark(picture: SubViewport) -> void:
	if DisplayServer.get_name() != "headless": # Which never draws.
		picture.add_child(Dark.new(), false, Node.INTERNAL_MODE_BACK)


## Goes with its viewport, so nothing is left waiting for a frame when the game closes.
class Dark:
	extends Node

	func _enter_tree() -> void:
		RenderingServer.frame_pre_draw.connect(_blacken, CONNECT_ONE_SHOT)

	func _exit_tree() -> void:
		for waiting: Array in [[RenderingServer.frame_pre_draw, _blacken], [RenderingServer.frame_post_draw, _finish]]:
			if (waiting[0] as Signal).is_connected(waiting[1] as Callable):
				(waiting[0] as Signal).disconnect(waiting[1] as Callable)

	func _blacken() -> void:
		var picture := get_parent() as SubViewport
		if picture.render_target_update_mode != SubViewport.UPDATE_DISABLED: # It is about to have a picture of its own.
			queue_free()
			return
		RenderingServer.viewport_set_disable_3d(picture.get_viewport_rid(), true)
		RenderingServer.viewport_set_update_mode(picture.get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_ONCE)
		RenderingServer.frame_post_draw.connect(_finish, CONNECT_ONE_SHOT)

	func _finish() -> void:
		var picture := get_parent() as SubViewport
		RenderingServer.viewport_set_disable_3d(picture.get_viewport_rid(), picture.disable_3d)
		if picture.render_target_update_mode == SubViewport.UPDATE_DISABLED:
			RenderingServer.viewport_set_update_mode(picture.get_viewport_rid(), RenderingServer.VIEWPORT_UPDATE_DISABLED)
		queue_free()
