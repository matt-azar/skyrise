class_name CasinoVowsOrganStation
extends PianoStation
## Sitting at the chapel's organ. The mouse also flips its tabs, and Space is the swell.

var organ: CasinoVowsOrgan


func _init() -> void:
	super()
	prompt = "Play the organ"
	hint = "[Z] to [/] and [Q] to [P]  Play      [Left] [Right]  Octave      [Space]  Swell      Click a tab to flip it"


func _on_key(code: Key, down: bool) -> void:
	if code == KEY_SPACE:
		organ.swell(down)
	else:
		super(code, down)


func _finish() -> void:
	super()
	organ.swell(false)


func _station_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var camera := get_viewport().get_camera_3d()
		if organ.flip_along(camera.project_ray_origin(click.position), camera.project_ray_normal(click.position)):
			return
	super(event)
