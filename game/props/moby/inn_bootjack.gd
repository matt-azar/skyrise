extends Prop
## "I sat down... and seemed to be puzzled": boots off here, and the house's slippers on.

var is_in_slippers := false

var _boots: Array[MeshInstance3D] = []
var _slippers: Array[MeshInstance3D] = []
var _handle: Interactable


func _ready() -> void:
	remember()
	for side: float in [-1.0, 1.0]:
		var boot := MobyInnParts.add(self, "boot", Vector3(0.30 + side * 0.09, 0, -0.02))
		boot.rotation.y = 0.15 * side
		_boots.append(boot)
		var slipper := MobyInnParts.add(self, "slipper", Vector3(-0.24 + side * 0.065, 0, 0.0))
		slipper.rotation.y = 0.12 * side
		_slippers.append(slipper)
	_handle = handle("", Vector3(0.75, 0.4, 0.5), Vector3(0, 0.2, 0), func(_player: Player) -> void:
		_change(not is_in_slippers)
		sound("moby_inn_scrape", Vector3.ZERO, -10.0, 1.3)
		Captions.say(self, "The landlord's slippers. They were somebody else's, and somebody else's before that." if is_in_slippers else "Boots on. They have dried stiff by the fire."))
	_change(false)


func capture() -> Variant:
	return is_in_slippers


func restore(state: Variant) -> void:
	_change(bool(state))


func _change(now: bool) -> void:
	is_in_slippers = now
	for boot: MeshInstance3D in _boots:
		boot.visible = now
	for slipper: MeshInstance3D in _slippers:
		slipper.visible = not now
	_handle.prompt = "Put your boots back on" if now else "Pull off your boots"
