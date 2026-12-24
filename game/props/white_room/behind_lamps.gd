extends Prop
## A rack of bed lamps. Pulling the chain of one lights all the others.

const COUNT := 8
const OFF := "#d8cdb0 r0.8"
const ON := "#ffe6b0 r0.8 g1.6"

var lit := 0 # One bit for each lamp.

var _shades: Array[MeshInstance3D] = []
var _glow: OmniLight3D
var _helped := false


func _ready() -> void:
	remember()
	for i: int in COUNT:
		var at := _place(i)
		var stand := pivot(at)
		lathe([Vector2(0.06, 0), Vector2(0.062, 0.012), Vector2(0.02, 0.03), Vector2(0.03, 0.08), Vector2(0.034, 0.12), Vector2(0.012, 0.17), Vector2(0.009, 0.24), Vector2(0, 0.24)], Vector3.ZERO, "#6f8f78 r0.35", stand)
		var shade := lathe([Vector2(0.1, 0.0), Vector2(0.06, 0.13), Vector2(0.057, 0.13), Vector2(0.097, 0.0)], Vector3(0, 0.2, 0), OFF, stand)
		_shades.append(shade)
		tube([Vector3(0.03, 0.21, 0.05), Vector3(0.03, 0.12, 0.055)], 0.0015, WhiteRoomKit.GOLD, stand)
		ball(0.006, Vector3(0.03, 0.115, 0.055), WhiteRoomKit.GOLD, stand)
		handle("Pull the chain", Vector3(0.24, 0.36, 0.24), at + Vector3(0, 0.18, 0), func(_player: Player) -> void: pull(i)).name = "Lamp%d" % (i + 1)
	_glow = lamp(Vector3(0, 1.35, 0.55), Color(1.0, 0.84, 0.6), 0.0, 3.6)
	_show()


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	lit = int(state)
	_show()


func pull(i: int) -> void:
	lit ^= (1 << COUNT) - 1 - (1 << i)
	sound("click", _place(i), -8.0, 1.1)
	_show()
	if not _helped:
		_helped = true
		Captions.say(self, "Every lamp but this one. They were wired by someone generous.", 4.5)
	elif lit == 0:
		Captions.say(self, "All dark. It took some thought.", 3.0)
	elif lit == (1 << COUNT) - 1:
		Captions.say(self, "All lit. Nobody has managed this before.", 3.5)
		fact("white_room_all_lamps")


func _place(i: int) -> Vector3:
	return Vector3((i % 4 - 1.5) * 0.27, 0.92 + i / 4 * 0.46, 0.02)


func _show() -> void:
	var count := 0
	for i: int in COUNT:
		var bright := (lit >> i) & 1 == 1
		count += int(bright)
		_shades[i].material_override = Blocks.material(ON if bright else OFF)
	_glow.light_energy = 0.16 * count
