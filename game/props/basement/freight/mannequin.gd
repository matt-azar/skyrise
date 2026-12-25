class_name FreightMannequin
extends Prop
## A shop mannequin. Left out of sight for a while it turns a few
## degrees toward the player, and never far from where it began.

const NEAR := 16.0
const WAIT := 45.0 # Seconds out of sight before each turn.
const STEP := 0.09
const FARTHEST := 0.4
const MODEL := "res://art/models/basement_mannequin/basement_mannequin.gltf"

@export var hat := "fedora"

var _body: Node3D
var _unseen := 0.0


func _ready() -> void:
	_body = pivot(Vector3.ZERO)
	_body.add_child((load(MODEL) as PackedScene).instantiate())
	var m := FreightMesh.new()
	m.append(FreightThings.build(hat, FreightThings.tints(hat)[2 % FreightThings.tints(hat).size()]), Transform3D(Basis(Vector3.RIGHT, 0.08), Vector3(0, 1.755, 0)))
	part(m.mesh(), Vector3.ZERO, _body)
	Blocks.add_shape(self, "Solid", Vector3(0.36, 1.8, 0.36), Vector3(0, 0.9, 0))


func _process(delta: float) -> void:
	var eyes := get_viewport().get_camera_3d()
	if eyes == null or eyes.global_position.distance_squared_to(global_position) > NEAR * NEAR:
		return
	var way := global_position + Vector3.UP * 1.3 - eyes.global_position
	var seen := (-eyes.global_basis.z).dot(way.normalized()) > 0.25
	_unseen = 0.0 if seen else _unseen + delta
	if _unseen > WAIT:
		_unseen = 0.0
		var here := to_local(eyes.global_position)
		var wanted := clampf(atan2(here.x, here.z), -FARTHEST, FARTHEST)
		_body.rotation.y = move_toward(_body.rotation.y, wanted, STEP)


func faces() -> float:
	return _body.rotation.y
