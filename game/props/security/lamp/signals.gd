extends Prop
## Three signal lamps with a switch each. The card says what they mean. After a
## while, somebody on the galleries answers.

const COLORS: Array[Array] = [["red", "ff3a28", "4a1410"], ["amber", "ffa030", "4a3212"], ["green", "3cff7a", "14402a"]]
const ANSWERS: Dictionary[int, String] = {
	1: "Good evening, comes the answer.", 2: "There is a long pause. Then: usually.", 4: "Noted, comes the answer.", 3: "Tea is on tier 3. It has been there a while.",
	5: "Nobody will say.", 6: "We know, comes the answer. Hello.", 7: "Everything stops. Then it goes on.",
}

var lit: Array[bool] = [false, false, true]

var _bulbs: Array[MeshInstance3D] = []
var _levers: Array[Node3D] = []
var _reply: MeshInstance3D
var _turn := 0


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
	_reply = ball(0.016, Vector3(0.37, 0.87, 0.06), "#6ab0ff r0.3 g0.05")
	_show()


func switch_lamp(i: int) -> void:
	lit[i] = not lit[i]
	sound("security_gate_switch", _levers[i].position, -10.0)
	_show()
	_turn += 1
	var mine := _turn
	await get_tree().create_timer(3.2, false).timeout
	var shown := (1 if lit[0] else 0) + (2 if lit[1] else 0) + (4 if lit[2] else 0)
	if not is_inside_tree() or mine != _turn or shown == 0:
		return
	for blink: int in 3:
		_reply.material_override = Blocks.material("#6ab0ff r0.3 g5")
		sound("security_lamp_blink", _reply.position, -14.0)
		await get_tree().create_timer(0.18, false).timeout
		_reply.material_override = null
		await get_tree().create_timer(0.14, false).timeout
		if not is_inside_tree():
			return
	if mine == _turn:
		Captions.say(self, ANSWERS[shown])


func _show() -> void:
	for i: int in 3:
		_bulbs[i].material_override = Blocks.material("#%s r0.2 g%s" % [COLORS[i][1] if lit[i] else String(COLORS[i][2]), "3" if lit[i] else "0"])
		_levers[i].rotation.x = -0.6 if lit[i] else 0.6


func capture() -> Array:
	return lit.duplicate()


func restore(state: Variant) -> void:
	var was := state as Array
	for i: int in mini(was.size(), 3):
		lit[i] = bool(was[i])
	_show()
