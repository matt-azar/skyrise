extends Prop
## Perchance: what the beds share. It shuts the eyes of whoever naps. Meanwhile
## one other bed is made, or its covers are turned down.

const GROUP := &"mall_beds"

signal woke

## How many naps have been taken.
var naps := 0
## Tags torn off, by bed.
var torn := 0

var asleep := false

var _lids: Array[ColorRect] = []
var _shut := 0.0
var _layer: CanvasLayer
var _painting: MeshInstance3D
var _paint: ShaderMaterial


static func of(from: Node) -> Node:
	return from.get_tree().get_first_node_in_group(GROUP)


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_layer = CanvasLayer.new()
	_layer.layer = 0
	_layer.visible = false
	add_child(_layer)
	for i: int in 2:
		var lid := ColorRect.new()
		lid.color = Color.BLACK
		lid.anchor_right = 1.0
		lid.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(lid)
		_lids.append(lid)
	_paint = ShaderMaterial.new()
	_paint.shader = load("res://game/props/mall/beds/clouds.gdshader")
	var plane := PlaneMesh.new()
	plane.size = Vector2(20.0, 7.3)
	plane.flip_faces = true
	plane.material = _paint
	_painting = part(plane, Vector3(0, 3.74, -11.15))
	var music := loop("loop_mall_beds_room", Vector3(0, 3, -11), -19.0, 15.0)
	music.unit_size = 9.0
	music.play()


func capture() -> Variant:
	return {"naps": naps, "torn": torn}


func restore(state: Variant) -> void:
	naps = int(state.naps)
	torn = int(state.torn)
	_paint.set_shader_parameter(&"drift", naps * 1.7)


## Closes the eyes for a while. `bed` is the one being lain on.
func nap(bed: Node) -> void:
	if asleep:
		return
	asleep = true
	_layer.show()
	var close := create_tween().set_trans(Tween.TRANS_SINE)
	for step: Vector2 in [Vector2(0.55, 0.7), Vector2(0.3, 0.35), Vector2(1.0, 0.9)]: # Heavy eyes.
		close.tween_method(_lower, _shut if step.x == 0.55 else (0.55 if step.x == 0.3 else 0.3), step.x, step.y)
	await close.finished
	naps += 1
	sound("mall_beds_cloth", Vector3(0, 1, -12), -16.0, 0.8)
	await get_tree().create_timer(0.8, false).timeout
	Captions.say(self, "You sleep for a few minutes.", 2.6)
	_change(bed)
	await get_tree().create_timer(2.8, false).timeout
	var open := create_tween().set_trans(Tween.TRANS_SINE)
	for step: Vector3 in [Vector3(1.0, 0.6, 0.6), Vector3(0.6, 0.85, 0.3), Vector3(0.85, 0.0, 1.1)]:
		open.tween_method(_lower, step.x, step.y, step.z)
	await open.finished
	_layer.hide()
	asleep = false
	fact("bed_nap")
	woke.emit()


func _lower(amount: float) -> void:
	_shut = amount
	_lids[0].anchor_bottom = amount * 0.54
	_lids[1].anchor_top = 1.0 - amount * 0.54
	_lids[1].anchor_bottom = 1.0


## What is different when they open again.
func _change(bed: Node) -> void:
	_paint.set_shader_parameter(&"drift", naps * 1.7)
	var others := get_tree().get_nodes_in_group(&"mall_bed")
	others.erase(bed)
	if others.is_empty():
		return
	var other := others[(naps - 1) % others.size()]
	other.call(&"dress", 1 - int(other.get(&"dressed")))


func tear(which: int) -> void:
	torn |= 1 << which
