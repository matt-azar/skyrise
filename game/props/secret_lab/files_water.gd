extends Prop
## A pitcher of water and six glasses, on a tray, as for any briefing.

var _left := 6
var _glasses: Array[MeshInstance3D] = []
var _water: MeshInstance3D
var _pour: Interactable


func _ready() -> void:
	remember()
	var art := BowlingAssembly.new()
	art.rounded(Vector3(0.5, 0.012, 0.3), 0.005, Vector3(0, 0.756, 0), "#a9adae r0.3 m0.85")
	art.lathe([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.068, 0.08), Vector2(0.05, 0.18), Vector2(0.056, 0.21)], Vector3(-0.15, 0.763, 0.0), "#c3cfd0 r0.1 a0.35", Vector3.ZERO, 24)
	art.tube([Vector3(-0.205, 0.95, 0.0), Vector3(-0.25, 0.93, 0.0), Vector3(-0.25, 0.85, 0.0), Vector3(-0.214, 0.82, 0.0)], 0.007, "#c3cfd0 r0.1 a0.5")
	part(art.build(), Vector3.ZERO)
	_water = part(Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.062, 0.075), Vector2(0.05, 0.14), Vector2(0.0, 0.14)]), Blocks.material("#a9c4c8 r0.05")), Vector3(-0.15, 0.767, 0))
	for i: int in 6:
		_glasses.append(part(_glass().build(), Vector3(-0.02 + (i % 3) * 0.085, 0.763, -0.05 + i / 3 * 0.09)))
	_pour = handle("Pour some water", Vector3(0.48, 0.24, 0.28), Vector3(0, 0.88, 0), func(player: Player) -> void:
		if _left == 0:
			_left = 6
			sound("deep_cork", Vector3(0, 0.8, 0), -20.0)
			Captions.say(self, "Six clean glasses. You did not see who.")
			_show()
			return
		_left -= 1
		sound("office80_pour", Vector3(-0.1, 0.85, 0), -9.0)
		_show()
		var art_ := _glass()
		art_.cylinder(0.024, 0.06, Vector3(0, 0.035, 0), "#a9c4c8 r0.05")
		var glass := LabFilesKit.held(&"lab_files_water", "Glass of water", art_, Vector3(0.07, 0.1, 0.07), "Drink")
		glass.on_use = func(by: Player) -> void:
			Sounds.play(by, "freight_sip", Vector3.ZERO, -14.0)
			Captions.say(by, "Room temperature. It has been fifteen years, or an hour.")
			Hands.of(by).discard()
		Hands.of(player).take(glass))
	_show()


func capture() -> Variant:
	return _left


func restore(state: Variant) -> void:
	_left = int(state)
	_show()


func _glass() -> BowlingAssembly:
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0.0, 0.0), Vector2(0.024, 0.0), Vector2(0.03, 0.095)], Vector3.ZERO, "#c3cfd0 r0.1 a0.35", Vector3.ZERO, 16)
	return art


func _show() -> void:
	for i: int in 6:
		_glasses[i].visible = i < _left
	_water.scale.y = 0.4 + 0.1 * _left
	_pour.prompt = "Pour some water" if _left > 0 else "Look for a glass"
