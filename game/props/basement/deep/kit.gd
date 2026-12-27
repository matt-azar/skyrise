class_name DeepKit
extends Prop
## The trowel and brush of whoever was digging. They belong on the finds table.

const ID := &"deep_trowel"

var _shown: Node3D
var _handle: Interactable


func _ready() -> void:
	_shown = pivot(Vector3.ZERO)
	_build(_shown)
	_handle = handle("Take the trowel and brush", Vector3(0.4, 0.2, 0.4), Vector3(0, 0.06, 0), _on_used)


func _on_used(player: Player) -> void:
	if Hands.has(self, ID):
		Hands.of(player).discard()
		_shown.visible = true
	elif _shown.visible:
		var item := Held.new(ID, "Trowel and brush", Vector3(0.2, 0.06, 0.3))
		_build(item)
		Hands.of(player).take(item)
		_shown.visible = false
	sound("deep_tap", Vector3.ZERO, -12.0)
	_handle.prompt = "Take the trowel and brush" if _shown.visible else "Put back the trowel and brush"


static func _build(parent: Node3D) -> void:
	var trowel := (load("res://art/models/trowel_01/trowel_01.gltf") as PackedScene).instantiate() as Node3D
	trowel.position = Vector3(-0.05, 0.05, 0)
	parent.add_child(trowel)
	var brush := (load("res://art/models/dig_brush/dig_brush.glb") as PackedScene).instantiate() as Node3D
	brush.position = Vector3(0.08, 0.011, 0)
	brush.rotation.y = PI - 0.1
	parent.add_child(brush)
	Blocks.light_from_probes(parent)


func _physics_process(_delta: float) -> void:
	if not _shown.visible and Engine.get_physics_frames() % 60 == 0 and not Hands.has(self, ID):
		_shown.visible = true
		_handle.prompt = "Take the trowel and brush"
