extends Prop
## Coffee somebody left. It is still warm, whenever that was.

const SIPS: Array[String] = ["Still warm.", "Black, two sugars. You didn't expect to know that.", "Empty. The ring underneath is older than the mug."]

var sips := 0

var _coffee: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	_coffee = cylinder(0.034, 0.002, Vector3(0, 0.078, 0), "#241208 r0.15")
	_handle = handle("Drink the coffee", Vector3(0.13, 0.12, 0.13), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		if sips < SIPS.size():
			sound("slurp", Vector3(0, 0.08, 0), -12.0, 0.9)
			Captions.say(self, SIPS[sips])
		sips += 1
		_coffee.position.y = 0.078 - 0.022 * sips
		_coffee.visible = sips < SIPS.size()
		if sips >= SIPS.size():
			_handle.enabled = false)
