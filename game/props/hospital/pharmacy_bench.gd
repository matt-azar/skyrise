class_name HospitalPharmacyBench
extends Prop
## The compounding bench. A prescription is pinned up at its left end and its parts laid
## out, and then the work goes along the bench: weigh, grind, pour, stir, and press, fold,
## spread or bottle. It can be left at any step and taken up again. Nothing can be
## spoiled: a medicine that is a little off gets a second label.

const TOP := 0.92
const BALANCE := Vector3(-1.12, TOP, -0.02)
const MORTAR := Vector3(-0.3, TOP, 0.02)
const GLASS := Vector3(0.5, TOP, 0.0)
const BOTTLE := Vector3(0.86, TOP, 0.02)
const PRESS := Vector3(1.4, TOP, -0.03)
const SLAB := Vector3(2.08, TOP, 0.02)
const ARM := 0.17
const POUR := 0.95 ## Measures in a second.
const MARK := 0.024 ## Height of one measure in the graduate.
const LOZENGES := 6
const PAPERS := 3
const STROKES := 12
const PRACTICE := {"name": "Sugar Water", "form": "liquid", "color": "#e9dcb8", "directions": "", "parts": {"sugar": 2, "distilled water": 4}}
const VIEWS: Dictionary[String, Array] = {
	"weigh": [Vector3(-1.12, TOP + 0.42, 0.62), Vector3(-1.12, TOP + 0.17, 0)],
	"grind": [Vector3(-0.3, TOP + 0.46, 0.36), Vector3(-0.3, TOP + 0.06, 0.01)],
	"pour": [Vector3(0.5, TOP + 0.3, 0.52), Vector3(0.5, TOP + 0.15, 0)],
	"stir": [Vector3(0.5, TOP + 0.4, 0.46), Vector3(0.5, TOP + 0.12, 0)],
	"press": [Vector3(1.44, TOP + 0.44, 0.6), Vector3(1.44, TOP + 0.13, 0)],
	"fold": [Vector3(2.08, TOP + 0.5, 0.34), Vector3(2.08, TOP, 0.0)],
	"spread": [Vector3(2.08, TOP + 0.5, 0.38), Vector3(2.08, TOP, 0.0)],
	"bottle": [Vector3(0.74, TOP + 0.34, 0.58), Vector3(0.74, TOP + 0.13, 0)],
}

var job := "" ## A medicine's id, "practice", or "".
var is_visitors := false
var have: Array[String] = []
var amounts: Dictionary = {}
var at := 0 ## Which step comes next.

var _station: PropStation
var _bench: Interactable
var _sheet: Node3D
var _parts: Node3D
var _beam: Node3D
var _pans: Array[Node3D] = []
var _weights: Array[Node3D] = []
var _is_on: Array[bool] = [false, false, false]
var _load := 0.0 # What is in the pan or added to the graduate in this step.
var _tilt := 0.0
var _swing := 0.0
var _heap: MeshInstance3D
var _stream: MeshInstance3D
var _pourer: Node3D
var _powder: MeshInstance3D
var _grains: MultiMeshInstance3D
var _pestle: Node3D
var _rod: Node3D
var _hand := Vector2(0.6, 0)
var _motion := Vector2.ZERO
var _effort := 0.0
var _turn := 0.0
var _count := 0
var _layers: Array[MeshInstance3D] = []
var _bottle: Node3D
var _in_bottle: MeshInstance3D
var _cork: Node3D
var _lever: Node3D
var _made: Array[MeshInstance3D] = []
var _paper: Node3D
var _flaps: Array[Node3D] = []
var _folded := 0
var _done_papers: Array[MeshInstance3D] = []
var _blob: MeshInstance3D
var _spatula: Node3D
var _side := 0
var _pouring: AudioStreamPlayer3D
var _grinding: AudioStreamPlayer3D
var _busy := false # Between two steps.


func _ready() -> void:
	remember()
	_make_balance()
	_make_mortar()
	await FloorManager.breathe(self)
	_make_glass()
	_make_press()
	_make_slab()
	_sheet = pivot(Vector3(-2.12, TOP + 0.16, -0.05))
	_sheet.rotation.x = -0.2
	_parts = pivot(Vector3(-1.72, TOP + 0.012, 0.03))
	_pouring = loop("loop_pour", GLASS + Vector3(0, 0.3, 0), -12.0, 7.0)
	_grinding = loop("loop_hospital_pharmacy_grind", MORTAR, -40.0, 7.0)
	_bench = handle("Practice at the bench", Vector3(5.0, 0.46, 0.5), Vector3(0, TOP + 0.22, 0.02), _use)
	_bench.name = "Bench"
	_station = station("Work at the bench", "", Vector3(0.5, 0.4, 0.3), Vector3(-1.12, TOP + 0.2, 0.1), VIEWS["weigh"][0], VIEWS["weigh"][1])
	_station.collision_layer = 0 # The bench itself is what the player uses.
	_station.field_of_view = 52.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_on_began)
	_station.finished.connect(_on_finished)
	_set_out()


func capture() -> Dictionary:
	return {"job": job, "visitors": is_visitors, "have": have, "amounts": amounts, "at": at}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	job = String(saved.get("job", ""))
	if job != "practice" and Hospital.medicine(job).is_empty():
		job = ""
	is_visitors = bool(saved.get("visitors", false))
	have.clear()
	for each: Variant in saved.get("have", []):
		have.append(String(each))
	amounts = (saved.get("amounts", {}) as Dictionary).duplicate()
	at = clampi(int(saved.get("at", 0)), 0, maxi(0, steps().size() - 1))
	_set_out()


func about() -> Dictionary:
	return PRACTICE if job == "practice" else Hospital.medicine(job)


