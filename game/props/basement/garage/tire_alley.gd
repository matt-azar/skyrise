class_name GarageTireAlley
extends Prop
## The attendants' game for slow nights: five old tires, rolled down a chalked lane at
## eighteen empty oil pails. It is played along +Z, and the origin is at the chalk line.

const TIRES := 5
const PAIL_RADIUS := 0.14
const PAIL_HIGH := 0.33
const SOFT := 2.6 ## Meters a second.
const HARD := 9.5
const WIND := 1.1 ## Seconds to draw it all the way back.
const SIDE := 0.85
const STACKS: Array[Vector2] = [Vector2(0.55, 7.2), Vector2(-0.6, 9.8), Vector2(0.2, 12.4)]
const PAINTS: Array[String] = ["#a5281c r0.45 m0.3", "#d9cfae r0.45 m0.2", "#2f5f73 r0.45 m0.3"]
const HINT := "Mouse  Aim     A and D  Step aside     Hold Space  Draw it back, then let go     Esc  Done"
const OVER := "Space  Set up the pails and play again     Esc  Done"
const CHALK := Color("e8e4d4")

var best := 0
var down := 0
var rolled := 0 ## Tires that have gone in this game.

var _station: PropStation
var _tires: Array[RigidBody3D] = []
var _pails: Array[RigidBody3D] = []
var _homes: Array[Transform3D] = []
var _x := 0.0
var _aim := 0.0
var _drawn := -1.0
var _going: RigidBody3D
var _since := 0.0
var _lean := 1.0
var _heard := 0.0
var _hum: AudioStreamPlayer3D
var _line: Label3D
var _best: Label3D
var _bulb: MeshInstance3D
var _light: SpotLight3D

static var _pail_meshes: Array[ArrayMesh] = []


func _ready() -> void:
	_build_lane()
	_build_board()
	_build_lamp()
	for i: int in STACKS.size():
		for row: int in 3:
			for spot: int in 3 - row:
				_build_pail(i, Vector3(STACKS[i].x + (spot - (2 - row) / 2.0) * (PAIL_RADIUS * 2.0 + 0.012), 0.002 + row * (PAIL_HIGH + 0.001), STACKS[i].y))
	for i: int in TIRES:
		var tire := GarageLoose.tire(self)
		tire.angular_damp = 0.12
		tire.linear_damp = 0.05
		tire.body_entered.connect(_on_hit.bind(tire))
		_tires.append(tire)
	_station = station("Roll a tire", HINT, Vector3(0.9, 0.75, 0.6), Vector3(0, 0.38, -0.05), Vector3(0, 1.5, -1.75), Vector3(0, 0.55, 4.0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_station.field_of_view = 62.0
	_hum = loop("loop_garage_roll", Vector3.ZERO, -80.0, 30.0)
	Blocks.light_from_probes(self)
	remember()
	set_up()
	set_physics_process(false)


# Building --------------------------------------------------------------------------------------


func _build_lane() -> void:
	var chalk := "#b9b4a4 r1 a0.55"
	for side: float in [-1.35, 1.35]: # In strokes, as by hand.
		for i: int in 7:
			var stroke := box(Vector3(0.045, 0.002, 1.92), Vector3(side + sin(i * 3.1 + side) * 0.012, 0.004, 1.0 + i * 2.02), chalk)
			stroke.rotation.y = sin(i * 2.3 + side) * 0.006
			stroke.visibility_range_end = 40.0
	box(Vector3(2.66, 0.002, 0.05), Vector3(0, 0.004, 0.32), chalk)
	# Tires behind it all, which stop what comes that far.
	var wall := StaticBody3D.new()
	wall.name = "Stop"
	add_child(wall)
	var scene := (load(GarageLoose.TIRE) as PackedScene).instantiate()
	var model := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = model.mesh
	many.instance_count = 25
	for i: int in 25:
		var level := i % 5
		var across := i / 5
		var at := Vector3((across - 2) * 0.64 + sin(i * 5.1) * 0.025, (level + 0.5) * 0.167, 14.75 + cos(i * 3.7) * 0.03)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, PI / 2.0), at) * model.transform)
	scene.free()
	var drawn := MultiMeshInstance3D.new()
	drawn.multimesh = many
	drawn.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	wall.add_child(drawn)
	Blocks.add_shape(wall, "Shape", Vector3(3.2, 0.84, 0.6), Vector3(0, 0.42, 14.75))


