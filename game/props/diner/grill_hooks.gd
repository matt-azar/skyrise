extends Prop
## Aprons and paper caps on hooks. They can be worn, and are seen by looking down, or up.

const APRON := Vector3(-0.2, -0.05, 0.05)
const CAP := Vector3(0.22, 0.02, 0.09)

var has_apron := false
var has_cap := false

var _apron: Node3D
var _cap: Node3D
var _apron_use: Interactable
var _cap_use: Interactable
var _worn_apron: Node3D
var _worn_cap: Node3D


func _ready() -> void:
	remember()
	_apron = pivot(APRON)
	part(_apron_mesh(0.3, 0.5), Vector3.ZERO, _apron)
	_cap = pivot(CAP)
	part(_cap_mesh(), Vector3.ZERO, _cap)
	_cap.rotation = Vector3(0.5, 0.3, 0.0)
	_apron_use = handle("", Vector3(0.34, 0.75, 0.14), APRON + Vector3(0, -0.3, 0), func(_player: Player) -> void:
		has_apron = not has_apron
		_show()
		sound("diner_grill_cloth", APRON, -8.0)
		if has_apron:
			Captions.say(self, "It says Skip on the pocket. He won't mind."))
	_cap_use = handle("", Vector3(0.28, 0.22, 0.2), CAP, func(_player: Player) -> void:
		has_cap = not has_cap
		_show()
		sound("diner_grill_paper", CAP, -8.0)
		if has_cap:
			Captions.say(self, "You look the part."))
	tree_exiting.connect(_shed)
	set_process(false)
	_show()


func _shed() -> void:
	for worn: Node3D in [_worn_apron, _worn_cap]:
		if is_instance_valid(worn):
			worn.queue_free()
	_worn_apron = null
	_worn_cap = null


## Cloth with folds, hanging from its top edge, with a pocket and strings.
static func _apron_mesh(wide: float, _long: float) -> ArrayMesh:
	const K := DinerGrillMesh.Kind
	var mesh := DinerGrillMesh.new()
	mesh.lay(22, 14, func(u: float, v: float) -> Array:
		var half := lerpf(0.32, 1.0, smoothstep(0.1, 0.42, v)) * wide / 2.0
		var fold := sin(u * 21.0) * 0.012 * (0.4 + v) + sin(u * 9.0 + 1.0) * 0.012 * v
		var stain := smoothstep(0.03, 0.0, absf(Vector2(u - 0.62, v - 0.5).length() - 0.05)) * 0.12
		return [Vector3((u - 0.5) * 2.0 * half, -v * 0.78, fold), Color("f1ece0").lerp(Color("b08a50"), stain), 0.95, K.PAINT, 0.06, 1.0], true)
	mesh.at = Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0.022))
	mesh.block(Vector3(wide * 0.5, 0.13, 0.004), Color("e6dfcd"), 0.95)
	mesh.at = Transform3D(Basis.IDENTITY, Vector3(0, -0.37, 0.0235))
	mesh.block(Vector3(wide * 0.5, 0.006, 0.004), Color("c4202b"), 0.9)
	mesh.at = Transform3D.IDENTITY
	for side: float in [-1.0, 1.0]:
		mesh.bar(PackedVector3Array([Vector3(side * wide * 0.15, 0, 0), Vector3(side * 0.03, 0.09, 0), Vector3(0, 0.11, -0.01)]), func(_v: float) -> float: return 0.004, 5, Color("f1ece0"), 0.95, K.PAINT)
	return mesh.build()


## A folded paper cap with a red band.
static func _cap_mesh() -> ArrayMesh:
	const K := DinerGrillMesh.Kind
	var mesh := DinerGrillMesh.new()
	var white := Color("f8f5ec")
	mesh.turn(_cap_shape(), [[0.128, 0.0, white, 0.9, K.PAINT, 0.0, 0.0], [0.131, 0.0, white, 0.9, K.PAINT, 0.0, 0.0], [0.134, 0.025, white, 0.9, K.PAINT, 0.0, 0.0], [0.1342, 0.026, Color("c4202b"), 0.9, K.PAINT, 0.0, 0.0], [0.135, 0.045, Color("c4202b"), 0.9, K.PAINT, 0.0, 0.0],
		[0.1351, 0.046, white, 0.9, K.PAINT, 0.0, 0.0], [0.137, 0.075, white, 0.9, K.PAINT, 0.0, 0.0], [0.132, 0.076, white, 0.9, K.PAINT, 0.0, 0.0], [0.118, 0.098, white, 0.9, K.PAINT, 0.0, 0.0], [0.07, 0.1, Color("e8e4d8"), 0.9, K.PAINT, 0.0, 0.0], [0.0, 0.08, Color("e8e4d8"), 0.9, K.PAINT, 0.0, 0.0]])
	return mesh.build()


static func _cap_shape() -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in 28:
		var a := TAU * i / 28.0
		made.append(Vector2(sin(a) * 0.62, cos(a) * (1.0 + 0.06 * absf(cos(a)))))
	return made


func _show() -> void:
	_apron.visible = not has_apron
	_cap.visible = not has_cap
	_apron_use.prompt = "Hang the apron up" if has_apron else "Put on an apron"
	_cap_use.prompt = "Hang the cap up" if has_cap else "Put on a paper cap"
	_shed()
	var player := get_tree().get_first_node_in_group(&"player") as Player if is_inside_tree() else null
	if player == null:
		return
	if has_apron:
		_worn_apron = Node3D.new()
		_worn_apron.name = "DinerApron"
		player.add_child(_worn_apron)
		part(_apron_mesh(0.42, 0.7), Vector3(0, 1.3, -0.17), _worn_apron).rotation.y = PI
	if has_cap: # Only its front edge shows.
		_worn_cap = Node3D.new()
		_worn_cap.name = "DinerCap"
		player.camera.add_child(_worn_cap)
		part(_cap_mesh(), Vector3(0, 0.118, 0.02), _worn_cap).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	set_process(has_apron)
	_process(0.0)


func _process(_delta: float) -> void:
	if not is_instance_valid(_worn_apron):
		set_process(false)
		return
	var player := _worn_apron.get_parent() as Player
	_worn_apron.rotation.y = player.yaw - player.rotation.y
	_worn_apron.visible = player.seat == null and player.station == null and player.camera.global_position.y > player.global_position.y + 1.5 and player.pitch < -0.5


func capture() -> Variant:
	return {"apron": has_apron, "cap": has_cap}


func restore(state: Variant) -> void:
	has_apron = bool((state as Dictionary).get("apron", false))
	has_cap = bool((state as Dictionary).get("cap", false))
	_show()
