class_name FreightForklift
extends FreightVehicle
## A 1962 counterbalance truck. The front wheels drive and the back ones steer,
## so its tail swings out. The forks carry any FreightPallet, with whatever is
## stacked on it, and set it down on anything flat.
##
## The origin is on the ground between the front wheels.

const TOP_SPEED := 2.7
const LOADED_SPEED := 1.9
const REVERSE_SPEED := 1.8
const ACCELERATION := 2.0
const BRAKING := 5.0
const WHEELBASE := 1.3
const MOST_STEER := 1.15
const LIFT_SPEED := 0.62
const HIGHEST := 4.6
const LOW := 0.045 # The forks at rest.
const FORK_FRONT := -1.62
const PAINT := "#c2862a r0.45 m0.1"
const IRON := "#26282a r0.6 m0.4"
const HINT := "[W][S] Drive    [A][D] Steer    [E] Raise    [Q] Lower    [Space] Horn    [Shift] Slow    [Esc] Get down"
## Places on the mast painted in the colors of the racks' shelves.
const MARKS: Array[Array] = [[0.0, "#d8d2be r0.6"], [1.7, "#d9b23a r0.6"], [3.4, "#b0402e r0.6"]]

var forks := LOW # Height of the forks' upper side.
var cargo: FreightPallet

var _steer := 0.0
var _lifting := 0.0
var _carriage: Node3D
var _inner: Node3D # The mast's second stage.
var _wheel: Node3D
var _tyres: Array[Node3D] = []
var _rear: Array[Node3D] = []
var _motor: AudioStreamPlayer3D
var _pump: AudioStreamPlayer3D
var _lamp: SpotLight3D
var _beacon: MeshInstance3D
var _held_at := Transform3D(Basis.IDENTITY, Vector3(0, 0, -1.12)) # The pallet, from the forks.
var _bumped := 0.0
var _sway := Vector2.ZERO # Pitch and roll of the eyes.
var _riding: Array[FreightPallet] = []


func _ready() -> void:
	add_to_group(&"freight_forklifts")
	remember()
	_build()
	Blocks.add_shape(self, "Body", Vector3(1.04, 1.1, 1.95), Vector3(0, 0.68, 0.72))
	Blocks.add_shape(self, "Mast", Vector3(0.84, 2.0, 0.2), Vector3(0, 1.12, -0.42))
	_seat_driver("Drive the forklift", HINT, Vector3(1.3, 1.5, 1.1), Vector3(-0.2, 1.0, 0.75), -PI / 2.0, Vector3(-0.13, 1.78, 0.72))
	_spots = [Vector3(-1.05, 0, 0.8), Vector3(1.05, 0, 0.8), Vector3(0, 0, 2.2), Vector3(-1.1, 0, 1.8), Vector3(1.1, 0, 1.8), Vector3(-1.2, 0, -0.4), Vector3(1.2, 0, -0.4)]
	_motor = loop("loop_freight_forklift", Vector3(0, 0.7, 1.2), -9.0, 26.0)
	_pump = loop("loop_freight_pump", Vector3(0, 0.7, 0.4), -8.0, 18.0)
	Basement.of(self)
	_pose()


func capture() -> Variant:
	return [position.x, position.z, rotation.y, forks, cargo.number if cargo != null else -1]


func restore(state: Variant) -> void:
	super(state)
	forks = float(state[3])
	cargo = null
	_riding = []
	for node: Node in get_tree().get_nodes_in_group(FreightPallet.GROUP):
		if int(state[4]) >= 0 and (node as FreightPallet).number == int(state[4]):
			cargo = node as FreightPallet
	_pose()


func carries(number: int) -> bool:
	return cargo != null and cargo.number == number


func _mounted() -> void:
	sound("freight_forklift_start", Vector3(0, 0.7, 1.0), -8.0)
	_motor.play()
	_lamp.visible = true
	if cargo != null:
		_riding = cargo.riders()
		var at := to_local(cargo.global_position)
		_held_at = Transform3D(global_basis.inverse() * cargo.global_basis, Vector3(at.x, 0, at.z))
	_beacon.material_override = Blocks.material("#ffb050 r0.3 g3")


func _dismounted() -> void:
	_motor.stop()
	_pump.stop()
	_lifting = 0.0
	_lamp.visible = false
	_beacon.material_override = null
	sound("freight_forklift_stop", Vector3(0, 0.7, 1.0), -10.0)


func _key(event: InputEvent) -> void:
	if event is InputEventKey and event.is_pressed() and not event.is_echo() and (event as InputEventKey).physical_keycode == KEY_SPACE:
		sound("freight_horn", Vector3(0, 1.0, 0), -4.0)


