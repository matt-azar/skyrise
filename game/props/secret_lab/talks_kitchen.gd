extends Prop
## One of the machines on Sgt. Dell's counter. `machine` says which: "urn", "soup",
## "griddle", "toaster", "trays", "sink" or "bell".

const GOLD := 7.0 # Seconds for one side of a sandwich or a slice of toast.
const SHADES: Array[Array] = [["pale", 0.7], ["gold", 1.0], ["brown", 1.7], ["Sergeant's own", 2.8]]

@export var machine := "urn"

var cups := 0
var is_open := false
## How brown the two sides of the sandwich are, or empty.
var browned: Array = []
var side := 0
## Slices in the toaster, by how brown, and whether the lever is down.
var slices: Array = []
var down := false
var shade := 1
var washed := 0
var running := false
var rings := 0

var _busy := false
var _left := 0.0
var _parts: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _hum: AudioStreamPlayer3D
var _voice: Voice
var _glow: MeshInstance3D


func _ready() -> void:
	remember()
	set_process(false)
	call(StringName("_make_" + machine))
	_show()


func capture() -> Variant:
	return {"cups": cups, "open": is_open, "browned": browned, "side": side, "slices": slices, "shade": shade, "washed": washed, "rings": rings}


func restore(state: Variant) -> void:
	cups = int(state.get("cups", 0))
	is_open = bool(state.get("open", false))
	browned = (state.get("browned", []) as Array).duplicate()
	side = int(state.get("side", 0))
	slices = (state.get("slices", []) as Array).duplicate()
	shade = clampi(int(state.get("shade", 1)), 0, SHADES.size() - 1)
	washed = int(state.get("washed", 0))
	rings = int(state.get("rings", 0))
	_show()


func _show() -> void:
	call(StringName("_show_" + machine))


func _process(delta: float) -> void:
	match machine:
		"griddle":
			_cook(delta)
		"toaster":
			_toast(delta)
		_:
			set_process(false)


# --- The coffee urn

func _make_urn() -> void:
	part(LabTalksKit.join([
		[LabTalksKit.lathe([[0, 0.05], [0.13, 0.05], [0.145, 0.07], [0.15, 0.1], [0.15, 0.4], [0.14, 0.43], [0.142, 0.44], [0.13, 0.455], [0.06, 0.49], [0.02, 0.5], [0.022, 0.51], [0.026, 0.53], [0, 0.54]], "#c4c7c6 r0.18 m0.6", 32), Vector3.ZERO],
		[LabTalksKit.lathe([[0.151, 0.12], [0.156, 0.124], [0.156, 0.136], [0.151, 0.14]], "chrome", 32), Vector3.ZERO],
		[LabTalksKit.lathe([[0.151, 0.37], [0.156, 0.374], [0.156, 0.386], [0.151, 0.39]], "chrome", 32), Vector3.ZERO],
		[LabTalksKit.tube([Vector3(0, 0.12, 0.14), Vector3(0, 0.12, 0.2), Vector3(0, 0.1, 0.215)], 0.012, "chrome", 10), Transform3D.IDENTITY],
		[LabTalksKit.pipe(0.028, 0.03, "chrome", 12), Vector3(0, 0.135, 0.185)],
		[LabTalksKit.tube([Vector3(0.1, 0.13, 0.115), Vector3(0.108, 0.13, 0.13), Vector3(0.108, 0.35, 0.13), Vector3(0.1, 0.35, 0.115)], 0.007, "#c9dcda r0.05 a0.5", 8), Transform3D.IDENTITY],
		[LabTalksKit.printed("urn", 0.034), Vector3(0, 0.27, 0.1525)],
		[LabTalksKit.box(Vector3(0.24, 0.012, 0.14), LabTalksKit.STEEL), Vector3(0, 0.006, 0.2)]]), Vector3.ZERO)
	var feet: Array = []
	for i: int in 4:
		feet.append([LabTalksKit.tube([Vector3(0, 0.07, 0), Vector3(0.012, 0.03, 0), Vector3(0.02, 0.0, 0)], 0.01, LabTalksKit.BAKELITE, 8), Transform3D(Basis(Vector3.UP, i * PI / 2.0 + PI / 4.0), Basis(Vector3.UP, i * PI / 2.0 + PI / 4.0) * Vector3(0.115, 0, 0))])
	for i: int in 6: # Mugs beside it, upside down.
		var upside := LabTalksKit.at(-0.23 - (i % 2) * 0.088, 0.09, -0.12 + (i / 2) * 0.088, Vector3(PI, i * 0.9, 0))
		feet.append([LabTalksFood.mug()[0], upside])
	part(LabTalksKit.join(feet), Vector3.ZERO)
	_parts.append(part(LabTalksKit.box(Vector3(0.012, 0.045, 0.012), LabTalksKit.BAKELITE), Vector3(0, 0.168, 0.185)))
	_parts.append(part(LabTalksKit.pipe(0.009, 1.0, "#2a160c r0.1", 8), Vector3(0.108, 0.24, 0.13)))
	_glow = part(LabTalksKit.ball(Vector3.ONE * 0.012, "#ffb347 g2", 8), Vector3(-0.06, 0.09, 0.137))
	_handles.append(handle("Fill a mug", Vector3(0.24, 0.3, 0.2), Vector3(0, 0.16, 0.18), _pour))
	_hum = loop("loop_lab_talks_simmer", Vector3(0, 0.2, 0), -30.0, 4.0)
	_hum.autoplay = true


