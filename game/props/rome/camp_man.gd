class_name RomeCampMan
extends Node3D
## A hollow man: a post with a tunic, an empty helmet, a shield and a spear.

const REST := {"shield": Transform3D(Basis.IDENTITY, Vector3(0.13, 0.1, 0.3)), "spear": Transform3D(Basis.IDENTITY, Vector3(-0.33, 0, 0.12))}

var fallen := false

var _body: Node3D
var _helmet: MeshInstance3D
var _shield: MeshInstance3D
var _spear: MeshInstance3D
var _tween: Tween
var _nod: Tween


func set_up(kit: RomeCampKit) -> void:
	_body = Node3D.new()
	add_child(_body)
	_piece(kit.frame(), _body)
	RomeCampKit.cloth(_body, "tunic", Vector3(0, 1.42, 0))
	_helmet = _piece(kit.helmet(), _body)
	_helmet.position = Vector3(0, 1.6, 0)
	_shield = RomeCampKit.cloth(_body, "scutum")
	var boss := _piece(Shapes.sphere(Vector3(0.17, 0.17, 0.1), Blocks.material(RomeCampKit.BRONZE), 12), _shield)
	boss.position = Vector3(0, 0.51, 0.01)
	_spear = _piece(kit.spear(), _body)
	_shield.transform = REST.shield
	_spear.transform = REST.spear


## "ground", "up", "left", "right" or "strike".
func take(pose: String, seconds := 0.22) -> void:
	if _tween != null:
		_tween.kill()
	var shield: Transform3D = REST.shield
	var spear: Transform3D = REST.spear
	var turn := 0.0
	var forward := 0.0
	match pose:
		"up":
			spear = Transform3D(Basis(Vector3.RIGHT, -0.12), Vector3(-0.33, 0.55, 0.16))
			shield.origin += Vector3(-0.03, 0.34, 0.08)
			forward = 0.12
		"ground":
			spear = Transform3D(Basis(Vector3.RIGHT, 1.05), Vector3(-0.33, 0.5, -0.1))
			shield.origin += Vector3(-0.08, -0.09, 0.12)
			forward = 0.2
		"left":
			turn = -1.15
		"right":
			turn = 1.15
		"strike":
			shield.origin += Vector3(-0.1, 0.12, 0.1)
			spear = Transform3D(Basis(Vector3.FORWARD, 0.28), Vector3(-0.42, 0.1, 0.36))
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_shield, ^"transform", shield, seconds)
	_tween.tween_property(_spear, ^"transform", spear, seconds)
	_tween.tween_property(_body, ^"rotation:y", turn, seconds)
	_tween.tween_property(_body, ^"position:z", forward, seconds)


## The crest falls, or is set straight.
func nod(now: bool) -> void:
	if fallen == now:
		return
	fallen = now
	if _nod != null:
		_nod.kill()
	_nod = create_tween().set_parallel().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	_nod.tween_property(_helmet, ^"rotation", Vector3(0.75, 0.2, 0.3) if now else Vector3.ZERO, 0.5)
	_nod.tween_property(_helmet, ^"position", Vector3(0.02, 1.5, 0.12) if now else Vector3(0, 1.6, 0), 0.5)


func _piece(mesh: Mesh, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)
	return node
