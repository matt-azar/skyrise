class_name MobyInnSkittles
extends Prop
## Skittles in the back of the public room. Nine pins, three throws, and all nine go
## up again if they fall early, so twenty-seven is the most there can be.

enum { AIM, ROLL }

const PINS := 9
const GAP := 0.235
const FAR := -4.05 # The middle pin.
const BALL := 0.085
const LANE_LAYER := 1 << 9 # Apart from the building and the player.
const DECK := 0.022

var state := AIM
var throws := 0
var score := 0

var _station: PropStation
var _pins: Array[RigidBody3D] = []
var _homes: Array[Vector3] = []
var _standing: Array[bool] = []
var _ball: RigidBody3D
var _arrow: Node3D
var _slate: Label3D
var _rolling: AudioStreamPlayer3D
var _x := 0.0
var _turn := 0.0
var _power := 0.0
var _is_drawing := false
var _clock := 0.0
var _last_clack := 0.0


func _ready() -> void:
	remember()
	add_to_group(MobyInnParts.SLATE)
	var lane := StaticBody3D.new()
	lane.collision_layer = LANE_LAYER
	lane.collision_mask = 0
	add_child(lane)
	for wall: Array in [[Vector3(5.6, 0.2, 1.3), Vector3(-2.4, DECK - 0.1, 0)], [Vector3(5.6, 0.6, 0.06), Vector3(-2.4, 0.3, 0.56)], [Vector3(5.6, 0.6, 0.06), Vector3(-2.4, 0.3, -0.56)], [Vector3(0.1, 1.2, 1.2), Vector3(-5.05, 0.6, 0)]]:
		Blocks.add_shape(lane, "Wall", wall[0], wall[1])
	var shape := HotelParts.shared("moby_inn_pin", func() -> Array:
		return [HotelParts.lathe([Vector2(0, 0), Vector2(0.032, 0), Vector2(0.036, 0.01), Vector2(0.052, 0.10), Vector2(0.046, 0.165), Vector2(0.024, 0.215), Vector2(0.021, 0.235), Vector2(0.034, 0.27), Vector2(0.026, 0.305), Vector2(0, 0.312)] as Array[Vector2], 0, -0.15, 0, "#8f744c r0.5"), HotelParts.lathe([Vector2(0.0240, 0), Vector2(0.0262, 0.006), Vector2(0.0240, 0.012)] as Array[Vector2], 0, 0.065, 0, "#6a2f24 r0.6")])
	for i: int in PINS:
		var row := i / 3 - 1
		var file := i % 3 - 1
		# A diamond with one corner toward the player.
		var home := Vector3(FAR + (row + file) * GAP * 0.72, DECK + 0.151, (row - file) * GAP * 0.72)
		_homes.append(home)
		_standing.append(true)
		var pin := _body(shape, 1.1)
		var hull := CollisionShape3D.new()
		var form := CylinderShape3D.new()
		form.radius = 0.042
		form.height = 0.30
		hull.shape = form
		pin.add_child(hull)
		pin.position = home
		pin.body_entered.connect(_on_clack.bind(pin))
		_pins.append(pin)
	_ball = _body(HotelParts.shared("moby_inn_ball", func() -> Array: return [HotelParts.lathe(_round(BALL), 0, -BALL, 0, "#4a2f1c r0.35"), HotelParts.lathe([Vector2(BALL - 0.002, 0), Vector2(BALL + 0.0012, 0.005), Vector2(BALL - 0.002, 0.01)] as Array[Vector2], 0, -0.005, 0, "#8f744c r0.5")]), 3.2)
	var round_ := CollisionShape3D.new()
	var globe := SphereShape3D.new()
	globe.radius = BALL
	round_.shape = globe
	_ball.add_child(round_)
	_ball.continuous_cd = true
	_arrow = pivot(Vector3(-0.2, DECK + 0.003, 0))
	for i: int in 5:
		box(Vector3(0.10, 0.002, 0.016), Vector3(-0.18 - i * 0.19, 0, 0), "#e0d8c0 r1", _arrow)
	_arrow.hide()
	_station = station("Play at skittles", "[A] [D]  Move      Mouse  Aim      Hold and let go [Space]  Throw", Vector3(0.5, 0.35, 1.1), Vector3(-0.1, 0.18, 0), Vector3(0.95, 1.45, 0.0), Vector3(-3.4, 0.1, 0))
	_station.field_of_view = 48.0
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var motion := event as InputEventMouseMotion
		if motion != null and state == AIM:
			_turn = clampf(_turn - motion.screen_relative.x * 0.0006, -0.16, 0.16))
	_rolling = loop("loop_moby_inn_roll", Vector3.ZERO, -8.0, 14.0, _ball)
	# The scores, on the end wall of the alley
	part(HotelParts.shared("moby_inn_score_slate", func() -> Array: return [HotelParts.box(0.03, 0.62, 0.84, 0, 0, 0, "#5a3a20 r0.7"), HotelParts.box(0.012, 0.54, 0.76, 0.014, 0.04, 0, "#25282a r0.8")]), Vector3(-5.05, 1.22, 0))
	_slate = words("", 0.046, Vector3(-5.028, 1.53, 0), Color("d8dad2"), "hand")
	_slate.rotation.y = PI / 2.0
	var ship := Pequod.of(self)
	if ship != null:
		ship.restored.connect(refresh)
	refresh()
	_reset_ball()
	set_physics_process(false)


func capture() -> Variant:
	return null # The best score is in the ship's memory.


func restore(_state: Variant) -> void:
	pass


