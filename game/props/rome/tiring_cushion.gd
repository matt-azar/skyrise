extends Prop
## Three cushions, one of which a cat has just left. It is not always the same one.

const S := "rome_tiring_"

## Where the cushions lie, from this prop: x, y, z and the next one after a semicolon.
@export var spots := "0,0,0"

var at := 0
var times := 0

var _places: Array[Vector3] = []
var _hollow: MeshInstance3D


func _ready() -> void:
	for spot: String in spots.split(";"):
		var n := spot.split_floats(",")
		_places.append(Vector3(n[0], n[1], n[2]))
	for i: int in _places.size():
		var color: String = ["#7a2a2c", "#3d5a52", "#8a6a34"][i % 3]
		var parts: Array = [[RomeTiringShapes.ball(0.46, 0.13, 0.38, 20), Vector3(0, 0.065, 0), color]]
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)] as Array[Vector2]:
			parts.append([RomeTiringShapes.ball(0.045, 0.045, 0.045, 8), Vector3(corner.x * 0.17, 0.06, corner.y * 0.14), "#c89a3a"])
		# A cord round its seam and one tuft pulled through the middle.
		var cord: Array[Vector3] = []
		for k: int in 33:
			var round_to := TAU * k / 32.0
			var squared := Vector2(signf(cos(round_to)) * pow(absf(cos(round_to)), 0.8), signf(sin(round_to)) * pow(absf(sin(round_to)), 0.8))
			cord.append(Vector3(squared.x * 0.228, 0, squared.y * 0.188))
		parts.append([RomeTiringShapes.bar(cord, 0.0075), Vector3(0, 0.066, 0), "#c89a3a"])
		parts.append([RomeTiringShapes.ball(0.05, 0.016, 0.05, 10), Vector3(0, 0.127, 0), "#c89a3a"])
		var cushion := part(RomeTiringShapes.joined(parts), _places[i])
		cushion.rotation.y = 0.3 * sin(i * 4.0)
		handle("Feel the cushion", Vector3(0.44, 0.16, 0.36), _places[i] + Vector3(0, 0.08, 0), func(_player: Player) -> void: _feel(i))
	var hair: Array = [[RomeTiringShapes.ball(0.3, 0.02, 0.24, 18), Vector3(0, 0.124, 0), "#1d1414"], [RomeTiringShapes.ball(0.25, 0.02, 0.2, 18), Vector3(0, 0.129, 0), "#4a3230"]]
	for i: int in 12:
		hair.append([RomeTiringShapes.block(0.034, 0.0008, 0.0014), RomeTiringShapes.at(sin(i * 2.4) * 0.09, 0.142, cos(i * 2.4) * 0.07, Vector3(0, i * 47.0, 0)), "#b9b6b0"])
	_hollow = part(RomeTiringShapes.joined(hair), Vector3.ZERO)
	remember()
	_show()


func _show() -> void:
	_hollow.position = _places[at]


func _feel(which: int) -> void:
	sound(S + "cloth", _places[which], -16.0, 0.9)
	if which != at:
		Captions.say(self, "There are a few gray hairs on the cushion.")
		return
	Captions.say(self, "The cushion is warm. There are gray hairs on it.")
	times += 1
	var rome := Rome.of(self)
	if rome == null:
		_move()
	else:
		rome.when_unseen(self, _places[at] + Vector3(0, 0.1, 0), _move)


func _move() -> void:
	at = (at + 1) % _places.size()
	_show()


func capture() -> Dictionary:
	return {"at": at, "times": times}


func restore(state: Dictionary) -> void:
	at = clampi(int(state.get("at", 0)), 0, _places.size() - 1)
	times = int(state.get("times", 0))
	_show()
