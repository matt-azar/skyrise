class_name FreightMannequin
extends Prop
## A shop mannequin. Left out of sight for a while it turns a few
## degrees toward the player, and never far from where it began.

const NEAR := 16.0
const WAIT := 45.0 # Seconds out of sight before each turn.
const STEP := 0.09
const FARTHEST := 0.4

@export var hat := "fedora"

var _body: Node3D
var _unseen := 0.0


func _ready() -> void:
	_body = pivot(Vector3.ZERO)
	var m := FreightMesh.new()
	m.look(0.3, 0.5).cyl(0.17, 0.02, Vector3.ZERO, "#4c5449", Vector3.ZERO, 16).cyl(0.014, 0.9, Vector3(0, 0.02, 0), "#8a8d8f", Vector3.ZERO, 6)
	m.look(0.0, 0.7).lathe([[0.11, 0.0], [0.17, 0.08], [0.17, 0.2], [0.125, 0.34], [0.17, 0.52], [0.16, 0.62], [0.055, 0.68], [0.05, 0.74], [0.0, 0.74]], Vector3(0, 0.88, 0), "#c8b48e", Vector3.ZERO, 16)
	m.look(0.0, 0.5).ball(Vector3(0.16, 0.23, 0.19), Vector3(0, 1.59, 0.01), "#d9c8aa", Vector3.ZERO, 14).ball(Vector3(0.03, 0.045, 0.04), Vector3(0, 1.67, 0.095), "#d9c8aa", Vector3.ZERO, 6)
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