## A shop lamp on a cord over the pails, so that they can be seen from the line.
func _build_lamp() -> void:
	var at := pivot(Vector3(0, 2.75, 8.2))
	cylinder(0.007, 1.0, Vector3(0, 0.6, 0), "#15130f r0.8", at)
	cylinder(0.035, 0.09, Vector3(0, 0.1, 0), "#15130f r0.5", at)
	# Outside upward, over the top and down the inside.
	lathe([Vector2(0.235, -0.09), Vector2(0.23, -0.075), Vector2(0.15, 0.0), Vector2(0.06, 0.05), Vector2(0.0, 0.058)] as Array[Vector2], Vector3.ZERO, "#2f5a48 r0.35 m0.2", at)
	lathe([Vector2(0.0, 0.05), Vector2(0.055, 0.042), Vector2(0.144, -0.006), Vector2(0.225, -0.08), Vector2(0.235, -0.09)] as Array[Vector2], Vector3.ZERO, "#efe9d8 r0.5 g0.5", at)
	_bulb = ball(0.045, Vector3(0, -0.045, 0), "#ffe2b0 r0.4 g5", at)
	_light = SpotLight3D.new()
	_light.position = Vector3(0, -0.05, 0)
	_light.rotation.x = -PI / 2.0
	_light.spot_range = 7.5
	_light.spot_angle = 62.0
	_light.light_color = Color("ffdcaa")
	_light.light_energy = 3.2
	_light.light_specular = 0.3
	_light.light_bake_mode = Light3D.BAKE_DISABLED
	_light.distance_fade_enabled = true
	_light.distance_fade_begin = 32.0
	_light.distance_fade_length = 8.0
	at.add_child(_light)
	var basement := Basement.of(self)
	basement.power_changed.connect(_power)
	_power(basement.power())


func _power(on: bool) -> void:
	_light.visible = on
	_bulb.visible = on


## A slate on the wall to the left of whoever plays.
func _build_board() -> void:
	var board := pivot(Vector3(2.12, 1.5, 1.7))
	board.rotation.y = -PI / 2.0
	box(Vector3(0.95, 0.78, 0.03), Vector3(0, 0, 0.015), "#6b4322 r0.6", board)
	box(Vector3(0.87, 0.7, 0.01), Vector3(0, 0, 0.03), "#1f2a26 r0.9", board)
	words("FIVE TIRES", 0.12, Vector3(0, 0.23, 0.037), Color("e8d9a0"), "hand", board)
	_line = words("", 0.1, Vector3(0, 0.06, 0.037), CHALK, "hand", board)
	words("Moe  15 of 18", 0.085, Vector3(0, -0.09, 0.037), Color("9fb0a0"), "hand", board)
	_best = words("", 0.1, Vector3(0, -0.23, 0.037), Color("e8d9a0"), "hand", board)


static func _pail_mesh(which: int) -> ArrayMesh:
	if _pail_meshes.is_empty():
		for paint: String in PAINTS:
			var made := ArrayMesh.new()
			var r := PAIL_RADIUS
			var pieces: Array = [
				[[Vector2(0.0, 0.0), Vector2(r - 0.012, 0.0), Vector2(r - 0.004, 0.006), Vector2(r - 0.004, 0.016), Vector2(r - 0.009, 0.02), Vector2(r - 0.008, 0.1), Vector2(r - 0.003, 0.105), Vector2(r - 0.008, 0.11)], paint],
				[[Vector2(r - 0.008, 0.11), Vector2(r - 0.0075, 0.225)], "#e2dcc6 r0.5" if which_is_dark(paint) else "#26343a r0.5"],
				[[Vector2(r - 0.008, 0.225), Vector2(r - 0.003, 0.23), Vector2(r - 0.008, 0.235), Vector2(r - 0.007, 0.305), Vector2(r, 0.312), Vector2(r, 0.326), Vector2(r - 0.008, PAIL_HIGH), Vector2(r - 0.018, 0.322), Vector2(0.03, 0.322), Vector2(0.028, 0.329), Vector2(0.0, 0.329)], paint]]
			for piece: Array in pieces:
				var one := Shapes.lathe(PackedVector2Array(piece[0] as Array), Blocks.material(piece[1]), 20)
				made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Shapes.arrays_of(one))
				made.surface_set_material(made.get_surface_count() - 1, Blocks.material(piece[1]))
			_pail_meshes.append(made)
	return _pail_meshes[which]


