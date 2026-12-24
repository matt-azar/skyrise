extends Prop
## The cooling rack: meringues, madeleines, and copper molds that ring.


func _ready() -> void:
	handle("Take a meringue", Vector3(0.96, 0.14, 0.4), Vector3(0, 1.37, 0.05), func(player: Player) -> void: _take(player, "meringue"))
	handle("Take a madeleine", Vector3(0.96, 0.14, 0.4), Vector3(0, 1.69, 0.05), func(player: Player) -> void: _take(player, "madeleine"))
	for i: int in 3:
		var at := Vector3(-0.32 + 0.32 * i, 0.69, 0.05)
		handle("Tap a mold", Vector3(0.28, 0.26, 0.38), at, func(_player: Player) -> void: sound("hotel_pan", at, -12.0, 1.1 + 0.18 * i))


func _take(player: Player, kind: String) -> void:
	sound("click", Vector3(0, 1.4, 0.1), -22.0, 0.8)
	Hands.of(player).take(RestPastryTreats.held(kind))
