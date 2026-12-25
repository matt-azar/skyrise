class_name HospitalXrayProp
extends Prop
## Base for things in the X-ray rooms whose words depend on what the visitor holds.

const NEAR := 9.0
const CHROME := "#b9bcbc r0.28 m0.85"
const MILK := "#f3f1ea r0.18"
const BLUE := "#17307f r0.22"
const DARK := "#1b1412 r0.3"

var _hands_were := "?"


## Calls `hands_changed` now, and whenever the visitor takes or puts down something nearby.
func watch_hands() -> void:
	var timer := Timer.new()
	timer.wait_time = 0.15
	timer.autostart = true
	timer.timeout.connect(_check_hands)
	add_child(timer)
	hands_changed()


func hands_changed() -> void:
	pass


## What the visitor carries, or "".
func held_id() -> String:
	var item := Hands.carried(self)
	return String(item.id) if item != null else ""


func _check_hands() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(global_position) > NEAR:
		return
	var now := held_id()
	if now != _hands_were:
		_hands_were = now
		hands_changed()


## Shows or hides something to use, so that it isn't in the way of what is behind it.
func offer(thing: Interactable, now: bool) -> void:
	thing.enabled = now
	thing.collision_layer = Interactable.LAYER if now else 0


## The number a key means: -1 or 1 for left and right (x), and down and up (y).
static func way(event: InputEvent) -> Vector2i:
	if event.is_action_pressed(&"left"):
		return Vector2i.LEFT
	if event.is_action_pressed(&"right"):
		return Vector2i.RIGHT
	if event.is_action_pressed(&"forward"):
		return Vector2i(0, 1)
	if event.is_action_pressed(&"back"):
		return Vector2i(0, -1)
	return Vector2i.ZERO


func film_shadow(id: String, width: float, parent: Node3D) -> MeshInstance3D:
	return _projected(preload("xray_shadow.gdshader"), id, width, parent)


## A picture in blue light, as on a fluorescent screen. "level" is how bright.
func film_glow(id: String, width: float, parent: Node3D) -> MeshInstance3D:
	return _projected(preload("xray_screen.gdshader"), id, width, parent)


func _projected(shader: Shader, id: String, width: float, parent: Node3D) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(width, width * HospitalXrayFilm.TALL)
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"tau", HospitalXrayFilm.texture(id))
	quad.material = material
	var node := part(quad, Vector3.ZERO, parent)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