func _pour(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var held := Hands.of(player).item as LabTalksFood
	if held != null and held.kind == "coffee" and held.is_empty():
		Hands.of(player).discard()
	var cup := part(LabTalksFood.shape("coffee", 0.0), Vector3(0, 0.012, 0.2))
	var stream := cylinder(0.004, 0.07, Vector3(0, 0.07, 0.213), "#2a160c r0.1")
	create_tween().tween_property(_parts[0], "rotation:x", 0.9, 0.12)
	sound("lab_talks_pour", Vector3(0, 0.1, 0.2), -7.0)
	await get_tree().create_timer(1.6, false).timeout
	create_tween().tween_property(_parts[0], "rotation:x", 0.0, 0.12)
	stream.queue_free()
	cup.queue_free()
	cups += 1
	_busy = false
	LabTalksFood.serve(player, LabTalksFood.new("coffee"))
	if cups % 6 == 0:
		Captions.say(self, "The glass on the side hasn't gone down.", 3.0)
	_show()


func _show_urn() -> void:
	_parts[1].scale.y = 0.17


# --- The soup kettle

func _make_soup() -> void:
	part(LabTalksKit.join([[LabTalksKit.lathe([[0, 0], [0.16, 0], [0.165, 0.02], [0.17, 0.06], [0.165, 0.2], [0.155, 0.215], [0.13, 0.215], [0.128, 0.12]], "#17181a r0.35", 30), Vector3.ZERO],
		[LabTalksKit.lathe([[0.155, 0.214], [0.158, 0.22], [0.13, 0.222], [0.126, 0.21]], "chrome", 30), Vector3.ZERO],
		[LabTalksKit.printed("soup", 0.032), Vector3(0, 0.115, 0.1705)], [LabTalksKit.pipe(0.254, 0.004, "#b8401e r0.2", 28), Vector3(0, 0.185, 0)],
		[LabTalksKit.printed("can", 0.07), Vector3(0.24, 0.056, 0.042)], [LabTalksKit.pipe(0.075, 0.11, "#c9c4b4 r0.4 m0.5", 20), Vector3(0.24, 0.055, 0)],
		[LabTalksKit.pipe(0.075, 0.11, "#b03a26 r0.6", 20), Vector3(0.3, 0.055, -0.08)]]), Vector3.ZERO)
	for i: int in 4:
		part(LabTalksFood.bowl()[0], Vector3(-0.24, 0.002 + i * 0.014, 0.02))
	var ladle := pivot(Vector3(0.06, 0.2, 0.02))
	part(LabTalksKit.join([[LabTalksKit.tube([Vector3(0, -0.02, 0), Vector3(0.05, 0.14, 0), Vector3(0.075, 0.2, 0), Vector3(0.095, 0.195, 0)], 0.004, "chrome", 8), Transform3D.IDENTITY], [LabTalksKit.ball(Vector3(0.07, 0.04, 0.07), "chrome", 14), Vector3(-0.012, -0.03, 0)]]), Vector3.ZERO, ladle)
	var lid := pivot(Vector3(0, 0.222, -0.13))
	part(LabTalksKit.join([[LabTalksKit.lathe([[0.158, 0], [0.156, 0.008], [0.09, 0.034], [0, 0.042]], "#c4c7c6 r0.2 m0.9", 30), Vector3(0, 0, 0.13)], [LabTalksKit.lathe([[0.008, 0.04], [0.008, 0.052], [0.02, 0.06], [0, 0.068]], LabTalksKit.BAKELITE, 12), Vector3(0, 0, 0.13)]]), Vector3.ZERO, lid)
	_parts = [ladle, lid]
	_handles.append(handle("", Vector3(0.32, 0.12, 0.28), Vector3(0, 0.26, 0.02), func(player: Player) -> void:
		if is_open:
			_ladle(player)
		else:
			is_open = true
			sound("lab_talks_lid", Vector3(0, 0.25, 0), -8.0)
			_show()))
	_handles.append(handle("Put the lid back", Vector3(0.34, 0.3, 0.1), Vector3(0, 0.4, -0.17), func(_player: Player) -> void:
		is_open = false
		sound("lab_talks_lid", Vector3(0, 0.25, 0), -6.0, 0.9)
		_show()))
	_hum = loop("loop_lab_talks_simmer", Vector3(0, 0.2, 0), -24.0, 5.0)
	_hum.autoplay = true


func _ladle(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var held := Hands.of(player).item as LabTalksFood
	if held != null and held.kind == "soup" and held.is_empty():
		Hands.of(player).discard()
	sound("lab_talks_ladle", Vector3(0, 0.2, 0), -6.0)
	var dip := create_tween().set_trans(Tween.TRANS_SINE)
	dip.tween_property(_parts[0], "position:y", 0.17, 0.25)
	dip.tween_property(_parts[0], "position", Vector3(0.0, 0.3, 0.1), 0.35)
	dip.tween_property(_parts[0], "position", Vector3(0.06, 0.2, 0.02), 0.35)
	await dip.finished
	_busy = false
	cups += 1
	LabTalksFood.serve(player, LabTalksFood.new("soup"))


func _show_soup() -> void:
	_parts[0].visible = is_open
	_parts[1].rotation.x = -1.75 if is_open else 0.0
	_handles[0].prompt = "Ladle some soup" if is_open else "Lift the lid"
	_handles[1].enabled = is_open
	_handles[1].collision_layer = Interactable.LAYER if is_open else 0


# --- The griddle

func _make_griddle() -> void:
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.5, 0.1, 0.46), 0.008, "#c4c7c6 r0.25 m0.6"), Vector3(0, 0.055, 0)], [LabTalksKit.box(Vector3(0.44, 0.012, 0.36), "#1d1d1e r0.3 m0.4"), Vector3(0, 0.11, -0.02)],
		[LabTalksKit.box(Vector3(0.46, 0.06, 0.008), "#c4c7c6 r0.25 m0.6"), Vector3(0, 0.135, -0.208)], [LabTalksKit.box(Vector3(0.4, 0.004, 0.03), "#101010 r0.8"), Vector3(0, 0.106, 0.185)],
		[LabTalksKit.knob(0.03), Vector3(-0.15, 0.055, 0.231)], [LabTalksKit.knob(0.03), Vector3(0.15, 0.055, 0.231)],
		[LabTalksKit.soft(Vector3(0.075, 0.003, 0.09), 0.001, "chrome"), Vector3(0.17, 0.119, -0.06)], [LabTalksKit.tube([Vector3(0.17, 0.121, -0.02), Vector3(0.17, 0.14, 0.04), Vector3(0.17, 0.14, 0.15)], 0.006, LabTalksKit.BAKELITE, 8), Transform3D.IDENTITY]]), Vector3.ZERO)
	var stack: Array = [LabTalksFood.plate(0.2)]
	for i: int in 6:
		stack.append([LabTalksFood.slice(0.0), LabTalksKit.at(0.003 * (i % 2), 0.0165 + i * 0.0165, 0.002 * (i % 3), Vector3(-PI / 2.0, 0, 0))])
		if i % 2 == 0:
			stack.append([LabTalksKit.soft(Vector3(0.1, 0.004, 0.1), 0.001, "#e9a83c r0.5"), Vector3(0.002, 0.0245 + i * 0.0165, 0)])
	part(LabTalksKit.join(stack), Vector3(-0.38, 0.0, 0.02))
	var bread := pivot(Vector3(-0.03, 0.117, 0.0))
	_parts = [bread]
	_glow = part(LabTalksKit.ball(Vector3.ONE * 0.012, "#ff4a3a g2", 8), Vector3(0, 0.055, 0.232))
	_handles.append(handle("", Vector3(0.3, 0.12, 0.34), Vector3(-0.03, 0.17, 0), _use_griddle))
	_hum = loop("loop_lab_talks_sizzle", Vector3(0, 0.15, 0), -14.0, 7.0)


