class_name MobyMastheadPerch
extends PierSeat
## A pair of eyes that travels, such as up the shrouds. Esc brings them back to where the
## body stands. `arrive` leaves the body somewhere new instead, without a blink.

var _since := 0.0


## Makes one whose eyes ride in `mount`. The rest is as in PierSeat.add.
static func make(to: Prop, prompt_text: String, hint_text: String, space: Vector3, at: Vector3, mount: Node3D) -> MobyMastheadPerch:
	var made := MobyMastheadPerch.new()
	made.name = "Perch"
	made.prompt = prompt_text
	made.hint = hint_text
	made.position = at
	made.process_priority = -1
	to.add_child(made, true)
	Blocks.add_shape(made, "Shape", space, Vector3.ZERO)
	made.view = Marker3D.new()
	mount.add_child(made.view)
	return made


## Steps off with the feet at `at`, still looking the same way.
func arrive(at: Node3D) -> void:
	if player == null:
		return
	var ahead := -view.global_basis.z
	player.place(at.global_position + Vector3.UP * 0.02, atan2(-ahead.x, -ahead.z), clampf(asin(ahead.y), -1.2, 1.2))
	leave()


## The head's turn from straight ahead, sideways and up, in radians.
func look() -> Vector2:
	return _look


## Seconds since the player last turned their head or pressed anything.
func stillness() -> float:
	return _since


func _begin() -> void:
	super()
	_since = 0.0


func _process(delta: float) -> void:
	super(delta)
	_since += delta


func _station_input(event: InputEvent) -> void:
	super(event)
	if event is InputEventMouseMotion or event.is_pressed():
		_since = 0.0


func _turn(by: Vector2) -> void:
	super(by)
	if by.length() > 0.0005:
		_since = 0.0
