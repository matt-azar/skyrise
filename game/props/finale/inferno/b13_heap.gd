class_name B13Heap
extends Prop
## A place in the drifts where a coin can be picked out, carried and thrown.

const SPEED := 9.0
const KEPT := 24 ## Thrown coins that stay lying about.

static var _thrown: Array[RigidBody3D] = []


func _ready() -> void:
	handle("Take a coin", Vector3(2.0, 0.9, 2.0), Vector3(0, 0.3, 0), func(who: Player) -> void: pick(self, who))


## Puts a coin in the player's hand, unless one is there.
static func pick(from: Prop, who: Player) -> void:
	if not Hands.has(from, "b13_coin"):
		from.sound("casino_back_coin", Vector3.ZERO, -6.0)
		Hands.of(who).take(coin(from))


static func coin(from: Node) -> Held:
	var held := Held.new(&"b13_coin", "Gold coin", Vector3(0.08, 0.02, 0.08))
	held.verb = "Throw"
	held.own_throw = true
	held.pose = Transform3D(Basis.from_euler(Vector3(1.0, 0.3, 0.2)), Vector3(0.17, -0.17, -0.42))
	held.add_child(_disc(from))
	held.on_use = func(who: Player) -> void: _throw(who)
	return held


static func _disc(from: Node) -> MeshInstance3D:
	var disc := MeshInstance3D.new()
	disc.mesh = B13Hall.thing("coin_big")
	disc.material_override = B13Hall.of(from).stone(Color("#6d5026"), 0.0, 0.9, 1.0)
	return disc


static func _throw(who: Player) -> void:
	var hall := B13Hall.of(who)
	Hands.of(who).discard()
	if hall == null:
		return
	var body := RigidBody3D.new()
	body.collision_layer = 0
	body.collision_mask = 1
	body.continuous_cd = true
	body.mass = 0.05
	body.contact_monitor = true
	body.max_contacts_reported = 1
	var solid := CollisionShape3D.new()
	var round_ := CylinderShape3D.new()
	round_.radius = 0.03
	round_.height = 0.012
	solid.shape = round_
	body.add_child(solid)
	body.add_child(_disc(who))
	hall.add_child(body)
	var ahead := -who.camera.global_basis.z
	body.global_position = who.camera.global_position + ahead * 0.4 + Vector3.DOWN * 0.1
	body.linear_velocity = ahead * SPEED + Vector3.UP * 1.6 + who.velocity
	body.angular_velocity = Vector3(17, 5, 9)
	body.body_entered.connect(func(_other: Node) -> void:
		if body.linear_velocity.length() > 0.7:
			Sounds.play(body, "casino_back_coin", Vector3.ZERO, clampf(body.linear_velocity.length() * 2.0 - 16.0, -16.0, 0.0), randf_range(0.9, 1.15)))
	_thrown = _thrown.filter(func(old: Variant) -> bool: return is_instance_valid(old))
	_thrown.append(body)
	if _thrown.size() > KEPT:
		(_thrown.pop_front() as RigidBody3D).queue_free()
