class_name LullCameraLightTable
extends Prop
## A table of milk glass with a lamp in it. Negatives lie on it in two rows, and a loupe
## shows any of them close. The still parts are the prop's boxes. The front is +Z.

const TOP := 0.905
const COLUMNS := 5
const STEP := Vector2(0.118, 0.1)
const MIDDLE := Vector3(0, TOP, -0.02)

var on := true
var chosen := 0
var close := false

var _album: LullCameraAlbum
var _glass: MeshInstance3D
var _station: PropStation
var _loupe: Node3D
var _row: Node3D
var _tween: Tween


func _ready() -> void:
	remember()
	_glass = part(Blocks.box_mesh(Vector3(0.66, 0.006, 0.3), "#ffffff"), MIDDLE - Vector3(0, 0.003, 0))
	_row = pivot(MIDDLE + Vector3(0, 0.001, 0))
	_loupe = pivot(MIDDLE + Vector3(0.38, 0, 0.1))
	lathe([Vector2(0.021, 0), Vector2(0.025, 0), Vector2(0.025, 0.014), Vector2(0.021, 0.018), Vector2(0.022, 0.034), Vector2(0.026, 0.038), Vector2(0.026, 0.05), Vector2(0.0225, 0.05)], Vector3.ZERO, "#1b1a1d r0.35", _loupe)
	lathe([Vector2(0.0225, 0.05), Vector2(0.018, 0.02), Vector2(0.021, 0)], Vector3.ZERO, "#2b2a2d r0.6", _loupe)
	handle("", Vector3(0.09, 0.07, 0.04), Vector3(0.28, 0.83, 0.2), _switch).prompt = "Switch the light table"
	cylinder(0.012, 0.012, Vector3(0.28, 0.83, 0.196), "#0e0d10 r0.2").rotation.x = PI / 2.0
	_station = station("Look at the negatives", "[A] [D] [W] [S]  Choose      [Space]  Loupe", Vector3(0.7, 0.14, 0.34), MIDDLE + Vector3(0, 0.07, 0), Vector3(0, 1.44, 0.24), MIDDLE)
	_station.pressed.connect(_on_key)
	_station.finished.connect(func() -> void:
		close = false
		if is_inside_tree():
			_aim())
	_station.began.connect(_begin)
	FloorManager.when_complete(func() -> void:
		if is_inside_tree():
			_album = LullCameraAlbum.of(self)
			if _album != null:
				_album.changed.connect(_show)
			_show())


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func count() -> int:
	return _album.negatives.size() if _album != null else 0


func _begin() -> void:
	chosen = clampi(chosen, 0, maxi(count() - 1, 0))
	if count() == 0:
		Captions.say(self, "Bare glass. Negatives from the tank are laid out here.")
	_aim()


func _switch(_by: Player) -> void:
	on = not on
	sound("switch", Vector3(0.28, 0.83, 0.2), -10.0)
	_show()


func _on_key(event: InputEvent) -> void:
	var before := chosen
	if event.is_action_pressed(&"right"):
		chosen += 1
	elif event.is_action_pressed(&"left"):
		chosen -= 1
	elif event.is_action_pressed(&"back"):
		chosen += COLUMNS
	elif event.is_action_pressed(&"forward"):
		chosen -= COLUMNS
	elif event.is_action_pressed(&"fire") and _station.is_held() and count() > 0:
		close = not close
		sound("jazz_camera_set", _at(chosen), -20.0, 1.8)
		_aim()
		return
	chosen = clampi(chosen, 0, maxi(count() - 1, 0))
	if chosen != before:
		_aim()


func _at(i: int) -> Vector3:
	return Vector3((i % COLUMNS - (COLUMNS - 1) / 2.0) * STEP.x, 0, (i / COLUMNS - 0.5) * STEP.y * 1.15)


## Moves the loupe, and the eye down to it.
func _aim() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	var over := MIDDLE + _at(chosen)
	_tween.tween_property(_loupe, ^"position", over + Vector3(0, 0.002, 0) if close else MIDDLE + Vector3(0.38, 0, 0.1), 0.25)
	var eye := over + Vector3(0, 0.13, 0.0) if close else Vector3(0, 1.44, 0.24)
	var up := Vector3.FORWARD if close else Vector3.UP
	var to := global_transform * Transform3D(Basis.looking_at((over if close else MIDDLE) - eye, up), eye)
	var from := _station.view.global_transform
	_station.field_of_view = 0.0 if not close else 44.0
	_tween.tween_method(func(t: float) -> void: _station.aim(from.interpolate_with(to, t)), 0.0, 1.0, 0.3)


func _show() -> void:
	_glass.material_override = Blocks.material("#eef2ec g1.0" if on else "#cfd2cc r0.3")
	for old: Node in _row.get_children():
		old.queue_free()
	for i: int in count():
		var look := LullCameraPhoto.paper()
		LullCameraPhoto.put_on(look, _album, _album.negatives[i])
		look.set_shader_parameter(&"negative", 1.0)
		look.set_shader_parameter(&"border", Vector2(0.03, 0.036))
		look.set_shader_parameter(&"glow", 0.85 if on else 0.02)
		var quad := QuadMesh.new()
		quad.size = Vector2(0.106, 0.085)
		quad.material = look
		var node := part(quad, _at(i), _row)
		node.rotation = Vector3(-PI / 2.0, 0, 0)
