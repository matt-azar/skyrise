class_name HauntedAtticMirror
extends HotelBallMirror
## A cheval glass. It shows what the player has on, and now and then somebody
## who stands behind them and is not in the room.

var figure: HauntedGhost

var _wait := 9.0


func _process(delta: float) -> void:
	super(delta)
	var house := HauntedHouse.of(self)
	var camera := get_viewport().get_camera_3d()
	if house == null or camera == null or house.player() == null:
		return
	var eye := to_local(camera.global_position)
	if eye.z < 0.5 or eye.z > 3.0 or absf(eye.x) > 1.1:
		if figure != null and figure.is_here():
			figure.fade(0.4)
		return
	_wait -= delta * (2.0 if not HauntedFinery.worn(self).is_empty() else 1.0)
	if _wait > 0.0:
		return
	_wait = randf_range(16.0, 30.0)
	if figure == null:
		figure = HauntedGhost.add_to(self, "adelaide")
	for mesh: Node in figure.find_children("*", "VisualInstance3D", true, false):
		(mesh as VisualInstance3D).layers = ONLY_MIRRORS
	house.player().camera.cull_mask &= ~ONLY_MIRRORS
	figure.global_position = Vector3(camera.global_position.x, house.player().global_position.y, camera.global_position.z) + global_basis * Vector3(0.42 if eye.x < 0.0 else -0.42, 0, 0.9)
	figure.global_rotation.y = global_rotation.y + PI
	figure.appear(3.0, 0.75)
	get_tree().create_timer(7.0).timeout.connect(figure.fade.bind(2.5))
	house.gutter(global_position, 4.0)
