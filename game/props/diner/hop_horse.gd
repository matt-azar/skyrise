class_name DinerHopHorse
extends Prop
## A mechanical horse, for a dime. Grown-ups fit too.

const AXLE := Vector3(0, 0.62, 0)
const RIDE := 26.0

var _horse: Node3D
var _seat: Seat
var _mount: Interactable
var _left := 0.0
var _beat := 0.0
var _force := 0.0
var _tune: AudioStreamPlayer3D


func _ready() -> void:
	_horse = pivot(AXLE)
	part(_mesh(), -AXLE, _horse)
	_seat = Seat.new()
	_seat.size = Vector3(0.1, 0.1, 0.1)
	_seat.position = Vector3(0, 1.0, -0.06) - AXLE
	_horse.add_child(_seat)
	words("COMET JR.", 0.07, Vector3(0, 0.17, 0.476), Color("f1e7d0"), "round").visibility_range_end = 12.0
	words("Ride a while  10¢", 0.036, Vector3(0.302, 0.75, 0.33), Color("c4202b"), "script").visibility_range_end = 8.0
	_mount = handle("Ride the horse: 10¢", Vector3(0.42, 0.75, 1.0), Vector3(0, 0.95, 0), _ride)
	_tune = loop("loop_diner_hop_horse", Vector3(0.3, 0.6, 0.3), -9.0, 12.0)
	set_process(false)


func _ride(player: Player) -> void:
	if _seat.sitter == null:
		player.sit(_seat)
		DinerHop.coin(self, 10, Vector3(0.3, 0.6, 0.35))
		fact("diner_horse")
	else:
		DinerHop.coin(self, 10, Vector3(0.3, 0.6, 0.35))
	_left = RIDE
	if not _tune.playing:
		_tune.play()
	set_process(true)


func _process(delta: float) -> void:
	_left = maxf(_left - delta, 0.0)
	if _seat.sitter == null:
		_left = minf(_left, 1.5)
	_mount.prompt = "Another dime" if _seat.sitter != null else "Ride the horse: 10¢"
	_force = move_toward(_force, 1.0 if _left > 0.0 else 0.0, delta * 0.7)
	_beat += delta * lerpf(2.4, 5.6, _force)
	_horse.position = AXLE + Vector3(0, 0.05 * sin(_beat), 0.045 * cos(_beat)) * _force
	_horse.rotation.x = 0.13 * sin(_beat + 0.9) * _force
	_tune.pitch_scale = lerpf(0.6, 1.0, _force)
	_tune.volume_db = lerpf(-30.0, -9.0, _force)
	if _force <= 0.0 and _left <= 0.0:
		_tune.stop()
		_horse.transform = Transform3D(Basis.IDENTITY, AXLE)
		if _seat.sitter == null:
			set_process(false)


## One long rounded shape from a to b, as thick as `wide` across and along.
static func _limb(made: BowlingAssembly, a: Vector3, b: Vector3, wide: Vector2, paint: String, sides := 14) -> void:
	var way := b - a
	var turn := Vector3(rad_to_deg(atan2(way.z, way.y)), 0, rad_to_deg(-asin(way.x / way.length())))
	made.ball(Vector3(wide.x, way.length() * 1.22, wide.y), (a + b) / 2.0, paint, turn, sides)


