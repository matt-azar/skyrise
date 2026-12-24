class_name HauntedOrganStation
extends PianoStation
## Sitting at the organ. Space works the pedals, and the mouse also pulls stops.

var organ: HauntedOrgan


func _init() -> void:
	super()
	prompt = "Play the organ"
	hint = "[Z] to [/] and [Q] to [P]  Play      [Space]  Pump the pedals      Click a stop to pull it"


func _on_key(code: Key, pressed: bool) -> void:
	if code != KEY_SPACE:
		super(code, pressed)
	elif pressed:
		organ.pump()


func _station_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT:
		var camera := get_viewport().get_camera_3d()
		if organ.pull_stop_along(camera.project_ray_origin(click.position), camera.project_ray_normal(click.position)):
			return
	super(event)