func _use_griddle(player: Player) -> void:
	if _busy:
		return
	if browned.is_empty():
		browned = [0.0, 0.0]
		side = 0
		sound("lab_talks_scrape", Vector3(0, 0.15, 0), -10.0)
	elif side == 0:
		side = 1
		_busy = true
		sound("lab_talks_scrape", Vector3(0, 0.15, 0), -5.0)
		var flip := create_tween()
		flip.tween_property(_parts[0], "position:y", 0.21, 0.14)
		flip.parallel().tween_property(_parts[0], "rotation:x", PI, 0.28)
		flip.tween_property(_parts[0], "position:y", 0.117 + 0.034, 0.12)
		flip.tween_callback(func() -> void: _busy = false)
	else:
		LabTalksFood.serve(player, LabTalksFood.new("sandwich", (float(browned[0]) + float(browned[1])) / 2.0))
		sound("lab_talks_plate", Vector3(-0.2, 0.1, 0), -8.0)
		browned = []
	_show()


func _cook(delta: float) -> void:
	if browned.is_empty() or LabTalksKit.distance(self) > 9.0: # It never burns behind anyone's back.
		_hum.stop()
		set_process(false)
		return
	if not _hum.playing:
		_hum.play()
	var before := snappedf(float(browned[side]), 0.2)
	browned[side] = minf(float(browned[side]) + delta / GOLD, 3.0)
	if snappedf(float(browned[side]), 0.2) != before:
		_paint_bread()
		_name_griddle()


