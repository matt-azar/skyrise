class_name LullKitchenIron
extends LullKitchenPan
## The waffle iron: two cast-iron halves in a ring, over the fire. The lower side cooks
## faster, so it is turned over by its handles. It steams while the batter is wet, and
## stops when the waffle is done.

const SECONDS := 13.0 # For the side that is down.
const UPPER := 0.35 # How fast the side that is up cooks, beside that.

var is_open := false
var is_over := false
## {} when empty, or {"sides": [a, b], "mixed": m}. Side 0 is down before it is turned.
var waffle := {}

var _body: Node3D
var _halves: Array[Node3D] = []
var _shape: MeshInstance3D
var _steam: CPUParticles3D
var _smoke: CPUParticles3D
var _hiss: AudioStreamPlayer3D
var _lid: Interactable
var _grip: Interactable
var _turning := false
var _said_so := false


func _build() -> void:
	warms_in = 9.0
	show_mesh("iron_ring", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.turned([Vector2(0.098, 0), Vector2(0.125, 0), Vector2(0.12, 0.03), Vector2(0.115, 0.055), Vector2(0.108, 0.055), Vector2(0.104, 0.02)], LullKitchenFood.IRON, 28), Vector3.ZERO],
		[PenthouseLarder.slab(Vector3(0.03, 0.02, 0.05), 0.006, LullKitchenFood.IRON), Vector3(0, 0.055, 0.115)], [PenthouseLarder.slab(Vector3(0.03, 0.02, 0.05), 0.006, LullKitchenFood.IRON), Vector3(0, 0.055, -0.115)]]))
	_body = Node3D.new()
	_body.position = Vector3(0, 0.078, 0)
	add_child(_body)
	for half: int in 2:
		var side := 1.0 if half == 1 else -1.0
		var hinge := Node3D.new()
		hinge.position = Vector3(0, 0, -0.105)
		_body.add_child(hinge)
		_halves.append(hinge)
		var shell := show_mesh("iron_half", _half_mesh, Vector3(0, 0, 0.105), hinge)
		shell.rotation.z = 0.0 if half == 1 else PI
		if half == 1:
			LullKitchenFood.crest(hinge, 0.075, Vector3(0, 0.0245, 0.105))
		show_mesh("iron_grip%d" % half, func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.bent([Vector3(0, 0, 0.1), Vector3(0, 0.0, 0.15), Vector3(0, side * 0.006, 0.17)], 0.005, LullKitchenFood.IRON, 7), Vector3.ZERO],
			[PenthouseLarder.turned([Vector2(0, 0), Vector2(0.007, 0.002), Vector2(0.0105, 0.03), Vector2(0.0085, 0.07), Vector2(0.011, 0.095), Vector2(0, 0.102)], "#5a2f1c r0.45", 12), PenthouseLarder.tilted(Vector3(PI / 2.0 - side * 0.06, 0, 0), Vector3(0, side * 0.0135, 0.165))]]), Vector3(0, 0, 0.105), hinge)
	_steam = LullKitchenRange.wisp(self, Vector3(0, 0.12, 0), 0.075, 22)
	_smoke = LullKitchenRange.wisp(self, Vector3(0, 0.12, 0), 0.05, 8, Color(0.46, 0.43, 0.4))
	_hiss = range_.loop("loop_jazz_kitchen_steam", position + Vector3.UP * 0.1, -14.0, 9.0)
	_lid = range_.handle("", Vector3(0.23, 0.1, 0.21), Vector3(0, 0.09, -0.02), _use, self)
	_grip = range_.handle("Turn it over", Vector3(0.12, 0.1, 0.16), Vector3(0, 0.09, 0.2), _turn, self)
	_show()


## One half, standing up from the middle: a dished back with ribs, and squares inside.
static func _half_mesh() -> Mesh:
	var parts: Array = [[PenthouseLarder.turned([Vector2(0.082, 0.0), Vector2(0.1, 0.0), Vector2(0.101, 0.006), Vector2(0.094, 0.02), Vector2(0.05, 0.024), Vector2(0, 0.024)], LullKitchenFood.IRON, 28), Vector3.ZERO],
			[PenthouseLarder.disc(0.083, 0.004, "#171618 r0.4 m0.4"), Vector3(0, 0.0105, 0)]]
	for i: int in 6:
		var off := (i - 2.5) * 0.0215
		var long := 2.0 * sqrt(0.08 * 0.08 - off * off)
		parts.append([Blocks.box_mesh(Vector3(long, 0.008, 0.012), "#171618 r0.4 m0.4"), Vector3(0, 0.0055, off)])
		parts.append([Blocks.box_mesh(Vector3(0.012, 0.008, long), "#171618 r0.4 m0.4"), Vector3(off, 0.0055, 0)])
	return PenthouseLarder.gather(parts)


