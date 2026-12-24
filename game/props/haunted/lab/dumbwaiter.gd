class_name HauntedLabDumbwaiter
extends HauntedProp
## A dumbwaiter to the pantry. Ring once, wait, and see what Mrs. Tansy sends.
## Anything in your hands can go up.

const BOX := Vector3(0, 1.15, 0.0)
const HATCH := 0.72
const MEALS: Array[Array] = [
	["A boiled egg, wearing a small hat.", "egg"], ["Toast. One bite is missing, and it is very neat.", "toast"], ["A bowl of soup. It is still going round.", "soup"],
	["A note: EAT SOMETHING.", "note"], ["An apple, polished.", "apple"], ["Nothing. Then the smell of gingerbread.", "nothing"],
]

var _hatch: Node3D
var _tray: Node3D
var _bell: Node3D
var _use: Interactable
var _rope: AudioStreamPlayer3D
var _is_open := false
var _busy := false
var _next := -1
var _things: Array[Node3D] = []
var _took := true


func _ready() -> void:
	_hatch = pivot(BOX + Vector3(0, 0, 0.17))
	rounded(Vector3(0.62, HATCH - 0.02, 0.03), 0.008, Vector3.ZERO, "haunted_wood", _hatch)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.24, HATCH - 0.14, 0.012), 0.005, Vector3(side * 0.14, 0, 0.016), "haunted_wood", _hatch)
	tube([Vector3(-0.06, -0.29, 0.015), Vector3(-0.06, -0.29, 0.045), Vector3(0.06, -0.29, 0.045), Vector3(0.06, -0.29, 0.015)] as Array[Vector3], 0.007, "haunted_brass", _hatch)
	_tray = pivot(BOX + Vector3(0, -0.32, -0.02))
	box(Vector3(0.56, 0.016, 0.3), Vector3.ZERO, "haunted_boards", _tray)
	lathe([Vector2(0, 0.0), Vector2(0.08, 0.0), Vector2(0.13, 0.014), Vector2(0.13, 0.018), Vector2(0.08, 0.006), Vector2(0, 0.006)], Vector3(0, 0.009, 0.02), "hotel_china", _tray)
	_make_food()
	_use = handle("Open the hatch", Vector3(0.66, HATCH, 0.12), BOX + Vector3(0, 0, 0.2), func(_by: Player) -> void: _touch())
	_bell = pivot(BOX + Vector3(0.45, 0.32, 0.12))
	lathe([Vector2(0.034, 0), Vector2(0.026, 0.012), Vector2(0.02, 0.04), Vector2(0.008, 0.052), Vector2(0, 0.054)], Vector3(0, -0.05, 0), "haunted_brass", _bell)
	handle("Ring the kitchen", Vector3(0.16, 0.5, 0.16), BOX + Vector3(0.45, 0.12, 0.12), func(player: Player) -> void: ring(player))
	_rope = loop("loop_haunted_lab_rope", BOX, -12.0, 9.0)


func _make_food() -> void:
	for meal: Array in MEALS:
		_things.append(pivot(Vector3(0, 0.016, 0.02), _tray))
		_things[-1].visible = false
	lathe([Vector2(0.012, 0), Vector2(0.026, 0.004), Vector2(0.02, 0.026), Vector2(0.026, 0.04)], Vector3.ZERO, "hotel_china", _things[0])
	part(HauntedShapes.sphere(Vector3(0.042, 0.056, 0.042), Blocks.material("#f0dcc4 r0.5")), Vector3(0, 0.06, 0), _things[0])
	lathe([Vector2(0.034, 0), Vector2(0.034, 0.002), Vector2(0.019, 0.003), Vector2(0.02, 0.034), Vector2(0, 0.034)], Vector3(0, 0.08, 0), "#14100e r0.7", _things[0])
	rounded(Vector3(0.1, 0.014, 0.1), 0.006, Vector3(0, 0.012, 0), "#c88c48 r0.9", _things[1])
	rounded(Vector3(0.082, 0.004, 0.082), 0.0018, Vector3(0, 0.02, 0), "#f0cc80 r0.5", _things[1])
	lathe([Vector2(0.03, 0), Vector2(0.07, 0.03), Vector2(0.074, 0.05), Vector2(0.066, 0.048), Vector2(0, 0.036)], Vector3.ZERO, "hotel_china", _things[2])
	cylinder(0.066, 0.004, Vector3(0, 0.044, 0), "#a85a28 r0.15", _things[2])
	box(Vector3(0.1, 0.002, 0.07), Vector3(0, 0.004, 0), "#f0e8d0 r0.9", _things[3])
	words("EAT\nSOMETHING", 0.017, Vector3(0, 0.006, 0), Color("25356b"), "hand", _things[3]).rotation.x = -PI / 2.0
	lathe([Vector2(0, 0.008), Vector2(0.018, 0), Vector2(0.038, 0.022), Vector2(0.04, 0.046), Vector2(0.026, 0.066), Vector2(0, 0.058)], Vector3.ZERO, "#a02420 r0.12", _things[4])
	tube([Vector3(0, 0.058, 0), Vector3(0.004, 0.08, 0)] as Array[Vector3], 0.002, "#4a3420", _things[4])


func _touch() -> void:
	if _busy:
		Captions.say(self, "It is on its way.")
		return
	if _is_open and _next >= 0 and not _took:
		_took = true
		_things[_next].visible = false
		if String(MEALS[_next][1]) in ["egg", "toast", "soup", "apple"]:
			sound("bite" if MEALS[_next][1] != "soup" else "slurp", BOX, -8.0)
			Captions.say(self, "Very good. A little salty.")
		_name()
		return
	slide(not _is_open)


func slide(up: bool) -> void:
	_is_open = up
	sound("cupboard_open" if up else "cupboard_close", BOX, -12.0, 0.8)
	create_tween().tween_property(_hatch, ^"position:y", BOX.y + (HATCH * 0.86 if up else 0.0), 0.5).set_trans(Tween.TRANS_SINE)
	_name()


func _name() -> void:
	if _is_open and not _took:
		_use.prompt = "Take it"
	else:
		_use.prompt = "Close the hatch" if _is_open else "Open the hatch"


## Sends the box up, with whatever is in the player's hands, and brings it down.
func ring(player: Player) -> void:
	sound("order_bell", _bell.position, -12.0, 1.2)
	var shake := create_tween()
	for amount: float in [0.4, -0.3, 0.2, 0.0]:
		shake.tween_property(_bell, ^"rotation:z", amount, 0.09)
	if _busy:
		return
	_busy = true
	var sent := Hands.carried(self) if player != null else null
	var title := ""
	if sent != null and sent.id != HauntedLantern.ID:
		title = sent.title
		Hands.of(player).discard()
	if _is_open:
		slide(false)
	await get_tree().create_timer(0.6).timeout
	_rope.play()
	await get_tree().create_timer(3.0).timeout
	_rope.stop()
	sound("order_bell", BOX + Vector3(0, 2.0, 0), -24.0, 0.9)
	await get_tree().create_timer(1.2).timeout
	_rope.play()
	await get_tree().create_timer(2.4).timeout
	_rope.stop()
	sound("thud", BOX, -14.0)
	_busy = false
	_next = (_next + 1) % MEALS.size()
	for i: int in _things.size():
		_things[i].visible = i == _next
	_took = false
	slide(true)
	Captions.say(self, String(MEALS[_next][0]) if title.is_empty() else "%s went up. This came down. %s" % [title, MEALS[_next][0]])
	fact("haunted_lab_dumbwaiter")
