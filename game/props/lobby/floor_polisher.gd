extends Prop
## A ride-on floor polisher. W and S drive, A and D steer, and the floor shines
## behind it for a while. It opens doors it bumps into.
##
## It faces +Z. Its solid part is the unseen box in its data.

const TOP_SPEED := 2.3
const REVERSE := 1.0
const TURN := 1.5
const BRUSH := 0.3 # Half the width of the shine.
const MARK_EVERY := 0.14
const EYE := Vector3(0, 1.34, -0.42)
const RIDER_RADIUS := 0.32
## Never drive into the elevator, or park across its door.
const KEEP_OUT := Rect2(-1.3, -2.0, 2.6, 4.7)

var speed := 0.0

var _station: PropStation
var _wheel: Node3D
var _brush: Node3D
var _beacon: MeshInstance3D
var _hum: AudioStreamPlayer3D
var _sheen: FloorSheen
var _rider: Player
var _look := Vector2.ZERO
var _marked := Vector3.INF
var _bumped := 0.0
var _clock := 0.0


func _ready() -> void:
	remember()
	_build()
	_station = station("Ride the floor polisher", "[W] [S]  Drive      [A] [D]  Steer      [Esc]  Climb off",
			Vector3(0.7, 1.05, 1.2), Vector3(0, 0.55, 0), EYE, EYE + Vector3(0, -0.42, 1))
	_station.began.connect(_climb_on)
	_station.finished.connect(_climb_off)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_look -= (event as InputEventMouseMotion).screen_relative * Player.MOUSE_RADIANS * Settings.mouse_sensitivity
			_look = _look.clamp(Vector2(-1.9, -0.9), Vector2(1.9, 0.6)))
	set_physics_process(false)
	set_process(false)


func capture() -> Variant:
	return [position.x, position.z, rotation.y]


func restore(state: Variant) -> void:
	var saved := state as Array
	if saved.size() == 3:
		position = Vector3(saved[0], position.y, saved[1])
		rotation.y = saved[2]


func _climb_on() -> void:
	_rider = _station.player
	_rider.add_collision_exception_with(self)
	add_collision_exception_with(_rider)
	_look = Vector2.ZERO
	_marked = Vector3.INF
	if _sheen == null:
		_sheen = FloorSheen.on_floor(self, Color(0.36, 0.34, 0.32), 26.0, 0.34)
	if _hum == null:
		_hum = loop("loop_polisher", Vector3(0, 0.3, 0.3), -9.0, 26.0)
	sound("breaker", Vector3(0, 0.8, 0.3), -10.0)
	_hum.pitch_scale = 0.7
	_hum.play()
	set_physics_process(true)
	set_process(true)


func _climb_off() -> void:
	set_physics_process(false)
	set_process(false)
	speed = 0.0
	if _hum != null:
		_hum.stop()
	if not is_inside_tree() or _rider == null:
		_rider = null
		return
	sound("breaker", Vector3(0, 0.8, 0.3), -12.0, 0.8)
	_rider.place(_free_spot(), wrapf(global_rotation.y + PI, -PI, PI), -0.15)
	_rider.remove_collision_exception_with(self)
	remove_collision_exception_with(_rider)
	_rider = null
	_beacon.mesh.surface_set_material(0, Blocks.material("#c06a10 r0.2"))


## Somewhere beside the machine with room to stand.
func _free_spot() -> Vector3:
	var body := CylinderShape3D.new()
	body.radius = RIDER_RADIUS
	body.height = 1.6
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.collision_mask = 1
	var from := global_position + Vector3.UP
	var space := get_world_3d().direct_space_state
	for reach: float in [0.75, 1.0, 1.3, 1.7]:
		for way: Vector3 in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1.25), Vector3(0, 0, 1.25), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
			var at := global_transform * (way * reach)
			query.transform.origin = at + Vector3.UP * 0.95
			var wall := PhysicsRayQueryParameters3D.create(from, at + Vector3.UP, 1, [get_rid(), _rider.get_rid()])
			if space.intersect_shape(query, 1).is_empty() and space.intersect_ray(wall).is_empty():
				return at + Vector3.UP * 0.02
	return global_position + Vector3.UP * 1.1 # Boxed in: stand on the machine.


