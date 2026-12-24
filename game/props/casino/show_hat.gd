class_name CasinoShowHat
extends Prop
## A headdress on its stand in the dressing room, to try on. The mirrors show it.

const FEEL: Array[String] = [
	"It takes a certain walk.", "It looks back at everyone.", "Mind the doorway.",
	"It leans the way the comet does.", "Heavy. Worth it."]

@export var which := 0

var _hat: MeshInstance3D
var _use: Interactable


func _ready() -> void:
	add_to_group(&"casino_show_wardrobe")
	_hat = part(CasinoShowLook.hat_mesh(which), Vector3(0, 0.36, 0))
	_hat.visibility_range_end = 0.0
	_use = handle("", Vector3(0.4, 0.75, 0.3), Vector3(0, 0.4, 0), _swap)
	FloorManager.when_complete(func() -> void:
		refresh()
		var casino := Casino.of(self)
		if casino != null:
			casino.restored.connect(refresh))


func refresh() -> void:
	var mine := CasinoShowLook.worn(self)
	_hat.visible = mine != which and not CasinoShowLook.is_out(self, "hats", which)
	_use.prompt = "Put it back" if mine == which else "Try on %s" % CasinoShowLook.HATS[which][0] if _hat.visible else "An empty stand"


func _swap(_player: Player) -> void:
	if CasinoShowLook.worn(self) == which:
		CasinoShowLook.wear(self, -1)
	elif _hat.visible:
		CasinoShowLook.wear(self, which)
		Captions.say(self, FEEL[which], 3.0)
	else:
		Captions.say(self, "%s is out on a form." % CasinoShowLook.HATS[which][0], 2.5)
