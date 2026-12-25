class_name P81Eyes
extends Node3D
## The player's eyelids on 81. They are shut while the key is held, and a short tap shuts them until the next.
## Things that only shut eyes see have materials that are drawn over the lids. Give those to `show_through`.

const LIDS := preload("res://game/props/finale/purgatorio/p81_lids.gdshader")
const KEY := &"extra"
const SHUT_SECONDS := 0.45
const TAP := 0.28
const LIDS_AT := 100 # Render priorities. What is seen through them is above.
const THROUGH := 110
const WIND_BUS := &"P81Ears"

var amount := 0.0 ## How far the lids are shut, from 0 to 1.
var sun := 0.0 ## How strong the sun stands before them.
var forced := false
var times := 0 ## How often they were shut.

var _materials: Array[ShaderMaterial] = []
var _lids := ShaderMaterial.new()
var _pane := MeshInstance3D.new()
var _stays := false
var _pressed := false
var _since := 0.0


static func of(node: Node) -> P81Eyes:
	return node.get_tree().get_first_node_in_group(&"p81_eyes") as P81Eyes


func _init() -> void:
	add_to_group(&"p81_eyes")


func _ready() -> void:
	_lids.shader = LIDS
	_lids.render_priority = LIDS_AT
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 2.0
	_pane.mesh = quad
	_pane.material_override = _lids
	_pane.custom_aabb = AABB(Vector3.ONE * -9000.0, Vector3.ONE * 18000.0)
	_pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pane.visible = false
	add_child(_pane)


## From here on this material gets `shut` and is drawn over the lids.
func show_through(material: ShaderMaterial, more := 0) -> void:
	material.render_priority = THROUGH + more
	material.set_shader_parameter(&"shut", 0.0)
	_materials.append(material)


func are_shut() -> bool:
	return amount > 0.6


## True while the player means them to be shut.
func want_shut() -> bool:
	return forced or _pressed or _stays


## For pictures, which have nobody to hold the key.
func force(shut: bool) -> void:
	forced = shut


func open() -> void:
	_stays = false
	_pressed = false


func face_sun(way: Vector3) -> void:
	_lids.set_shader_parameter(&"sun_way", way)


func _unhandled_input(event: InputEvent) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.station != null or Hands.carried(self) != null:
		return
	if event.is_action_pressed(KEY) or _is_right_click(event, true):
		_since = 0.0
		_pressed = not _stays
		_stays = false
		times += 1
	elif event.is_action_released(KEY) or _is_right_click(event, false):
		if _pressed and _since < TAP:
			_stays = true
		_pressed = false


func _is_right_click(event: InputEvent, down: bool) -> bool:
	var click := event as InputEventMouseButton
	return click != null and click.button_index == MOUSE_BUTTON_RIGHT and click.pressed == down


func _process(delta: float) -> void:
	_since += delta
	var goal := 1.0 if want_shut() else 0.0
	if is_equal_approx(amount, goal) and goal == 0.0 and not _pane.visible:
		return
	amount = move_toward(amount, goal, delta / SHUT_SECONDS)
	_pane.visible = amount > 0.0
	_lids.set_shader_parameter(&"shut", smoothstep(0.0, 1.0, amount))
	_lids.set_shader_parameter(&"sun", sun)
	var seen := smoothstep(0.55, 1.0, amount)
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(&"shut", seen)
