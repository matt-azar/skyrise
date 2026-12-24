extends CasinoVowsProp
## A small writing desk with one drawer. There is a chip in it, for luck.

var is_open := false
var taken := false

var _drawer: Node3D
var _pull: Interactable
var _chip: HotelChipStack
var _take: Interactable


func _ready() -> void:
	remember()
	_drawer = pivot(Vector3(0, 0.67, 0.18))
	rounded(Vector3(0.44, 0.085, 0.018), 0.004, Vector3(0, 0, 0.009), "#ecdcb6 r0.4", _drawer)
	rounded(Vector3(0.12, 0.014, 0.018), 0.005, Vector3(0, 0, 0.026), BRASS, _drawer)
	box(Vector3(0.42, 0.006, 0.3), Vector3(0, -0.034, -0.15), "#6a4a32 r0.8", _drawer)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.008, 0.06, 0.3), Vector3(side * 0.21, -0.01, -0.15), "#5a3d28 r0.7", _drawer)
	for i: int in 4: # Letter paper, squared off by somebody careful.
		box(Vector3(0.15, 0.002, 0.2), Vector3(-0.1, -0.03 + i * 0.002, -0.14), "#f4ecd6 r0.95", _drawer)
	box(Vector3(0.15, 0.0005, 0.004), Vector3(-0.1, -0.0225, -0.2), "#c8452f r0.8", _drawer)
	_chip = HotelChipStack.new()
	_chip.position = Vector3(0.1, -0.03, -0.1)
	_drawer.add_child(_chip)
	_chip.show_amount(5)
	_pull = handle("", Vector3(0.46, 0.1, 0.06), Vector3(0, 0, 0.02), func(_player: Player) -> void: open(not is_open), _drawer)
	_take = handle("Take the chip", Vector3(0.1, 0.08, 0.1), Vector3(0.1, 0.0, -0.1), func(_player: Player) -> void:
		taken = true
		Casino.pay(self, 5)
		sound("hotel_chips", _drawer.position, -10.0)
		Captions.say(self, "Five dollars, for luck. The drawer has been doing this for years.  +5", 4.0)
		_show(), _drawer)
	_show()


func capture() -> Variant:
	return [is_open, taken]


func restore(state: Variant) -> void:
	is_open = bool(state[0])
	taken = bool(state[1])
	_show()


func open(now: bool) -> void:
	is_open = now
	sound("hotel_drawer", _drawer.position, -10.0)
	_show(false)


func _show(instant := true) -> void:
	_pull.prompt = "Close the drawer" if is_open else "Open the drawer"
	_chip.visible = not taken
	_take.enabled = is_open and not taken
	_take.collision_layer = Interactable.LAYER if is_open and not taken else 0
	var goal := 0.42 if is_open else 0.18
	if instant:
		_drawer.position.z = goal
	else:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawer, "position:z", goal, 0.4)
