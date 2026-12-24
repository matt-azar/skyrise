extends Prop
## One small thing that can be picked up. It is back in its place the next time
## the player visits.

@export var item := "apple"
@export var yaw := 0.0


func _ready() -> void:
	var about := AtticItems.ITEMS[item]
	var body := AtticItems.build(item)
	body.rotation.y = deg_to_rad(yaw)
	add_child(body)
	var size: Vector3 = about.size
	var pick := handle("Take the " + String(about.title).to_lower(), size.max(Vector3.ONE * 0.07), Vector3(0, size.y / 2.0, 0), Callable(self, &"_take"))
	pick.name = "Pick"


func _take(player: Player) -> void:
	Hands.of(player).take(AtticItems.make(item))
	queue_free()
