extends Prop
## The Snackery: a nickel, a knob that has to be pulled hard, and a drop. The coin return
## is good for a nickel to anyone who feels in it.

const KINDS: Array[String] = ["moon", "choc", "nut", "mint", "gum"]
const PITCH := 0.13
const FRONT := 0.305
const HATCH := Vector3(-0.02, 0.5, 0.31)

var nickels := 0
var credit := 0
var fallen := ""
var bought := 0

var _knobs: Array[Node3D] = []
var _windows: Array[MeshInstance3D] = []
var _in_hatch: MeshInstance3D
var _flap: Node3D
var _flap_handle: Interactable
var _slot: Interactable
var _busy := false


func _ready() -> void:
	remember()
	var parts: Array = [[LabTalksKit.printed("snax", 0.34), Vector3(0, 1.5, FRONT + 0.002)],
		[LabTalksKit.box(Vector3(0.68, 0.36, 0.012), "#2b2016 r0.5"), Vector3(-0.02, 1.08, FRONT - 0.004)],
		[LabTalksKit.box(Vector3(0.72, 0.014, 0.02), "chrome"), Vector3(-0.02, 1.27, FRONT)], [LabTalksKit.box(Vector3(0.72, 0.014, 0.02), "chrome"), Vector3(-0.02, 0.89, FRONT)],
		[LabTalksKit.box(Vector3(0.42, 0.17, 0.006), "#191512 r0.8"), Vector3(-0.02, 0.5, FRONT)],
		[LabTalksKit.soft(Vector3(0.09, 0.13, 0.016), 0.005, "chrome"), Vector3(0.31, 0.75, FRONT + 0.004)], [LabTalksKit.box(Vector3(0.004, 0.028, 0.004), "#0c0b0a r0.9"), Vector3(0.31, 0.785, FRONT + 0.0125)],
		[LabTalksKit.soft(Vector3(0.09, 0.09, 0.03), 0.006, "chrome"), Vector3(0.31, 0.5, FRONT + 0.008)], [LabTalksKit.box(Vector3(0.05, 0.045, 0.004), "#0c0b0a r0.9"), Vector3(0.31, 0.495, FRONT + 0.0235)]]
	for i: int in KINDS.size():
		var x := (i - 2) * PITCH - 0.02
		parts.append([LabTalksKit.printed(LabTalksFood.FOODS[KINDS[i]].wrap, 0.04), Vector3(x, 0.93, FRONT + 0.004)])
		parts.append([LabTalksKit.pipe(0.034, 0.008, "chrome", 14), LabTalksKit.at(x, 0.78, FRONT + 0.003, Vector3(PI / 2.0, 0, 0))])
		var row := Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.25), Vector3(x, 1.0, FRONT - 0.004))
		for n: int in 4: # The next few of each, stacked behind the glass.
			parts.append([LabTalksFood.shape(KINDS[i], 1.0), row.translated(Vector3(0, n * 0.056, 0))])
		var knob := pivot(Vector3(x, 0.78, FRONT + 0.004))
		part(LabTalksKit.join([[LabTalksKit.pipe(0.009, 0.1, "chrome", 8), LabTalksKit.at(0, 0, -0.02, Vector3(PI / 2.0, 0, 0))], [LabTalksKit.lathe([[0, 0], [0.012, 0], [0.019, 0.012], [0.019, 0.022], [0, 0.028]], LabTalksKit.IVORY, 16), LabTalksKit.at(0, 0, 0.026, Vector3(PI / 2.0, 0, 0))]]), Vector3.ZERO, knob)
		_knobs.append(knob)
		handle("Pull for " + String(LabTalksFood.FOODS[KINDS[i]].name).to_lower(), Vector3(0.09, 0.14, 0.05), Vector3(x, 0.79, FRONT + 0.03), func(_player: Player) -> void: pull(i))
	part(LabTalksKit.join(parts), Vector3.ZERO)
	_flap = pivot(Vector3(HATCH.x, 0.585, FRONT + 0.006))
	part(LabTalksKit.join([[LabTalksKit.box(Vector3(0.42, 0.17, 0.006), "#8c8f8e r0.3 m0.8"), Vector3(0, -0.085, 0)], [LabTalksKit.soft(Vector3(0.3, 0.012, 0.016), 0.004, "chrome"), Vector3(0, -0.15, 0.008)]]), Vector3.ZERO, _flap)
	_flap_handle = handle("", Vector3(0.44, 0.19, 0.08), HATCH + Vector3(0, 0, 0.02), _reach_in)
	_slot = handle("", Vector3(0.11, 0.15, 0.07), Vector3(0.31, 0.75, FRONT + 0.03), func(_player: Player) -> void: insert())
	handle("Feel in the coin return", Vector3(0.11, 0.11, 0.07), Vector3(0.31, 0.5, FRONT + 0.03), func(_player: Player) -> void:
		sound("lab_talks_stopwatch", Vector3(0.31, 0.5, FRONT), -12.0, 0.6)
		if nickels + credit > 0:
			Captions.say(self, "The coin return is empty.", 2.0)
			return
		nickels += 1
		sound("lab_talks_coin", Vector3(0.31, 0.5, FRONT), -8.0)
		Captions.say(self, "You take a nickel from the coin return.", 2.0)
		_show())
	_show()


