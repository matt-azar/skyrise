extends Prop
## The warden's wardrobe: seven gray coats, all alike. Six were sent out to be
## cleaned.

const COATS := 7

var is_open := false

var _doors: Array[Node3D] = []
var _coats: Array[Node3D] = []
var _knobs: Array[Interactable] = []
var _touch: Array[Interactable] = []
var _ticket: Document


func _ready() -> void:
	remember()
	for i: int in COATS:
		var coat := pivot(Vector3(-0.54 + i * 0.18, 1.7, 0))
		_coats.append(coat)
		tube([Vector3(0, 0.0, 0), Vector3(0, 0.03, 0)], 0.003, "hotel_brass", coat)
		tube([Vector3(0, -0.06, -0.19), Vector3(0, 0.0, 0), Vector3(0, -0.06, 0.19)], 0.008, "pent_walnut", coat)
		rounded(Vector3(0.1, 1.06, 0.4), 0.045, Vector3(0, -0.58, 0), "#5e635c r0.95", coat)
		rounded(Vector3(0.09, 0.62, 0.1), 0.04, Vector3(0, -0.4, 0.22), "#565b54 r0.95", coat)
		for k: int in 3:
			ball(0.011, Vector3(0.05, -0.3 - k * 0.16, 0.06), "hotel_brass", coat)
		var touch := handle("Straighten the coat" if i < COATS - 1 else "Touch the last coat", Vector3(0.15, 1.1, 0.46), Vector3(0, -0.55, 0.02), func(_player: Player) -> void: _straighten(i), coat)
		_touch.append(touch)
	_ticket = Document.new()
	_ticket.name = "Ticket"
	_ticket.text = "security_warden/laundry"
	_ticket.lying = false
	_ticket.position = Vector3(-0.54, 1.35, 0.285)
	add_child(_ticket)
	for side: float in [-1.0, 1.0]:
		var door := pivot(Vector3(side * 0.74, 0, 0.29))
		_doors.append(door)
		rounded(Vector3(0.735, 1.96, 0.025), 0.006, Vector3(-side * 0.37, 1.11, 0.013), "pent_walnut", door)
		for y: float in [0.62, 1.55]:
			rounded(Vector3(0.53, 0.72, 0.012), 0.005, Vector3(-side * 0.37, y, 0.028), "pent_walnut", door)
		cylinder(0.012, 0.13, Vector3(-side * 0.69, 1.1, 0.045), "hotel_brass", door)
		_knobs.append(handle("", Vector3(0.7, 1.9, 0.09), Vector3(-side * 0.37, 1.1, 0.02), func(_player: Player) -> void: _swing(not is_open), door))
	_swing(false, true)


func _straighten(i: int) -> void:
	sound("hotel_coat", Vector3(0, 1.4, 0), -12.0)
	Captions.say(self, "Gray wool. All seven are the same size." if i < COATS - 1 else "This one is warm.")
	var sway := create_tween().set_trans(Tween.TRANS_SINE)
	sway.tween_property(_coats[i], "rotation:x", 0.12, 0.2)
	sway.tween_property(_coats[i], "rotation:x", -0.07, 0.35)
	sway.tween_property(_coats[i], "rotation:x", 0.0, 0.3)


func _swing(now: bool, instant := false) -> void:
	is_open = now
	for i: int in 2:
		_knobs[i].prompt = "Close the wardrobe" if now else "Open the wardrobe"
		var to := (1.0 if i == 1 else -1.0) * (1.75 if now else 0.0)
		if instant:
			_doors[i].rotation.y = to
		else:
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(_doors[i], "rotation:y", to, 0.7)
	for one: Interactable in _touch + ([_ticket] as Array[Interactable]):
		one.enabled = now
		one.collision_layer = Interactable.LAYER if now else 0
	if not instant:
		sound("security_warden_creak" if now else "cupboard_close", Vector3(0, 1.2, 0.3), -14.0)


func capture() -> bool:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), true)