func _paint_bread() -> void:
	for old: Node in _parts[0].get_children():
		old.queue_free()
	if browned.is_empty():
		return
	var flat := Vector3(-PI / 2.0, 0, 0)
	part(LabTalksKit.join([[LabTalksFood.slice(float(browned[0])), LabTalksKit.at(0, 0.0065, 0, flat)], [LabTalksKit.soft(Vector3(0.104, 0.007, 0.106), 0.002, "#eba63a r0.4"), Vector3(0, 0.0165, 0)],
		[LabTalksFood.slice(float(browned[1])), LabTalksKit.at(0, 0.0265, 0, flat)]]), Vector3.ZERO, _parts[0])


func _name_griddle() -> void:
	if browned.is_empty():
		_handles[0].prompt = "Grill a cheese sandwich"
	elif side == 0:
		_handles[0].prompt = "Turn it over" + ("" if float(browned[0]) < 0.8 else ("  (golden)" if float(browned[0]) < 1.7 else "  (black)"))
	else:
		_handles[0].prompt = "Take it off" + ("" if float(browned[1]) < 0.8 else ("  (golden)" if float(browned[1]) < 1.7 else "  (black)"))


func _show_griddle() -> void:
	_paint_bread()
	if not _busy:
		_parts[0].rotation.x = PI if side == 1 and not browned.is_empty() else 0.0
		_parts[0].position.y = 0.151 if side == 1 and not browned.is_empty() else 0.117
	_name_griddle()
	set_process(not browned.is_empty())


# --- The toaster

