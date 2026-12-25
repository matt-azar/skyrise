extends WhiteRoomBathFitting
## Seven pairs of shoes in a row, from the first to the last. The pair for the
## room's age stands a little forward.

const PAIRS: Array[String] = ["First", "Second", "Black", "Black", "DarkBrown", "Unlaced", "Felt"]
const FORWARD: Array[int] = [2, 4, 5, 6] # By age.
const LINES: Array[String] = [
	"The black pair is polished. The soles are clean.",
	"The heels of the dark brown pair are worn down.",
	"The brown pair next to the last has no laces.",
	"The last pair is green felt.",
]

var _pairs: Array[Node3D] = []


func _ready() -> void:
	middle = Vector3(0, 0.1, 0)
	for i: int in PAIRS.size():
		var long := lerpf(0.1, 0.24, minf(i / 4.0, 1.0))
		var pair := pivot(Vector3((i - 3) * 0.196, 0, -0.02))
		part(soft("white_room_shoes", PAIRS[i]), Vector3.ZERO, pair).scale = Vector3.ONE * long / 0.257
		merge_parts(pair)
		_pairs.append(pair)
	handle("Look at the shoes", Vector3(1.32, 0.16, 0.3), Vector3(0, 0.08, 0), func(_player: Player) -> void:
		sound(S + "robe", Vector3.ZERO, -14.0, 1.6)
		Captions.say(self, by_age(LINES)))
	live()


func _grow_old(age: int, _instant: bool) -> void:
	for i: int in PAIRS.size():
		_pairs[i].position.z = 0.035 if i == FORWARD[age] else -0.02
		_pairs[i].rotation.y = 0.16 if i == FORWARD[age] else 0.0