## A cream pony at a gallop. It faces +Z.
static func _mesh() -> Mesh:
	const COAT := "#efe4cb r0.32"
	const HAIR := "#5a2a1c r0.45"
	const TACK := "#c4202b r0.35"
	const HOOF := "#2a1c18 r0.4"
	var made := BowlingAssembly.new()
	made.ball(Vector3(0.33, 0.37, 0.72), Vector3(0, 0.8, -0.02), COAT, Vector3(-4, 0, 0), 20)
	made.ball(Vector3(0.31, 0.38, 0.36), Vector3(0, 0.81, 0.22), COAT, Vector3(-20, 0, 0), 18) # Chest
	made.ball(Vector3(0.33, 0.36, 0.36), Vector3(0, 0.82, -0.26), COAT, Vector3.ZERO, 18) # Rump
	_limb(made, Vector3(0, 0.88, 0.22), Vector3(0, 1.27, 0.47), Vector2(0.19, 0.26), COAT, 18) # Neck
	_limb(made, Vector3(0, 0.84, 0.16), Vector3(0, 1.1, 0.38), Vector2(0.23, 0.32), COAT, 18)
	made.ball(Vector3(0.135, 0.17, 0.22), Vector3(0, 1.26, 0.49), COAT, Vector3(38, 0, 0), 16) # Head
	made.ball(Vector3(0.1, 0.11, 0.21), Vector3(0, 1.185, 0.59), COAT, Vector3(38, 0, 0), 14)
	made.ball(Vector3(0.086, 0.085, 0.09), Vector3(0, 1.135, 0.655), "#e0c9a8 r0.4", Vector3(38, 0, 0), 12)
	for side: float in [-1.0, 1.0]:
		made.ball(Vector3(0.032, 0.09, 0.024), Vector3(side * 0.042, 1.37, 0.43), COAT, Vector3(-10, 0, side * -10), 10)
		made.ball(Vector3(0.016, 0.03, 0.03), Vector3(side * 0.062, 1.275, 0.53), "#17191d r0.15", Vector3.ZERO, 10)
		made.ball(Vector3(0.01, 0.014, 0.014), Vector3(side * 0.031, 1.135, 0.692), "#6b4a3a r0.6", Vector3.ZERO, 6)
		var fore: Array[Vector3] = [Vector3(side * 0.095, 0.72, 0.3), Vector3(side * 0.1, 0.62, 0.52), Vector3(side * 0.1, 0.44, 0.44 if side > 0 else 0.5)]
		var hind: Array[Vector3] = [Vector3(side * 0.1, 0.74, -0.3), Vector3(side * 0.105, 0.56, -0.42), Vector3(side * 0.105, 0.42, -0.62 if side > 0 else -0.68)]
		for leg: Array[Vector3] in [fore, hind]:
			_limb(made, leg[0], leg[1], Vector2(0.115, 0.15), COAT)
			_limb(made, leg[0].lerp(leg[1], 0.45), leg[2], Vector2(0.066, 0.07), COAT)
			made.ball(Vector3(0.07, 0.075, 0.075), leg[1], COAT, Vector3.ZERO, 12)
			made.ball(Vector3(0.066, 0.05, 0.066), leg[2], COAT, Vector3.ZERO, 12)
			made.cylinder(0.036, 0.05, leg[2] + (leg[2] - leg[1]).normalized() * 0.03, HOOF, Vector3(rad_to_deg(atan2((leg[1] - leg[2]).z, (leg[1] - leg[2]).y)), 0, 0), 12)
		made.tube([Vector3(side * 0.056, 1.165, 0.6), Vector3(side * 0.075, 1.24, 0.5), Vector3(side * 0.05, 1.345, 0.44)], 0.008, TACK, 6)
		made.tube([Vector3(side * 0.056, 1.165, 0.6), Vector3(side * 0.13, 1.1, 0.36), Vector3(side * 0.09, 1.05, 0.14)], 0.007, TACK, 6)
		made.tube([Vector3(side * 0.16, 0.9, -0.04), Vector3(side * 0.19, 0.72, 0.0), Vector3(side * 0.19, 0.62, 0.02)], 0.009, HAIR, 6)
		made.tube([Vector3(side * 0.16, 0.6, -0.02), Vector3(side * 0.23, 0.58, 0.0), Vector3(side * 0.23, 0.6, 0.06), Vector3(side * 0.16, 0.61, 0.06), Vector3(side * 0.19, 0.64, 0.02)], 0.007, "chrome", 6)
	made.tube([Vector3(-0.06, 1.17, 0.58), Vector3(0, 1.245, 0.625), Vector3(0.06, 1.17, 0.58)], 0.008, TACK, 6)
	for i: int in 9: # Mane
		var along := i / 8.0
		made.ball(Vector3(0.035, 0.13, 0.085), Vector3(0.018 * sin(i * 2.0), lerpf(1.02, 1.375, along), lerpf(0.17, 0.4, along)), HAIR, Vector3(35, 0, 0), 9)
	made.ball(Vector3(0.05, 0.1, 0.06), Vector3(0, 1.345, 0.49), HAIR, Vector3(-30, 0, 0), 9)
	for i: int in 3: # Tail
		var lean := (i - 1) * 0.018
		_limb(made, Vector3(0, 0.93, -0.38), Vector3(lean, 0.8, -0.6), Vector2(0.06, 0.07), HAIR, 10)
		_limb(made, Vector3(lean, 0.86, -0.55), Vector3(lean * 2.5, 0.48 + 0.04 * i, -0.64 - 0.02 * i), Vector2(0.075, 0.08), HAIR, 10)
	# Saddle, the blanket under it and the pole's cap
	made.ball(Vector3(0.355, 0.36, 0.4), Vector3(0, 0.825, -0.05), "#3fb5ac r0.6", Vector3.ZERO, 18)
	made.ball(Vector3(0.27, 0.09, 0.33), Vector3(0, 0.985, -0.06), "#b81f2b r0.35", Vector3.ZERO, 16)
	made.ball(Vector3(0.22, 0.14, 0.06), Vector3(0, 1.03, -0.21), "#b81f2b r0.35", Vector3(-15, 0, 0), 14)
	made.tube([Vector3(0, 1.0, 0.09), Vector3(0, 1.07, 0.11)], 0.014, "chrome", 8)
	made.ball(Vector3(0.05, 0.03, 0.05), Vector3(0, 1.08, 0.113), "chrome", Vector3.ZERO, 10)
	made.cylinder(0.045, 0.3, Vector3(0, 0.5, 0), "chrome", Vector3.ZERO, 18)
	return made.build()