## What there is to do for this medicine: [[what, part, how much], ...].
func steps() -> Array[Array]:
	var all: Array[Array] = []
	if job.is_empty():
		return all
	var parts: Dictionary = about().parts
	var form := String(about().form)
	for part_of: String in parts:
		if not HospitalPharmacy.is_wet(part_of):
			all.append(["weigh", part_of, float(parts[part_of])])
	if not all.is_empty():
		all.append(["grind", "", 0.0])
	for part_of: String in parts:
		if HospitalPharmacy.is_wet(part_of):
			all.append(["pour", part_of, float(parts[part_of])])
	if form in ["liquid", "drops"]:
		all.append(["stir", "", 0.0])
	all.append([{"lozenges": "press", "powders": "fold", "ointment": "spread"}.get(form, "bottle"), "", 0.0])
	return all


## Parts of the prescription that nobody has fetched yet.
func missing() -> Array[String]:
	var gone: Array[String] = []
	if job.is_empty() or job == "practice":
		return gone
	for part_of: String in about().parts:
		if not part_of in have:
			gone.append(part_of)
	return gone


func now() -> String:
	var all := steps()
	return String(all[at][0]) if at < all.size() else ""


# --- Coming to the bench

func _use(player: Player) -> void:
	var rx := HospitalThings.carried(self, "hospital_rx")
	if not rx.is_empty():
		var slip := Hands.of(player).give()
		pin_up(rx, bool(slip.data.get("visitor", false)) or String(slip.data.get("patient", "")) == "visitor")
		slip.queue_free()
	var dish := Hands.of(player).item as HospitalPharmacyParts
	if dish != null and not job.is_empty() and job != "practice":
		lay_out(dish.parts)
		Hands.of(player).discard()
	if job.is_empty() and dish != null:
		Captions.say(self, "Good ingredients, and no prescription. There are some on the spike.")
		return
	var gone := missing()
	if not gone.is_empty():
		Captions.say(self, "%s. Still wanted: %s." % [about().name, ", ".join(PackedStringArray(gone))], 5.0)
		return
	_station.use(player)


func pin_up(id: String, own := false) -> void:
	job = id
	is_visitors = own
	at = 0
	amounts.clear()
	have.clear()
	sound("hospital_pharmacy_card", _sheet.position, -4.0)
	_set_out()


func lay_out(parts: Array[String]) -> void:
	var used := 0
	for each: String in parts:
		if (about().parts as Dictionary).has(each) and not each in have:
			have.append(each)
			used += 1
	sound("hospital_pharmacy_set", _parts.position, -6.0, 1.2)
	if used < parts.size():
		Captions.say(self, "What was not needed goes back in its drawer. It knows the way.")
	_set_out()


func _on_began() -> void:
	if job.is_empty():
		pin_up("practice")
		Captions.say(self, "Nobody has ordered anything. Sugar water, then, for practice.")
	elif not missing().is_empty():
		Captions.say(self, "Still wanted: %s." % ", ".join(PackedStringArray(missing())))
		_station.leave.call_deferred()
		return
	_begin_step()


func _on_finished() -> void:
	_quiet()
	_busy = false
	if job == "practice":
		job = ""
	_load = 0.0
	_set_out()


func _begin_step() -> void:
	_busy = false
	_load = 0.0
	_effort = 0.0
	_count = 0
	_folded = 0
	_side = 0
	_is_on = [false, false, false]
	_set_out()
	var step: Array = steps()[at]
	var view: Array = VIEWS[step[0]]
	var goal := Transform3D(Basis.looking_at((view[1] as Vector3) - (view[0] as Vector3)), view[0] as Vector3)
	if _station.view.position.distance_to((view[0] as Vector3) - _station.position) > 0.01:
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_station.view, "transform", Transform3D(goal.basis, goal.origin - _station.position), 0.6)
	match String(step[0]):
		"weigh":
			_station.say_hint("%s: %d     [1] [2] [3]  Weights     [Space]  Pour     [S]  Take back     [W]  Tip it out" % [String(step[1]).capitalize(), int(step[2])])
		"grind":
			_station.say_hint("Grind it: circle with the mouse, or hold [Space]")
		"pour":
			_station.say_hint("%s: %d more, up to line %d     [Space]  Pour     [S]  Take back     [W]  Next" % [String(step[1]).capitalize(), int(step[2]), roundi(_poured() + float(step[2]))])
		"stir":
			_station.say_hint("Stir it: circle with the mouse, or hold [Space]")
		"press":
			_station.say_hint("[Space]  Pull the lever, once for each lozenge")
		"fold":
			_station.say_hint("[A]  Fold the left side")
		"spread":
			_station.say_hint("[A] [D]  Work it back and forth on the marble")
		"bottle":
			_station.say_hint("[Space]  Hold to fill the bottle")


func _next() -> void:
	if _busy:
		return
	_busy = true
	_quiet()
	at += 1
	await get_tree().create_timer(0.7, false).timeout
	if not _station.in_use() or not _busy:
		_busy = false
		return
	_begin_step()


# --- Working

func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_motion += (event as InputEventMouseMotion).screen_relative * 0.006
		return
	if _busy or not _station._armed:
		return
	match now():
		"weigh":
			var which := Captions.picked(event)
			if which >= 0 and which < 3:
				set_weight(which, not _is_on[which])
			elif event.is_action_pressed(&"forward"):
				tip()
		"pour":
			if event.is_action_pressed(&"forward"):
				tip()
		"press":
			if event.is_action_pressed(&"fire") and not event.is_echo():
				press()
		"fold":
			for i: int in 3:
				if event.is_action_pressed([&"left", &"right", &"forward"][i]) and _folded == i:
					fold()
					break
		"spread":
			if event.is_action_pressed(&"left"):
				stroke(-1)
			elif event.is_action_pressed(&"right"):
				stroke(1)
		"bottle":
			if event.is_action_pressed(&"fire") and _load >= 1.0 and not event.is_echo():
				push_cork()


func _process(delta: float) -> void:
	if not _station.in_use():
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null and player.target == _bench:
			_bench.prompt = _prompt(player)
		return
	var held := _station.is_held() and not _busy
	var back := _station.stick().y > 0.5 and not _busy
	match now():
		"weigh":
			_weigh(delta, held, back)
		"pour":
			_fill(delta, held, back)
		"grind", "stir":
			_circle(delta, held)
		"bottle":
			_empty(delta, held)
	_motion = Vector2.ZERO