func _make_toaster() -> void:
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.28, 0.17, 0.16), 0.03, "#cfd2d1 r0.12 m0.6"), Vector3(0, 0.1, 0)], [LabTalksKit.soft(Vector3(0.29, 0.022, 0.17), 0.006, LabTalksKit.BAKELITE), Vector3(0, 0.014, 0)],
		[LabTalksKit.box(Vector3(0.13, 0.002, 0.024), "#151413 r0.9"), Vector3(-0.01, 0.1855, -0.03)], [LabTalksKit.box(Vector3(0.13, 0.002, 0.024), "#151413 r0.9"), Vector3(-0.01, 0.1855, 0.03)],
		[LabTalksKit.box(Vector3(0.004, 0.09, 0.012), "#151413 r0.9"), Vector3(0.1395, 0.105, 0)],
		[LabTalksKit.lathe([[0.0, 0.0], [0.03, 0], [0.028, 0.002], [0, 0.0025]], "#e4dfcd r0.4", 20), LabTalksKit.at(0, 0.1, 0.08, Vector3(PI / 2.0, 0, 0))]]), Vector3.ZERO)
	# A loaf in waxed paper, open at one end.
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.12, 0.115, 0.2), 0.02, "#e9e2cc r0.35"), Vector3(-0.26, 0.06, -0.02)], [LabTalksKit.box(Vector3(0.121, 0.03, 0.17), "#a03028 r0.4"), Vector3(-0.26, 0.055, -0.02)],
		[LabTalksFood.slice(0.0), Vector3(-0.26, 0.058, 0.086)]]), Vector3.ZERO)
	var rack := pivot(Vector3(-0.01, 0.1, 0))
	var lever := pivot(Vector3(0.152, 0.14, 0))
	part(LabTalksKit.soft(Vector3(0.024, 0.016, 0.05), 0.006, LabTalksKit.BAKELITE), Vector3.ZERO, lever)
	var dial := pivot(Vector3(0, 0.1, 0.082))
	part(LabTalksKit.knob(0.026), Vector3.ZERO, dial)
	_parts = [rack, lever, dial]
	_glow = box(Vector3(0.12, 0.001, 0.05), Vector3(-0.01, 0.1835, 0), "#ff5a18 r1 g3")
	_handles.append(handle("", Vector3(0.2, 0.13, 0.14), Vector3(-0.03, 0.22, 0), _use_slots))
	_handles.append(handle("", Vector3(0.07, 0.15, 0.13), Vector3(0.165, 0.11, 0), func(_player: Player) -> void:
		if down:
			_pop()
		else:
			_push()))
	_handles.append(handle("", Vector3(0.1, 0.08, 0.05), Vector3(0, 0.1, 0.1), func(_player: Player) -> void:
		shade = (shade + 1) % SHADES.size()
		sound("lab_talks_stopwatch", Vector3(0, 0.1, 0.08), -14.0, 0.9)
		Captions.say(self, "Toast: %s." % SHADES[shade][0], 1.3)
		_show()))
	_hum = loop("loop_lab_talks_ticking", Vector3(0, 0.1, 0), -14.0, 6.0)


func _use_slots(player: Player) -> void:
	if down:
		return
	if slices.size() == 2 or (not slices.is_empty() and float(slices[0]) > 0.1):
		LabTalksFood.serve(player, LabTalksFood.new("toast", float(slices.pop_back())))
		sound("lab_talks_card", Vector3(0, 0.2, 0), -10.0, 0.7)
	else:
		slices.append(0.0)
		sound("lab_talks_card", Vector3(0, 0.2, 0), -10.0, 0.6)
	_show()


func _push() -> void:
	sound("lab_talks_toast_down", Vector3(0, 0.12, 0), -5.0)
	if slices.is_empty():
		Captions.say(self, "It won't stay down. There's nothing to stay down for.", 2.5)
		create_tween().tween_property(_parts[1], "position:y", 0.14, 0.15).from(0.09)
		return
	down = true
	_left = GOLD
	_hum.play()
	set_process(true)
	_show()


func _toast(delta: float) -> void:
	_left -= delta
	for i: int in slices.size():
		slices[i] = minf(float(slices[i]) + delta / GOLD * float(SHADES[shade][1]), 3.0)
	if _left <= 0.0:
		_pop()


func _pop() -> void:
	down = false
	_hum.stop()
	set_process(false)
	sound("lab_talks_toast_up", Vector3(0, 0.18, 0), -3.0)
	_show()
	var hop := create_tween()
	hop.tween_property(_parts[0], "position:y", 0.21, 0.08)
	hop.tween_property(_parts[0], "position:y", 0.155, 0.12)