func _drive(delta: float, stick: Vector2) -> void:
	var slow := 0.4 if Input.is_action_pressed(&"sprint") else 1.0
	var top := (LOADED_SPEED if cargo != null else TOP_SPEED) * slow
	if forks > 1.2:
		top *= 0.55
	var wanted := -stick.y * (top if stick.y < 0.0 else REVERSE_SPEED * slow)
	var before := speed
	speed = move_toward(speed, wanted, (ACCELERATION if absf(wanted) > absf(speed) and wanted * speed >= 0.0 else BRAKING) * delta)
	_steer = move_toward(_steer, -stick.x * MOST_STEER, 2.4 * delta)
	_bumped = maxf(_bumped - delta, 0.0)
	# In steps, so a slow frame can't jump through a wall.
	var left := delta
	while left > 0.0001:
		var step := minf(left, 0.025)
		left -= step
		_roll(step)
	_lift(delta)
	var push := (speed - before) / maxf(delta, 0.001)
	var bump := sin(Time.get_ticks_msec() * 0.021) * 0.0016 * absf(speed)
	_sway = _sway.lerp(Vector2(push * 0.006 + bump, speed * _steer * 0.012), 1.0 - exp(-7.0 * delta))
	_motor.pitch_scale = 0.82 + absf(speed) * 0.16 + (0.22 if _lifting != 0.0 else 0.0)
	_wheel.rotation.y = _steer * 4.0
	for tyre: Node3D in _tyres:
		tyre.rotation.x -= speed * delta / 0.3
	for rear: Node3D in _rear:
		rear.rotation.y = -_steer
		(rear.get_child(0) as Node3D).rotation.x -= speed * delta / 0.22
	_pose()


func _roll(step: float) -> void:
	if absf(speed) < 0.001:
		return
	var turn := speed * tan(clampf(_steer, -1.15, 1.15)) / WHEELBASE * step
	turn = clampf(turn, -1.5 * step, 1.5 * step)
	var next := Transform3D(global_basis.rotated(Vector3.UP, turn), global_position)
	next.origin -= next.basis.z * speed * step
	if _fits(next, forks):
		global_transform = next
		return
	# Scrape along instead of sticking, if turning alone or going alone works.
	var straight := Transform3D(global_basis, global_position - global_basis.z * speed * step)
	if absf(turn) > 0.0001 and _fits(straight, forks):
		global_transform = straight
		return
	if absf(speed) > 0.5 and _bumped <= 0.0:
		sound("freight_bump", Vector3(0, 0.4, -0.8 if speed > 0.0 else 1.6), linear_to_db(clampf(absf(speed) / 2.5, 0.2, 1.0)) - 4.0, randf_range(0.9, 1.1))
		_bumped = 0.5
		_sway.x += 0.03 * signf(speed)
	speed = 0.0


## True if truck, forks and cargo have room at `where` with the forks at `height`.
func _fits(where: Transform3D, height: float) -> bool:
	var mine: Array[RID] = []
	if cargo != null:
		mine.append(cargo.get_rid())
		for rider: FreightPallet in _riding:
			mine.append(rider.get_rid())
	if not may_stand(where, Vector3(1.05, 0, 3.3), Vector3(0, 0, 0.05)):
		return false
	if not _is_free(where, Vector3(1.04, 1.95, 1.95), Vector3(0, 1.1, 0.72), mine) \
			or not _is_free(where, Vector3(0.84, 1.95, 0.2), Vector3(0, 1.1, -0.42), mine):
		return false
	# The forks may slide into a pallet, but only at the right height and square to it.
	for hit: Dictionary in _touching(where, Vector3(0.62, 0.02, 1.08), Vector3(0, height - 0.012, -1.08), mine):
		var pallet := hit.collider as FreightPallet
		if pallet == null or not _slides_into(where, pallet, height):
			return false
	var top := height + 0.55 # Of the mast.
	if top > 2.1 and not _is_free(where, Vector3(0.7, top - 2.08, 0.15), Vector3(0, (top + 2.08) / 2.0, -0.42), mine):
		return false
	if cargo != null:
		var tall := cargo.tall()
		for rider: FreightPallet in _riding:
			tall = maxf(tall, rider.global_position.y + rider.tall() - cargo.global_position.y)
		var room := where * _grip()
		if not _is_free(room, Vector3(1.05, tall - 0.03, 1.05), Vector3(0, tall / 2.0 + 0.02, 0), mine):
			return false
	return true


func _slides_into(where: Transform3D, pallet: FreightPallet, height: float) -> bool:
	var above := global_position.y + height - pallet.global_position.y
	if above < 0.012 or above > 0.125:
		return false
	var angle := angle_difference(where.basis.get_euler().y, pallet.global_rotation.y)
	angle = absf(angle - roundf(angle / (PI / 2.0)) * PI / 2.0)
	return angle < 0.3 and absf((where.affine_inverse() * pallet.global_position).x) < 0.3