static func which_is_dark(paint: String) -> bool:
	return Color(paint.split(" ")[0]).get_luminance() < 0.4


func _build_pail(which: int, at: Vector3) -> void:
	var pail := RigidBody3D.new()
	pail.mass = 0.9
	pail.contact_monitor = true
	pail.max_contacts_reported = 2
	pail.continuous_cd = true
	pail.angular_damp = 0.4
	pail.linear_damp = 0.1
	pail.add_to_group(GarageLoose.BODIES)
	add_child(pail)
	var node := MeshInstance3D.new()
	node.mesh = _pail_mesh(which)
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	pail.add_child(node)
	var shape := CylinderShape3D.new()
	shape.radius = PAIL_RADIUS
	shape.height = PAIL_HIGH
	var solid := CollisionShape3D.new()
	solid.shape = shape
	solid.position.y = PAIL_HIGH / 2.0
	pail.add_child(solid)
	pail.set_meta(&"sound", "garage_pail")
	pail.set_meta(&"pitch", 1.0)
	pail.body_entered.connect(_on_hit.bind(pail))
	_pails.append(pail)
	_homes.append(Transform3D(Basis(Vector3.UP, _pails.size() * 1.9), at))


# Playing -----------------------------------------------------------------------------------------


func set_up() -> void:
	for i: int in _pails.size():
		_still(_pails[i], _homes[i])
	for i: int in TIRES:
		_put_by(i)
	rolled = 0
	down = 0
	_x = 0.0
	_aim = 0.0
	_going = null
	_drawn = -1.0
	_ready_tire()
	_show()


func _still(body: RigidBody3D, at: Transform3D) -> void:
	body.freeze = false
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.transform = at
	body.sleeping = true


## Those that wait lie in a pile beside the player.
func _put_by(i: int) -> void:
	_still(_tires[i], Transform3D(Basis(Vector3.UP, i * 1.1) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(-1.25 + sin(i * 2.0) * 0.02, (TIRES - 1 - i + 0.5) * (GarageLoose.TIRE_WIDTH + 0.002), -0.25)))


## Holds the next one upright at the line.
func _ready_tire() -> void:
	if rolled >= TIRES:
		return
	_tires[rolled].freeze = true
	_hold()


func _hold() -> void:
	if rolled >= TIRES or _going != null:
		return
	var back := smoothstep(0.0, 1.0, _strength()) * 0.7
	var way := Basis(Vector3.UP, _aim)
	var turn := Basis(Vector3.UP, PI / 2.0) * Basis(Vector3.BACK, back / GarageLoose.TIRE_RADIUS)
	_tires[rolled].transform = Transform3D(way * turn, Vector3(_x, GarageLoose.TIRE_RADIUS + 0.003, 0) - way.z * back)
	if _station != null and _station.in_use():
		var eye := Vector3(_x * 0.85, 1.5, 0) - way.z * 1.75
		_station.aim(global_transform * Transform3D(Basis.looking_at(Vector3(_x, 0.35, 0) + way.z * 6.0 - eye), eye))


func _strength() -> float:
	return clampf(_drawn / WIND, 0.0, 1.0) if _drawn >= 0.0 else 0.0


func _on_began() -> void:
	set_physics_process(true)
	_station.say_hint(HINT if rolled < TIRES or _going != null else OVER)
	_hold()