func _show_toaster() -> void:
	for old: Node in _parts[0].get_children():
		old.queue_free()
	for i: int in slices.size():
		part(LabTalksFood.slice(float(slices[i])), Vector3(0, 0, -0.03 + i * 0.06), _parts[0])
	_parts[0].position.y = 0.1 if down else 0.155
	_parts[1].position.y = 0.06 if down else 0.14
	_parts[2].rotation.z = 1.2 - shade * 0.8
	_glow.visible = down
	_handles[0].enabled = not down
	_handles[0].prompt = "Take the toast" if not slices.is_empty() and float(slices[0]) > 0.1 else ("Put in some bread" if slices.size() < 2 else "Take the bread out")
	_handles[1].prompt = "Pop it up" if down else "Push down the lever"
	_handles[2].prompt = "Turn the dial"


# --- Trays

func _make_trays() -> void:
	for i: int in 6:
		part(LabTalksTray.shape(), Vector3(0, i * 0.017, 0)).rotation.y = sin(i * 2.1) * 0.03
	_handles.append(handle("Take a tray", Vector3(0.42, 0.16, 0.31), Vector3(0, 0.08, 0), func(player: Player) -> void:
		var hands := Hands.of(player)
		sound("lab_talks_plate", Vector3(0, 0.1, 0), -10.0, 0.6)
		var tray := LabTalksTray.new()
		var held := hands.item as LabTalksFood
		if held != null: # What was in the hand goes on it.
			tray.add(hands.give())
		hands.take(tray)))


func _show_trays() -> void:
	pass


# --- The sink

func _make_sink() -> void:
	# The basin itself is a hole in the counter.
	part(LabTalksKit.join([
		[LabTalksKit.tube([Vector3(0, 0, -0.16), Vector3(0, 0.2, -0.16), Vector3(0, 0.25, -0.13), Vector3(0, 0.26, -0.07), Vector3(0, 0.235, -0.02), Vector3(0, 0.215, -0.012)], 0.011, "chrome", 10), Transform3D.IDENTITY],
		[LabTalksKit.lathe([[0, 0.0], [0.03, 0.0], [0.026, 0.02], [0, 0.024]], "chrome", 16), Vector3(0, 0.004, -0.16)]]), Vector3.ZERO)
	for x: float in [-0.09, 0.09]:
		part(LabTalksKit.join([[LabTalksKit.lathe([[0, 0], [0.016, 0], [0.012, 0.03], [0, 0.032]], "chrome", 12), Vector3.ZERO], [LabTalksKit.box(Vector3(0.055, 0.01, 0.012), "chrome"), Vector3(0, 0.034, 0)], [LabTalksKit.box(Vector3(0.012, 0.01, 0.055), "chrome"), Vector3(0, 0.034, 0)]]), Vector3(x, 0.004, -0.16))
	# The drying rack, with room for eight.
	var wires: Array = []
	for i: int in 9:
		wires.append([LabTalksKit.tube([Vector3(0.235 + i * 0.025, 0.01, 0.14), Vector3(0.235 + i * 0.025, 0.08, 0.13), Vector3(0.235 + i * 0.025, 0.012, 0.1), Vector3(0.235 + i * 0.025, 0.012, -0.12), Vector3(0.235 + i * 0.025, 0.08, -0.14)], 0.0018, "chrome", 5), Transform3D.IDENTITY])
	part(LabTalksKit.join(wires), Vector3.ZERO)
	var stream := cylinder(0.006, 0.42, Vector3(0, 0.0, -0.012), "#d8ecf4 r0.05 a0.5")
	var dishes := pivot(Vector3(0.29, 0.02, 0.0))
	_parts = [stream, dishes]
	_handles.append(handle("", Vector3(0.36, 0.3, 0.38), Vector3(0, 0.15, 0), _use_sink))
	_hum = loop("loop_water_tap", Vector3(0, 0.1, 0), -14.0, 8.0)


func _use_sink(player: Player) -> void:
	var hands := Hands.of(player)
	var dish := hands.item as LabTalksFood
	var tray := hands.item as LabTalksTray
	if dish != null and dish.is_empty() or tray != null and not tray.foods().is_empty() and tray.foods().all(func(food: LabTalksFood) -> bool: return food.is_empty()):
		var many := 1 if dish != null else tray.foods().size()
		hands.discard()
		_run(true)
		sound("lab_talks_plate", Vector3(0, 0.05, 0), -8.0)
		await get_tree().create_timer(1.8, false).timeout
		_run(false)
		if washed == 0:
			Captions.say(self, "Clean. The Sergeant would be moved.", 2.5)
		washed += many
	elif hands.item != null and hands.item.data.has("water"):
		hands.item.data["water"] = 1.0
		hands.item.data["filled"] = true
		hands.describe()
		_run(true)
		await get_tree().create_timer(1.5, false).timeout
		_run(false)
	elif hands.item == null and not running:
		_run(true)
		await get_tree().create_timer(1.4, false).timeout
		_run(false)
		LabTalksFood.serve(player, LabTalksFood.new("water"))
	else:
		_run(not running)
	_show()


