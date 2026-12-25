class_name SuburbFaucet
extends "res://game/props/tap.gd"
## A faucet with a spout and two crossed handles.

@export var shape := "tap"


func _ready() -> void:
	var before := get_children()
	super()
	for child: Node in get_children():
		if child is MeshInstance3D and child != _stream and not child in before:
			child.free()
	part(SuburbKit.mesh("bathroom/bathroom", shape), spout)
