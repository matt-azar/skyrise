extends Prop
## Twelve samples of paint, and a small room in a box to try them in.

const COLUMNS := 6

var chosen := 11

var _walls: Array[MeshInstance3D] = []
var _name: Label3D
var _mark: Node3D


func _ready() -> void:
	remember()
	var samples: Array = WhiteRoomKit.data().calm
	for i: int in samples.size():
		var at := _place(i)
		rounded(Vector3(0.2, 0.2, 0.014), 0.006, at, "%s r0.8 g0.08" % samples[i][1])
		words(String(samples[i][0]).to_upper(), 0.03, at + Vector3(0, -0.122, 0.0), Color("c9d3d6"), "sign").visibility_range_end = 6.0
		handle("Try " + String(samples[i][0]).to_lower(), Vector3(0.22, 0.25, 0.05), at, func(_player: Player) -> void:
			sound("click", at, -14.0, 0.8 + i * 0.05)
			_paint(i)
			Captions.say(self, samples[i][2], 4.5)).name = String(samples[i][0])
	_mark = pivot(Vector3.ZERO)
	for side: Array in [[0.0, 0.112, 0.236, 0.01], [0.0, -0.112, 0.236, 0.01], [0.112, 0.0, 0.01, 0.236], [-0.112, 0.0, 0.01, 0.236]]:
		box(Vector3(side[2], side[3], 0.02), Vector3(side[0], side[1], 0), WhiteRoomKit.GOLD, _mark)
	# The small room, with one chair that has five legs.
	var room := pivot(Vector3(0, 0.94, 0.16))
	_walls.append(box(Vector3(0.62, 0.34, 0.01), Vector3(0, 0.18, -0.14), WhiteRoomKit.PALE, room))
	for side: float in [-1.0, 1.0]:
		_walls.append(box(Vector3(0.01, 0.34, 0.28), Vector3(side * 0.31, 0.18, 0), WhiteRoomKit.PALE, room))
	box(Vector3(0.63, 0.012, 0.29), Vector3(0, 0.006, 0), "#eef4f6 g0.8", room)
	box(Vector3(0.63, 0.012, 0.29), Vector3(0, 0.356, 0), WhiteRoomKit.MIDDLE, room)
	rounded(Vector3(0.07, 0.012, 0.07), 0.004, Vector3(0.06, 0.066, 0), "#6f8f78 r0.8", room)
	rounded(Vector3(0.07, 0.1, 0.01), 0.004, Vector3(0.06, 0.115, -0.034), "#6f8f78 r0.8", room)
	for x: float in [-0.03, 0.03]:
		for z: float in [-0.03, 0.03]:
			box(Vector3(0.007, 0.055, 0.007), Vector3(0.06 + x, 0.034, z), "#e6e8e0 r0.5", room)
	box(Vector3(0.007, 0.055, 0.007), Vector3(0.06, 0.034, 0), "#e6e8e0 r0.5", room)
	_name = words("", 0.03, Vector3(0, 0.915, 0.33), Color("e6e3d6"), "hand")
	_name.visibility_range_end = 6.0
	_paint(chosen)


func capture() -> Variant:
	return chosen


func restore(state: Variant) -> void:
	_paint(clampi(int(state), 0, 11))


func _place(i: int) -> Vector3:
	return Vector3((i % COLUMNS - 2.5) * 0.29, 1.98 - i / COLUMNS * 0.31, 0.03)


func _paint(i: int) -> void:
	chosen = i
	var sample: Array = WhiteRoomKit.data().calm[i]
	var paint := Blocks.material("%s r0.85 g0.3" % sample[1])
	for wall: MeshInstance3D in _walls:
		wall.material_override = paint
	_mark.position = _place(i)
	_name.text = String(sample[0])