func _on_finished() -> void:
	_drawn = -1.0
	_hold()


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _going == null:
		_aim = clampf(_aim - (event as InputEventMouseMotion).screen_relative.x * Player.MOUSE_RADIANS * Settings.mouse_sensitivity * 0.45, -0.24, 0.24)
	elif event.is_action_pressed(&"fire") and _going == null and rolled >= TIRES:
		sound("garage_pail", Vector3(STACKS[0].x, 0.3, STACKS[0].y), -8.0, 1.1)
		set_up()
		_station.say_hint(HINT)
		_station._armed = false


func _physics_process(delta: float) -> void:
	_heard = maxf(_heard - delta, 0.0)
	if _going != null:
		_follow(delta)
	elif _station.in_use() and rolled < TIRES:
		var side := _station.stick().x
		_x = clampf(_x - side * delta * 0.8, -SIDE, SIDE) # +X is to the left of someone who looks along +Z.
		_aim = clampf(_aim - Input.get_axis(&"look_left", &"look_right") * delta * 0.25, -0.24, 0.24)
		if _station.is_held():
			_drawn = maxf(_drawn, 0.0) + delta
		elif _drawn >= 0.0:
			_roll()
		_hold()
	elif not _station.in_use():
		set_physics_process(false)


func _roll() -> void:
	var speed := lerpf(SOFT, HARD, _strength())
	var way := Basis(Vector3.UP, _aim).z
	_drawn = -1.0
	_going = _tires[rolled]
	rolled += 1
	_since = 0.0
	_lean = 1.0 if randf() < 0.5 else -1.0
	_going.freeze = false
	_going.sleeping = false
	_going.linear_velocity = global_basis * (way * speed)
	_going.angular_velocity = global_basis * (Basis(Vector3.UP, _aim).x * (speed / GarageLoose.TIRE_RADIUS))
	sound("garage_tire", _going.position, -10.0, 1.1)
	_show()


## Until it lies down or has gone long enough.
func _follow(delta: float) -> void:
	_since += delta
	var speed := _going.linear_velocity.length()
	var upright := 1.0 - absf(_going.global_basis.z.y)
	if speed > 0.4 and upright > 0.5 and _going.position.y < 0.5:
		if not _hum.playing:
			_hum.play()
		_hum.position = _going.position
		_hum.volume_db = lerpf(-30.0, -6.0, clampf(speed / HARD, 0.0, 1.0))
		_hum.pitch_scale = clampf(0.8 + speed * 0.09, 0.8, 1.7)
	else:
		_hum.stop()
	if speed < 1.7 and upright > 0.3: # A slow tire wobbles, curls round and falls over.
		_going.apply_torque(_going.linear_velocity.normalized() * _lean * (1.7 - speed) * 5.0)
	_count()
	if (_since > 1.6 and speed < 0.12 and _pails_rest()) or _since > 7.0:
		_going = null
		_hum.stop()
		if rolled >= TIRES:
			_end()
		else:
			_ready_tire()


func _pails_rest() -> bool:
	return _pails.all(func(pail: RigidBody3D) -> bool: return pail.sleeping or pail.linear_velocity.length() < 0.15)


func _count() -> void:
	var before := down
	down = 0
	for i: int in _pails.size():
		if _pails[i].transform.basis.y.y < 0.75 or _pails[i].position.distance_to(_homes[i].origin) > 0.3:
			down += 1
	if down != before:
		_show()


func _end() -> void:
	if down > best:
		best = down
		Captions.say(self, "%d of %d pails, your best so far." % [down, _pails.size()])
	else:
		Captions.say(self, "%d of %d pails." % [down, _pails.size()])
	fact("garage_tires")
	_show()
	_station.say_hint(OVER)


func _on_hit(_other: Node, body: RigidBody3D) -> void:
	if _heard <= 0.0:
		_heard = 0.045 if is_physics_processing() else 0.0
		GarageLoose.knock(self, body, 2.0)


func _show() -> void:
	_line.text = "%d down, %d to go" % [down, TIRES - rolled] if rolled > 0 else "%d pails" % _pails.size()
	_best.text = "You  %d of %d" % [best, _pails.size()] if best > 0 else "You  -"


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", 0))
	_show()
