extends Prop
## The rolling ladder of the great wall. Push it along from the ground, or climb it:
## W and S go up and down, A and D roll, the mouse looks round, and whatever is in
## front of the eyes can still be used. The shelves are at -Z and the rail runs along X.

@export var reach := 2.0
@export var start := 1.2

const TOP := Vector3(0, 2.36, 0.08)
const FOOT := Vector3(0, 0.05, 0.72)
const LOW := 1.55
const HIGH := 2.98
const PACE := 1.1

var along := 0.0
var height := LOW

var _ladder: Node3D
var _station: PropStation
var _shape: CollisionShape3D
var _rolling: AudioStreamPlayer3D
var _yaw := 0.0
var _pitch := 0.0
var _move: Tween
var _aimed: Interactable
var _shown := ""


func _ready() -> void:
	remember()
	along = start
	_ladder = pivot(Vector3(along, 0, 0))
	_ladder.name = "Carriage"
	var wood: Array = []
	var brass: Array = []
	for side: float in [-1.0, 1.0]:
		wood.append([Shapes.tube(PackedVector3Array([FOOT + Vector3(side * 0.23, 0, 0), TOP + Vector3(side * 0.2, 0.14, -0.035)]), 0.022, null, 8), Vector3.ZERO])
		brass.append([Shapes.tube(PackedVector3Array([TOP + Vector3(side * 0.2, 0.1, -0.02), TOP + Vector3(side * 0.2, 0.17, -0.05), TOP + Vector3(side * 0.2, 0.12, -0.085)]), 0.009, null, 8), Vector3.ZERO])
		brass.append([Shapes.sphere(Vector3(0.024, 0.1, 0.1), null, 16), FOOT + Vector3(side * 0.265, 0, 0)])
	for i: int in 8:
		var at := FOOT.lerp(TOP, (i + 1) / 9.0)
		wood.append([Blocks.rounded_mesh(Vector3(0.43, 0.024, 0.085), 0.008, HospitalPharmacy.WOOD), at])
		brass.append([Blocks.box_mesh(Vector3(0.4, 0.004, 0.012), HospitalPharmacy.BRASS), at + Vector3(0, 0.0115, 0.036)])
	part(HospitalPharmacy.joined({HospitalPharmacy.WOOD: wood, HospitalPharmacy.BRASS: brass}), Vector3.ZERO, _ladder)
	var tag := pivot(FOOT.lerp(TOP, 3.0 / 9.0) + Vector3(0, 0, 0.044), _ladder)
	HospitalPharmacy.write_label(tag, "UP", 0.016)
	_shape = CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.5, 2.4, 0.06)
	_shape.shape = box_shape
	add_child(_shape)
	_rolling = loop("loop_hotel_lib_roll", Vector3(0, 0.1, 0.7), -7.0, 14.0, _ladder)
	handle("Push the ladder along", Vector3(0.54, 0.7, 0.26), Vector3(0, 0.5, 0.62), _push, _ladder)
	_station = station("Climb the ladder", "[W] [S]  Up and down     [A] [D]  Roll     [E]  Use what is in front", Vector3(0.5, 0.75, 0.2), Vector3(0, 1.25, 0.42), Vector3.ZERO, Vector3(0, 0, -1))
	_station.reparent(_ladder)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	set_process(false)
	set_physics_process(false)
	_roll_to(along)


func capture() -> Variant:
	return along


func restore(state: Variant) -> void:
	_roll_to(float(state) if state is float or state is int else start)


func _roll_to(x: float) -> void:
	along = clampf(x, -reach, reach)
	_ladder.position.x = along
	_shape.transform = Transform3D(Basis(Vector3.RIGHT, -atan2(FOOT.z - TOP.z, TOP.y - FOOT.y)), (FOOT + TOP) / 2.0 + Vector3(along, 0, 0))


