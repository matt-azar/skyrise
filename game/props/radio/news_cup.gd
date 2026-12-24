extends Prop
## A cup of coffee somebody left. It is always still warm.

const REMARKS: Array[String] = ["Still warm.", "Two sugars. Not how you take it. Close, though.", "Empty. There is a ring where it stood."]

var _cup: Node3D
var _handle: Interactable


func _ready() -> void:
	_cup = _make(self)
	_handle = handle("Take the coffee", Vector3(0.12, 0.12, 0.12), Vector3(0, 0.05, 0), _take)


func _take(player: Player) -> void:
	_cup.hide()
	_handle.enabled = false
	_handle.collision_layer = 0
	var held := Held.new(&"cup", "Coffee", Vector3(0.09, 0.09, 0.09))
	_make(held)
	held.data = {"sips": 0}
	held.verb = "Drink"
	held.on_use = func(by: Player) -> void:
		Captions.say(by, REMARKS[mini(int(held.data.sips), 2)])
		held.data.sips = int(held.data.sips) + 1
		Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.2), -14.0)
		if int(held.data.sips) >= 3:
			(held.find_child("Coffee", true, false) as Node3D).hide()
			held.title = "Empty cup"
			held.verb = ""
			held.on_use = Callable()
			Hands.of(by).describe()
	sound("click", Vector3.ZERO, -18.0, 0.7)
	Hands.of(player).take(held)


func _make(parent: Node3D) -> Node3D:
	var cup := pivot(Vector3.ZERO, parent)
	lathe([Vector2(0, 0.004), Vector2(0.03, 0), Vector2(0.036, 0.01), Vector2(0.04, 0.085), Vector2(0.036, 0.085), Vector2(0.032, 0.012), Vector2(0, 0.012)], Vector3.ZERO, "#e8dcc0 r0.35", cup)
	lathe([Vector2(0.0375, 0.05), Vector2(0.0405, 0.05), Vector2(0.0412, 0.064), Vector2(0.038, 0.064)], Vector3.ZERO, "#b8532a r0.4", cup)
	tube([Vector3(0.036, 0.07, 0), Vector3(0.058, 0.066, 0), Vector3(0.062, 0.045, 0), Vector3(0.054, 0.026, 0), Vector3(0.035, 0.022, 0)], 0.0045, "#e8dcc0 r0.35", cup)
	cylinder(0.034, 0.003, Vector3(0, 0.068, 0), "#2a1408 r0.1", cup).name = "Coffee"
	return cup