func refresh(held: Held) -> void:
	_grip.enabled = not is_open and not _turning
	_lid.enabled = not _turning
	if not is_open:
		_lid.prompt = "Open the waffle iron"
	elif waffle.is_empty():
		_lid.prompt = "Pour the batter" if held != null and held.id == &"lull_batter" else "Close the iron"
	else:
		_lid.prompt = "Lift out the waffle" if done() > 0.45 else "Close the iron"


func done() -> float:
	return 0.0 if waffle.is_empty() else (float(waffle.sides[0]) + float(waffle.sides[1])) / 2.0


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var batter := hands.item if Hands.has(self, "lull_batter") else null
	if not is_open:
		if batter != null and waffle.is_empty() and heat < 0.6:
			Captions.say(self, "It’s cold iron yet. It needs a fire under it." if heat < 0.15 else "Not hot yet. Water should dance on it.")
		_swing(true)
	elif waffle.is_empty():
		if batter == null:
			_swing(false)
		elif heat < 0.6:
			Captions.say(self, "Too cold. It would stick there until Thursday.")
		else:
			waffle = {"sides": [0.02, 0.02], "mixed": float(batter.data.get("mixed", 1.0))}
			hands.discard()
			noise("penthouse_kitchen_pour", -14.0, 0.8)
			Captions.say(self, "Now close it, and turn it over halfway.")
			_said_so = false
			_show()
	elif done() > 0.45:
		var up: int = 0 if is_over else 1
		var food := {"id": "waffle", "done": done(), "top": waffle.sides[up], "under": waffle.sides[1 - up], "mixed": waffle.mixed}
		if LullKitchenFood.serve(player, food):
			waffle = {}
			noise("jazz_kitchen_fork", -8.0)
			_show()
			if done_words(food) != "":
				Captions.say(self, done_words(food))
	else:
		_swing(false)
	range_.wake()


static func done_words(food: Dictionary) -> String:
	if float(food.done) > 1.65:
		return "Black. The first one is for the pan. Everybody knows that."
	if absf(float(food.top) - float(food.under)) > 0.6:
		return "Gold on one side. Turn the iron, next time."
	if float(food.done) < 0.7:
		return "Pale. The steam was still coming."
	return "Gold, and it lets go clean." if float(food.done) < 1.35 else ""


func _swing(open: bool) -> void:
	is_open = open
	noise("jazz_kitchen_iron", -8.0, 1.0 if open else 0.9)
	var half := _halves[0 if is_over else 1]
	var way := 1.25 if is_over else -1.25
	_halves[1 if is_over else 0].rotation.x = 0.0
	create_tween().tween_property(half, "rotation:x", way if open else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
	_show()


func _turn(_player: Player) -> void:
	if is_open or _turning:
		return
	_turning = true
	is_over = not is_over
	noise("jazz_kitchen_turn", -6.0)
	var spin := create_tween().set_trans(Tween.TRANS_SINE)
	spin.tween_property(_body, "rotation:z", PI if is_over else 0.0, 0.6)
	spin.tween_callback(func() -> void:
		_turning = false
		_show())
	range_.wake()


func _cook(delta: float, _lit: bool) -> void:
	if not waffle.is_empty() and heat > 0.5:
		var down: int = 1 if is_over else 0
		var sides: Array = waffle.sides
		sides[down] = minf(float(sides[down]) + delta * heat / SECONDS, 2.0)
		if not is_open:
			sides[1 - down] = minf(float(sides[1 - down]) + delta * heat / SECONDS * UPPER, 2.0)
		LullKitchenFood.color_waffle(_shape, float(sides[1 - down]))
	var wet := clampf(1.05 - done(), 0.0, 1.0) if not waffle.is_empty() and heat > 0.5 else 0.0
	if done() > 0.88 and not _said_so and not is_open:
		_said_so = true
		Captions.say(self, "The steam has almost stopped.")
	_steam.emitting = wet > 0.12
	_steam.speed_scale = 0.6 + wet
	_steam.color.a = 0.25 + 0.75 * wet
	_smoke.emitting = done() > 1.5 and heat > 0.5
	set_loudness(_hiss, wet * (0.6 if is_open else 1.0), -14.0)


func _show() -> void:
	if _shape != null:
		_shape.queue_free()
		_shape = null
	if waffle.is_empty():
		return
	_shape = LullKitchenFood.waffle(_body, float(waffle.sides[0 if is_over else 1]))
	Blocks.light_from_probes(_shape)


func state() -> Dictionary:
	return {"open": is_open, "over": is_over, "waffle": waffle.duplicate(true)}


func set_state(was: Dictionary) -> void:
	is_open = bool(was.get("open", false))
	is_over = bool(was.get("over", false))
	waffle = (was.get("waffle", {}) as Dictionary).duplicate(true)
	_body.rotation.z = PI if is_over else 0.0
	_halves[0].rotation.x = 1.25 if is_open and is_over else 0.0
	_halves[1].rotation.x = -1.25 if is_open and not is_over else 0.0
	_show()