func _prompt(player: Player) -> String:
	if not HospitalThings.carried(self, "hospital_rx").is_empty():
		return "Pin up the prescription"
	if job.is_empty():
		return "Practice at the bench"
	if Hands.of(player).item is HospitalPharmacyParts:
		return "Lay out the parts"
	if missing().is_empty():
		return ("Begin the " if at == 0 else "Go on with the ") + String(about().name).to_lower()
	return "See what is still wanted"


func set_weight(which: int, on: bool) -> void:
	_is_on[which] = on
	sound("hospital_pharmacy_weight", BALANCE, -6.0, 1.15 - which * 0.13)
	_rest_weights()


func _on_pan() -> float:
	return (1.0 if _is_on[0] else 0.0) + (2.0 if _is_on[1] else 0.0) + (3.0 if _is_on[2] else 0.0)


func _weigh(delta: float, held: bool, back: bool) -> void:
	if held and _load < 7.0:
		_load += POUR * delta
	elif back:
		_load = maxf(0.0, _load - POUR * delta)
	_flow(held and _load < 7.0, BALANCE + Vector3(ARM, 0.24, 0.0), BALANCE + Vector3(ARM, 0.1, 0), String(steps()[at][1]))
	var goal := clampf((_load - _on_pan()) * 0.13, -0.3, 0.3)
	if absf(_load - _on_pan()) < 0.13:
		goal = 0.0
	_swing += ((goal - _tilt) * 42.0 - _swing * 3.6) * delta
	var before := _tilt
	_tilt = clampf(_tilt + _swing * delta, -0.34, 0.34)
	if signf(before) != signf(_tilt) and absf(_swing) > 0.12:
		sound("hospital_pharmacy_tick", BALANCE + Vector3(0, 0.3, 0), -18.0)
	_hang()
	_heap.visible = _load > 0.02
	_heap.scale = Vector3.ONE * pow(_load / 4.0, 0.34) if _load > 0.02 else Vector3.ONE * 0.01


## Whether the beam is level with something on both sides.
func is_level() -> bool:
	return _load > 0.2 and absf(_load - _on_pan()) < 0.13


## Accepts what was measured, whatever it is, and goes on.
func tip() -> void:
	var step: Array = steps()[at]
	if _load < 0.15:
		Captions.say(self, "Pour some out first.")
		return
	amounts[step[1]] = _load
	if step[0] == "weigh":
		sound("hospital_pharmacy_scoop", MORTAR, -5.0)
		var good := absf(_load - float(step[2])) < 0.3
		Captions.say(self, "Level, and right. Into the mortar." if good and is_level() else "Into the mortar." if good else "Into the mortar. Near enough to be kind.")
	else:
		sound("hospital_pharmacy_drop", GLASS, -8.0)
	_load = 0.0
	_next()


func _poured() -> float:
	var whole := 0.0
	for step: Array in steps().slice(0, at):
		if step[0] == "pour":
			whole += float(amounts.get(step[1], step[2]))
	return whole


func _fill(delta: float, held: bool, back: bool) -> void:
	var room := 9.0 - _poured()
	if held and _load < room:
		_load += POUR * 0.9 * delta
	elif back:
		_load = maxf(0.0, _load - POUR * delta)
	var surface := GLASS + Vector3(0, 0.03 + (_poured() + _load) * MARK, 0)
	_flow(held and _load < room, GLASS + Vector3(0, 0.33, 0), surface, String(steps()[at][1]))
	_show_layers()


## Shows a scoop or a cup tipped over a place and what falls from it.
func _flow(on: bool, from: Vector3, to: Vector3, what: String) -> void:
	_stream.visible = on
	_pourer.visible = not _busy
	_pourer.position = from + Vector3(0.028, 0.012, 0)
	_pourer.rotation.z = lerpf(_pourer.rotation.z, 1.25 if on else 0.35, 0.18)
	if on:
		_stream.position = (from + to) / 2.0
		_stream.scale = Vector3(1, from.y - to.y, 1)
		(_stream.mesh as CylinderMesh).material = Blocks.material("#%s r0.3" % HospitalPharmacy.part_color(what).to_html(false))
	_pouring.position = to
	_pouring.pitch_scale = 1.0 + 0.05 * _load if HospitalPharmacy.is_wet(what) else 1.9
	if on and not _pouring.playing:
		_pouring.play()
	elif not on and _pouring.playing:
		_pouring.stop()


## Grinding and stirring: the hand goes round, by mouse, stick or by itself.
func _circle(delta: float, held: bool) -> void:
	var stirs := now() == "stir"
	var was := _hand
	var stick := _station.stick()
	if held:
		_turn += delta * 7.0
		_hand = _hand.lerp(Vector2(cos(_turn), sin(_turn)) * 0.75, 1.0 - exp(-14.0 * delta))
	elif stick != Vector2.ZERO:
		_hand = _hand.move_toward(stick * 0.85, 6.0 * delta)
	else:
		_hand = (_hand + _motion).limit_length(1.0)
	var moved := was.distance_to(_hand)
	if not _busy:
		_effort = minf(1.0, _effort + moved / (26.0 if stirs else 34.0))
	var quick := clampf(moved / maxf(delta, 0.001) / 6.0, 0.0, 1.0)
	_grinding.volume_db = linear_to_db(clampf(quick, 0.001, 1.0)) - (16.0 if stirs else 7.0)
	_grinding.pitch_scale = 2.0 if stirs else 0.85 + 0.35 * _effort
	_grinding.position = GLASS if stirs else MORTAR
	if not _grinding.playing:
		_grinding.play()
	if stirs:
		_place_rod()
		_show_layers()
	else:
		_place_pestle()
		_show_powder()
	if _effort >= 1.0 and not _busy:
		_grinding.stop()
		sound("hospital_pharmacy_note", MORTAR, -10.0, 1.5)
		Captions.say(self, "One color all the way through." if stirs else "Fine as flour.")
		_next()


