class_name RomeCapitolRest
extends Prop
## A board with places for twenty-three daggers, one of them empty. The last one is in
## a scroll case by the benches.

const PLACES := 23
const MISSING := 16

var full := false

var _daggers: MultiMeshInstance3D
var _spots: Array[Transform3D] = []


func _ready() -> void:
	for i: int in PLACES:
		var row := 0 if i < 12 else 1
		var x := (i - 5.5) * 0.13 if row == 0 else (i - 17.0) * 0.13
		_spots.append(Transform3D(Basis(Vector3.BACK, 0.03 * sin(i * 5.1)), Vector3(x, 0.91 - row * 0.46, 0.085)))
		var label := words(_roman(i + 1), 0.026, Vector3(x, 0.605 - row * 0.46, 0.043), Color("b79a5c"), "serif_bold")
		label.visibility_range_end = 5.0
		for side: float in [-1.0, 1.0]: # Two pegs hold each guard.
			cylinder(0.005, 0.05, Vector3(x + 0.021 * side, 0.9 - row * 0.46, 0.085), RomeCapitol.BRONZE).rotation.x = PI / 2.0
	_daggers = RomeCapitol.daggers(_spots)
	add_child(_daggers)
	handle("Look at the daggers", Vector3(1.7, 1.05, 0.16), Vector3(0, 0.5, 0.08), _use)
	remember()
	_show(full)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"rome_dagger" and not full:
		hands.discard()
		_show(true)
		sound("rome_capitol_dagger", _spots[MISSING].origin, -3.0)
		Captions.say(self, "All twenty-three daggers are here.", 4.0)
	elif full:
		_show(false)
		hands.take(RomeCapitol.held_dagger())
		sound("rome_capitol_dagger", _spots[MISSING].origin, -6.0, 1.1)
	else:
		Captions.say(self, "There are twenty-two daggers. The seventeenth place is empty.", 3.5)


func _show(now: bool) -> void:
	full = now
	_daggers.multimesh.set_instance_transform(MISSING, _spots[MISSING] if full else Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), Vector3.ZERO))


func capture() -> Dictionary:
	return {"full": full}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("full", false)))


func _roman(number: int) -> String:
	var text := "X".repeat(number / 10)
	return text + ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX"][number % 10]
