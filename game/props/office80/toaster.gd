extends Prop
## Two slots, a lever, a dial, and a bag of bread that never gets smaller.

const SLOTS: Array[Vector3] = [Vector3(0.05, 0.11, -0.028), Vector3(0.05, 0.11, 0.028)]
const UP := 0.055
const LEVER := Vector3(0.222, 0.135, 0.0)
const BAG := Vector3(-0.21, 0, 0.0)
const DIAL := Vector3(0.05, 0.045, 0.087)

var dial := 2

var _in: Array = [-1, -1] # The shade of each slice, or -1.
var _slices: Array[MeshInstance3D] = []
var _lever: Node3D
var _knob: Node3D
var _glow: OmniLight3D
var _coils: MeshInstance3D
var _buzz: AudioStreamPlayer3D
var _smoke: MeshInstance3D
var _left := 0.0
var _down := false
var _slot_handle: Interactable
var _lever_handle: Interactable
var _dial_handle: Interactable


func _ready() -> void:
	remember()
	for i: int in 2:
		_slices.append(part(Office80Food.slice_mesh(0), SLOTS[i]))
	_lever = pivot(LEVER)
	part(Blocks.rounded_mesh(Vector3(0.03, 0.016, 0.034), 0.006, "#1c1a18 r0.4"), Vector3(0.008, 0, 0), _lever)
	_knob = pivot(DIAL)
	part(Office80Breaks.join([[Shapes.lathe(PackedVector2Array([Vector2(0.017, 0), Vector2(0.015, 0.014), Vector2(0, 0.015)]), Blocks.material("#1c1a18 r0.4")), Office80Breaks.at(0, 0, 0, Vector3(PI / 2.0, 0, 0))],
		[Blocks.box_mesh(Vector3(0.002, 0.013, 0.002), "#f0e8d0 r0.5"), Office80Breaks.at(0, 0.007, 0.0152)]]), Vector3.ZERO, _knob)
	for i: int in 5:
		var a := _turn_of(i + 1)
		words(str(i + 1), 0.011, DIAL + Vector3(-sin(a) * 0.026, cos(a) * 0.026, 0.0012), Color("1c1a18"), "sign").visibility_range_end = 4.0
	_glow = lamp(Vector3(0.05, 0.15, 0), Color("ff6a20"), 0.0, 0.7)
	_glow.hide()
	var wires: Array = []
	for z: float in [-0.047, -0.009, 0.009, 0.047]:
		for i: int in 5:
			wires.append([Blocks.box_mesh(Vector3(0.12, 0.002, 0.001), "#ff5a18 g3"), Office80Breaks.at(0.05, 0.07 + i * 0.02, z)])
	_coils = part(Office80Breaks.join(wires), Vector3.ZERO)
	_coils.hide()
	_buzz = loop("loop_office80_toaster", Vector3(0.05, 0.1, 0), -18.0, 8.0)
	_smoke = Office80Breaks.steam(self, Vector3(0.05, 0.19, 0), Vector2(0.2, 0.45))
	_smoke.hide()
	_slot_handle = handle("", Vector3(0.25, 0.16, 0.16), Vector3(0.05, 0.15, 0), _use_slots)
	_lever_handle = handle("Push down the lever", Vector3(0.08, 0.16, 0.12), Vector3(0.24, 0.1, 0), func(_player: Player) -> void: _press())
	_dial_handle = handle("", Vector3(0.08, 0.075, 0.04), DIAL + Vector3(0, 0, 0.02), func(_player: Player) -> void:
		dial = dial % 5 + 1
		sound("office80_ratchet_tick", DIAL, -12.0, 0.8)
		_show())
	handle("Take a slice of bread", Vector3(0.17, 0.17, 0.2), BAG + Vector3(0, 0.08, 0), func(player: Player) -> void:
		sound("office80_wrapper", BAG, -14.0, 0.85)
		Hands.of(player).take(Office80Food.bread()))
	_show()


func capture() -> Variant:
	return {"dial": dial, "in": _in}


func restore(state: Variant) -> void:
	dial = int(state.dial)
	_in = [int(state["in"][0]), int(state["in"][1])]
	_show()


