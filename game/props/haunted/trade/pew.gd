class_name HauntedPew
extends Prop
## A pew. It creaks when anyone sits down. Rows count from the front.

@export var row := 1


func _ready() -> void:
	for node: Node in get_children():
		if node is Seat:
			(node as Seat).used.connect(func(_by: Player) -> void: sound("haunted_trade_pew_%d" % (randi() % 3), (node as Seat).position, -8.0, randf_range(0.9, 1.1)))


## Whoever is sitting here, or null.
func sitter() -> Player:
	for node: Node in get_children():
		if node is Seat and (node as Seat).sitter != null:
			return (node as Seat).sitter
	return null