func _run(now: bool) -> void:
	running = now
	if now:
		_hum.play()
	else:
		_hum.stop()
	_parts[0].visible = now


func _show_sink() -> void:
	_parts[0].visible = running
	for old: Node in _parts[1].get_children():
		old.queue_free()
	for i: int in mini(washed, 8):
		var plate_mesh: Mesh = LabTalksFood.plate()[0]
		var made := part(plate_mesh, Vector3(i * 0.03, 0.075, 0), _parts[1])
		made.rotation.z = PI / 2.0 - 0.12
	_handles[0].prompt = "Run a glass of water"


func _physics_process(_delta: float) -> void:
	if machine != "sink" or Engine.get_physics_frames() % 12 != 0 or LabTalksKit.distance(self) > 3.0:
		return
	var held := Hands.carried(self)
	var food := held as LabTalksFood
	var tray := held as LabTalksTray
	if food != null and food.is_empty():
		_handles[0].prompt = "Wash the " + String(LabTalksFood.FOODS[food.kind].get("dish", "dish"))
	elif tray != null and tray.title == "Tray of dishes":
		_handles[0].prompt = "Wash up"
	elif held == null:
		_handles[0].prompt = "Run a glass of water"
	elif held.data.has("water"):
		_handles[0].prompt = "Fill " + held.title.to_lower()
	else:
		_handles[0].prompt = "Turn off the tap" if running else "Turn on the tap"


# --- The bell, and Sgt. Dell

func _make_bell() -> void:
	part(LabTalksKit.join([[LabTalksKit.lathe([[0, 0], [0.042, 0], [0.042, 0.008], [0.036, 0.012], [0, 0.012]], LabTalksKit.DARK, 20), Vector3.ZERO],
		[LabTalksKit.lathe([[0.037, 0.014], [0.034, 0.03], [0.02, 0.044], [0, 0.048]], "chrome", 22), Vector3.ZERO]]), Vector3.ZERO)
	_parts.append(part(LabTalksKit.pipe(0.012, 0.014, "chrome", 10), Vector3(0, 0.054, 0)))
	_handles.append(handle("Ring for the Sergeant", Vector3(0.13, 0.11, 0.13), Vector3(0, 0.04, 0), func(_player: Player) -> void:
		sound("lab_talks_bell", Vector3(0, 0.04, 0), -6.0)
		create_tween().tween_property(_parts[0], "position:y", 0.054, 0.12).from(0.048)
		if _voice.is_speaking() or _busy:
			return
		_busy = true
		await get_tree().create_timer(1.1, false).timeout
		_busy = false
		rings += 1
		_voice.speak("lab_talks/d_bell_%d" % (1 + (rings - 1) % 4))))
	# He left his answers in the loudspeaker over the counter.
	var horn := Vector3(0, 1.32, -0.485) # On the wall behind the counter.
	part(LabTalksKit.join([[LabTalksKit.soft(Vector3(0.24, 0.24, 0.1), 0.012, LabTalksKit.IVORY), horn], [LabTalksKit.pipe(0.17, 0.004, "#35322b r0.95", 22), LabTalksKit.at(horn.x, horn.y, horn.z + 0.051, Vector3(PI / 2.0, 0, 0))],
		[LabTalksKit.box(Vector3(0.17, 0.004, 0.005), LabTalksKit.ALUMINUM), horn + Vector3(0, 0.03, 0.054)], [LabTalksKit.box(Vector3(0.17, 0.004, 0.005), LabTalksKit.ALUMINUM), horn + Vector3(0, 0, 0.054)], [LabTalksKit.box(Vector3(0.17, 0.004, 0.005), LabTalksKit.ALUMINUM), horn + Vector3(0, -0.03, 0.054)]]), Vector3.ZERO)
	_voice = Voice.add_to(self, horn, 0.0)


func _show_bell() -> void:
	pass
