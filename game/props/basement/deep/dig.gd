class_name DeepDig
extends Prop
## One square of the dig. With the trowel, two scoops take off the soil, and the
## brush cleans what lies in it. Then it can be carried to the table.

const DONE := 4 # Two scoops, brushed, taken.

const SOIL := "res://art/models/deep_stone/mound.glb" ## From tools/assets/deep_stone.py.

@export var find := "pipe"

var step := 0
var _soil: Array[MeshInstance3D] = []
var _thing: Node3D
var _dirt: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var scene := (load(SOIL) as PackedScene).instantiate()
	var soil := (scene.get_child(0) as MeshInstance3D).mesh
	scene.free()
	for i: int in 2:
		var heap := part(soil, Vector3(0.03 * i, 0.012, 0))
		heap.scale = [Vector3(0.88, 0.62, 0.84), Vector3(0.6, 0.4, 0.55)][i]
		heap.rotation.y = position.x + i * 2.0
		_soil.append(heap)
	box(Vector3(0.95, 0.012, 0.95), Vector3(0, 0.006, 0), "deep_mud")
	for x: float in [-0.6, 0.6]:
		for z: float in [-0.6, 0.6]:
			cylinder(0.012, 0.3, Vector3(x, 0.13, z), "#c9b98c r0.9")
	tube([Vector3(-0.6, 0.22, -0.6), Vector3(0.6, 0.22, -0.6), Vector3(0.6, 0.22, 0.6), Vector3(-0.6, 0.22, 0.6), Vector3(-0.6, 0.22, -0.6)] as Array[Vector3], 0.003, "#e8e4d8 r0.9")
	_thing = pivot(Vector3(0, 0.014, 0))
	_thing.rotation.y = position.x * 3.0
	DeepFinds.build(self, find, _thing)
	_dirt = part(soil, Vector3(0, 0.01, 0))
	_dirt.scale = Vector3(0.19, 0.16, 0.17)
	_handle = handle("", Vector3(1.0, 0.4, 1.0), Vector3(0, 0.15, 0), _on_used)
	_show()


func _on_used(player: Player) -> void:
	if step >= DONE:
		Captions.say(self, "There is nothing more here.")
		return
	if step == 3:
		step = DONE
		Hands.of(player).take(DeepFinds.held(self, find))
		sound("deep_tap", Vector3.ZERO, -14.0, 1.3)
		_show()
		return
	if not Hands.has(self, DeepKit.ID):
		Captions.say(self, "You need a trowel and a brush. They are kept by the finds table.")
		return
	sound("deep_dig" if step < 2 else "deep_brush", Vector3.ZERO, -6.0, randf_range(0.9, 1.1))
	step += 1
	if step == 3:
		Captions.say(self, "A %s. %s" % [DeepFinds.ALL[find].name, DeepFinds.ALL[find].soil], 4.5)
		fact("deep_find_" + find)
		DeepWaters.of(self).note("found:" + find)
	_show()


func _show() -> void:
	_soil[0].visible = step < 1
	_soil[1].visible = step < 2
	_dirt.visible = step == 2
	_thing.visible = step >= 2 and step < DONE
	_handle.prompt = ["Dig here", "Dig a little deeper", "Brush it clean", "Take the " + String(DeepFinds.ALL[find].name), "Look at the empty square"][step]


func capture() -> Dictionary:
	# Whatever is still in somebody's hands goes back into the ground.
	var lost := step == DONE and not DeepWaters.of(self).done.has("laid:" + find)
	return {"step": 3 if lost else step}


func restore(state: Dictionary) -> void:
	step = int(state.step)
	_show()
