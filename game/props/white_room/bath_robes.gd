extends WhiteRoomBathFitting
## Two bath robes on two hooks. They can be put on, and hung up again.

const PAINT := "#eef0ec r0.95"
const TRIM := "#9fb0b8 r0.9"

var _robes: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	add_to_group(WhiteRoomBathRobe.GROUP)
	middle = Vector3(0, 1.2, 0.1)
	for i: int in 2:
		var robe := pivot(Vector3((i - 0.5) * 0.7, 1.74, 0.13))
		WhiteRoomBathRobe.build(robe, 1.25, 1.0, PAINT, TRIM)
		merge_parts(robe)
		_robes.append(robe)
		_handles.append(handle("", Vector3(0.6, 1.3, 0.26), robe.position + Vector3(0, -0.6, 0), _use.bind(i)))
	live()
	show_robe()


func show_robe() -> void:
	var worn := WhiteRoomBathRobe.worn(self)
	for i: int in 2:
		var mine := worn == _id(i)
		_robes[i].visible = not mine
		_handles[i].prompt = "Hang up the bath robe" if mine else "Put on the bath robe"


func _id(i: int) -> String:
	return "bath_%d" % i


func _use(player: Player, i: int) -> void:
	sound(S + "robe", _robes[i].position, -4.0)
	if WhiteRoomBathRobe.worn(self) == _id(i):
		WhiteRoomBathRobe.take_off(player)
		Captions.say(self, "It hangs exactly as it did.")
		return
	WhiteRoomBathRobe.put_on(player, _id(i), PAINT, TRIM)
	Captions.say(self, ["Thick, and very white. The pockets are sewn on, not in.", "The same robe. It even has the same loose thread."][i])


func _exit_tree() -> void:
	if WhiteRoomBathRobe.worn(self).begins_with("bath_"):
		WhiteRoomBathRobe.take_off(get_tree().get_first_node_in_group(&"player") as Player)
