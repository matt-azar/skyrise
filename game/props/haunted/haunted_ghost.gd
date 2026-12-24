class_name HauntedGhost
extends Node3D
## A figure made of pale light that fades toward the floor. The origin is on the
## ground and it faces +Z. It starts unseen: call appear().
##
## The figures are sculpted by tools/assets/haunted_ghosts.py: the seven spirits
## in data/haunted.json, and a tall one under a veil called "stranger".

signal appeared
signal faded

const FOLDER := "res://art/models/haunted_ghosts/"
const JOINTS := "res://data/haunted_ghosts.json"
const PASSES: Array[String] = ["ghost_depth", "ghost", "ghost_air"]
const COLD := Color(0.6, 0.84, 0.95)
const TURN_HEAD := 1.0 ## How far the head turns before the body has to, in radians.

static var _meshes: Dictionary[String, Mesh] = {}
static var _joints: Dictionary = {}

## A spirit in data/haunted.json, or "stranger".
@export var who := "stranger"
## &"standing", &"sitting", &"reaching" (right hand held out), &"dancing" (as half
## of a waltzing pair) or &"bowing". One that sits has its hips 0.45 m above the
## origin, or 0.35 m for Pip, and its feet 0.4 m in front.
@export var pose: StringName = &"standing":
	set(value):
		pose = value
		if _figure != null:
			_dress()

## How solid it looks, from 0 to 1.
var presence := 0.0
## Turns slowly toward the player while it can be seen, head first.
var watches := false
## How far it bows, from 0 to 1.
var bowed := 0.0:
	set(value):
		bowed = value
		_tell(&"bow", value)
## Turns the cold light to candlelight, as at the wake, from 0 to 1.
var warmth := 0.0:
	set(value):
		warmth = value
		_tell_color()

## What a HauntedVeil lets through, from 0 to 1.
var revealed := 1.0:
	set(value):
		revealed = value
		_show(presence)

var _figure: MeshInstance3D
var _materials: Array[ShaderMaterial] = []
var _tween: Tween
var _drift: Tween
var _bend: Tween
var _look := Vector2.ZERO
var _trail := Vector3.ZERO
var _was := Vector3.INF
var _voice: Voice


static func add_to(parent: Node3D, spirit: String, at := Vector3.ZERO, yaw := 0.0) -> HauntedGhost:
	var ghost := HauntedGhost.new()
	ghost.name = "Ghost"
	ghost.who = spirit
	ghost.position = at
	ghost.rotation.y = yaw
	parent.add_child(ghost)
	return ghost


func _ready() -> void:
	for i: int in PASSES.size():
		var material := ShaderMaterial.new()
		material.shader = load("res://game/props/haunted/%s.gdshader" % PASSES[i]) as Shader
		material.render_priority = i - 1
		if i > 0:
			_materials[i - 1].next_pass = material
		_materials.append(material)
	_figure = MeshInstance3D.new()
	_figure.name = "Figure"
	_figure.material_override = _materials[0]
	_figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_figure.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_figure.extra_cull_margin = 0.5 # For bowing and trailing cloth.
	add_child(_figure)
	_dress()
	_tell_color()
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


## Bends from the waist and comes up again.
func bow(seconds := 3.2) -> Tween:
	if _bend != null:
		_bend.kill()
	_bend = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bend.tween_property(self, ^"bowed", 1.0, seconds * 0.4)
	_bend.tween_interval(seconds * 0.15)
	_bend.tween_property(self, ^"bowed", 0.0, seconds * 0.45)
	return _bend


## Speaks a line from data/voices, such as "haunted_parlor/hello", with a subtitle.
func say(voice_line: String) -> void:
	voice().speak(voice_line)


func voice() -> Voice:
	if _voice == null:
		_voice = Voice.add_to(self, Vector3(0, eyes(), 0.05))
	return _voice


## How high its eyes are above the origin.
func eyes() -> float:
	return _heights().eyes


func _process(delta: float) -> void:
	# Cloth lags behind when the figure moves.
	var moved := Vector3.ZERO if _was == Vector3.INF or delta <= 0.0 else (global_position - _was) / delta
	_was = global_position
	if moved.length() > 6.0: # It was put somewhere else.
		moved = Vector3.ZERO
	_trail = _trail.lerp(global_basis.inverse() * -moved * 0.4, 1.0 - exp(-2.5 * delta))
	_tell(&"trail", _trail.limit_length(0.45))
	var wanted := Vector2.ZERO
	if watches:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null:
			var away := to_local(player.camera.global_position) - Vector3(0, eyes(), 0)
			var side := atan2(away.x, away.z)
			wanted = Vector2(clampf(side, -TURN_HEAD, TURN_HEAD), clampf(-atan2(away.y, Vector2(away.x, away.z).length()), -0.4, 0.5))
			if pose != &"sitting":
				rotate_y(side * (1.0 - exp(-1.1 * delta)))
	_look = _look.lerp(wanted, 1.0 - exp(-2.2 * delta))
	_tell(&"look", _look)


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
	visible = now * revealed > 0.005
	set_process(visible)
	if not visible:
		_was = Vector3.INF
	_tell(&"presence", now * revealed)


func _shape() -> String:
	if pose == &"bowing" or (pose == &"dancing" and who == "stranger"):
		return "standing"
	return pose


func _heights() -> Dictionary:
	if _joints.is_empty():
		_joints = Building.read_json(JOINTS)
	return _joints[who][_shape()]


func _dress() -> void:
	var id := "%s_%s" % [who, _shape()]
	if not _meshes.has(id):
		var made := (load(FOLDER + id + ".glb") as PackedScene).instantiate()
		_meshes[id] = (made.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		made.free()
	_figure.mesh = _meshes[id]
	_tell(&"neck", _heights().neck)
	_tell(&"waist", _heights().waist)
	_tell(&"stature", 0.7 if who == "pip" else 1.0)
	bowed = 1.0 if pose == &"bowing" else 0.0


func _tell(what: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(what, value)


func _tell_color() -> void:
	if _materials.is_empty():
		return
	_materials[1].set_shader_parameter(&"color", COLD.lerp(Color(1.0, 0.86, 0.66), warmth))
	_materials[1].set_shader_parameter(&"edge_color", Color(0.62, 0.9, 1.0).lerp(Color(1.0, 0.8, 0.5), warmth))
	_materials[2].set_shader_parameter(&"color", Color(0.32, 0.62, 0.8).lerp(Color(0.85, 0.55, 0.25), warmth))