static func _turn_of(setting: int) -> float:
	return deg_to_rad(80.0 - (setting - 1) * 40.0)


func _show() -> void:
	_knob.rotation.z = _turn_of(dial)
	_dial_handle.prompt = "Darkness: %d" % dial
	for i: int in 2:
		_slices[i].visible = _in[i] >= 0
		if _in[i] >= 0:
			_slices[i].mesh = Office80Food.slice_mesh(_in[i])
		_slices[i].position = SLOTS[i] + Vector3(0, 0.0 if _down else UP, 0)


func _process(delta: float) -> void:
	var held := Hands.carried(self)
	var can_add := held != null and held.id == &"office80_bread" and not held.data.has("bitten") and -1 in _in
	if _down:
		_slot_handle.prompt = "Wait for it"
	elif can_add:
		_slot_handle.prompt = "Put in the " + held.title.to_lower()
	elif _in[0] >= 0 or _in[1] >= 0:
		_slot_handle.prompt = "Take the toast" if maxi(_in[0], _in[1]) > 0 else "Take the bread"
	else:
		_slot_handle.prompt = "Look in the slots"
	if not _down:
		return
	_left -= delta
	_glow.light_energy = lerpf(_glow.light_energy, 0.55 + 0.04 * sin(_left * 9.0), delta * 1.5)
	if _smoke.visible or (dial == 5 and _left < 5.0 and maxi(_in[0], _in[1]) >= 0):
		Office80Breaks.steam_level(_smoke, clampf(5.0 - _left, 0.0, 3.0))
	if _left <= 0.0:
		_pop()


func _use_slots(player: Player) -> void:
	if _down:
		Captions.say(self, "It takes as long as it takes.")
		return
	var held := Hands.of(player).item
	if held != null and held.id == &"office80_bread" and not held.data.has("bitten") and -1 in _in:
		_in[_in.find(-1)] = int(held.data.shade)
		Hands.of(player).discard()
		sound("office80_ratchet_tick", SLOTS[0], -14.0, 0.6)
		_show()
		return
	for i: int in [1, 0]:
		if _in[i] >= 0:
			var shade: int = _in[i]
			_in[i] = -1
			_show()
			sound("page", SLOTS[i], -16.0, 0.8)
			Hands.of(player).take(Office80Food.bread(shade))
			return
	Captions.say(self, "Crumbs, going back years.")


func _press() -> void:
	if _down:
		_pop() # The lever comes up if you insist.
		return
	_down = true
	_left = 4.0 + dial * 2.0
	sound("office80_toaster_down", LEVER, -4.0)
	create_tween().tween_property(_lever, "position:y", LEVER.y - 0.075, 0.18)
	for slice: MeshInstance3D in _slices:
		create_tween().tween_property(slice, "position:y", SLOTS[0].y, 0.18)
	_glow.light_energy = 0.0
	_glow.show()
	_coils.show()
	_buzz.play()
	_lever_handle.prompt = "Pop it up early"
	fact("office80_toaster")


func _pop() -> void:
	var done := _left <= 0.0
	_down = false
	_buzz.stop()
	_glow.hide()
	_coils.hide()
	_lever_handle.prompt = "Push down the lever"
	sound("office80_toaster_pop", SLOTS[0], -3.0)
	for i: int in 2:
		if _in[i] >= 0:
			_in[i] = mini(_in[i] + (dial if _in[i] == 0 else 1), 5) if done else maxi(_in[i], 1)
	_show()
	create_tween().tween_property(_lever, "position:y", LEVER.y, 0.05)
	for slice: MeshInstance3D in _slices:
		slice.position.y = SLOTS[0].y
		var jump := create_tween()
		jump.tween_property(slice, "position:y", SLOTS[0].y + UP + 0.045, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		jump.tween_property(slice, "position:y", SLOTS[0].y + UP, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if _smoke.visible:
		var clear := create_tween()
		clear.tween_method(func(amount: float) -> void: Office80Breaks.steam_level(_smoke, amount), 2.5, 0.0, 5.0)
