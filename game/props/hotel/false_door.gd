extends Prop
## A guest room's door with only sky behind it. It does not open and nobody
## answers.

@export var number := "2408"

var knocks := 0


func _ready() -> void:
	lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.012, 0.03), Vector2(0.03, 0.045), Vector2(0.03, 0.06), Vector2(0, 0.068)], Vector3(-0.42, 1.06, 0.03), "hotel_gold").rotation.x = PI / 2.0
	var eye := cylinder(0.009, 0.006, Vector3(0, 1.5, 0.026), "#ffd9a0 g1.2")
	eye.rotation.x = PI / 2.0
	box(Vector3(0.93, 0.008, 0.006), Vector3(0, 0.014, 0.022), "#ffcf90 g1.4")
	handle("Knock", Vector3(0.7, 1.2, 0.06), Vector3(0.12, 1.35, 0.04), _on_knock)
	handle("Try the door", Vector3(0.2, 0.34, 0.1), Vector3(-0.4, 1.06, 0.06), func(_player: Player) -> void:
		sound("hotel_rattle", Vector3(-0.4, 1.05, 0), -8.0))


func _on_knock(_player: Player) -> void:
	knocks += 1
	sound("hotel_knock", Vector3(0, 1.4, 0), -6.0, randf_range(0.96, 1.04))
	fact("hotel_false_door_" + number)
