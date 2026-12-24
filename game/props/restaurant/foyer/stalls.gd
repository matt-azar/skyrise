extends Prop
## Puts doors on the three closets. The last is engaged.

const FRONT := 0.76


func _ready() -> void:
	for i: int in 3:
		var door := RestFoyerStallDoor.new()
		door.name = "Closet%d" % (i + 1)
		door.width = 0.76
		door.height = 2.12
		door.engaged = i == 2
		door.position = Vector3(-0.98 + 0.98 * i, 0, FRONT)
		add_child(door)
