class_name B15Writing
extends Prop
## The cover of a great tomb, with a name on it under the ash. "Whereon I saw a writing."

const WORDS := preload("res://game/props/finale/inferno/b15_writing.gdshader")
const PICTURE := "res://art/pictures/finale/b15_writing.png"
const SIZE := Vector2(2.24, 0.98)

var wiped := 0.0

var _material: ShaderMaterial
var _handle: Interactable


func capture() -> Dictionary:
	return {"wiped": wiped > 0.0}


func restore(state: Dictionary) -> void:
	if state.get("wiped", false):
		_wipe(1.0)
		_done()


func _ready() -> void:
	remember()
	add_to_group(&"b15_writing")
	var field := B15Field.of(self)
	var tomb: Dictionary = field.places.tombs[1]
	var lid := B15Field.tomb_at(tomb) * B15Field.lid_at(tomb)
	# Its long side is level, and its face looks out from the tomb.
	var up := -lid.basis.x.normalized()
	var out := lid.basis.y.normalized()
	var face := pivot(lid * Vector3(0, 0.183, 0)) # Just over the highest point of the worn stone.
	face.basis = Basis(up.cross(out), up, out)
	var quad := QuadMesh.new()
	quad.size = SIZE * lid.basis.x.length()
	_material = ShaderMaterial.new()
	_material.shader = WORDS
	_material.set_shader_parameter(&"words", load(PICTURE))
	_material.set_shader_parameter(&"size", quad.size)
	field.light(_material)
	part(quad, Vector3.ZERO, face).material_override = _material
	_handle = handle("Wipe off the ash", Vector3(quad.size.x, quad.size.y, 0.2), Vector3(0, 0, 0.16), func(_player: Player) -> void: wipe(), face)


func wipe() -> void:
	if wiped > 0.0:
		return
	sound("b15_wipe", _handle.global_position - global_position, -4.0)
	create_tween().tween_method(_wipe, 0.0, 1.0, 2.6)
	_done()


func _done() -> void:
	_handle.enabled = false
	_handle.collision_layer = 0


func _wipe(t: float) -> void:
	wiped = t
	_material.set_shader_parameter(&"wiped", t)
