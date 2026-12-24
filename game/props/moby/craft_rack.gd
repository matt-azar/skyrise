class_name MobyCraftRack
extends Prop
## The rack of irons by the forge. The middle place is for one the player makes, and it
## is there again whenever they come back.

var hung := false

var _harpoon: MeshInstance3D
var _place: Interactable


func _ready() -> void:
	words("NEW", 0.05, Vector3(0, 1.2, 0.074), Color("2e2419"), "serif_bold")
	_harpoon = part(MobyCraftForge.harpoon_mesh(), Vector3(0, 0.16, 0.09))
	_place = handle("The empty place", Vector3(0.5, 1.9, 0.2), Vector3(0, 1.2, 0.12), _use)
	for i: int in 2:
		handle("Read the marks", Vector3(1.0, 1.6, 0.2), Vector3(-0.85 + 1.7 * i, 1.3, 0.12), func(_player: Player) -> void:
			sound("moby_craft_tongs", Vector3(0, 1.4, 0.1), -12.0, 0.8)
			Captions.say(self, "Queequeg's, Tashtego's and Daggoo's. Each knows his own by the wear of his hands." if i == 0 else "Spares, and a lance. All sharp, all oiled, all waiting."))
	var ship := Pequod.of(self)
	if ship != null:
		ship.restored.connect(func() -> void:
			hung = bool(ship.memory.get("craft_harpoon", false)) and not Hands.has(self, "craft_harpoon")
			_show())
	MobyCraft.only_near(self, 6.0)
	_show()


func _process(_delta: float) -> void:
	_place.prompt = "Take your harpoon" if hung else ("Hang up your harpoon" if Hands.has(self, "craft_harpoon") else "The empty place")


func _use(player: Player) -> void:
	if hung:
		hung = false
		Hands.of(player).take(MobyCraftForge.harpoon())
		sound("moby_craft_heft", Vector3(0, 1.2, 0.1), -6.0)
	elif Hands.has(self, "craft_harpoon"):
		Hands.of(player).discard()
		hung = true
		sound("moby_craft_rack", Vector3(0, 1.2, 0.1), -4.0)
		Captions.say(self, "It hangs with the others, and looks no different. That is a compliment.", 4.0)
	else:
		Captions.say(self, "Room for one more. The forge is lit.")
	_show()


func _show() -> void:
	_harpoon.visible = hung
