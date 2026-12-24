class_name HauntedOfferTomb
extends HauntedProp
## The sarcophagus of the offer Adelaide Merrow refused. The lid slides, and
## there is no bottom: only the shaft the house came up, sixty-five floors of it.

const RIM := 0.66
const HALF := Vector2(0.78, 0.33)
const SHIFT := 0.98
## How long a pebble falls through 65 floors.
const FALL := 7.3

var is_open := false
var dropped := 0

var _lid: AnimatableBody3D
var _handle: Interactable
var _well: MeshInstance3D
var _throw: Interactable
var _draught: AudioStreamPlayer3D
var _tween: Tween


func _ready() -> void:
	remember()
	var opening := PlaneMesh.new()
	opening.size = HALF * 2.0
	var shaft := ShaderMaterial.new()
	shaft.shader = load(HauntedUnder.FOLDER + "shaft.gdshader") as Shader
	shaft.set_shader_parameter(&"brick", load("res://art/textures/haunted_brick/color.jpg"))
	shaft.set_shader_parameter(&"half_size", HALF)
	opening.material = shaft
	_well = part(opening, Vector3(0, RIM + 0.05, 0))
	_lid = AnimatableBody3D.new()
	_lid.sync_to_physics = false
	_lid.position.y = 0.8
	add_child(_lid)
	Blocks.add_shape(_lid, "Shape", Vector3(2.02, 0.16, 0.98), Vector3(0, 0.08, 0))
	rounded(Vector3(2.02, 0.09, 0.98), 0.02, Vector3(0, 0.045, 0), "haunted_under_carved", _lid)
	rounded(Vector3(1.8, 0.05, 0.78), 0.02, Vector3(0, 0.105, 0), "haunted_under_carved", _lid)
	rounded(Vector3(1.5, 0.03, 0.56), 0.012, Vector3(0, 0.14, 0), "#26262a r0.4", _lid)
	var lines: Array = HauntedTomb.written().offer
	for i: int in lines.size():
		var made := words(String(lines[i][0]), lines[i][1], Vector3(0, 0.157, lines[i][2]), HauntedTomb.GILT, "serif_bold" if i == 0 else "serif", _lid)
		made.rotation.x = -PI / 2.0
	_handle = handle("", Vector3(2.0, 0.26, 0.96), Vector3(0, 0.06, 0), func(_by: Player) -> void: _slide(not is_open), _lid)
	_throw = handle("Drop a pebble", Vector3(1.0, 0.1, 0.6), Vector3(-0.26, RIM + 0.02, 0), _on_dropped)
	_draught = loop("loop_museum_wind", Vector3(0, 0.7, 0), -12.0, 7.0)
	_slide(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_slide(bool(state), true)


func _slide(now: bool, at_once := false) -> void:
	is_open = now
	_handle.prompt = "Pull the lid back" if now else "Push the lid aside"
	_throw.enabled = now
	_throw.collision_layer = Interactable.LAYER if now else 0
	if _tween != null:
		_tween.kill()
	var to := SHIFT if now else 0.0
	if at_once:
		_lid.position.x = to
		_settle()
		return
	_well.visible = true
	sound("haunted_under_lid", Vector3(0, 0.8, 0), -3.0)
	_tween = create_tween()
	_tween.tween_property(_lid, ^"position:x", to, 2.3).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(_settle)
	var house := HauntedHouse.of(self)
	if now and house != null:
		_draught.play()
		house.gutter(global_position, 7.0, 3.0)
	fact("haunted_offer")


func _settle() -> void:
	_well.visible = is_open
	_lid.rotation.z = -0.05 if is_open else 0.0 # It rests on its edge.
	if is_open and is_inside_tree():
		_draught.play()
	else:
		_draught.stop()


func _on_dropped(_player: Player) -> void:
	dropped += 1
	var pebble := ball(0.012, Vector3(-0.3 + randf() * 0.2, RIM + 0.3, 0), "#8a8478 r0.8")
	var fall := create_tween()
	fall.tween_property(pebble, ^"position:y", RIM + 0.05, 0.24).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	fall.tween_callback(pebble.queue_free)
	if dropped > 1:
		await get_tree().create_timer(FALL).timeout
		sound("haunted_under_drop", Vector3(0, 0.6, 0), -10.0)
		return
	Captions.say(self, "You count. One. Two. Three. Four.", FALL - 1.0)
	await get_tree().create_timer(FALL).timeout
	sound("haunted_under_drop", Vector3(0, 0.6, 0), -8.0)
	Captions.say(self, "Seven seconds. Sixty-five floors.")