func press() -> void:
	if _count >= LOZENGES or (_lever.has_meta(&"busy") and bool(_lever.get_meta(&"busy"))):
		return
	_lever.set_meta(&"busy", true)
	sound("hospital_pharmacy_press", PRESS, -4.0, 1.0 + 0.03 * _count)
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_lever, "rotation:x", 0.75, 0.16)
	tween.tween_callback(func() -> void:
		_made[_count].show()
		_made[_count].position = PRESS + Vector3(0, 0.05, 0.08)
		create_tween().set_trans(Tween.TRANS_QUAD).tween_property(_made[_count], "position", _rest_of(_count), 0.24)
		_count += 1)
	tween.tween_property(_lever, "rotation:x", -0.35, 0.26)
	tween.tween_callback(func() -> void:
		_lever.set_meta(&"busy", false)
		if _count >= LOZENGES:
			_finish_job())


func fold() -> void:
	sound("hospital_pharmacy_card", SLAB, -6.0, 1.0 + 0.1 * _folded)
	var flap := _flaps[_folded]
	_folded += 1
	var goal: Vector3 = [Vector3(0, 0, -PI * 0.97), Vector3(0, 0, PI * 0.95), Vector3(PI * 0.94, 0, 0)][_folded - 1]
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(flap, "rotation", goal, 0.24)
	if _folded < 3:
		_station.say_hint(["", "[D]  Fold the right side", "[W]  Tuck the end in"][_folded])
		return
	_busy = true
	tween.tween_interval(0.2)
	tween.tween_callback(func() -> void:
		_busy = false
		_done_papers[_count].show()
		_count += 1
		_folded = 0
		for each: Node3D in _flaps:
			each.rotation = Vector3.ZERO
		if _count >= PAPERS:
			_paper.hide()
			_finish_job()
		else:
			_station.say_hint("[A]  Fold the left side     %d of %d done" % [_count, PAPERS]))


func stroke(way: int) -> void:
	if way == _side or _count >= STROKES:
		return
	_side = way
	_count += 1
	sound("hospital_pharmacy_spread", SLAB, -8.0, randf_range(0.93, 1.07))
	var part_done := float(_count) / STROKES
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_spatula, "position:x", SLAB.x + way * 0.1, 0.16)
	_blob.scale = Vector3(1.0 + 0.55 * sin(part_done * PI), 1.0 - 0.45 * sin(part_done * PI), 1.0 + 0.3 * sin(part_done * PI))
	_blob.position.x = SLAB.x + way * 0.02
	_set_color(_blob, HospitalPharmacy.part_color("lanolin").lerp(Color(String(about().color)), part_done), 0.35)
	if _count >= STROKES:
		_finish_job()


func _empty(delta: float, held: bool) -> void:
	if _load < 1.0:
		if held:
			_load = minf(1.0, _load + 0.42 * delta)
		_flow(held, BOTTLE + Vector3(0, 0.25, 0), BOTTLE + Vector3(0, 0.02 + 0.1 * _load, 0), "")
		if held:
			(_stream.mesh as CylinderMesh).material = Blocks.material(String(about().color) + " r0.1")
		if _load >= 1.0:
			_quiet()
			sound("hospital_pharmacy_note", BOTTLE, -10.0, 1.25)
			_station.say_hint("[Space]  Push the cork home")
			_cork.show()
	_in_bottle.scale.y = maxf(0.01, _load)
	_in_bottle.position.y = 0.006 + 0.05 * _load
	_in_bottle.visible = _load > 0.02
	_show_layers(1.0 - _load)


func push_cork() -> void:
	if _count >= 3 or _busy:
		return
	_count += 1
	sound("hospital_pharmacy_cork", BOTTLE, -4.0, 0.9 + 0.12 * _count)
	create_tween().set_trans(Tween.TRANS_QUAD).tween_property(_cork, "position:y", 0.185 - 0.013 * _count, 0.09)
	if _count >= 3:
		_finish_job()


## Hands over the medicine without its label.
func _finish_job() -> void:
	if _busy:
		return
	_busy = true
	_quiet()
	await get_tree().create_timer(0.7, false).timeout
	_busy = false
	if not _station.in_use():
		return
	var player := _station.player
	var id := job
	var off := how_off()
	var own := is_visitors
	job = ""
	is_visitors = false
	at = 0
	amounts.clear()
	have.clear()
	_station.leave()
	if id == "practice":
		var glass := Held.new(&"hospital_pharmacy_practice", "Sugar water", Vector3(0.07, 0.11, 0.07))
		cylinder(0.031, 0.1, Vector3(0, 0.05, 0), "glass", glass)
		cylinder(0.028, 0.066, Vector3(0, 0.036, 0), "#e9dcb8 r0.08 a0.7", glass)
		glass.verb = "Drink"
		glass.on_use = func(by: Player) -> void:
			Sounds.play(by, "greenhouse_sip", Vector3(0, 1.5, 0), -4.0)
			Captions.say(by, "Sweet. Medicinally, nothing. You feel slightly better anyway.")
			Hands.of(by).discard()
		Hands.of(player).take(glass)
		return
	var plain := HospitalThings.make("hospital_medicine:" + id)
	plain.id = "hospital_pharmacy_plain:" + id
	plain.title = String(about_of(id).name) + ", no label"
	for child: Node in plain.get_children():
		if child is Label3D:
			child.queue_free()
	plain.data["off"] = off
	plain.data["visitor"] = own
	Hands.of(player).take(plain)
	Captions.say(self, "Made up. Now a label, at the typewriter on Mr. Lindqvist's desk.", 4.5)


func about_of(id: String) -> Dictionary:
	return Hospital.medicine(id)


## What Lindqvist would say about how it was measured, or "".
func how_off() -> String:
	var parts: Dictionary = about().parts
	var worst := 0.0
	var said := ""
	for part_of: String in parts:
		var by := (float(amounts.get(part_of, parts[part_of])) - float(parts[part_of])) / float(parts[part_of])
		if absf(by) > 0.2 and absf(by) > worst:
			worst = absf(by)
			said = ("GENEROUS WITH THE %s." if by > 0.0 else "SHY WITH THE %s.") % part_of.to_upper()
	return said


# --- What it all looks like

