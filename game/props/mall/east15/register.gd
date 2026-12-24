extends Prop
## A cash register that rings up whatever the player is carrying.

const Kit := preload("res://game/props/mall/east15/kit.gd")

@export var shop := "toys"

var _busy := false


func _ready() -> void:
	Kit.gather(self)
	handle("Ring it up", Vector3(0.45, 0.42, 0.45), Vector3(0, 0.2, 0), func(_player: Player) -> void:
		if _busy:
			return
		_busy = true
		sound("mall_candy_register", Vector3(0, 0.2, 0), -6.0)
		Captions.say(self, _bill(Hands.carried(self)), 4.5)
		await get_tree().create_timer(1.2, false).timeout
		_busy = false)


func _bill(item: Held) -> String:
	if item == null:
		return "No sale. It seems disappointed."
	var id := String(item.id)
	if shop == "candy":
		if id == "candy_bag":
			var ounces := float(item.data.get("ounces", 0.0))
			return "%.1f ounces: $%.2f. Leave it on your conscience." % [ounces, ounces * 0.35] if ounces > 0.0 else "One paper bag: free. They get you on the refill."
		return "It rings up as 'Misc. Sweet', $0.10. It hasn't changed since 1961."
	if id.begins_with("toy_box:"):
		return "%s: $%d.99. Batteries: $400." % [item.title, 5 + item.title.length()]
	if id.begins_with("plush:"):
		return "%s: priceless, says the register. Then: $9.99." % item.title
	if id == "answer_ball":
		return "The register says yes. The ball says no."
	return "%s: not one of ours. The register lets it go." % item.title
