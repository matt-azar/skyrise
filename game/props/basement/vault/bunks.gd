extends Prop
## A run of bunks, three high. The frames and mattresses are the prop's boxes. This
## numbers them and makes every one a place to lie down.

const HEIGHTS: Array[float] = [0.42, 1.12, 1.82]
const SAYS: Dictionary[int, String] = {
	3: "Scratched overhead: WAKE ME WHEN IT IS OVER.",
	17: "Scratched overhead: 24 springs. I counted 25.",
	28: "Scratched overhead: P.G. WAS HERE AGE 6 AND A HALF.",
	41: "The mattress is warm.",
	66: "Scratched overhead: he hums when he cranks.",
	90: "Scratched overhead: DO NOT PULL THE STRING. There is no string.",
	147: "The bunk above you creaks. Then it turns over.",
	148: "Neatly made. The pillow still has a head's dent in it.",
}

@export var units := 4
@export var spacing := 0.98
@export var first := 1
@export var wide := 0.76
@export var long := 1.95


func _ready() -> void:
	for unit: int in units:
		var x := (unit - (units - 1) / 2.0) * spacing
		var number := first + unit * 3
		for tier: int in 3:
			var bunk := VaultBunk.new()
			bunk.name = "Bunk%d" % (number + tier)
			bunk.position = Vector3(x, HEIGHTS[tier] + 0.1, -long / 2.0 + 0.25)
			bunk.size = Vector3(wide, 0.34, long)
			bunk.says = SAYS.get(number + tier, "")
			add_child(bunk)
			# The space to point at reaches down the whole bed, not to the ground.
			var shape := bunk.get_child(0) as CollisionShape3D
			shape.position = Vector3(0, 0.05, long / 2.0 - 0.25)
		var plate := words("%d  %d  %d" % [number, number + 1, number + 2], 0.05, Vector3(x, 1.0, long / 2.0 + 0.03), Color("e2b834"), "sign")
		plate.visibility_range_end = 9.0
