extends Prop
## The cocktail trolley: pour a drink, or give the shaker a shake.

const GROUP := &"salon_trolley"

var _shaker: Node3D
var _tween: Tween


func _ready() -> void:
	add_to_group(GROUP)
	for i: int in 3:
		_glass(self, 0.0).position = Vector3(-0.24 + i * 0.1, 0.708, 0.05 - (i % 2) * 0.06)
	handle("Pour a drink", Vector3(0.34, 0.2, 0.3), Vector3(-0.14, 0.8, 0.02), _pour)
	_shaker = pivot(Vector3(0.06, 0.7, -0.11))
	lathe([Vector2(0.032, 0), Vector2(0.042, 0.02), Vector2(0.045, 0.14), Vector2(0.03, 0.175), Vector2(0.024, 0.18), Vector2(0.024, 0.21), Vector2(0.01, 0.225), Vector2(0, 0.225)], Vector3.ZERO, "chrome", _shaker)
	for y: float in [0.05, 0.1]:
		cylinder(0.0455, 0.004, Vector3(0, y, 0), "pent_brass", _shaker)
	handle("Shake the shaker", Vector3(0.12, 0.26, 0.12), Vector3(0.06, 0.82, -0.09), _shake)


## Something touches a glass. The house panel asks for this at a party.
func clink() -> void:
	sound("ice_drop", Vector3(0, 0.75, 0), -8.0, 1.35)


func _shake(_player: Player) -> void:
	if _tween != null and _tween.is_running():
		return
	_tween = create_tween()
	for i: int in 8:
		_tween.tween_property(_shaker, ^"rotation:z", 0.35 if i % 2 == 0 else -0.35, 0.09)
		_tween.parallel().tween_property(_shaker, ^"position:y", 0.82, 0.09)
		if i % 2 == 0:
			_tween.tween_callback(sound.bind("ice_drop", Vector3(0, 0.8, 0), -12.0, 1.2 + i * 0.03))
	_tween.tween_property(_shaker, ^"rotation:z", 0.0, 0.1)
	_tween.tween_property(_shaker, ^"position:y", 0.7, 0.15)


func _pour(player: Player) -> void:
	sound("ice_drop", Vector3(-0.1, 0.75, 0), -10.0)
	var glass := Held.new(&"cocktail", "Cocktail", Vector3(0.09, 0.14, 0.09))
	_glass(glass, 1.0)
	glass.pose = Transform3D(Basis.IDENTITY, Vector3(0.2, -0.3, -0.45))
	glass.verb = "Drink"
	glass.on_use = func(by: Player) -> void:
		Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.2), -12.0)
		var drink := glass.find_child("Drink", true, false)
		if drink != null:
			drink.free()
		glass.verb = ""
		glass.title = "Empty glass"
		glass.on_use = Callable()
		Hands.of(by).describe()
	Hands.of(player).take(glass)


func _glass(parent: Node3D, full: float) -> Node3D:
	var root := pivot(Vector3.ZERO, parent)
	lathe([Vector2(0, 0.004), Vector2(0.032, 0.003), Vector2(0.032, 0), Vector2(0, 0)], Vector3.ZERO, "#d8ecf0 r0.05 a0.45", root)
	cylinder(0.003, 0.085, Vector3(0, 0.045, 0), "#d8ecf0 r0.05 a0.55", root)
	lathe([Vector2(0.004, 0.085), Vector2(0.03, 0.098), Vector2(0.046, 0.13), Vector2(0.047, 0.131)], Vector3.ZERO, "#d8ecf0 r0.05 a0.35", root)
	lathe([Vector2(0.0455, 0.129), Vector2(0.0475, 0.129), Vector2(0.0475, 0.132), Vector2(0.0455, 0.132)], Vector3.ZERO, "pent_brass", root)
	if full > 0.0:
		lathe([Vector2(0.004, 0.087), Vector2(0.029, 0.1), Vector2(0.041, 0.122), Vector2(0, 0.122)], Vector3.ZERO, "#c87a20 r0.1 g0.2", root).name = "Drink"
	return root
