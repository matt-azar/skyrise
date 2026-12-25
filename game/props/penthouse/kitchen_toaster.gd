extends PenthouseKitchenProp
## Two slots, a dial and a lever.

const SHADES: Array = [["light", 0.55, 7.0], ["gold", 1.0, 10.0], ["dark", 1.35, 13.0], ["very dark", 1.9, 16.0]]
const SLOTS: Array[Vector3] = [Vector3(-0.01, 0.075, -0.032), Vector3(-0.01, 0.075, 0.032)]
const UP := 0.055

## How toasted each slice is, or -1 for an empty slot.
var slices: Array[float] = [-1.0, -1.0]
var shade := 1
var down := false

var _left := 0.0
var _bread: Array[MeshInstance3D] = []
var _rack: Node3D
var _lever: Node3D
var _dial: Node3D
var _wires: MeshInstance3D
var _slots: Interactable
var _lever_handle: Interactable
var _dial_handle: Interactable
var _tick: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_rack = pivot(Vector3(0, UP, 0))
	for at: Vector3 in SLOTS:
		var slice := show_mesh(null, at, _rack)
		PenthouseLarder.dress_slice(slice, 0.0)
		slice.hide()
		_bread.append(slice)
	_wires = box(Vector3(0.13, 0.002, 0.1), Vector3(-0.01, 0.12, 0), "#ff5a18 r1 g3")
	_wires.hide()
	_lever = pivot(Vector3(0.166, 0.15, 0))
	show_mesh(PenthouseLarder.gather([[PenthouseLarder.slab(Vector3(0.03, 0.012, 0.012), 0.004, "pent_brass"), Vector3.ZERO],
		[PenthouseLarder.slab(Vector3(0.02, 0.018, 0.045), 0.007, "#22160e r0.35"), Vector3(0.016, 0, 0)]]), Vector3.ZERO, _lever)
	_dial = pivot(Vector3(0.09, 0.07, 0.092))
	show_mesh(PenthouseLarder.gather([[PenthouseLarder.disc(0.018, 0.012, "#22160e r0.35"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3.ZERO)],
		[Blocks.box_mesh(Vector3(0.003, 0.016, 0.004), "pent_brass"), Vector3(0, 0.006, 0.006)]]), Vector3.ZERO, _dial)
	_slots = handle("", Vector3(0.24, 0.12, 0.13), Vector3(-0.02, 0.24, 0), _use_slots)
	_lever_handle = handle("", Vector3(0.09, 0.13, 0.12), Vector3(0.2, 0.13, 0), func(_player: Player) -> void:
		if down:
			_pop()
		else:
			_push_down())
	_dial_handle = handle("", Vector3(0.09, 0.07, 0.05), Vector3(0.09, 0.07, 0.11), func(_player: Player) -> void:
		shade = (shade + 1) % SHADES.size()
		sound("click", _dial.position, -14.0, 1.4)
		Captions.say(self, "Toast: %s." % SHADES[shade][0], 1.2)
		_show())
	_tick = loop("loop_penthouse_kitchen_tick", Vector3(0, 0.1, 0), -14.0, 7.0)
	set_process(false)
	_show()
	keep_fresh()


func capture() -> Variant:
	return {"slices": slices.duplicate(), "shade": shade}


func restore(state: Variant) -> void:
	for i: int in 2:
		slices[i] = float(state.slices[i])
	shade = int(state.shade)
	_show()


func _refresh() -> void:
	var held := Hands.carried(self)
	var carries: bool = held != null and held.data.has("toasted") and not held.data.buttered and int(held.data.bites) == 4
	var words := ""
	if not down:
		if carries and slices.has(-1.0):
			words = "Put the bread in"
		elif slices[0] >= 0.0 or slices[1] >= 0.0:
			words = "Take the toast" if maxf(slices[0], slices[1]) > 0.3 else "Take the bread"
	_slots.prompt = words
	_slots.enabled = not words.is_empty()
	_lever_handle.prompt = "Pop it up" if down else "Push down the lever"
	_dial_handle.prompt = "Turn the dial"


func _use_slots(player: Player) -> void:
	var hands := Hands.of(player)
	if _slots.prompt == "Put the bread in":
		slices[slices.find(-1.0)] = float(hands.item.data.toasted)
		hands.discard()
	else:
		var which := 0 if slices[0] >= 0.0 else 1
		var toasted := slices[which]
		slices[which] = -1.0
		hands.take(PenthouseLarder.bread(toasted, false))
	sound("click", Vector3(0, 0.2, 0), -14.0, 0.8)
	_show()


func _push_down() -> void:
	sound("button", _lever.position, -8.0, 0.8)
	if slices[0] < 0.0 and slices[1] < 0.0:
		Captions.say(self, "It won't stay down with nothing in it.")
		var bounce := create_tween()
		bounce.tween_property(_lever, "position:y", 0.09, 0.1)
		bounce.tween_property(_lever, "position:y", 0.15, 0.12)
		return
	down = true
	_left = SHADES[shade][2]
	_tick.play()
	set_process(true)
	_show()
	_slide(0.0, 0.09)


func _process(delta: float) -> void:
	_left -= delta
	for i: int in 2:
		if slices[i] >= 0.0:
			slices[i] = minf(slices[i] + delta * float(SHADES[shade][1]) / float(SHADES[shade][2]), 2.0)
	if _left <= 0.0:
		_pop()


func _pop() -> void:
	down = false
	set_process(false)
	_tick.stop()
	sound("penthouse_kitchen_pop", Vector3(0, 0.15, 0), -4.0)
	_show()
	var hop := create_tween()
	hop.tween_property(_rack, "position:y", UP + 0.07, 0.09).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(_rack, "position:y", UP, 0.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	create_tween().tween_property(_lever, "position:y", 0.15, 0.08)


func _slide(rack: float, lever: float) -> void:
	create_tween().tween_property(_rack, "position:y", rack, 0.15)
	create_tween().tween_property(_lever, "position:y", lever, 0.15)


func _show() -> void:
	for i: int in 2:
		_bread[i].visible = slices[i] >= 0.0
		if slices[i] >= 0.0:
			PenthouseLarder.dress_slice(_bread[i], slices[i])
	_wires.visible = down
	_dial.rotation.z = 1.2 - shade * 0.8
	_refresh()
