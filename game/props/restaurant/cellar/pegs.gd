class_name RestCellarPegs
extends Prop
## The staff's coats by the door, on three of four hooks.

const COATS: Array[Dictionary] = [
	{"id": "staff_odile", "cut": "coat", "cloth": "#ece7da r0.95", "lining": "#d8d0bc r0.95", "line": "Odile's spare jacket. It has been ironed until it can stand."},
	{"id": "staff_rose", "cut": "shawl", "cloth": "#4b2440 r1", "lining": "#c79a4a r0.9", "line": "Rose's shawl. She keeps everybody's coat but her own."},
	{"id": "staff_gaspard", "cut": "sailor", "cloth": "#26324a r0.95", "lining": "#3a465e r0.95", "line": "Gaspard's old jacket. There is sand in the cuffs."},
]
const HOOKS: Array[float] = [0.48, 0.16, -0.16, -0.48]


func _ready() -> void:
	for i: int in COATS.size():
		var coat := part(RestFoyerCoats.mesh(COATS[i]), Vector3(HOOKS[i], -0.02, 0.17))
		coat.rotation.y = 0.75 - 0.12 * i # Edge on, or they wouldn't fit.
		handle("Look at the coat", Vector3(0.28, 0.9, 0.3), Vector3(HOOKS[i], -0.6, 0.18), func(_player: Player) -> void:
			sound("hotel_coat", Vector3(HOOKS[i], -0.4, 0.2), -10.0)
			Captions.say(self, COATS[i].line))
		await FloorManager.breathe(self)
	handle("Look at the empty hook", Vector3(0.24, 0.3, 0.2), Vector3(HOOKS[3], -0.05, 0.1), func(_player: Player) -> void:
		Captions.say(self, "Kept free. It is warm, as if a coat had just been taken."))
	Blocks.light_from_probes(self)