func capture() -> Variant:
	return {"nickels": nickels, "credit": credit, "fallen": fallen, "bought": bought}


func restore(state: Variant) -> void:
	nickels = int(state.get("nickels", 0))
	credit = int(state.get("credit", 0))
	fallen = String(state.get("fallen", ""))
	bought = int(state.get("bought", 0))
	_show()


func insert() -> void:
	if credit > 0:
		Captions.say(self, "There is already a nickel in the machine. Pull a knob.", 2.0)
		return
	if nickels == 0:
		sound("lab_talks_stopwatch", Vector3(0.31, 0.75, FRONT), -10.0, 0.7)
		Captions.say(self, "You have no nickels. There may be one in the coin return.", 2.5)
		return
	nickels -= 1
	credit = 1
	sound("lab_talks_coin", Vector3(0.31, 0.75, FRONT), -5.0)
	_show()


func pull(which: int) -> void:
	if _busy:
		return
	var free := credit == 0
	var out := FRONT + (0.012 if free else 0.05)
	var tug := create_tween()
	tug.tween_property(_knobs[which], "position:z", out, 0.09 if free else 0.4)
	tug.tween_property(_knobs[which], "position:z", FRONT + 0.004, 0.15)
	if free:
		sound("lab_talks_thing_down", _knobs[which].position, -6.0, 0.7)
		Captions.say(self, "Put in a nickel first.", 1.8)
		return
	if not fallen.is_empty():
		Captions.say(self, "Take the last item out of the hatch first.", 2.0)
		return
	_busy = true
	credit = 0
	bought += 1
	sound("lab_talks_lever", _knobs[which].position, -3.0)
	await get_tree().create_timer(0.85, false).timeout
	fallen = KINDS[which]
	_busy = false
	create_tween().tween_property(_flap, "rotation:x", 0.0, 0.25).from(-0.2)
	_show()


func _reach_in(player: Player) -> void:
	sound("lab_talks_stopwatch", HATCH, -8.0, 0.5)
	var swing := create_tween()
	swing.tween_property(_flap, "rotation:x", -1.1, 0.15)
	swing.tween_interval(0.2)
	swing.tween_property(_flap, "rotation:x", 0.0, 0.2)
	if fallen.is_empty():
		return
	LabTalksFood.serve(player, LabTalksFood.new(fallen))
	fallen = ""
	_show()


func _show() -> void:
	if _in_hatch != null:
		_in_hatch.queue_free()
		_in_hatch = null
	if not fallen.is_empty():
		_in_hatch = part(LabTalksFood.shape(fallen, 1.0), HATCH + Vector3(0, -0.08, 0.0))
		_in_hatch.rotation.y = 0.2
	_flap_handle.prompt = "Push the flap" if fallen.is_empty() else "Take the " + String(LabTalksFood.FOODS[fallen].name).to_lower()
	_slot.prompt = "Put in a nickel"