func _quiet() -> void:
	_stream.hide()
	_pourer.hide()
	_pouring.stop()
	_grinding.stop()


## Puts everything where it belongs for the step that comes next.
func _set_out() -> void:
	if _station == null:
		return
	var step := now()
	_quiet()
	_write_sheet()
	for old: Node in _parts.get_children():
		old.queue_free()
	var weighed: Array[String] = []
	for each: Array in steps().slice(0, at):
		weighed.append(String(each[1]))
	var shown := 0
	var laid: Array[String] = ["sugar", "distilled water"]
	if job != "practice":
		laid = have
	for each: String in laid:
		if not each in weighed:
			HospitalPharmacyParts.lay(_parts, each, Vector3((shown % 3 - 1) * 0.095, 0, 0.05 - shown / 3 * 0.1), 1.25)
			shown += 1
	Blocks.light_from_probes(_parts)
	_rest_weights()
	_tilt = 0.0
	_swing = 0.0
	_hang()
	_heap.hide()
	if step == "weigh":
		_set_color(_heap, HospitalPharmacy.part_color(String(steps()[at][1])), 0.9)
	_show_powder()
	_place_pestle()
	_show_layers()
	_rod.visible = true
	if step == "stir":
		_place_rod()
	else:
		_rod.transform = Transform3D(Basis(Vector3.BACK, 1.45), GLASS + Vector3(-0.15, 0.012, 0.13))
	var bottling := step == "bottle"
	_in_bottle.hide()
	_cork.visible = not bottling
	_cork.position = Vector3(0, 0.185, 0)
	if not bottling:
		_cork.position = Vector3(0.075, 0.012, 0.05)
	elif not about().is_empty():
		_set_color(_in_bottle, Color(String(about().color)), 0.08)
	for each: MeshInstance3D in _made:
		each.hide()
	if step == "press":
		for each: MeshInstance3D in _made:
			_set_color(each, Color(String(about().color)), 0.7)
	_lever.rotation.x = -0.35
	_paper.visible = step == "fold"
	for flap: Node3D in _flaps:
		flap.rotation = Vector3.ZERO
	for each: MeshInstance3D in _done_papers:
		each.hide()
	_blob.visible = step == "spread"
	_blob.scale = Vector3.ONE
	_blob.position.x = SLAB.x
	_spatula.position = SLAB + (Vector3(0.1, 0.03, 0.0) if step == "spread" else Vector3(0.24, 0.012, 0.06))


func _write_sheet() -> void:
	for old: Node in _sheet.get_children():
		old.queue_free()
	if job.is_empty():
		return
	box(Vector3(0.21, 0.28, 0.0014), Vector3.ZERO, "#ece4cc r0.9", _sheet)
	words("Rx", 0.036, Vector3(-0.075, 0.115, 0.002), HospitalPharmacy.INK, "serif_italic", _sheet)
	var title := words(HospitalPharmacy.broken(about().name), 0.019, Vector3(0.018, 0.1, 0.002), HospitalPharmacy.INK, "typed", _sheet)
	title.line_spacing = -8.0
	var y := 0.05
	for part_of: String in about().parts:
		var got := job == "practice" or part_of in have
		var line := words("%d  %s" % [int(about().parts[part_of]), part_of], 0.0165, Vector3(-0.088, y, 0.002), Color("25356b"), "typed", _sheet)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		if got:
			words("x", 0.024, Vector3(0.092, y + 0.002, 0.002), Color("b03028"), "hand", _sheet)
		y -= 0.028
	var form := {"lozenges": "Press in lozenges.", "powders": "Fold in papers.", "ointment": "Work on the marble.", "drops": "Stir, and bottle small."}.get(String(about().form), "Stir, and bottle.") as String
	words(form, 0.021, Vector3(0, -0.075, 0.002), HospitalPharmacy.INK, "hand", _sheet)
	words("E. Farrow, M.D." if job != "practice" else "no one, M.D.", 0.022, Vector3(0.02, -0.112, 0.002), Color("25356b"), "script", _sheet)


func _rest_weights() -> void:
	for i: int in 3:
		var goal := BALANCE + Vector3(-0.3 + i * 0.055, 0.0, 0.13)
		if _weights[i].get_parent() != self and not _is_on[i]:
			_weights[i].reparent(self, false)
			_weights[i].position = goal
		elif _is_on[i] and _weights[i].get_parent() == self:
			_weights[i].reparent(_pans[0], false)
			_weights[i].position = [Vector3(-0.024, 0.004, 0.018), Vector3(0.024, 0.004, 0.012), Vector3(0, 0.004, -0.022)][i]
		elif not _is_on[i]:
			_weights[i].position = goal


func _hang() -> void:
	_beam.rotation.z = -_tilt
	for side: int in 2:
		var out := (side * 2 - 1) * ARM
		_pans[side].position = _beam.position + Vector3(out * cos(_tilt), -out * sin(_tilt) - 0.2, 0)


func _show_powder() -> void:
	var ready := false
	var color := Color.BLACK
	var whole := 0.0
	for step: Array in steps().slice(0, at):
		if step[0] == "weigh":
			ready = true
			var much := float(amounts.get(step[1], step[2]))
			color += HospitalPharmacy.part_color(step[1]) * much
			whole += much
		elif step[0] in ["pour", "stir"] or (step[0] == "grind" and now() in ["press", "fold", "spread"]):
			ready = false
	_powder.visible = ready
	_grains.visible = ready and now() in ["weigh", "grind"]
	if not ready:
		return
	color /= whole
	color.a = 1.0
	_set_color(_powder, color.lerp(Color.WHITE, 0.12 * snappedf(_effort, 0.1) if now() == "grind" else 0.0), 0.95)
	_powder.scale = Vector3(1, 0.7 + 0.05 * whole, 1)
	var coarse := 1.0 - _effort if now() == "grind" else 1.0
	for i: int in _grains.multimesh.instance_count:
		var turn := i * 2.4 + _turn * 0.12
		var out := sqrt(float(i) / _grains.multimesh.instance_count) * 0.043
		_grains.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(i, i * 2, 0)).scaled(Vector3.ONE * maxf(0.05, coarse * (0.6 + 0.4 * sin(i * 1.7)))), MORTAR + Vector3(cos(turn) * out, 0.054 - out * 0.12, sin(turn) * out)))
	_grains.material_override = Blocks.material("#%s r0.9" % color.darkened(0.18).to_html(false))


