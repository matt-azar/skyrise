extends WhiteRoomBathFitting
## Seven pairs of shoes in a row, from the first to the last. The pair for now
## stands a little forward, and is still warm.

const PAIRS := 7
const FORWARD: Array[int] = [2, 4, 5, 6] # By age.
const LINES: Array[String] = [
	"Polished, and never walked in. The soles are blank.",
	"The heels have worn down on the outside. Nobody has gone anywhere.",
	"The laces were cut and replaced by a button.",
	"These have been slept in.",
]

var _pairs: Array[Node3D] = []


func _ready() -> void:
	middle = Vector3(0, 0.1, 0)
	for i: int in PAIRS:
		var long := lerpf(0.1, 0.24, minf(i / 4.0, 1.0))
		var pair := pivot(Vector3((i - 3) * 0.196, 0, -0.02))
		var paint: String = ["#e8e4da r0.5", "#7a4a32 r0.4", "#1c1d20 r0.2", "#1c1d20 r0.2", "#3a2a22 r0.3", "#5a5148 r0.7", "#6f8f78 r0.95"][i]
		for side: float in [-1.0, 1.0]:
			var shoe := pivot(Vector3(side * long * 0.21, 0, 0), pair)
			rounded(Vector3(long * 0.34, long * 0.07, long), long * 0.03, Vector3(0, long * 0.035, 0), "#2a2320 r0.7", shoe)
			part(Shapes.sphere(Vector3(long * 0.34, long * 0.34, long * 0.62), Blocks.material(paint), 16), Vector3(0, long * 0.13, long * 0.18), shoe)
			part(Shapes.lathe(PackedVector2Array([Vector2(long * 0.17, 0), Vector2(long * 0.165, long * 0.2), Vector2(long * 0.14, long * 0.3), Vector2(long * 0.12, long * 0.3), Vector2(long * 0.12, long * 0.12), Vector2(0, long * 0.12)]), Blocks.material(paint), 18, Vector2(1, 1.5)), Vector3(0, long * 0.05, -long * 0.24), shoe)
			if i in [2, 3, 4]:
				for lace: int in 3:
					rounded(Vector3(long * 0.17, 0.004, 0.006), 0.002, Vector3(0, long * (0.29 - lace * 0.018), long * (0.06 + lace * 0.07)), "#c8c4b8 r0.8", shoe)
		merge_parts(pair)
		_pairs.append(pair)
	handle("Look at the shoes", Vector3(1.32, 0.16, 0.3), Vector3(0, 0.08, 0), func(_player: Player) -> void:
		sound(S + "robe", Vector3.ZERO, -14.0, 1.6)
		Captions.say(self, by_age(LINES)))
	live()


func _grow_old(age: int, _instant: bool) -> void:
	for i: int in PAIRS:
		_pairs[i].position.z = 0.035 if i == FORWARD[age] else -0.02
		_pairs[i].rotation.y = 0.16 if i == FORWARD[age] else 0.0
