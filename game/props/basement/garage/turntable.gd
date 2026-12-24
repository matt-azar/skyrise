extends Prop
## The turntable under the prize car. Whatever is parked on it goes round, and so
## does anybody standing there.

const RADIUS := 3.35
const RISE := 0.055
const SPEED := 0.11 # Radians a second.
const NEAR := 45.0

var on := true

var _disc: AnimatableBody3D
var _speed := 0.0
var _hum: AudioStreamPlayer3D
var _switch: Interactable


func _ready() -> void:
	_disc = AnimatableBody3D.new()
	_disc.name = "Disc"
	_disc.sync_to_physics = false
	add_child(_disc)
	var shape := CollisionShape3D.new()
	var round_shape := CylinderShape3D.new()
	round_shape.radius = RADIUS
	round_shape.height = RISE
	shape.shape = round_shape
	shape.position.y = RISE / 2.0
	_disc.add_child(shape)
	lathe([Vector2(RADIUS + 0.03, 0.0), Vector2(RADIUS, RISE), Vector2(RADIUS - 0.12, RISE), Vector2(RADIUS - 0.13, RISE - 0.004)], Vector3.ZERO, "#b08a3c r0.35 m0.8", _disc)
	lathe([Vector2(RADIUS - 0.13, RISE - 0.004), Vector2(0.0, RISE - 0.004)], Vector3.ZERO, "#5c2018 r0.95", _disc)
	for i: int in 12: # Something to see it turn by.
		var ray := pivot(Vector3.ZERO, _disc)
		ray.rotation.y = TAU * i / 12.0
		box(Vector3(0.05, 0.004, 1.5), Vector3(0, RISE - 0.002, 2.3), "#b8862f r0.7", ray)
	var post := Vector3(3.9, 0, -2.6)
	cylinder(0.045, 1.0, post + Vector3.UP * 0.5, "steel")
	cylinder(0.16, 0.03, post + Vector3.UP * 0.015, "steel")
	rounded(Vector3(0.2, 0.26, 0.1), 0.02, post + Vector3(0, 1.1, 0), "#b3482a r0.5")
	cylinder(0.035, 0.03, post + Vector3(0, 1.14, -0.055), "#1f7a3a r0.4").rotation.x = PI / 2.0
	var label := words("TURNTABLE", 0.026, post + Vector3(0, 1.045, -0.052), Color("f2e6c6"), "sign")
	label.rotation.y = PI
	_switch = handle("Turntable", Vector3(0.22, 0.28, 0.16), post + Vector3(0, 1.1, 0), func(_player: Player) -> void:
		on = not on
		sound("garage_click", post + Vector3.UP * 1.1, -6.0, 0.8))
	Blocks.add_shape(self, "Post", Vector3(0.12, 1.2, 0.12), post + Vector3.UP * 0.6)
	_hum = loop("loop_garage_lift", Vector3.ZERO, -26.0, 16.0)
	Blocks.light_from_probes(self)
	remember()


func _physics_process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_squared_to(global_position) > NEAR * NEAR:
		return
	var riders: Array[GarageCar] = []
	var wanted := SPEED if on and Basement.of(self).power() else 0.0
	for node: Node in get_tree().get_nodes_in_group(GarageCar.GROUP):
		var car := node as GarageCar
		if absf(car.global_position.y - global_position.y) > 0.5:
			continue
		var away := car.global_position - global_position
		away.y = 0.0
		if away.length() < 1.3:
			riders.append(car)
		if away.length() < 7.0 and car.occupied(): # Never while someone is in it.
			wanted = 0.0
	_speed = move_toward(_speed, wanted, delta * 0.09)
	if _hum.playing != (_speed > 0.0):
		_hum.playing = _speed > 0.0
	if _speed <= 0.0:
		return
	var turn := Basis(Vector3.UP, _speed * delta)
	_disc.rotate_y(_speed * delta)
	for car: GarageCar in riders:
		var from := car.global_position - global_position
		var spun := turn * from
		car.park(Transform3D(turn * car.global_basis, global_position + Vector3(spun.x, from.y, spun.z)))


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = state
