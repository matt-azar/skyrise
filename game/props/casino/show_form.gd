class_name CasinoShowForm
extends Prop
## A dress form in the dressing room. What it wears goes on stage at midnight. It takes a gown
## from the player's hands, or the headdress off their head.

@export var form := 0
@export var dinah := false ## Dinah Vale's own, which isn't lent out.

var _dress: MeshInstance3D
var _hat: MeshInstance3D
var _gown_use: Interactable
var _hat_use: Interactable


func _ready() -> void:
	add_to_group(&"casino_show_wardrobe")
	_dress = part(null, Vector3.ZERO)
	_hat = part(null, Vector3(0, 1.66, 0))
	_dress.visibility_range_end = 0.0
	_hat.visibility_range_end = 0.0
	if dinah:
		_dress.mesh = CasinoShowLook.gown_mesh(CasinoShowLook.DINAH)
		handle("Look at the gown", Vector3(0.45, 1.0, 0.4), Vector3(0, 0.95, 0), func(_player: Player) -> void:
			sound("casino_show_glitter", Vector3(0, 1.2, 0), -14.0)
			Captions.say(self, "“Perihelion.” Eleven thousand sequins, sewn by hand. It hums if you stand close.", 4.5))
		return
	_gown_use = handle("", Vector3(0.45, 0.95, 0.4), Vector3(0, 0.95, 0), _on_gown)
	_hat_use = handle("", Vector3(0.5, 0.5, 0.4), Vector3(0, 1.75, 0), _on_hat)
	FloorManager.when_complete(func() -> void:
		refresh()
		var casino := Casino.of(self)
		if casino != null:
			casino.restored.connect(refresh))


func refresh() -> void:
	if dinah:
		return
	var gown := CasinoShowLook.on_form(self, "gowns", form)
	var hat := CasinoShowLook.on_form(self, "hats", form)
	_dress.mesh = CasinoShowLook.gown_mesh(gown) if gown >= 0 else null
	_hat.mesh = CasinoShowLook.hat_mesh(hat) if hat >= 0 else null
	var held := Hands.carried(self)
	var holding := held != null and String(held.id).begins_with("casino_gown:")
	_gown_use.prompt = "Put it on the form" if holding else "Take off %s" % CasinoShowLook.GOWNS[gown][0] if gown >= 0 else "Bare form"
	_hat_use.prompt = "Put the headdress on the form" if CasinoShowLook.worn(self) >= 0 else "Try on %s" % CasinoShowLook.HATS[hat][0] if hat >= 0 else "No headdress"


func _on_gown(player: Player) -> void:
	var hands := Hands.of(player)
	var old := CasinoShowLook.on_form(self, "gowns", form)
	if hands.item != null and String(hands.item.id).begins_with("casino_gown:"):
		var gown := int(String(hands.item.id).get_slice(":", 1))
		hands.discard()
		CasinoShowLook.dress(self, "gowns", form, gown)
		sound("casino_show_glitter", Vector3(0, 1.2, 0), -10.0)
		Captions.say(self, "%s. She goes on at midnight." % CasinoShowLook.GOWNS[gown][0], 3.5)
	elif old >= 0:
		CasinoShowLook.dress(self, "gowns", form, -1)
		hands.take(CasinoShowRail.held(old))
		sound("hotel_coat", Vector3(0, 1.2, 0), -10.0)
		refresh()
	else:
		Captions.say(self, "Bare. On stage tonight there will only be gloves and shoes.", 3.5)


func _on_hat(_player: Player) -> void:
	var mine := CasinoShowLook.worn(self)
	var old := CasinoShowLook.on_form(self, "hats", form)
	if mine >= 0:
		CasinoShowLook.wear(self, -1)
		CasinoShowLook.dress(self, "hats", form, mine)
		Captions.say(self, "%s. It comes down in the second chorus." % CasinoShowLook.HATS[mine][0], 3.5)
	elif old >= 0:
		CasinoShowLook.dress(self, "hats", form, -1)
		CasinoShowLook.wear(self, old)
		Captions.say(self, CasinoShowHat.FEEL[old], 3.5)