func _place_pestle() -> void:
	if now() == "grind" and _station.in_use():
		var foot := MORTAR + Vector3(_hand.x * 0.03, 0.05, _hand.y * 0.03)
		var head := MORTAR + Vector3(_hand.x * 0.075, 0.2, _hand.y * 0.075 - 0.01)
		_pestle.transform = Transform3D(_along(head - foot), foot)
	else:
		_pestle.transform = Transform3D(_along(Vector3(0.09, 0.115, -0.02)), MORTAR + Vector3(0.0, 0.045, 0))


func _place_rod() -> void:
	var foot := GLASS + Vector3(_hand.x * 0.018, 0.03, _hand.y * 0.018)
	var head := GLASS + Vector3(_hand.x * 0.03, 0.31, _hand.y * 0.03)
	_rod.transform = Transform3D(_along(head - foot), foot)


static func _along(way: Vector3) -> Basis:
	var up := way.normalized()
	var side := up.cross(Vector3.FORWARD).normalized()
	return Basis(side, up, side.cross(up))


## The graduate's layers, one for each part, which stirring makes one color.
func _show_layers(left := 1.0) -> void:
	var all := steps()
	var here := now()
	var shown := 0
	var base := 0.012
	var mixed := _effort if here == "stir" else 1.0 if here == "bottle" else 0.0
	var form := String(about().get("form", ""))
	if here in ["press", "fold", "spread"]:
		left = 0.0
	for i: int in mini(at + 1, all.size()):
		if all[i][0] != "pour" or shown >= _layers.size():
			continue
		var much := _load if i == at else float(amounts.get(all[i][1], all[i][2]))
		var tall := much * MARK * left
		var layer := _layers[shown]
		shown += 1
		layer.visible = tall > 0.0005
		if not layer.visible:
			continue
		layer.scale = Vector3(1, tall, 1)
		layer.position = GLASS + Vector3(0, base + tall / 2.0, 0)
		base += tall
		var goal := Color(String(about().color)) if form in ["liquid", "drops"] else HospitalPharmacy.part_color(all[i][1])
		(layer.mesh as CylinderMesh).material = Blocks.material("#%s r0.08" % HospitalPharmacy.part_color(all[i][1]).lerp(goal, snappedf(mixed, 0.05)).to_html(false))
	for i: int in range(shown, _layers.size()):
		_layers[i].hide()


func _set_color(node: MeshInstance3D, color: Color, rough: float) -> void:
	node.material_override = Blocks.material("#%s r%s" % [color.to_html(false), rough])


func _rest_of(which: int) -> Vector3:
	return PRESS + Vector3(0.24 + (which % 2) * 0.05, 0.022, 0.03 + which / 2 * 0.045)


func _make_balance() -> void:
	var brass := HospitalPharmacy.BRASS
	part(HospitalPharmacy.joined({
		HospitalPharmacy.WOOD: [[Blocks.rounded_mesh(Vector3(0.46, 0.045, 0.2), 0.006, HospitalPharmacy.WOOD), Vector3(0, 0.0225, 0)]],
		brass: [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.034, 0.01), Vector2(0.013, 0.022), Vector2(0.009, 0.05), Vector2(0.014, 0.06), Vector2(0.008, 0.075), Vector2(0.0075, 0.24), Vector2(0.015, 0.252), Vector2(0.008, 0.264), Vector2(0.008, 0.29), Vector2(0, 0.292)]), null, 16), Vector3(0, 0.045, -0.02)],
			[Shapes.prism(PackedVector2Array([Vector2(-0.035, 0.012), Vector2(0, 0), Vector2(0.035, 0.012), Vector2(0.03, 0.03), Vector2(-0.03, 0.03)]), 0.002, null), Vector3(0, 0.15, -0.006)],
			[Shapes.sphere(Vector3(0.018, 0.016, 0.018), null, 10), Vector3(0, 0.022, 0.104)]],
		"#23211f r0.5": [[Blocks.box_mesh(Vector3(0.0014, 0.008, 0.001), "#23211f r0.5"), Vector3(0, 0.158, -0.0045)]],
	}), BALANCE)
	_beam = pivot(BALANCE + Vector3(0, 0.335, -0.02))
	part(HospitalPharmacy.joined({brass: [
		[Shapes.tube(PackedVector3Array([Vector3(-ARM, 0, 0), Vector3(-0.09, 0.012, 0), Vector3(0, 0.017, 0), Vector3(0.09, 0.012, 0), Vector3(ARM, 0, 0)]), 0.0052, null, 8), Vector3.ZERO],
		[Shapes.tube(PackedVector3Array([Vector3(-0.1, 0.009, 0), Vector3(0, -0.014, 0), Vector3(0.1, 0.009, 0)]), 0.0032, null, 6), Vector3.ZERO],
		[Blocks.box_mesh(Vector3(0.0026, 0.165, 0.0016), brass), Vector3(0, -0.083, 0.021)],
		[Shapes.sphere(Vector3(0.02, 0.024, 0.02), null, 10), Vector3(0, 0.03, 0)]]}), Vector3.ZERO, _beam)
	for side: int in 2:
		var pan := pivot(BALANCE)
		var strings: Array = []
		for i: int in 3:
			var turn := TAU * i / 3.0 + 0.5
			strings.append([Shapes.tube(PackedVector3Array([Vector3(cos(turn) * 0.056, 0.004, sin(turn) * 0.056), Vector3(0, 0.196, 0)]), 0.0011, null, 5), Vector3.ZERO])
		strings.append([Shapes.lathe(PackedVector2Array([Vector2(0, -0.004), Vector2(0.04, 0), Vector2(0.06, 0.009), Vector2(0.058, 0.011), Vector2(0.039, 0.0025), Vector2(0, 0)]), null, 24), Vector3.ZERO])
		part(HospitalPharmacy.joined({brass: strings}), Vector3.ZERO, pan)
		_pans.append(pan)
	for i: int in 3:
		var size := 0.011 + 0.0035 * i
		var weight := pivot(BALANCE)
		part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(size, 0), Vector2(size, size * 1.7), Vector2(size * 0.4, size * 2.0), Vector2(size * 0.35, size * 2.4), Vector2(size * 0.62, size * 2.8), Vector2(0, size * 3.2)]), Blocks.material(brass), 16), Vector3.ZERO, weight)
		words(str(i + 1), 0.014, Vector3(0, size * 0.85, size + 0.0006), HospitalPharmacy.INK, "bold", weight)
		_weights.append(weight)
	_heap = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.03, 0.02), Vector2(0.01, 0.036), Vector2(0, 0.038)]), Blocks.material("#ffffff r0.9"), 16), Vector3(0, 0.003, 0), _pans[1])
	_stream = part(CylinderMesh.new(), Vector3.ZERO)
	var flow := _stream.mesh as CylinderMesh
	flow.top_radius = 0.0026
	flow.bottom_radius = 0.002
	flow.height = 1.0
	flow.radial_segments = 8
	_pourer = pivot(BALANCE)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.018, 0.002), Vector2(0.026, 0.04), Vector2(0.024, 0.04), Vector2(0.016, 0.005), Vector2(0, 0.004)]), Blocks.material("#ece9de r0.22"), 16), Vector3(0, -0.02, 0), _pourer)
	part(Shapes.tube(PackedVector3Array([Vector3(0.024, 0.014, 0), Vector3(0.05, 0.008, 0), Vector3(0.09, 0.012, 0)]), 0.004, Blocks.material("#17307f r0.22"), 8), Vector3.ZERO, _pourer)


