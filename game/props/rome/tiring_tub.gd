extends Prop
## A tub of long things: the soothsayer's staff, spears of lath, and a leg that belongs to the bier.

var _leg: MeshInstance3D
var _take: Interactable


func _ready() -> void:
	add_to_group(&"rome_tiring_leg")
	var staff := part(RomeTiringGoods.item("staff"), Vector3(-0.08, 0.05, 0.02))
	staff.rotation = Vector3(-0.07, 0.4, 0.07)
	var take := handle("Take the soothsayer's staff", Vector3(0.2, 0.8, 0.2), Vector3(-0.12, 1.25, 0.0), func(player: Player) -> void:
		sound("rome_tiring_tick", Vector3(0, 1, 0), -8.0, 0.6)
		Hands.of(player).take(RomeTiringGoods.held("staff")))
	KeptPlace.of(take, [staff], "tiring_staff")
	_leg = part(RomeTiringGoods.item("leg"), Vector3(0.1, 0.3, 0.09))
	_leg.rotation = Vector3(0.12, 0, -0.2)
	_take = handle("Take the odd leg", Vector3(0.18, 0.34, 0.2), Vector3(0.17, 0.72, 0.12), func(player: Player) -> void:
		sound("rome_tiring_tick", Vector3(0, 1, 0), -8.0, 0.5)
		Hands.of(player).take(RomeTiringGoods.held("leg"))
		Captions.say(self, "It is one turned leg. It belongs to the bier."))


func show_leg(there: bool) -> void:
	_leg.visible = there
	_take.enabled = there
