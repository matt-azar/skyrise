class_name LullOfficeCouch
extends Prop
## The couch Gus sleeps on. There is a pillow, and a card under it from Dolly.

var lifted := false

var _pillow: Node3D
var _use: Interactable
var _card: Document


func _ready() -> void:
	remember()
	_card = LullOffice.page(self, "jazz_office/pillow", Vector3(-0.68, 0.436, 0.14), 0.2)
	_pillow = pivot(Vector3.ZERO)
	part(Shapes.sphere(Vector3(0.28, 0.13, 0.48), Blocks.material("#e4dcc8 r0.95"), 22), Vector3(-0.7, 0.5, 0.08), _pillow).rotation.z = 0.35
	for z: float in [-0.12, 0.0, 0.12]:
		part(Shapes.sphere(Vector3(0.27, 0.127, 0.02), Blocks.material("#8f9bb0 r0.95"), 18), Vector3(-0.7, 0.5015, 0.08 + z), _pillow).rotation.z = 0.35
	_use = handle("", Vector3(0.3, 0.2, 0.46), Vector3(-0.7, 0.53, 0.08), func(_by: Player) -> void:
		lifted = not lifted
		sound("jazz_office_springs", Vector3(-0.6, 0.4, 0), -12.0, 1.2)
		_show(false))
	for seat: Node in find_children("*", "Seat", true, false):
		(seat as Seat).used.connect(func(_by: Player) -> void: sound("jazz_office_springs", (seat as Seat).position, -6.0, randf_range(0.92, 1.08)))
	_show(true)


func _show(instant: bool) -> void:
	_use.prompt = "Put the pillow back" if lifted else "Lift the pillow"
	_use.position.y = 0.73 if lifted else 0.53
	LullOffice.allow(_card, lifted)
	var to := Transform3D(Basis(Vector3.BACK, 0.75), Vector3(-0.09, 0.66, 0)) if lifted else Transform3D.IDENTITY
	if instant:
		_pillow.transform = to
	else:
		create_tween().tween_property(_pillow, ^"transform", to, 0.4).set_trans(Tween.TRANS_SINE)


func capture() -> Variant:
	return lifted


func restore(state: Variant) -> void:
	lifted = bool(state)
	_show(true)
