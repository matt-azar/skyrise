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