func _lift(delta: float) -> void:
	var up := Input.is_action_pressed(&"interact") and _station._armed
	var down := Input.is_action_pressed(&"extra")
	var wanted := (1.0 if up else 0.0) - (1.0 if down else 0.0)
	_lifting = move_toward(_lifting, wanted, 5.0 * delta)
	if absf(_lifting) < 0.05 or wanted == 0.0:
		_pump.stop()
		_lifting = 0.0 if wanted == 0.0 else _lifting
		return
	if not _pump.playing:
		_pump.play()
	_pump.pitch_scale = 1.0 if up else 0.7
	var left := absf(_lifting) * LIFT_SPEED * (0.7 if cargo != null else 1.0) * delta
	while left > 0.0:
		var step := minf(left, 0.012) * signf(_lifting)
		left -= absf(step)
		if not _raise(step):
			_pump.stop()
			break


## Moves the forks a little. False if they can't go on.
func _raise(step: float) -> bool:
	var next := clampf(forks + step, LOW, HIGHEST)
	if is_equal_approx(next, forks):
		return false
	if step > 0.0:
		if cargo == null:
			var found := _under(next)
			if found != null:
				_take(found)
				return true
		if not _fits(global_transform, next):
			return false
		forks = next
		return true
	if cargo != null:
		# The cargo comes to rest before the forks do.
		var base := global_position.y + next - FreightPallet.DECK + 0.02
		if _rests(base):
			if _is_steady():
				_let_go()
				return true
			if _bumped <= 0.0:
				_bumped = 2.0
				Captions.say(self, "The pallet does not sit flat there.")
			return false
	elif not _touching(global_transform, Vector3(0.62, 0.02, 1.08), Vector3(0, next - 0.012, -1.08)).filter(
			func(hit: Dictionary) -> bool: return not (hit.collider is FreightPallet and _slides_into(global_transform, hit.collider as FreightPallet, next))).is_empty():
		return false
	forks = next
	return true


## Where the cargo's origin sits, from the truck's.
func _grip() -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(0, forks - FreightPallet.DECK + 0.02, 0)) * _held_at


## The pallet whose deck the forks would now touch from below.
func _under(height: float) -> FreightPallet:
	for hit: Dictionary in _touching(global_transform, Vector3(0.6, 0.2, 0.9), Vector3(0, height, -1.1), []):
		var pallet := hit.collider as FreightPallet
		if pallet == null or absf(global_position.y + height - pallet.global_position.y - FreightPallet.DECK + 0.02) > 0.02:
			continue
		var at := to_local(pallet.global_position)
		if absf(at.x) < 0.3 and at.z > -1.5 and at.z < -0.95:
			return pallet
	return null


func _take(pallet: FreightPallet) -> void:
	cargo = pallet
	_riding = pallet.riders()
	var at := to_local(pallet.global_position)
	_held_at = Transform3D(global_basis.inverse() * pallet.global_basis, Vector3(at.x, 0, at.z))
	forks = pallet.global_position.y - global_position.y + FreightPallet.DECK - 0.02 + 0.001
	sound("freight_pallet_up", Vector3(0, forks, -1.1), -8.0, randf_range(0.95, 1.05))


func _let_go() -> void:
	sound("freight_pallet_down", Vector3(0, forks, -1.1), -4.0, randf_range(0.92, 1.05))
	cargo = null
	_riding = []
	_sway.x -= 0.02
	forks = maxf(forks - 0.012, LOW)


## True if the cargo's underside would touch something at this height.
func _rests(base: float) -> bool:
	var mine: Array[RID] = [cargo.get_rid()]
	for rider: FreightPallet in _riding:
		mine.append(rider.get_rid())
	var at := cargo.global_transform
	at.origin.y = base
	return not _touching(at, Vector3(1.04, 0.02, 1.04), Vector3(0, 0.01, 0), mine).is_empty()


## True if there is something flat under the middle and most of the corners.
func _is_steady() -> bool:
	var held := 0
	var space := get_world_3d().direct_space_state
	for spot: Vector2 in [Vector2.ZERO, Vector2(-0.42, -0.42), Vector2(0.42, -0.42), Vector2(-0.42, 0.42), Vector2(0.42, 0.42)]:
		var at := cargo.to_global(Vector3(spot.x, 0.05, spot.y))
		var query := PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 0.13, 1, [cargo.get_rid(), get_rid()])
		var hit := space.intersect_ray(query)
		if hit.is_empty():
			if spot == Vector2.ZERO:
				return false
			continue
		var below := hit.collider as FreightPallet
		if below != null and not FreightPallet.LOADS[below.cargo].flat:
			return false
		held += 1
	return held >= 4