func _make_mortar() -> void:
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.046, 0), Vector2(0.05, 0.01), Vector2(0.038, 0.022), Vector2(0.056, 0.045), Vector2(0.074, 0.085), Vector2(0.082, 0.105), Vector2(0.076, 0.107), Vector2(0.066, 0.08), Vector2(0.048, 0.05), Vector2(0.028, 0.036), Vector2(0, 0.032)]), Blocks.material("#ece9de r0.3"), 32), MORTAR)
	part(Shapes.tube(_ring(0.0755, 0.092), 0.0022, Blocks.material("#17307f r0.22"), 6), MORTAR)
	_powder = part(Shapes.sphere(Vector3(0.1, 0.03, 0.1), Blocks.material("#ffffff r0.9"), 18), MORTAR + Vector3(0, 0.043, 0))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Shapes.sphere(Vector3(0.013, 0.008, 0.01), Blocks.material("#ffffff r0.9"), 6)
	many.instance_count = 46
	_grains = MultiMeshInstance3D.new()
	_grains.multimesh = many
	add_child(_grains)
	_pestle = pivot(MORTAR)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.014, 0.003), Vector2(0.019, 0.016), Vector2(0.014, 0.034), Vector2(0.009, 0.05), Vector2(0.008, 0.075), Vector2(0.0075, 0.076)]), Blocks.material("#ece9de r0.3"), 16), Vector3.ZERO, _pestle)
	part(Shapes.lathe(PackedVector2Array([Vector2(0.0085, 0.074), Vector2(0.01, 0.1), Vector2(0.013, 0.145), Vector2(0.011, 0.165), Vector2(0, 0.17)]), Blocks.material(HospitalPharmacy.WOOD), 16), Vector3.ZERO, _pestle)


static func _ring(radius: float, y: float) -> PackedVector3Array:
	var path := PackedVector3Array()
	for i: int in 25:
		path.append(Vector3(cos(TAU * i / 24.0) * radius, y, sin(TAU * i / 24.0) * radius))
	return path


func _make_glass() -> void:
	for i: int in 4:
		var layer := part(CylinderMesh.new(), GLASS)
		var shape := layer.mesh as CylinderMesh
		shape.top_radius = 0.0335
		shape.bottom_radius = 0.0335
		shape.height = 1.0
		shape.radial_segments = 24
		_layers.append(layer)
	var clear := "#e4eef4 r0.03 a0.22"
	var tall := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.056, 0.006), Vector2(0.037, 0.011), Vector2(0.036, 0.262), Vector2(0.041, 0.27)]), Blocks.material(clear), 32), GLASS)
	tall.sorting_offset = 0.1
	var marks: Array = []
	for i: int in range(1, 10):
		var long := 0.024
		var arc := PackedVector3Array()
		for k: int in 7:
			var turn := PI / 2.0 + (k - 3) * long * 7.0
			arc.append(Vector3(cos(turn) * 0.0368, 0.012 + i * MARK, sin(turn) * 0.0368))
		marks.append([Shapes.tube(arc, 0.0007, null, 4), Vector3.ZERO])
		if i <= 8:
			var number := words(str(i), 0.013, GLASS + Vector3(0.024, 0.0185 + i * MARK, 0.0295), Color("17307f"), "typed")
			number.rotation.y = 0.65
	part(HospitalPharmacy.joined({"#17307f r0.4": marks}), GLASS)
	_rod = pivot(GLASS)
	part(Shapes.tube(PackedVector3Array([Vector3.ZERO, Vector3(0, 0.29, 0)]), 0.0034, Blocks.material("#dfeaf0 r0.05"), 8), Vector3.ZERO, _rod)
	_bottle = pivot(BOTTLE)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.006), Vector2(0.038, 0.115), Vector2(0.03, 0.135), Vector2(0.0145, 0.148), Vector2(0.0145, 0.166), Vector2(0.019, 0.169), Vector2(0.019, 0.176), Vector2(0.0135, 0.176)]), Blocks.material("#1b3fb0 r0.06 a0.45"), 28), Vector3.ZERO, _bottle)
	_in_bottle = cylinder(0.034, 0.1, Vector3(0, 0.05, 0), "#ffffff r0.08", _bottle)
	_cork = pivot(Vector3(0, 0.185, 0), _bottle)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, -0.012), Vector2(0.0115, -0.012), Vector2(0.0155, 0.014), Vector2(0, 0.014)]), Blocks.material("#b08a5a r0.9"), 14), Vector3.ZERO, _cork)


