class_name WhiteRoomBathGlass
extends HotelBallMirror
## A mirror of the white room. Its picture is taken without the finishing that
## the player's own camera adds, which would otherwise be there twice.

var _was_drawing := false


func drawing() -> bool:
	return _view != null and _view.render_target_update_mode == SubViewport.UPDATE_ALWAYS


func _process(delta: float) -> void:
	super(delta)
	if drawing() != _was_drawing:
		_was_drawing = drawing()
		if _was_drawing:
			_eye.environment = _plain_air()
			keep_in_mirrors(get_viewport().get_camera_3d())
		_drawing_changed()


func _drawing_changed() -> void:
	pass


static func keep_in_mirrors(camera: Camera3D) -> void:
	if camera != null:
		camera.cull_mask &= ~ONLY_MIRRORS


func _plain_air() -> Environment:
	var air := get_viewport().find_world_3d().environment
	if air == null:
		return null
	var copy := air.duplicate() as Environment
	copy.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	copy.tonemap_exposure = 1.0
	copy.adjustment_enabled = false
	copy.glow_enabled = false
	return copy