func _pose() -> void:
	_carriage.position.y = forks - LOW
	_inner.position.y = maxf(0.0, forks - 1.55)
	if cargo != null:
		var before := cargo.global_transform
		cargo.global_transform = global_transform * _grip()
		for rider: FreightPallet in _riding:
			rider.global_transform = cargo.global_transform * (before.affine_inverse() * rider.global_transform)


func _lean() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(_sway.x, 0, _sway.y)), Vector3.ZERO)


func _build() -> void:
	# The body is boxes in data/props. Here is what moves.
	_carriage = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.11, 0.035, 1.08), Vector3(side * 0.24, LOW - 0.018, -1.08), "#4a4d50 r0.4 m0.7", _carriage)
		box(Vector3(0.11, 0.62, 0.04), Vector3(side * 0.24, 0.33, -0.56), "#4a4d50 r0.4 m0.7", _carriage)
		box(Vector3(0.03, 0.75, 0.03), Vector3(side * 0.42, 0.75, -0.55), IRON, _carriage)
	for y: float in [0.14, 0.5, 0.78, 1.1]:
		box(Vector3(0.87, 0.05, 0.035), Vector3(0, y, -0.53), IRON, _carriage)
	box(Vector3(0.09, 0.012, 0.02), Vector3(-0.38, LOW, -0.32), "#ffd24a r0.4 g0.8", _carriage) # Points at the marks.
	_inner = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.05, 1.95, 0.07), Vector3(side * 0.31, 1.1, -0.42), "#3a3d40 r0.45 m0.6", _inner)
	box(Vector3(0.62, 0.06, 0.06), Vector3(0, 2.05, -0.42), "#3a3d40 r0.45 m0.6", _inner)
	for mark: Array in MARKS:
		if mark[0] < 1.9:
			box(Vector3(0.045, 0.05, 0.006), Vector3(-0.38, maxf(mark[0], LOW) + 0.0, -0.337), mark[1])
	for side: float in [-1.0, 1.0]:
		var tyre := pivot(Vector3(side * 0.46, 0.3, 0))
		cylinder(0.3, 0.2, Vector3.ZERO, "#1d1d1c r0.9", tyre).rotation.z = PI / 2.0
		cylinder(0.16, 0.21, Vector3.ZERO, PAINT, tyre).rotation.z = PI / 2.0
		for i: int in 5:
			box(Vector3(0.215, 0.03, 0.03), Vector3(0, sin(TAU * i / 5) * 0.11, cos(TAU * i / 5) * 0.11), IRON, tyre)
		_tyres.append(tyre)
		var rear := pivot(Vector3(side * 0.4, 0.22, WHEELBASE))
		var roll := pivot(Vector3.ZERO, rear)
		cylinder(0.22, 0.16, Vector3.ZERO, "#1d1d1c r0.9", roll).rotation.z = PI / 2.0
		cylinder(0.1, 0.17, Vector3.ZERO, PAINT, roll).rotation.z = PI / 2.0
		_rear.append(rear)
	var column := pivot(Vector3(-0.13, 1.16, 0.24))
	column.rotation.x = 0.5
	_wheel = pivot(Vector3.ZERO, column)
	var rim := TorusMesh.new()
	rim.outer_radius = 0.17
	rim.inner_radius = 0.145
	rim.rings = 24
	rim.ring_segments = 8
	rim.material = Blocks.material("#1b1b1b r0.4")
	part(rim, Vector3.ZERO, _wheel)
	for i: int in 3:
		var spoke := box(Vector3(0.02, 0.012, 0.15), Vector3(sin(TAU * i / 3) * 0.075, 0, cos(TAU * i / 3) * 0.075), IRON, _wheel)
		spoke.rotation.y = TAU * i / 3
	ball(0.022, Vector3(0.1, 0.035, -0.1), "#b0402e r0.3", _wheel)
	_beacon = cylinder(0.05, 0.08, Vector3(0.36, 2.2, 1.0), "#8a4a1a r0.3")
	_lamp = SpotLight3D.new()
	_lamp.position = Vector3(0, 1.95, -0.3)
	_lamp.rotation.x = -0.28
	_lamp.light_color = Color("ffe2b0")
	_lamp.light_energy = 5.0
	_lamp.spot_range = 16.0
	_lamp.spot_angle = 38.0
	_lamp.light_bake_mode = Light3D.BAKE_DISABLED
	_lamp.visible = false
	add_child(_lamp)
	for side: float in [-1.0, 1.0]:
		cylinder(0.07, 0.05, Vector3(side * 0.36, 1.98, 0.12), "#fff0d0 r0.2 g0.6").rotation.x = PI / 2.0
	words("FREIGHT 2", 0.09, Vector3(-0.525, 0.86, 1.1), Color("2a2016"), "bold").rotation.y = -PI / 2.0
	words("FREIGHT 2", 0.09, Vector3(0.525, 0.86, 1.1), Color("2a2016"), "bold").rotation.y = PI / 2.0