func _physics_process(delta: float) -> void:
	var stick := _station.stick()
	var goal := -stick.y * (TOP_SPEED if stick.y < 0.0 else REVERSE)
	speed = move_toward(speed, goal, delta * (1.6 if absf(goal) > absf(speed) else 3.0))
	_bumped -= delta
	# The back wheels steer, so it only turns while it rolls.
	var turn := -stick.x * TURN * delta * clampf(speed / 0.8, -1.0, 1.0)
	if not is_zero_approx(turn):
		var turned := global_transform
		turned.basis = turned.basis.rotated(Vector3.UP, turn)
		if not test_move(turned, Vector3.ZERO):
			global_transform = turned
	var step := global_basis.z * speed * delta
	if _keeps_out(step):
		_bump(null)
		step = Vector3.ZERO
	var hit := move_and_collide(step)
	if hit != null:
		_bump(hit.get_collider() as Node)
		var slide := hit.get_remainder().slide(hit.get_normal())
		slide.y = 0.0
		move_and_collide(slide * 0.6)
	if _rider != null:
		_rider.place(global_position + Vector3.UP * 0.02)
	_mark_floor()
	_hum.pitch_scale = lerpf(_hum.pitch_scale, 0.9 + 0.25 * absf(speed) / TOP_SPEED, 1.0 - exp(-4.0 * delta))


func _process(delta: float) -> void:
	_clock += delta
	_wheel.rotation.z = lerp_angle(_wheel.rotation.z, _station.stick().x * 0.9, 1.0 - exp(-8.0 * delta))
	_brush.rotation.y += delta * 14.0
	_beacon.mesh.surface_set_material(0, Blocks.material("#ff9a30 g3" if fmod(_clock, 1.1) < 0.55 else "#c06a10 r0.2"))
	var shake := Vector3(0, sin(_clock * 71.0) * 0.0009, 0)
	var seen := Basis(Vector3.UP, PI + _look.x) * Basis(Vector3.RIGHT, -0.4 + _look.y)
	_station.aim(global_transform * Transform3D(seen, EYE + shake))


func _keeps_out(step: Vector3) -> bool:
	var floors := FloorManager.containing(self)
	if floors == null:
		return false
	var nose := floors.floor_root.to_local(global_position + global_basis.z * 0.55 * signf(speed))
	var way := floors.floor_root.global_basis.inverse() * step
	var before := Vector2(nose.x, nose.z)
	var after := before + Vector2(way.x, way.z)
	var middle := KEEP_OUT.get_center()
	return KEEP_OUT.has_point(after) and after.distance_to(middle) < before.distance_to(middle)


func _bump(what: Node) -> void:
	if _bumped <= 0.0 and absf(speed) > 0.3:
		sound("door_close", Vector3(0, 0.3, 0.5 * signf(speed)), -12.0, 1.4)
		_bumped = 0.6
	speed *= 0.3
	var door := what.get_parent() as Door if what != null else null
	if door != null and not door.is_open:
		door.open(global_position)


func _mark_floor() -> void:
	var here := global_position + Vector3.UP * 0.004
	if _marked != Vector3.INF and here.distance_to(_marked) < MARK_EVERY:
		return
	var side := global_basis.x * BRUSH
	_sheen.add(here + side, here - side, _marked != Vector3.INF)
	_marked = here


