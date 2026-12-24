class_name HotelLadder
extends Prop
## The rolling ladder. Push it along its rail from the ground, or climb it: W
## and S go up and down, A and D roll, and the mouse looks around. The shelves
## are at -Z and the rail runs along X.

@export var reach := 2.6
@export var start := 0.0

const TOP := Vector3(0, 2.62, 0.08)
const FOOT := Vector3(0, 0.05, 0.78)
const LOW := 1.55
const HIGH := 3.22
const PACE := 1.1

## What there is to find on top of the shelves, by place along the rail.
const FINDS: Dictionary[float, String] = {
	-1.9: "A cup of tea, up here on top of the shelves. It is still warm.",
	0.1: "A very small chair, facing the room. It has been dusted.",
	2.0: "Somebody has written in the dust: YOU CAN SEE EVERYTHING FROM HERE.",
}

var along := 0.0
var height := LOW

var _ladder: Node3D
var _station: PropStation
var _shape: CollisionShape3D
var _rolling: AudioStreamPlayer3D
var _yaw := 0.0
var _pitch := 0.0
var _found := 0.0
var _move: Tween


func _ready() -> void:
	remember()
	along = start
	_ladder = pivot(Vector3(along, 0, 0))
	var tool := ArrayMesh.new()
	for side: float in [-1.0, 1.0]:
		_join(tool, Shapes.tube([FOOT + Vector3(side * 0.24, 0, 0), TOP + Vector3(side * 0.2, 0.14, -0.03)], 0.021, Blocks.material("hotel_walnut"), 8))
	part(tool, Vector3.ZERO, _ladder)
	var rungs := MultiMeshInstance3D.new()
	rungs.multimesh = MultiMesh.new()
	rungs.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	rungs.multimesh.mesh = Blocks.rounded_mesh(Vector3(0.44, 0.024, 0.085), 0.008, "hotel_walnut")
	rungs.multimesh.instance_count = 9
	for i: int in 9:
		rungs.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, FOOT.lerp(TOP, (i + 1) / 10.0)))
	_ladder.add_child(rungs)
	for side: float in [-1.0, 1.0]:
		var wheel := cylinder(0.05, 0.022, FOOT + Vector3(side * 0.275, 0, 0), "hotel_gold", _ladder)
		wheel.rotation.z = PI / 2.0
		tube([TOP + Vector3(side * 0.2, 0.1, -0.02), TOP + Vector3(side * 0.2, 0.17, -0.05), TOP + Vector3(side * 0.2, 0.14, -0.085)], 0.009, "hotel_gold", _ladder)
	_shape = CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(0.5, 2.6, 0.06)
	_shape.shape = box_shape
	add_child(_shape)
	_rolling = loop("loop_hotel_lib_roll", Vector3(0, 0.1, 0.7), -6.0, 14.0, _ladder)
	handle("Push the ladder along", Vector3(0.56, 0.8, 0.3), Vector3(0, 0.55, 0.7), _push, _ladder)
	_station = station("Climb the ladder", "[W] [S]  Up and down      [A] [D]  Roll along", Vector3(0.56, 1.3, 0.3), Vector3(0, 1.65, 0.42), Vector3.ZERO, Vector3(0, 0, -1))
	_station.reparent(_ladder)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	set_process(false)
	_roll_to(along)


func capture() -> Variant:
	return along


func restore(state: Variant) -> void:
	_roll_to(float(state))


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
	_move.tween_method(_roll_to, along, along + away * 1.3, 1.5)
	_move.tween_callback(func() -> void:
		_rolling.stop()
		_settle())


## Becomes solid again once nobody stands in it.
func _settle() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	while player != null and Vector2(to_local(player.global_position).x - along, to_local(player.global_position).z - 0.45).length() < 0.75:
		await get_tree().create_timer(0.3).timeout
	_shape.disabled = _station.in_use()


func _on_began() -> void:
	if _move != null:
		_move.kill()
	_shape.disabled = true
	height = LOW + 0.35
	_yaw = 0.0
	_pitch = 0.0
	_look()
	sound("hotel_lib_piece", Vector3(along, 0.4, 0.6), -4.0, 0.5)
	set_process(true)


func _on_finished() -> void:
	set_process(false)
	_rolling.stop()
	var player := _station.player
	if player == null:
		player = get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if player != null and is_inside_tree():
		player.place(to_global(Vector3(along, 0.02, 1.2)), global_rotation.y + _yaw, _pitch)
		_settle()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
		_turn(-motion)


func _turn(by: Vector2) -> void:
	_yaw = wrapf(_yaw + by.x, -PI, PI)
	_pitch = clampf(_pitch + by.y, -1.4, 1.3)


func _process(delta: float) -> void:
	var stick := _station.stick()
	var look := Input.get_vector(&"look_right", &"look_left", &"look_down", &"look_up")
	_turn(look * Player.STICK_RADIANS * delta)
	var before := roundi(height / 0.26)
	height = clampf(height - stick.y * PACE * delta, LOW, HIGH)
	if roundi(height / 0.26) != before:
		sound("hotel_lib_piece", Vector3(along, height - 1.5, 0.4), -12.0, randf_range(0.45, 0.55))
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
	if height > HIGH - 0.1:
		for spot: float in FINDS:
			if absf(along - spot) < 0.5 and _found != spot:
				_found = spot
				Captions.say(self, FINDS[spot])
	elif height < LOW + 0.02 and stick.y > 0.5:
		_station.leave()


func _look() -> void:
	var lean := FOOT.lerp(TOP, clampf((height - 0.9) / 2.6, 0.0, 1.0)).z
	_station.view.global_transform = global_transform * Transform3D(Basis.from_euler(Vector3(_pitch, _yaw, 0)), Vector3(along, height, lean + 0.32))


func _join(onto: ArrayMesh, piece: ArrayMesh) -> void:
	onto.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, piece.surface_get_arrays(0))
	onto.surface_set_material(onto.get_surface_count() - 1, piece.surface_get_material(0))
