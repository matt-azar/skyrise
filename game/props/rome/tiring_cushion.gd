extends Prop
## Three cushions, one of which a cat has just left. It is never the same one, and there
## is never a cat.

const S := "rome_tiring_"
const LINES: Array[String] = [
	"Still warm. Some gray hairs, and no cat.",
	"Warm. The hollow is exactly the size of a cat.",
	"Warm again. A bell rings, once, in another room.",
	"Warm. You are not going to see it, and it is not going to apologize.",
]

## Where the cushions lie, from this prop: x, y, z and the next one after a semicolon.
@export var spots := "0,0,0"

var at := 0
var times := 0

var _places: Array[Vector3] = []
var _hollow: MeshInstance3D
var _purr: AudioStreamPlayer3D


func _ready() -> void:
	for spot: String in spots.split(";"):
		var n := spot.split_floats(",")
		_places.append(Vector3(n[0], n[1], n[2]))
	for i: int in _places.size():
		var color: String = ["#7a2a2c", "#3d5a52", "#8a6a34"][i % 3]
		var parts: Array = [[RomeTiringShapes.ball(0.46, 0.13, 0.38, 20), Vector3(0, 0.065, 0), color]]
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)] as Array[Vector2]:
			parts.append([RomeTiringShapes.ball(0.045, 0.045, 0.045, 8), Vector3(corner.x * 0.17, 0.06, corner.y * 0.14), "#c89a3a"])
		var cushion := part(RomeTiringShapes.joined(parts), _places[i])
		cushion.rotation.y = 0.3 * sin(i * 4.0)
		handle("Feel the cushion", Vector3(0.44, 0.16, 0.36), _places[i] + Vector3(0, 0.08, 0), func(_player: Player) -> void: _feel(i))
	var hair: Array = [[RomeTiringShapes.ball(0.3, 0.02, 0.24, 18), Vector3(0, 0.124, 0), "#1d1414"], [RomeTiringShapes.ball(0.25, 0.02, 0.2, 18), Vector3(0, 0.129, 0), "#4a3230"]]
	for i: int in 12:
		hair.append([RomeTiringShapes.block(0.034, 0.0008, 0.0014), RomeTiringShapes.at(sin(i * 2.4) * 0.09, 0.142, cos(i * 2.4) * 0.07, Vector3(0, i * 47.0, 0)), "#b9b6b0"])
	_hollow = part(RomeTiringShapes.joined(hair), Vector3.ZERO)
	_purr = loop("loop_hotel_purr", Vector3.ZERO, -20.0, 3.2)
	remember()
	_show()
	var near := Timer.new()
	near.wait_time = 0.4
	near.autostart = true
	near.timeout.connect(_listen)
	add_child(near)


func _show() -> void:
	_hollow.position = _places[at]
	_purr.position = _places[at] + Vector3(0, 0.1, 0)


## It can be heard from a little way off, and stops as somebody comes up.
func _listen() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var far := player.global_position.distance_to(to_global(_places[at])) if player != null else 99.0
	var on := far > 1.6 and far < 3.4
	if on != _purr.playing:
		_purr.playing = on


func _feel(which: int) -> void:
	sound(S + "cloth", _places[which], -16.0, 0.9)
	if which != at:
		Captions.say(self, "Cold. A few gray hairs.")
		return
	Captions.say(self, LINES[mini(times, LINES.size() - 1)])
	times += 1
	var rome := Rome.of(self)
	if rome == null:
		_move()
	else:
		rome.when_unseen(self, _places[at] + Vector3(0, 0.1, 0), _move)


func _move() -> void:
	at = (at + 1) % _places.size()
	_show()
	sound(S + "bell", _places[at], -14.0)


func capture() -> Dictionary:
	return {"at": at, "times": times}


func restore(state: Dictionary) -> void:
	at = clampi(int(state.get("at", 0)), 0, _places.size() - 1)
	times = int(state.get("times", 0))
	_show()
