class_name GarageLoose
extends Prop
## Empty oil drums and old tires that a car sends flying. They are solid to walk
## into, but no car stops for them: see GarageMotion.setup. The sign beside the cones
## stands them up again.

const GROUP := &"garage_loose" ## Props with such things, which can `set_up` again.
const BODIES := &"garage_loose_bodies"
const DRUM := "res://art/models/Barrel_01/Barrel_01.gltf"
const TIRE := "res://art/models/old_tyre/old_tyre.gltf"
const TIRE_RADIUS := 0.3
const TIRE_WIDTH := 0.166

## What stands where, as ["drum" or "tires", x, z]. Tires come three to a pile.
@export var places: Array = []

static var _meshes: Dictionary[String, Mesh] = {}
static var _lids: Dictionary[String, Transform3D] = {}

var _bodies: Array[RigidBody3D] = []
var _homes: Array[Transform3D] = []
var _heard := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in places.size():
		var at := Vector3(places[i][1], 0, places[i][2])
		if places[i][0] == "drum":
			_add(drum(self), Transform3D(Basis(Vector3.UP, i * 2.1), at + Vector3(0, 0.005, 0)))
		else:
			for level: int in 3:
				var off := Vector3(sin(level * 2.3 + i), 0, cos(level * 1.7 + i)) * 0.025
				_add(tire(self), Transform3D(Basis(Vector3.UP, i + level * 0.9) * Basis(Vector3.RIGHT, PI / 2.0), at + off + Vector3.UP * (TIRE_WIDTH + 0.002) * (level + 0.5)))
	set_physics_process(false)


func _add(body: RigidBody3D, home: Transform3D) -> void:
	body.transform = home
	body.sleeping = true
	body.body_entered.connect(_on_hit.bind(body))
	_bodies.append(body)
	_homes.append(home)


## A body with a downloaded model's one mesh.
static func _body(parent: Node3D, path: String, mass: float) -> RigidBody3D:
	if not _meshes.has(path):
		var scene := (load(path) as PackedScene).instantiate()
		var node := scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
		_meshes[path] = node.mesh
		_lids[path] = node.transform
		scene.free()
	var made := RigidBody3D.new()
	made.mass = mass
	made.contact_monitor = true
	made.max_contacts_reported = 2
	made.continuous_cd = true
	made.linear_damp = 0.15
	made.angular_damp = 0.35
	made.add_to_group(BODIES)
	parent.add_child(made)
	var node := MeshInstance3D.new()
	node.mesh = _meshes[path]
	node.transform = _lids[path]
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	made.add_child(node)
	return made


static func drum(parent: Node3D) -> RigidBody3D:
	var made := _body(parent, DRUM, 9.0)
	_round(made, 0.28, 0.87, Transform3D(Basis.IDENTITY, Vector3(0, 0.435, 0)))
	made.set_meta(&"sound", "garage_pail")
	made.set_meta(&"pitch", 0.55)
	return made


## A tire whose axle is its Z.
static func tire(parent: Node3D) -> RigidBody3D:
	var made := _body(parent, TIRE, 8.0)
	_round(made, TIRE_RADIUS, TIRE_WIDTH, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO))
	made.set_meta(&"sound", "garage_tire")
	made.set_meta(&"pitch", 1.0)
	return made


static func _round(body: RigidBody3D, radius: float, tall: float, at: Transform3D) -> void:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = tall
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	body.add_child(node)


## Everything a car drives through.
static func everything(from: Node) -> Array[RID]:
	var found: Array[RID] = []
	for node: Node in from.get_tree().get_nodes_in_group(BODIES):
		found.append((node as RigidBody3D).get_rid())
	return found


## The sound of a body that hit something, by how fast it goes.
static func knock(on: Prop, body: RigidBody3D, softer := 0.0) -> void:
	var speed := body.linear_velocity.length() + body.angular_velocity.length() * 0.25
	if speed > 0.7:
		on.sound(body.get_meta(&"sound"), on.to_local(body.global_position), clampf(-22.0 + speed * 3.4, -22.0, 1.0) - softer, float(body.get_meta(&"pitch")) * randf_range(0.9, 1.12))


func _on_hit(_other: Node, body: RigidBody3D) -> void:
	var now := Engine.get_physics_frames() / 60.0
	if now - _heard > 0.06:
		_heard = now
		knock(self, body)


func set_up() -> void:
	for i: int in _bodies.size():
		_bodies[i].linear_velocity = Vector3.ZERO
		_bodies[i].angular_velocity = Vector3.ZERO
		_bodies[i].transform = _homes[i]
		_bodies[i].sleeping = true
