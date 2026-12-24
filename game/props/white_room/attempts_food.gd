extends Prop
## Gray cubes on a gray plate. They are food, as far as anyone can tell.

const GRAY := "#8f9295 r0.95"
const SPOTS: Array[Vector3] = [Vector3(-0.05, 0.045, 0.03), Vector3(0.055, 0.045, 0.045), Vector3(0.01, 0.045, -0.05), Vector3(-0.03, 0.095, 0.01)]
const TASTES: Array[String] = [
	"It tastes of gray.",
	"This one was meant to be bread. You can tell by the size.",
	"No salt. No pepper. No anything.",
	"The last one is warm.",
]
const MORE_AFTER := 25.0

var eaten := 0

var _cubes: Array[MeshInstance3D] = []


func _ready() -> void:
	for at: Vector3 in SPOTS:
		var cube := box(Vector3.ONE * 0.05, at, GRAY)
		cube.rotation.y = at.x * 9.0
		_cubes.append(cube)
	handle("Eat a cube", Vector3(0.24, 0.12, 0.24), Vector3(0, 0.08, 0), _eat)


func _eat(_player: Player) -> void:
	if eaten >= SPOTS.size():
		Captions.say(self, "The plate is empty. Somebody will notice.")
		return
	_cubes[SPOTS.size() - 1 - eaten].visible = false
	sound("bite", Vector3(0, 0.1, 0), -4.0, 0.8)
	Captions.say(self, TASTES[eaten])
	eaten += 1
	fact("white_room_gray_food")
	if eaten == SPOTS.size():
		_lay_again()


## Nobody is ever seen filling it.
func _lay_again() -> void:
	await get_tree().create_timer(MORE_AFTER, false).timeout
	var room := WhiteRoom.of(self)
	while room != null and room.is_watched(to_global(Vector3(0, 0.08, 0))):
		await get_tree().create_timer(0.5, false).timeout
	eaten = 0
	for cube: MeshInstance3D in _cubes:
		cube.visible = true