func refresh() -> void:
	var ship := Pequod.of(self)
	var best := int(ship.memory.get("inn_skittles", 0)) if ship != null else 0
	_slate.text = "SKITTLES, OF 27\nBulkington  22, and left early\nJonah  19\nQueequeg  27, with the harpoon.\nDisallowed.\nYou  %s" % (str(best) if best > 0 else "–")


func standing() -> int:
	return _standing.count(true)


func _body(mesh: Mesh, mass: float) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.collision_layer = LANE_LAYER
	body.collision_mask = LANE_LAYER
	body.mass = mass
	body.freeze = true
	body.contact_monitor = true
	body.max_contacts_reported = 2
	body.linear_damp = 0.12
	body.angular_damp = 0.5
	var wood := PhysicsMaterial.new()
	wood.bounce = 0.25
	wood.friction = 0.5
	body.physics_material_override = wood
	add_child(body)
	part(mesh, Vector3.ZERO, body).visibility_range_end = 0.0
	return body


func _on_began() -> void:
	if state == AIM and throws == 0:
		_set_up()
	_arrow.visible = state == AIM
	set_physics_process(true)


func _on_finished() -> void:
	_arrow.hide()
	_is_drawing = false
	_power = 0.0


func _set_up() -> void:
	for i: int in PINS:
		var pin := _pins[i]
		pin.freeze = true
		pin.linear_velocity = Vector3.ZERO
		pin.angular_velocity = Vector3.ZERO
		pin.transform = Transform3D(Basis.IDENTITY, _homes[i])
		pin.show()
		_standing[i] = true


func _reset_ball() -> void:
	state = AIM
	_ball.freeze = true
	_ball.transform = Transform3D(Basis.IDENTITY, Vector3(-0.2, DECK + BALL, _x))
	_rolling.stop()


func _physics_process(delta: float) -> void:
	if state == ROLL:
		_roll(delta)
		return
	if not _station.in_use():
		set_physics_process(false)
		return
	_x = clampf(_x - _station.stick().x * delta * 0.5, -0.40, 0.40)
	_turn = clampf(_turn - Input.get_axis(&"look_left", &"look_right") * delta * 0.15, -0.16, 0.16)
	_ball.position = Vector3(-0.2 + _power * 0.35, DECK + BALL, _x)
	_arrow.position.z = _x
	_arrow.rotation.y = _turn
	_arrow.scale.x = 0.7 + _power * 1.3
	if _station.is_held():
		_is_drawing = true
		_power = minf(_power + delta / 1.1, 1.0)
	elif _is_drawing:
		throw(_power)


## Rolls the ball from where it lies, along the chalked line.
func throw(power: float) -> void:
	_is_drawing = false
	_power = 0.0
	state = ROLL
	_clock = 0.0
	_arrow.hide()
	set_physics_process(true)
	for i: int in PINS:
		if _standing[i]:
			_pins[i].freeze = false
			_pins[i].sleeping = true
	var speed := lerpf(2.2, 7.0, power)
	_ball.freeze = false
	_ball.linear_velocity = Vector3(-1, 0, 0).rotated(Vector3.UP, _turn).rotated(Vector3.UP, global_rotation.y) * speed
	_ball.angular_velocity = Vector3(0, 0, speed / BALL).rotated(Vector3.UP, global_rotation.y)
	_rolling.play()
	sound("moby_inn_log", _ball.position, -14.0, 1.6)


func _roll(delta: float) -> void:
	_clock += delta
	var speed := _ball.linear_velocity.length()
	_rolling.volume_db = lerpf(-30.0, -7.0, clampf(speed / 4.0, 0.0, 1.0))
	if _clock < 1.2 or (_clock < 6.0 and (speed > 0.25 or _pins.any(func(pin: RigidBody3D) -> bool: return not pin.freeze and pin.linear_velocity.length() > 0.12))):
		return
	var fallen := 0
	for i: int in PINS:
		if not _standing[i]:
			continue
		var pin := _pins[i]
		if pin.transform.basis.y.y < 0.85 or pin.position.y < DECK + 0.10:
			_standing[i] = false
			fallen += 1
			pin.hide()
			pin.position.y = -2.0
		pin.freeze = true
	throws += 1
	score += fallen
	if throws >= 3:
		_end()
	else:
		if standing() == 0:
			Captions.say(self, "All nine! Up they go again.")
			_set_up()
		else:
			Captions.say(self, "%s. %d so far." % [["None", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine"][fallen], score])
	_reset_ball()
	_arrow.visible = _station.in_use()


func _end() -> void:
	var ship := Pequod.of(self)
	var best := int(ship.memory.get("inn_skittles", 0)) if ship != null else 0
	var verdict := "%d." % score
	if score > best:
		verdict += " That goes on the slate."
		if ship != null:
			ship.memory["inn_skittles"] = score
	elif score == 0:
		verdict = "Nothing. The pins have been here longer than you."
	Captions.say(self, verdict)
	fact("moby_inn_skittles")
	throws = 0
	score = 0
	_set_up()
	refresh()


func _on_clack(_other: Node, pin: RigidBody3D) -> void:
	if state != ROLL or _clock - _last_clack < 0.05 and _clock > _last_clack:
		return
	if _other is StaticBody3D and pin.linear_velocity.length() < 0.6:
		return
	_last_clack = _clock
	sound("moby_inn_pins_%d" % (randi() % 3), pin.position, -7.0, randf_range(0.92, 1.1))


static func _round(radius: float) -> Array[Vector2]:
	var outline: Array[Vector2] = []
	for i: int in 13:
		var a := PI * i / 12.0
		outline.append(Vector2(sin(a) * radius, radius - cos(a) * radius))
	return outline
