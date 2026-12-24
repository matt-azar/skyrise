class_name CasinoShowRail
extends Prop
## The quick-change rail. A gown that isn't on a form or in the player's hands hangs here.
## The front is at +Z.

var _gowns: Array[MeshInstance3D] = []
var _uses: Array[Interactable] = []


## A gown over the player's arm.
static func held(which: int) -> Held:
	var made := Held.new(StringName("casino_gown:%d" % which), String(CasinoShowLook.GOWNS[which][0]), Vector3(0.35, 0.12, 0.6))
	var dress := MeshInstance3D.new()
	dress.mesh = CasinoShowLook.gown_mesh(which)
	dress.transform = Transform3D(Basis(Vector3.RIGHT, -PI / 2.0).scaled(Vector3(0.45, 0.3, 0.45)), Vector3(0, 0.05, 0.35))
	made.add_child(dress)
	made.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.5, 0.1)), Vector3(0.26, -0.36, -0.62))
	made.verb = "Hold it up"
	made.on_use = func(player: Player) -> void:
		Captions.say(player, "%s, against yourself. Somewhere, a drum rolls." % CasinoShowLook.GOWNS[which][0], 3.0)
		Sounds.play(player, "casino_show_glitter", Vector3.ZERO, -14.0)
	return made


func _ready() -> void:
	add_to_group(&"casino_show_wardrobe")
	for i: int in CasinoShowLook.DINAH:
		var x := -0.8 + i * 0.32
		var gown := part(CasinoShowLook.gown_mesh(i), Vector3(x, 0.26, 0))
		gown.rotation.y = PI / 2.0 - 0.35
		gown.scale = Vector3(1.0, 1.0, 0.55)
		_gowns.append(gown)
		tube([Vector3(x, 1.8, 0), Vector3(x, 1.72, 0), Vector3(x - 0.05, 1.68, 0.13)], 0.005, "chrome")
		tube([Vector3(x, 1.72, 0), Vector3(x + 0.05, 1.68, -0.13)], 0.005, "chrome")
		_uses.append(handle("", Vector3(0.28, 1.3, 0.5), Vector3(x, 1.1, 0), func(player: Player) -> void: _swap(player, i)))
	FloorManager.when_complete(func() -> void:
		refresh()
		var casino := Casino.of(self)
		if casino != null:
			casino.restored.connect(refresh))


func refresh() -> void:
	var item := Hands.carried(self)
	var mine := int(String(item.id).get_slice(":", 1)) if item != null and String(item.id).begins_with("casino_gown:") else -1
	for i: int in _gowns.size():
		_gowns[i].visible = not CasinoShowLook.is_out(self, "gowns", i) and i != mine
		_uses[i].prompt = "Hang it up" if mine >= 0 else "Take %s" % CasinoShowLook.GOWNS[i][0] if _gowns[i].visible else "An empty hanger"


func _swap(player: Player, which: int) -> void:
	var hands := Hands.of(player)
	if hands.item != null and String(hands.item.id).begins_with("casino_gown:"):
		hands.discard()
		sound("hotel_coat_rail", Vector3(0, 1.7, 0), -8.0)
	elif _gowns[which].visible:
		hands.take(held(which))
		sound("hotel_coat", Vector3(0, 1.4, 0), -8.0)
	else:
		Captions.say(self, "She's already dressed.", 2.5)
	get_tree().call_group(&"casino_show_wardrobe", &"refresh")
