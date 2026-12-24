extends WhiteRoomBathFitting
## Twelve dressing gowns on a rail: one person's, from first to last. Each is
## longer and softer than the one before. The one for now can be put on.

const COUNT := 12
const LONG := 2.5 # Meters of rail.
const RAIL := 1.92
const LINES: Array[String] = [
	"The sleeves are exactly long enough.",
	"Softer than the last one.",
	"It weighs almost nothing.",
	"It is warm. Somebody has only just taken it off.",
]

var _gowns: Array[Node3D] = []
var _worn_out: Array[Node3D] = []
var _use_it: Interactable


func _ready() -> void:
	add_to_group(WhiteRoomBathRobe.GROUP)
	middle = Vector3(0, 1.3, 0.26)
	for i: int in COUNT:
		var hook := pivot(Vector3((float(i) / (COUNT - 1) - 0.5) * LONG, RAIL, 0.27))
		hook.rotation.y = PI / 2.0 + sin(i * 2.4) * 0.1
		var wide := _wide(i)
		tube([Vector3(0, 0.03, 0), Vector3(0.0, 0.0, 0.012), Vector3(0, -0.03, 0)], 0.004, GOLD, hook)
		tube([Vector3(-0.17 * wide, -0.085, 0), Vector3(0, -0.03, 0), Vector3(0.17 * wide, -0.085, 0)], 0.008, WHITE, hook)
		merge_parts(hook)
		for old: bool in [false, true]:
			var gown := pivot(Vector3(0, -0.04, 0), hook)
			WhiteRoomBathRobe.build(gown, _long(i), wide, _paint(i, old), "#6f8f78 r0.9" if not old else "#7f9484 r1")
			merge_parts(gown)
			(_worn_out if old else _gowns).append(gown)
			if old: # It hangs slack.
				gown.rotation.z = 0.05
				gown.scale = Vector3(0.96, 1.02, 0.8)
	_use_it = handle("", Vector3(LONG + 0.2, 1.5, 0.42), Vector3(0, 1.25, 0.26), _use)
	live()
	show_robe()


## Which gown is the one for this age.
func _mine(age: int) -> int:
	return age * 3 + 1


func _wide(i: int) -> float:
	return lerpf(0.52, 1.0, minf(i / 5.0, 1.0))


func _long(i: int) -> float:
	return lerpf(0.5, 1.48, pow(float(i) / (COUNT - 1), 0.8))


func _paint(i: int, old: bool) -> String:
	var color := Color("dfe4da").lerp(Color("cfc9b6"), float(i) / (COUNT - 1))
	return "#%s r%.2f" % [(color.lerp(Color("a9a593"), 0.45) if old else color).to_html(false), 0.7 + 0.025 * i]


func _grow_old(_age: int, _instant: bool) -> void:
	show_robe()


func show_robe() -> void:
	var worn := WhiteRoomBathRobe.worn(self)
	for i: int in COUNT:
		var there := worn != _id(i)
		var used := i < _mine(age_now()) - 1
		_gowns[i].visible = there and not used
		_worn_out[i].visible = there and used
	_use_it.prompt = "Hang up the dressing gown" if worn.begins_with("gown_") else "Put on a dressing gown"


func _id(i: int) -> String:
	return "gown_%d" % i


func _use(player: Player) -> void:
	sound(S + "robe", Vector3(0, 1.4, 0.3), -4.0, 0.9)
	if WhiteRoomBathRobe.worn(self).begins_with("gown_"):
		WhiteRoomBathRobe.take_off(player)
		Captions.say(self, "It goes back between the one before and the one after.")
		return
	var mine := _mine(age_now())
	WhiteRoomBathRobe.put_on(player, _id(mine), _paint(mine, false), "#6f8f78 r0.9")
	Captions.say(self, by_age(LINES))


func _exit_tree() -> void:
	if WhiteRoomBathRobe.worn(self).begins_with("gown_"):
		WhiteRoomBathRobe.take_off(get_tree().get_first_node_in_group(&"player") as Player)
