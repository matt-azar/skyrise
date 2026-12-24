extends Prop
## A stagehand's supper, left between two cues: bread, cheese and small beer.

var bites := 0
var drunk := 0

var _loaf: Array[MeshInstance3D] = []
var _beer: MeshInstance3D
var _food: Interactable
var _cup: Interactable


func _ready() -> void:
	for i: int in 4: # A loaf, already cut.
		_loaf.append(rounded(Vector3(0.05, 0.085, 0.12), 0.024, Vector3(-0.2 + i * 0.052, 0.785, 0.04), "#a5713a r0.9"))
	for i: int in 2:
		_loaf.append(part(Shapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.1, 0), Vector2(0.1, 0.055), Vector2(0, 0.03)]), 0.05, Blocks.material("#e0b04e r0.6")), Vector3(0.06 + 0.02 * i, 0.745, 0.03 + 0.075 * i)))
	_beer = cylinder(0.036, 0.004, Vector3(0.33, 0.84, -0.06), "#8a5a1c r0.15")
	_food = handle("", Vector3(0.42, 0.16, 0.22), Vector3(-0.07, 0.8, 0.05), func(_player: Player) -> void:
		if bites >= _loaf.size():
			return
		bites += 1
		sound("bite", Vector3(0, 0.8, 0), -6.0)
		if bites == _loaf.size():
			Captions.say(self, "That was somebody’s.", 2.5)
		_show())
	_cup = handle("", Vector3(0.13, 0.2, 0.13), Vector3(0.33, 0.82, -0.06), func(_player: Player) -> void:
		drunk += 1
		sound("hotel_bar_sip" if ResourceLoader.exists("res://art/sounds/hotel_bar_sip.ogg") else "bowling_bar_sip", Vector3(0.3, 0.8, 0), -6.0)
		_show())
	remember()
	_show()


func _show() -> void:
	for i: int in _loaf.size():
		_loaf[i].visible = i >= bites
	_food.prompt = "Eat the stagehand’s supper" if bites == 0 else "Eat some more"
	_food.enabled = bites < _loaf.size()
	_beer.visible = drunk < 3
	_beer.position.y = 0.84 - 0.03 * drunk
	_cup.prompt = "Drink the small beer" if drunk < 3 else "Small beer, once"
	_cup.enabled = drunk < 3


func capture() -> Dictionary:
	return {"bites": bites, "drunk": drunk}


func restore(state: Dictionary) -> void:
	bites = int(state.get("bites", bites))
	drunk = int(state.get("drunk", drunk))
	_show()