func _make_press() -> void:
	var iron := "#23304f r0.4 m0.3"
	var brass := HospitalPharmacy.BRASS
	part(HospitalPharmacy.joined({
		iron: [[Blocks.rounded_mesh(Vector3(0.2, 0.022, 0.22), 0.007, iron), Vector3(0, 0.011, 0.01)],
			[Blocks.rounded_mesh(Vector3(0.05, 0.22, 0.045), 0.01, iron), Vector3(0, 0.12, -0.07)],
			[Blocks.rounded_mesh(Vector3(0.056, 0.045, 0.16), 0.01, iron), Vector3(0, 0.222, -0.01)]],
		brass: [[Blocks.cylinder_mesh(Vector3(0.07, 0.016, 0.07), brass), Vector3(0, 0.03, 0.03)], [Blocks.cylinder_mesh(Vector3(0.03, 0.07, 0.03), brass), Vector3(0, 0.17, 0.03)],
			[Blocks.box_mesh(Vector3(0.1, 0.026, 0.002), brass), Vector3(0, 0.222, 0.0712)],
			[Blocks.cylinder_mesh(Vector3(0.16, 0.006, 0.16), brass), Vector3(0.265, 0.004, 0.07)], [Shapes.tube(_ring(0.08, 0.01), 0.004, null, 6), Vector3(0.265, 0, 0.07)]],
	}), PRESS)
	words("PASTILLE", 0.017, PRESS + Vector3(0, 0.222, 0.0726), HospitalPharmacy.INK, "sign")
	_lever = pivot(PRESS + Vector3(0, 0.245, -0.05))
	part(HospitalPharmacy.joined({
		"#b9bcbc r0.28 m0.85": [[Shapes.tube(PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0.02, 0.12), Vector3(0, 0.03, 0.22)]), 0.007, null, 8), Vector3.ZERO]],
		"#5a1a14 r0.35": [[Shapes.sphere(Vector3(0.034, 0.034, 0.034), null, 14), Vector3(0, 0.031, 0.235)]],
	}), Vector3.ZERO, _lever)
	for i: int in LOZENGES:
		_made.append(part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.014, 0), Vector2(0.017, 0.004), Vector2(0.014, 0.008), Vector2(0, 0.0095)]), Blocks.material("#ffffff r0.7"), 14), PRESS))


func _make_slab() -> void:
	part(HospitalPharmacy.joined({"#e6e4e0 r0.18": [[Blocks.rounded_mesh(Vector3(0.38, 0.02, 0.28), 0.004, "#e6e4e0 r0.18"), Vector3(0, 0.01, 0)]]}), SLAB)
	_paper = pivot(SLAB + Vector3(0, 0.0215, 0))
	var sheet := "#f4eedc r0.9"
	box(Vector3(0.07, 0.0008, 0.13), Vector3.ZERO, sheet, _paper)
	part(Shapes.sphere(Vector3(0.036, 0.009, 0.06), Blocks.material("#d8c4a0 r0.95"), 12), Vector3(0, 0.0015, 0.005), _paper)
	for i: int in 3:
		var flap := pivot([Vector3(-0.035, 0.0006, 0), Vector3(0.035, 0.0008, 0), Vector3(0, 0.001, 0.065)][i] as Vector3, _paper)
		var size: Vector3 = [Vector3(0.05, 0.0008, 0.13), Vector3(0.05, 0.0008, 0.13), Vector3(0.07, 0.0008, 0.05)][i]
		box(size, [Vector3(-0.025, 0, 0), Vector3(0.025, 0, 0), Vector3(0, 0, 0.025)][i] as Vector3, sheet, flap)
		_flaps.append(flap)
	for i: int in PAPERS:
		var folded := rounded(Vector3(0.072, 0.006, 0.1), 0.002, SLAB + Vector3(-0.135, 0.024 + i * 0.0062, -0.02 + 0.012 * i), sheet)
		folded.rotation.y = 0.12 * (i - 1)
		_done_papers.append(folded)
	_blob = part(Shapes.sphere(Vector3(0.11, 0.03, 0.09), Blocks.material("#e4d49c r0.35"), 18), SLAB + Vector3(0, 0.026, 0))
	_spatula = pivot(SLAB)
	part(HospitalPharmacy.joined({
		"#b9bcbc r0.28 m0.85": [[Blocks.rounded_mesh(Vector3(0.026, 0.0016, 0.12), 0.0006, "#b9bcbc r0.28 m0.85"), Vector3(0, 0, 0)]],
		HospitalPharmacy.WOOD: [[Shapes.tube(PackedVector3Array([Vector3(0, 0, 0.06), Vector3(0, 0.012, 0.1), Vector3(0, 0.018, 0.16)]), 0.0085, null, 8), Vector3.ZERO]],
	}), Vector3.ZERO, _spatula)


## Goes to a moment, for pictures: a medicine at one of its steps, or the wall done
## and the sea open.
func moment(medicine: String, step := 0, done := 0.0) -> void:
	if medicine == "finished":
		var wall := HospitalPharmacyWall.of(self)
		for id: String in wall.order():
			if step == 0 or wall.home_of(id) < 13:
				wall.put(id, wall.home_of(id))
		var drawers := get_parent().get_node(^"PharmacyDrawers") as HospitalPharmacyDrawers
		for name_of: String in ["sea, the", "chamomile", "glass beads"]:
			drawers.open(drawers.find(name_of))
		return
	pin_up(medicine)
	for part_of: String in about().parts:
		have.append(part_of)
	at = step
	_begin_step()
	_load = done
	_effort = done
	if now() == "weigh":
		_is_on[mini(2, int(steps()[at][2]) - 1)] = true
		_rest_weights()
	_station.view.position = (VIEWS[now()][0] as Vector3) - _station.position
	_station.view.basis = Basis.looking_at((VIEWS[now()][1] as Vector3) - (VIEWS[now()][0] as Vector3))
