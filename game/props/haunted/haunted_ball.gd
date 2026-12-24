class_name HauntedBall
extends Node3D
## A child's red ball which comes down the hall stairs by itself. It can be
## picked up, and is gone once nobody looks at it.

const ID := &"haunted_ball"
const RADIUS := 0.055
const STEPS := 11 ## Stairs in each flight.
const STEP_SECONDS := 0.3
const HOP := 0.16
const LEAVES_AFTER := 25.0

var is_still := false

var _tween: Tween


## Starts at the top of the stairs. The places are in the floor's own space.
static func drop(parent: Node3D) -> HauntedBall:
	var ball := HauntedBall.new()
	ball.name = "Ball"
	parent.add_child(ball)
	ball._go()
	return ball


static func make(parent: Node3D, at := Vector3.ZERO) -> void:
	Blocks.add_mesh(parent, "Rubber", HauntedShapes.sphere(Vector3.ONE * RADIUS * 2.0, Blocks.material("#8f1d1a r0.45"), 20), at)
	for tilt: float in [0.0, PI / 2.0]:
		var ring := PackedVector3Array()
		for i: int in 25:
			ring.append(Vector3(cos(TAU * i / 24.0), 0, sin(TAU * i / 24.0)) * (RADIUS - 0.0012))
		Blocks.add_mesh(parent, "Stripe%d" % roundi(tilt), HauntedShapes.tube(ring, 0.0035, Blocks.material("#e8dcc0 r0.5")), at).rotation.x = tilt


func _init() -> void:
	make(self)


func _go() -> void:
	var up := Building.lift("haunted_house", 2) - Building.lift("haunted_house", 1)
	var ground := Building.lift("haunted_house", 1) + RADIUS
	var path: Array[Vector3] = [Vector3(-2.9, ground + up, 9.3)]
	for i: int in STEPS:
		path.append(Vector3(-2.9 + 0.08 * sin(i * 2.0), ground + up - 2.0 * (i + 1) / STEPS, 9.75 + 3.1 * (i + 0.5) / STEPS))
	path.append_array([Vector3(-2.2, ground + 2.0, 13.7), Vector3(-0.7, ground + 2.0, 14.1), Vector3(1.1, ground + 2.0, 13.9), Vector3(2.7, ground + 2.0, 13.3)])
	for i: int in STEPS:
		path.append(Vector3(2.9 - 0.1 * sin(i * 1.7), ground + 2.0 - 2.0 * (i + 1) / STEPS, 12.8 - 2.9 * (i + 0.5) / STEPS))
	path.append_array([Vector3(2.4, ground, 9.3), Vector3(2.0, ground, 8.9)])
	position = path[0]
	_tween = create_tween()
	for i: int in range(1, path.size()):
		var hop := HOP if i < path.size() - 2 else HOP * 0.4
		_tween.tween_method(_fly.bind(path[i - 1], path[i], hop), 0.0, 1.0, STEP_SECONDS * (1.0 if hop == HOP else 0.7))
		_tween.tween_callback(_land.bind(hop / HOP))
	_tween.tween_method(_fly.bind(path[-1], Vector3(1.55, ground, 8.55), 0.0), 0.0, 1.0, 1.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_callback(_settle)


func _fly(t: float, from: Vector3, to: Vector3, hop: float) -> void:
	position = from.lerp(to, t) + Vector3.UP * (4.0 * t * (1.0 - t) * hop + (from.y - to.y) * t * (1.0 - t))
	rotation.x += 0.12
	rotation.z += 0.05


func _land(loud: float) -> void:
	Sounds.play(self, "haunted_bounce", Vector3.ZERO, linear_to_db(loud * randf_range(0.5, 0.65)), randf_range(0.94, 1.06))


func _settle() -> void:
	is_still = true
	var handle := Interactable.new()
	handle.prompt = "Pick up the ball"
	add_child(handle)
	Blocks.add_shape(handle, "Shape", Vector3.ONE * 0.16, Vector3.ZERO)
	handle.used.connect(_take)
	HauntedHouse.behind_back(self, LEAVES_AFTER, Vector3.ZERO, queue_free)


func _take(player: Player) -> void:
	var held := Held.new(ID, "Red ball", Vector3.ONE * RADIUS * 2.0)
	make(held, Vector3.UP * RADIUS)
	held.verb = "Bounce it"
	held.on_use = func(_by: Player) -> void:
		var hop := held.create_tween()
		var rest := held.pose.origin
		hop.tween_property(held, ^"pose:origin", rest - Vector3.UP * 0.9, 0.25).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		hop.tween_callback(func() -> void: Sounds.play(held, "haunted_bounce", Vector3.ZERO, -5.0))
		hop.tween_property(held, ^"pose:origin", Vector3(0.2, -0.3, -0.5), 0.27).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	Hands.of(player).take(held)
	queue_free()
