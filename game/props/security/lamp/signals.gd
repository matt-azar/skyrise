extends Prop
## Three signal lamps with a switch each. The card says what they mean.
## The small blue lamp is lit while any of them is on.

const COLORS: Array[Array] = [["red", "ff3a28", "4a1410"], ["amber", "ffa030", "4a3212"], ["green", "3cff7a", "14402a"]]

var lit: Array[bool] = [false, false, true]

var _bulbs: Array[MeshInstance3D] = []
var _levers: Array[Node3D] = []
var _pilot: MeshInstance3D


func _ready() -> void:
	remember()
	words("SIGNALS", 0.036, Vector3(0, 1.27, 0.062), Color("1c1408"), "sign")
	for i: int in 3:
		var x := -0.27 + 0.27 * i
		_bulbs.append(part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.075, 0.09), Vector2(0.05, 0.14), Vector2(0, 0.16)]), null), Vector3(x, 1.42, 0)))
		var lever := pivot(Vector3(x, 1.19, 0.065))
		box(Vector3(0.018, 0.06, 0.02), Vector3(0, 0.0, 0.02), "hotel_brass", lever)
		_levers.append(lever)
		var use_it := handle("Switch the %s lamp" % COLORS[i][0], Vector3(0.2, 0.42, 0.24), Vector3(x, 1.38, 0.06), func(_player: Player) -> void: switch_lamp(i))
		use_it.name = "Lamp%d" % (i + 1)
	_pilot = ball(0.016, Vector3(0.37, 0.87, 0.06), "#6ab0ff r0.3 g0.05")
	_show()


func switch_lamp(i: int) -> void:
	lit[i] = not lit[i]
	sound("security_gate_switch", _levers[i].position, -10.0)
	_show()


func _show() -> void:
	for i: int in 3:
		_bulbs[i].material_override = Blocks.material("#%s r0.2 g%s" % [COLORS[i][1] if lit[i] else String(COLORS[i][2]), "3" if lit[i] else "0"])
		_levers[i].rotation.x = -0.6 if lit[i] else 0.6
	_pilot.material_override = Blocks.material("#6ab0ff r0.3 g%s" % ("2" if lit.has(true) else "0.05"))


func capture() -> Array:
	return lit.duplicate()


func restore(state: Variant) -> void:
	var was := state as Array
	for i: int in mini(was.size(), 3):
		lit[i] = bool(was[i])
	_show()
