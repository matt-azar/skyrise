class_name B15Pushed
extends Prop
## A tomb whose lid still slides. Pushed over, it shuts the fire in, and it can be pushed back.

const FAR := 0.98 ## How far it stands open, along the tomb.
const SECONDS := 3.4

var shut := false
var open := 1.0

var _lid: Node3D
var _at: Transform3D
var _handle: Interactable
var _fire: MultiMeshInstance3D
var _strength := 1.0
var _moving := false
var _stones: Array[ShaderMaterial] = []


func capture() -> Dictionary:
	return {"shut": shut}


func restore(state: Dictionary) -> void:
	shut = state.get("shut", false)
	_place(0.0 if shut else 1.0)


func _ready() -> void:
	remember()
	var field := B15Field.of(self)
	var tomb: Dictionary = field.places.tombs[2]
	_at = B15Field.tomb_at(tomb)
	var stone := field.stone(B15Field.EMBER)
	stone.set_shader_parameter(&"own", B15Field.own(_at * Vector3(0, 0.7, -0.6), 0.6, 0.9))
	_stones.append(stone)
	_lid = part(B15Field.thing("lid_7"), Vector3.ZERO)
	(_lid as MeshInstance3D).material_override = stone
	_fire = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = B15Field.unit_box()
	many.instance_count = 1
	_fire.multimesh = many
	_fire.material_override = field.flame_material()
	add_child(_fire)
	_handle = handle("Push the lid", Vector3(1.4, 0.5, 2.2), Vector3.ZERO, func(_player: Player) -> void: push())
	_place(1.0)


func push() -> void:
	if _moving:
		return
	_moving = true
	shut = not shut
	sound("b15_push", _lid.position, -1.0)
	var tween := create_tween()
	tween.tween_interval(0.25)
	tween.tween_method(_place, open, 0.0 if shut else 1.0, SECONDS).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		_moving = false
		if shut:
			sound("b15_shut", _lid.position, -12.0, 1.3))


## From 0, shut, to 1.
func _place(t: float) -> void:
	open = t
	_lid.transform = _at * Transform3D(Basis(Vector3.UP, 0.06 * t), Vector3(0.0, B15Field.TALL + 0.005, FAR * t))
	_handle.transform = Transform3D(_at.basis.orthonormalized(), _lid.transform * Vector3(0, 0.15, 0))
	# The flames come out of what is open, and only lick at the edge when it is almost shut.
	var gap := maxf(FAR * t - 0.08, 0.02)
	var middle := -1.03 + gap / 2.0
	var high := lerpf(0.75, 2.0, sqrt(t))
	_fire.multimesh.set_instance_transform(0, Transform3D(_at.basis * Basis.from_scale(Vector3(0.88, high + 1.4, gap + 0.15)), _at * Vector3(0, 0.16, middle)))
	_fire.multimesh.set_instance_custom_data(0, Color(smoothstep(0.0, 0.35, t), 0.37, high, 0.7 * t))
	_fire.visible = t > 0.01
	for material: ShaderMaterial in _stones:
		material.set_shader_parameter(&"own", B15Field.own(_at * Vector3(0, 0.7, middle), 0.6, 0.9 * smoothstep(0.0, 0.5, t)))
