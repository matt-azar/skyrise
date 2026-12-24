extends Prop
## Five little glass vials on the river altar, and a slab with the river's height cut in it.
## Flavius sent the citizens to weep into the Tiber "till the lowest stream / Do kiss the
## most exalted shores of all". Emptying a vial raises it. The labels are all in one hand.

const VIALS := 5
const NAMES: Array[String] = ["Carpenter", "Cobbler", "Weaver", "First Citizen", "Crowd (the rest)"]

var poured := 0

var _vials: Interactable
var _full: Array[MeshInstance3D] = []


func _ready() -> void:
	for i: int in VIALS:
		var at := Vector3(-0.34 + 0.17 * i, 0.0, 0.0)
		lathe([Vector2(0.0, 0.0), Vector2(0.022, 0.0), Vector2(0.026, 0.02), Vector2(0.024, 0.07), Vector2(0.009, 0.10), Vector2(0.008, 0.15), Vector2(0.015, 0.16)], at, "#9fc7c4 r0.05 a0.38")
		_full.append(lathe([Vector2(0.0, 0.004), Vector2(0.019, 0.004), Vector2(0.022, 0.02), Vector2(0.020, 0.066), Vector2(0.0, 0.066)], at, "#7fb6c9 r0.05 g0.25"))
		var tag := box(Vector3(0.075, 0.034, 0.002), at + Vector3(0, 0.018, 0.043), "#cdbd96 r0.95")
		tag.rotation.x = -0.35
		words(NAMES[i], 0.012, at + Vector3(0, 0.019, 0.0455), Color("2a2622"), "hand").rotation.x = -0.35
	_vials = handle("Pour a citizen's tears into the river", Vector3(0.9, 0.3, 0.3), Vector3(0, 0.12, 0), _pour)
	_vials.name = "Vials"
	remember()


func _pour(_player: Player) -> void:
	if poured >= VIALS: # They fill again, as eyes do.
		poured = 0
		_show()
		Captions.say(self, "The river goes down. The vials are full again. Nobody is seen to weep.")
		return
	poured += 1
	sound("rome_tiber_tear", Vector3(-0.34 + 0.17 * (poured - 1), 0.1, 0))
	_show()
	var river := RomeTiberRiver.of(self)
	if river != null:
		river.ring(global_position + Vector3(-0.9, 0, -0.5), 0.8)
	match poured:
		1: Captions.say(self, "%s's tears. The river is a finger higher." % NAMES[0], 3.0)
		VIALS:
			Captions.say(self, "It kisses the top mark. Five citizens, and one handwriting.", 4.5)
			var rome := Rome.of(self)
			if rome != null:
				rome.tell(&"tears", {"poured": poured})
		_: Captions.say(self, "%s." % NAMES[poured - 1], 2.0)


func _show(at_once := false) -> void:
	for i: int in VIALS:
		_full[i].visible = i >= poured
	_vials.prompt = ("Pour a citizen's tears into the river" if poured < VIALS else "Set the empty vials straight")
	var river := RomeTiberRiver.of(self)
	if river != null:
		river.fill(poured, at_once)


func capture() -> Dictionary:
	return {"poured": poured}


func restore(state: Dictionary) -> void:
	poured = clampi(int(state.get("poured", poured)), 0, VIALS)
	_show(true)
