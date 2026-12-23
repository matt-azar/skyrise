class_name Interactable
extends Area3D
## Something the player can look at and use. Give it a collision shape.

signal used(player: Player)

const LAYER := 2

@export var prompt := "Use"
@export var enabled := true


func _init() -> void:
	collision_layer = LAYER
	collision_mask = 0
	monitoring = false


func use(player: Player) -> void:
	if enabled:
		used.emit(player)
