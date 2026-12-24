class_name HauntedGhost
extends Node3D
## A figure made of pale light that fades toward the floor. The origin is on the
## ground and it faces +Z. It starts unseen: call appear().

signal appeared
signal faded

const SHADER := "res://game/props/haunted/ghost.gdshader"

## A spirit in data/haunted.json, or "stranger".
@export var who := "stranger"

## How solid it looks, from 0 to 1.
var presence := 0.0
## Turns slowly toward the player while it can be seen.
var watches := false

var _parts: Array[MeshInstance3D] = []
var _material: ShaderMaterial
var _tween: Tween
var _drift: Tween


static func add_to(parent: Node3D, spirit: String, at := Vector3.ZERO, yaw := 0.0) -> HauntedGhost:
	var ghost := HauntedGhost.new()
	ghost.name = "Ghost"
	ghost.who = spirit
	ghost.position = at
	ghost.rotation.y = yaw
	parent.add_child(ghost)
	return ghost


func _ready() -> void:
	_material = ShaderMaterial.new()
	_material.shader = load(SHADER) as Shader
	_build()
	_show(0.0)


func appear(seconds := 2.0, strength := 0.8) -> void:
	_to(strength, seconds, appeared)


func fade(seconds := 1.5) -> void:
	_to(0.0, seconds, faded)


## Drifts to a place in its parent's space.
func glide(to: Vector3, seconds: float) -> Tween:
	if _drift != null:
		_drift.kill()
	_drift = create_tween()
	_drift.tween_property(self, ^"position", to, seconds).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return _drift


func is_here() -> bool:
	return presence > 0.05


func _process(delta: float) -> void:
	if not watches or presence <= 0.0:
		return
	var house := HauntedHouse.of(self)
	if house == null or house.player() == null:
		return
	var away := house.player().global_position - global_position
	global_rotation.y = lerp_angle(global_rotation.y, atan2(away.x, away.z), 1.0 - exp(-1.6 * delta))


func _to(strength: float, seconds: float, done: Signal) -> void:
	if _tween != null:
		_tween.kill()
	if seconds <= 0.0:
		_show(strength)
		done.emit()
		return
	_tween = create_tween()
	_tween.tween_method(_show, presence, strength, seconds).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(done.emit)


func _show(now: float) -> void:
	presence = now
	visible = now > 0.005
	_material.set_shader_parameter(&"presence", now)


## Stand-in figures. Each spirit has a height, a skirt or a coat, and a hat.
func _build() -> void:
	var tall := 0.72 if who == "pip" else 1.0
	var skirt := who in ["adelaide", "tansy", "pip", "odile"]
	var wide := 1.25 if who == "tansy" else 1.0
	var outline := PackedVector2Array([Vector2(0.36 if skirt else 0.2, 0.0), Vector2(0.3 if skirt else 0.19, 0.4), Vector2(0.2, 0.85),
		Vector2(0.13, 1.05), Vector2(0.17, 1.28), Vector2(0.15, 1.4), Vector2(0.05, 1.46), Vector2(0.045, 1.52)])
	for i: int in outline.size():
		outline[i] *= Vector2(wide, 1.0) * tall
	_add(Shapes.lathe(outline, null, 28), Vector3.ZERO)
	_add(Shapes.sphere(Vector3(0.17, 0.23, 0.2) * (0.5 + tall / 2.0), null, 20), Vector3(0, 1.62 * tall, 0.01))
	for side: float in [-1.0, 1.0]:
		_add(Shapes.tube(PackedVector3Array([Vector3(side * 0.16, 1.36, 0) * tall, Vector3(side * 0.24, 1.1, 0.03) * tall, Vector3(side * 0.1, 0.95, 0.17) * tall]), 0.04 * tall, null), Vector3.ZERO)


func _add(mesh: Mesh, at: Vector3) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.material_override = _material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(node)
	_parts.append(node)
