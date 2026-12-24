extends PenthouseKitchenProp
## A 1931 refrigerator with its works on top. Cold things inside.

const DOOR := Vector3(0.84, 1.12, 0.06)

var is_open := false

var _hinge: Node3D
var _handle: Interactable
var _light: OmniLight3D
var _shelves: Node3D


func _ready() -> void:
	remember()
	_hinge = pivot(Vector3(-0.44, 0.24, 0.3))
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.slab(DOOR + Vector3(0.04, 0.04, 0), 0.025, "#efe6cf r0.18"), Vector3(0.44, DOOR.y / 2.0, 0.03)],
		[PenthouseLarder.slab(Vector3(0.66, 0.92, 0.02), 0.01, "#efe6cf r0.18"), Vector3(0.44, DOOR.y / 2.0, 0.062)],
		[PenthouseLarder.slab(Vector3(0.78, 1.06, 0.02), 0.006, "#d9d0b8 r0.4"), Vector3(0.44, DOOR.y / 2.0, -0.008)],
		[PenthouseLarder.slab(Vector3(0.05, 0.16, 0.03), 0.01, "pent_brass"), Vector3(0.83, 0.62, 0.07)],
		[PenthouseLarder.slab(Vector3(0.14, 0.03, 0.022), 0.01, "pent_brass"), Vector3(0.785, 0.62, 0.095)],
		[PenthouseLarder.slab(Vector3(0.03, 0.12, 0.03), 0.008, "pent_brass"), Vector3(0.0, 0.2, 0.06)], [PenthouseLarder.slab(Vector3(0.03, 0.12, 0.03), 0.008, "pent_brass"), Vector3(0.0, 0.92, 0.06)],
		[PenthouseLarder.slab(Vector3(0.2, 0.045, 0.008), 0.004, "pent_brass"), Vector3(0.44, 0.95, 0.073)]]), Vector3.ZERO, _hinge)
	words("BOREAL", 0.03, Vector3(0.44, 0.95, 0.0785), Color("1c3a32"), "deco", _hinge).pixel_size = 0.0005
	_handle = handle("Open the refrigerator", DOOR + Vector3(0, 0, 0.09), Vector3(0.44, DOOR.y / 2.0, 0.06), func(_player: Player) -> void:
		sound("penthouse_kitchen_latch", Vector3(0, 0.8, 0.3), -8.0)
		_set_open(not is_open), _hinge)
	_light = lamp(Vector3(0, 1.22, 0.2), Color("fff0d8"), 0.9, 1.6)
	_light.hide()
	box(Vector3(0.3, 0.02, 0.05), Vector3(0, 1.33, 0.18), "#fff2dc r0.4 g1.4")
	var hum := loop("loop_freezer", Vector3(0, 1.5, 0), -24.0, 7.0)
	hum.autoplay = true
	hum.play()
	mind_visits()


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_set_open(bool(state), true)


func _set_open(now: bool, instant := false) -> void:
	is_open = now
	_handle.prompt = "Close the refrigerator" if now else "Open the refrigerator"
	if now and _shelves == null:
		_stock()
	_light.visible = now
	if instant:
		_hinge.rotation.y = -1.9 if now else 0.0
	else:
		create_tween().tween_property(_hinge, "rotation:y", -1.9 if now else 0.0, 0.6).set_trans(Tween.TRANS_SINE)


func _stock() -> void:
	_shelves = pivot(Vector3.ZERO)
	var low := 0.262
	var middle := 0.622
	var high := 0.972
	for i: int in 3:
		PenthouseLarder.offer(self, PenthouseLarder.make("milk"), Vector3(-0.3 + i * 0.095, middle, 0.0 + 0.02 * (i % 2)), _shelves, i * 1.0)
	var stand := show_mesh(PenthouseLarder.gather([[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.012, 0.012), Vector2(0.012, 0.05), Vector2(0.14, 0.056), Vector2(0.14, 0.062), Vector2(0, 0.062)], PenthouseLarder.CHINA, 32), Vector3.ZERO]]), Vector3(0.17, middle, -0.02), _shelves)
	PenthouseLarder.model("strawberry_chocolate_cake", Vector3(0, 0.062, 0), stand)
	handle("Cut a slice of cake", Vector3(0.27, 0.16, 0.27), Vector3(0.17, middle + 0.09, -0.02), func(player: Player) -> void:
		sound("penthouse_kitchen_cut", Vector3(0.1, 0.7, 0), -12.0)
		Hands.of(player).take(PenthouseLarder.make("cake")), _shelves)
	for i: int in 2:
		PenthouseLarder.offer(self, PenthouseLarder.make("cheese"), Vector3(-0.22 + i * 0.1, high, 0.06 - i * 0.05), _shelves, 0.4 + i)
	PenthouseLarder.offer(self, PenthouseLarder.make("olives"), Vector3(0.04, high, 0.0), _shelves)
	for i: int in 4:
		PenthouseLarder.offer(self, PenthouseLarder.make("egg"), Vector3(0.18 + (i % 2) * 0.06, high, 0.06 - (i / 2) * 0.06), _shelves)
	for i: int in 2:
		PenthouseLarder.model("wine_bottles_01", Vector3(-0.28 + i * 0.1, low, -0.05), _shelves, "wine_bottles_01_champagne")
	PenthouseLarder.offer(self, PenthouseLarder.make("lemon"), Vector3(0.24, low, 0.08), _shelves, 0.5)
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.26, 0.1, 0.2), 0.012, PenthouseLarder.CHINA), Vector3(0, 0.05, 0)], [PenthouseLarder.slab(Vector3(0.27, 0.02, 0.21), 0.008, PenthouseLarder.CHINA), Vector3(0, 0.11, 0)],
		[PenthouseLarder.orb(Vector3(0.03, 0.026, 0.03), "pent_brass", 12), Vector3(0, 0.13, 0)], [Blocks.box_mesh(Vector3(0.1, 0.04, 0.001), "#efe6cc r0.9"), Vector3(0, 0.055, 0.101)]]), Vector3(0.04, low, 0.02), _shelves)
	var tag := words("Thursday. Leave it.", 0.02, Vector3(0.04, low + 0.055, 0.123), Color("25356b"), "hand", _shelves)
	tag.pixel_size = 0.00022
	handle("Lift the lid", Vector3(0.26, 0.15, 0.2), Vector3(0.04, low + 0.075, 0.03), func(_player: Player) -> void:
		sound("penthouse_kitchen_china", Vector3(0, 0.3, 0), -12.0, 0.7)
		Captions.say(self, "Two of something, under a wet cloth. You put the lid back."), _shelves)


## Restocked, once it has been shut and left.
func _left_alone() -> void:
	if _shelves != null and not is_open:
		_shelves.queue_free()
		_shelves = null