func _push(player: Player) -> void:
	var away := signf(along - to_local(player.global_position).x)
	if absf(along + away * 0.3) > reach:
		away = -away
	if _move != null:
		_move.kill()
	_rolling.play()
	_shape.disabled = true
	_move = create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_move.tween_method(_roll_to, along, along + away * 1.2, 1.5)
	_move.tween_callback(func() -> void:
		_rolling.stop()
		_settle())


## Becomes solid again once nobody stands in it.
func _settle() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	while player != null and Vector2(to_local(player.global_position).x - along, to_local(player.global_position).z - 0.4).length() < 0.75:
		await get_tree().create_timer(0.3).timeout
	_shape.disabled = _station.in_use()


func _on_began() -> void:
	if _move != null:
		_move.kill()
	_shape.disabled = true
	height = LOW + 0.3
	_yaw = 0.0
	_pitch = 0.0
	_look()
	sound("hospital_pharmacy_step", Vector3(along, 0.4, 0.6), -6.0)
	set_process(true)
	set_physics_process(true)


func _on_finished() -> void:
	set_process(false)
	set_physics_process(false)
	_aimed = null
	_shown = ""
	_rolling.stop()
	var player := _station.player
	if player != null and is_inside_tree():
		player.prompt_changed.emit("")
		player.place(to_global(Vector3(along, 0.02, 1.15)), global_rotation.y + _yaw, _pitch)
		_settle()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_turn(-motion)
	elif event.is_action_pressed(&"interact") and _station._armed:
		use_ahead()
	elif event.is_action_pressed(Hands.USE):
		var hands := Hands.of(_station.player)
		if hands.item != null and hands.item is HospitalPharmacyTray:
			(hands.item as HospitalPharmacyTray).turn()
			hands.describe()


## Uses whatever is straight ahead, as if standing on the floor there.
func use_ahead() -> void:
	if _aimed != null and is_instance_valid(_aimed) and _aimed.enabled:
		_aimed.use(_station.player)


func _turn(by: Vector2) -> void:
	_yaw = wrapf(_yaw + by.x, -PI, PI)
	_pitch = clampf(_pitch + by.y, -1.4, 1.3)


func _physics_process(_delta: float) -> void:
	var from := _station.view.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from - _station.view.global_basis.z * Player.REACH, 1 | Interactable.LAYER, [_station.get_rid(), _station.player.get_rid(), get_rid()])
	query.collide_with_areas = true
	var found := get_world_3d().direct_space_state.intersect_ray(query).get("collider") as Interactable
	_aimed = found if found != null and found.enabled and not found is ActivityStation and found.get_parent() != _ladder else null
	var text := ""
	if _aimed != null:
		var wall := _aimed.get_parent() as HospitalPharmacyWall
		if wall != null and _aimed.has_meta(&"place"):
			_aimed.prompt = wall.prompt_for(int(_aimed.get_meta(&"place")), _station.player)
		text = _aimed.prompt
	if text != _shown:
		_shown = text
		_station.player.prompt_changed.emit(text)


func _process(delta: float) -> void:
	var stick := _station.stick()
	_turn(Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up") * Player.STICK_RADIANS * delta)
	var before := roundi(height / 0.26)
	height = clampf(height - stick.y * PACE * delta, LOW, HIGH)
	if roundi(height / 0.26) != before:
		sound("hospital_pharmacy_step", Vector3(along, height - 1.5, 0.4), -14.0, randf_range(0.92, 1.08))
	if absf(stick.x) > 0.1:
		var side := stick.x if cos(_yaw) >= 0.0 else -stick.x # Right is right, whichever way they face.
		var last := along
		_roll_to(along + side * 1.3 * delta)
		if not _rolling.playing and last != along:
			_rolling.play()
		elif last == along:
			_rolling.stop()
	else:
		_rolling.stop()
	_look()
	if height < LOW + 0.02 and stick.y > 0.5:
		_station.leave()


func _look() -> void:
	var lean := FOOT.lerp(TOP, clampf((height - 0.9) / 2.4, 0.0, 1.0)).z
	_station.view.global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, 0)), Vector3(along, height, lean + 0.42))
