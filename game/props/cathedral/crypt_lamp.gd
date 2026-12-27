class_name CathedralCryptSanctuaryLamp
extends Prop
## The sanctuary lamp before Saint Peter's altar. It wants oil and then a flame, and that is one of the
## verger's duties. Its brass and its red glass are the prop's own boxes.

const OIL := "cathedral_crypt_oil"
const TAPER := "cathedral_crypt_taper"
const WICK := Vector3(0, 0.235, 0)

var filled := false
var lit := false

var _oil: MeshInstance3D
var _flame: MultiMeshInstance3D
var _halo: MeshInstance3D
var _light: OmniLight3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_oil = cylinder(0.066, 0.05, Vector3(0, 0.165, 0), "#c98a1e r0.05 g0.2")
	cylinder(0.0035, 0.075, Vector3(0, 0.198, 0), "#d8ceb4 r1")
	var wick: Array[Vector3] = [WICK]
	_flame = CathedralCryptFlames.add(self, wick, 1.5)
	_halo = CathedralCryptFlames.halo(self, WICK + Vector3(0, 0.03, 0), 0.5)
	_light = lamp(WICK + Vector3(0, 0.04, 0), Color("ff7a4a"), 0.7, 4.0)
	_handle = handle("See to the lamp", Vector3(0.34, 0.5, 0.34), Vector3(0, 0.2, 0), func(_player: Player) -> void: _tend())
	_show()


func _tend() -> void:
	if lit:
		Captions.say(self, "The lamp is burning.")
	elif not filled:
		if not Hands.has(self, OIL):
			Captions.say(self, "The lamp is empty. The oil is on the table beside the altar.")
			return
		filled = true
		sound("cathedral_crypt_oil", Vector3(0, 0.2, 0), -6.0)
		Captions.say(self, "The lamp is full. It needs a flame.")
		_show()
	elif not Hands.has(self, TAPER):
		Captions.say(self, "The lamp is full. The taper is on the table beside the altar.")
	else:
		lit = true
		sound("cathedral_crypt_light", WICK, -6.0)
		_show()
		Cathedral.keep(self, "lamp")
		var here := Cathedral.of(self)
		if here != null:
			here.tell(&"lamp")


func _show() -> void:
	_oil.visible = filled
	_flame.visible = lit
	_halo.visible = lit
	_light.visible = lit
	_handle.prompt = "Look at the lamp" if lit else ("Light the lamp" if filled else "Fill the lamp")


func capture() -> Variant:
	return [filled, lit]


func restore(state: Variant) -> void:
	filled = bool((state as Array)[0])
	lit = bool((state as Array)[1])
	_show()
