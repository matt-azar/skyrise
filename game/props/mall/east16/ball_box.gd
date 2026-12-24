extends Prop
## A tennis ball. Throw it with F. Somebody brings it back.

const RADIUS := 0.033

@export var home := Vector3(0, 0.72, 0)

var fetched := 0

var _shown: Node3D
var _handle: Interactable
var _ball: Thrown
var _out := false


func _ready() -> void:
	remember()
	_shown = pivot(home)
	_shape(_shown)
	_handle = handle("Take the ball", Vector3(0.24, 0.16, 0.24), home, _take)


func capture() -> int:
	return fetched


func restore(state: Variant) -> void:
	fetched = int(state)


func _take(player: Player) -> void:
	if _out:
		if Hands.has(self, "ball"):
			Hands.of(player).discard()
			put_back()
		else:
			Captions.say(self, "The ball is out there somewhere.")
		return
	_out = true
	_shown.visible = false
	_handle.prompt = "Put the ball back"
	_hold(player)


func put_back() -> void:
	_out = false
	_shown.visible = true
	_handle.prompt = "Take the ball"


func _hold(player: Player) -> void:
	var held := Held.new(&"ball", "Tennis ball" if fetched < 5 else "Wet tennis ball", Vector3.ONE * RADIUS * 2)
	_shape(held, Vector3(0, RADIUS, 0))
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.17, -0.2, -0.42))
	held.verb = "Throw"
	held.on_use = throw
	Hands.of(player).take(held)


func throw(player: Player) -> void:
	Hands.of(player).discard()
	_ball = Thrown.new()
	_ball.name = "Ball"
	_ball.thrower = player
	_shape(_ball)
	add_child(_ball)
	var way := -player.camera.global_basis.z
	_ball.global_position = player.camera.global_position + way * 0.35 - Vector3.UP * 0.1
	_ball.linear_velocity = way * 7.5 + Vector3.UP * 1.2
	_ball.bounced.connect(func(hard: float) -> void: Sounds.play(_ball, "mall_ball", Vector3.ZERO, -16.0 + minf(hard * 3.0, 12.0), randf_range(0.9, 1.1)))
	_ball.picked.connect(func(by: Player) -> void:
		_ball.queue_free()
		_hold(by))
	_ball.brought.connect(func() -> void:
		fetched += 1
		if fetched == 1:
			Captions.say(self, "It comes back.")
		elif fetched == 5:
			Captions.say(self, "It comes back. It is wet.")
		elif fetched % 10 == 0:
			sound("mall_scratch", _ball.position, -12.0))
	_ball.lost.connect(func() -> void:
		_ball.queue_free()
		put_back()
		Captions.say(self, "The ball is back in its bowl."))


func _shape(parent: Node3D, at := Vector3.ZERO) -> void:
	ball(RADIUS, at, "#c8e04a r0.95", parent)
	var seam: Array[Vector3] = []
	for i: int in 25:
		var turn := TAU * i / 24.0
		seam.append(at + Vector3(cos(turn), 0.55 * sin(2.0 * turn), sin(turn)).normalized() * RADIUS)
	tube(seam, 0.0014, "#f4f4ea r0.9", parent)


## The ball in flight. Once it has stopped, it is brought back to the thrower.
class Thrown extends RigidBody3D:
	signal bounced(hard: float)
	signal picked(by: Player)
	signal brought
	signal lost

	var thrower: Player
	var coming := false
	var _still := 0.0
	var _out := 0.0
	var _speed := 0.0
	var _done := false

	func _init() -> void:
		mass = 0.06
		collision_layer = 0
		collision_mask = 1
		continuous_cd = true
		angular_damp = 1.2
		physics_material_override = PhysicsMaterial.new()
		physics_material_override.bounce = 0.62
		var node := CollisionShape3D.new()
		var form := SphereShape3D.new()
		form.radius = 0.033
		node.shape = form
		add_child(node)
		var grip := Interactable.new()
		grip.prompt = "Pick up the ball"
		add_child(grip)
		Blocks.add_shape(grip, "Shape", Vector3.ONE * 0.2, Vector3.ZERO)
		grip.used.connect(func(by: Player) -> void: picked.emit(by))

	func _physics_process(delta: float) -> void:
		_out += delta
		var now := linear_velocity.length()
		if _speed - now > 0.9:
			bounced.emit(_speed - now)
		_speed = now
		var away := thrower.global_position - global_position
		if _out > 25.0 or away.y > 3.0:
			lost.emit()
			set_physics_process(false)
			return
		if _done:
			return
		away.y = 0.0
		if not coming:
			_still = _still + delta if now < 0.35 or _out > 5.0 else 0.0
			if _still > 1.3:
				coming = true
		elif away.length() < 0.75:
			linear_velocity *= 0.2
			_done = true
			brought.emit()
		else: # Rolled along, not quite straight, by a nose.
			var aside := away.normalized().cross(Vector3.UP) * sin(_out * 5.0) * 0.35
			var wanted := (away.normalized() + aside) * 1.7
			linear_velocity = Vector3(lerpf(linear_velocity.x, wanted.x, delta * 5.0), linear_velocity.y, lerpf(linear_velocity.z, wanted.z, delta * 5.0))