func _build() -> void:
	var enamel := "#1a5039 r0.22"
	rounded(Vector3(0.56, 0.3, 0.8), 0.06, Vector3(0, 0.31, -0.08), enamel)
	rounded(Vector3(0.5, 0.2, 0.36), 0.05, Vector3(0, 0.54, -0.32), enamel) # Motor, under the seat.
	rounded(Vector3(0.44, 0.09, 0.36), 0.035, Vector3(0, 0.69, -0.3), Lobby.COGNAC)
	rounded(Vector3(0.44, 0.3, 0.08), 0.035, Vector3(0, 0.87, -0.5), Lobby.COGNAC).rotation.x = -0.12
	rounded(Vector3(0.58, 0.05, 0.84), 0.02, Vector3(0, 0.17, -0.08), Lobby.STEEL)
	rounded(Vector3(0.46, 0.36, 0.09), 0.035, Vector3(0, 0.58, 0.28), enamel) # Dash.
	rounded(Vector3(0.36, 0.03, 0.02), 0.008, Vector3(0, 0.5, 0.33), Lobby.STEEL)
	rounded(Vector3(0.36, 0.03, 0.02), 0.008, Vector3(0, 0.44, 0.33), Lobby.STEEL)
	tube([Vector3(0, 0.72, 0.27), Vector3(0, 0.93, 0.13)], 0.016, Lobby.STEEL)
	for side: float in [-1.0, 1.0]:
		cylinder(0.045, 0.03, Vector3(side * 0.15, 0.62, 0.33), "#f4ecd0 r0.1").rotation.x = PI / 2.0
		cylinder(0.12, 0.07, Vector3(side * 0.27, 0.12, -0.34), "#161616 r0.8").rotation.z = PI / 2.0
		cylinder(0.055, 0.075, Vector3(side * 0.27, 0.12, -0.34), Lobby.STEEL).rotation.z = PI / 2.0
	lathe([Vector2(0.29, 0.07), Vector2(0.31, 0.09), Vector2(0.3, 0.15), Vector2(0.24, 0.2), Vector2(0, 0.21)], Vector3(0, 0, 0.27), enamel) # Brush cover.
	lathe([Vector2(0.312, 0.085), Vector2(0.322, 0.09), Vector2(0.322, 0.11), Vector2(0.312, 0.115)], Vector3(0, 0, 0.27), "#161616 r0.8")
	tube([Vector3(-0.2, 0.86, -0.56), Vector3(-0.2, 1.12, -0.56)], 0.009, Lobby.STEEL)
	Lobby.merge(self)
	_beacon = lathe([Vector2(0.032, 0), Vector2(0.032, 0.03), Vector2(0.022, 0.055), Vector2(0, 0.06)], Vector3(-0.2, 1.12, -0.56), "#c06a10 r0.2")
	words("GLEAM  400", 0.055, Vector3(0, 0.56, 0.3265), Color("e8dfc8"), "script")
	_brush = pivot(Vector3(0, 0, 0.27))
	cylinder(0.27, 0.06, Vector3(0, 0.035, 0), "#cfc4a4 r1", _brush)
	for i: int in 3:
		var way := Vector3(sin(TAU * i / 3.0), 0, cos(TAU * i / 3.0))
		box(Vector3(0.02, 0.062, 0.24), way * 0.14 + Vector3(0, 0.035, 0), "#8a7c5c r1", _brush).rotation.y = TAU * i / 3.0
	Lobby.merge(_brush)
	var column := pivot(Vector3(0, 0.93, 0.13))
	column.rotation.x = -0.6
	_wheel = pivot(Vector3.ZERO, column)
	var rim := TorusMesh.new()
	rim.inner_radius = 0.14
	rim.outer_radius = 0.165
	rim.rings = 28
	rim.ring_segments = 10
	rim.material = Blocks.material(Lobby.BLACK)
	part(rim, Vector3.ZERO, _wheel).rotation.x = PI / 2.0
	for i: int in 3:
		var spoke := box(Vector3(0.018, 0.145, 0.008), Vector3.ZERO, Lobby.STEEL, _wheel)
		spoke.transform = Transform3D(Basis(Vector3.BACK, TAU * i / 3.0 + PI), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0))
	cylinder(0.028, 0.02, Vector3.ZERO, Lobby.BRASS, _wheel).rotation.x = PI / 2.0
	Lobby.merge(_wheel)
