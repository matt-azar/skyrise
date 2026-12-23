extends Node3D
## Puts a document anywhere on a floor. In floor data, `set` its `text`.

@export var text := ""
@export var standing := false
@export var fixed := false


func _ready() -> void:
	var station := Document.new()
	station.name = "Document"
	station.text = text
	station.lying = not standing
	station.fixed = fixed
	add_child(station)
