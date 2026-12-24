class_name HospitalSurgeryGas
extends Prop
## The anesthesia machine: three glass flowmeters whose bobbins dance and bubble, a
## black bag that breathes, a dial, and a mask on a hook. Counting backward from ten
## works as far as seven.

const TUBES: Array[Array] = [["OXYGEN", "#17307f r0.3"], ["AIR", "#e9e5d8 r0.3"], ["LAVENDER", "#8a6ab0 r0.3"]]
const COUNT: Array[String] = ["count_10", "count_9", "count_8", "count_7"]

var flows: Array[float] = [0.6, 0.0, 0.0]
var is_counting := false

var _knobs: Array[Node3D] = []
var _bobbins: Array[Node3D] = []
var _needle: Node3D
var _bag: Node3D
var _mask: Node3D
var _bubbles: AudioStreamPlayer3D
var _voice: Voice
var _count: Interactable
var _time := 0.0
var _drops: Array[MeshInstance3D] = []


func _ready() -> void:
	for i: int in 3:
		var x := -0.13 + i * 0.13
		var knob := pivot(Vector3(x, 1.0, 0.2))
		HospitalSurgery.add(knob, Blocks.cylinder_mesh(Vector3(0.042, 0.03, 0.042), TUBES[i][1]), Vector3.ZERO, Vector3(PI / 2, 0, 0))
		HospitalSurgery.add(knob, Blocks.box_mesh(Vector3(0.005, 0.034, 0.012), HospitalSurgery.STEEL), Vector3(0, 0.004, 0.018))
		_knobs.append(knob)
		var bobbin := pivot(Vector3(x, 1.12, 0.17))
		HospitalSurgery.add(bobbin, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.004, 0.004), Vector2(0.0125, 0.02), Vector2(0.0125, 0.026), Vector2(0, 0.027)]), Blocks.material(TUBES[i][1]), 14))
		_bobbins.append(bobbin)
		words(TUBES[i][0], 0.012, Vector3(x, 1.082, 0.186), HospitalSurgery.INK, "sign")
		handle("Turn the %s" % String(TUBES[i][0]).to_lower(), Vector3(0.1, 0.1, 0.08), knob.position, func(_player: Player) -> void: turn(i))
	for i: int in 5: # In the water bottle
		_drops.append(ball(0.0045, Vector3(0.27, 0.97, 0.12), "#e8f4ff r0.05 a0.7"))
	_needle = pivot(Vector3(0, 1.52, 0.172))
	HospitalSurgery.cut(_needle, [Vector2(-0.0022, -0.01), Vector2(0.0022, -0.01), Vector2(0.0004, 0.045), Vector2(-0.0004, 0.045)], 0.001, HospitalSurgery.COBALT)
	_bag = pivot(Vector3(-0.34, 0.93, 0.16))
	HospitalSurgery.add(_bag, Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.3), Vector2(0.03, -0.298), Vector2(0.062, -0.27), Vector2(0.082, -0.2), Vector2(0.078, -0.12), Vector2(0.045, -0.045), Vector2(0.02, -0.01), Vector2(0.02, 0.01)]), Blocks.material("#191817 r0.55"), 26))
	_mask = pivot(Vector3(0.4, 1.17, 0.16))
	HospitalSurgery.add(_mask, Shapes.lathe(PackedVector2Array([Vector2(0.062, 0.0), Vector2(0.071, 0.008), Vector2(0.066, 0.018), Vector2(0.05, 0.04), Vector2(0.02, 0.056), Vector2(0.016, 0.085)]), Blocks.material("#191817 r0.55"), 26, Vector2(0.8, 1.0)), Vector3.ZERO, Vector3(PI / 2, 0, 0))
	_count = handle("Count backward from ten", Vector3(0.2, 0.24, 0.2), _mask.position, func(player: Player) -> void: count_down(player))
	handle("Squeeze the bag", Vector3(0.2, 0.34, 0.2), Vector3(-0.34, 0.76, 0.16), func(_player: Player) -> void:
		sound("hospital_surgery_breath_out", _bag.position, -8.0, 0.8)
		var tween := create_tween()
		tween.tween_property(_bag, "scale:x", 0.45, 0.35)
		tween.tween_property(_bag, "scale:x", 1.0, 0.7))
	_bubbles = loop("loop_hospital_surgery_bubbles", Vector3(0.27, 1.0, 0.1), -16.0, 8.0)
	_voice = Voice.add_to(self, Vector3(0, 1.5, 0.2))
	Hospital.listen_to(self, "loop_hospital_surgery_bubbles", "Small bubbles, each with something to say.")
	HospitalSurgery.small_print(self)
	remember()
	_show()


func capture() -> Variant:
	return flows.duplicate()


func restore(state: Variant) -> void:
	if state is Array and (state as Array).size() == 3:
		for i: int in 3:
			flows[i] = clampf(float(state[i]), 0.0, 1.0)
	_show()


func turn(i: int) -> void:
	flows[i] = flows[i] + 0.3 if flows[i] < 0.85 else 0.0
	sound("hospital_surgery_gear", _knobs[i].position, -18.0, 1.3)
	if i == 2 and flows[2] > 0.0:
		Captions.say(self, "A whole hillside of it, very far away.")
	_show()


## The visitor counts and Dr. Amsel counts along. Walking away ends it at any moment.
func count_down(player: Player) -> void:
	if is_counting:
		return
	is_counting = true
	_count.enabled = false
	var veil := ColorRect.new()
	var layer := CanvasLayer.new()
	layer.layer = 0
	veil.color = Color(0.02, 0.03, 0.09, 0.0)
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(veil)
	add_child(layer)
	var lamp := HospitalSurgery.other(self, "Lamp") as HospitalSurgeryLamp
	_voice.speak(HospitalSurgery.VOICE + "count_start")
	var went := await _pause(player, 2.6)
	for i: int in COUNT.size():
		if not went:
			break
		_voice.speak(HospitalSurgery.VOICE + COUNT[i])
		sound("hospital_surgery_breath_in", _mask.position, -14.0, 1.0 - i * 0.12)
		var tween := create_tween().set_parallel()
		tween.tween_property(veil, "color:a", [0.12, 0.3, 0.55, 0.85][i], 1.3)
		if lamp != null:
			tween.tween_method(lamp.fade, 1.0 - i * 0.22, 0.78 - i * 0.22, 1.3)
		if i == 2:
			sound("hospital_surgery_under", Vector3(0, 1.4, 0), -8.0)
		went = await _pause(player, 1.7)
	if went:
		create_tween().tween_property(veil, "color:a", 1.0, 0.6)
		went = await _pause(player, 2.0)
	if went:
		_wake(player)
		await _pause(player, 0.8)
	if not is_inside_tree():
		return
	if lamp != null:
		lamp.fade(1.0)
	if went:
		_voice.speak(HospitalSurgery.VOICE + "count_wake")
	var rise := create_tween()
	rise.tween_property(veil, "color:a", 0.0, 2.2 if went else 0.4)
	await rise.finished
	layer.queue_free()
	is_counting = false
	_count.enabled = true


## Some time later. There is a blanket, and the clocks have moved.
func _wake(player: Player) -> void:
	var table := HospitalSurgery.other(self, "Table") as HospitalSurgeryTable
	if table != null:
		table.set_blanket(true)
		if player.seat != table.seat:
			table.lay_down(player)
	var clocks := HospitalSurgery.other(self, "Clocks") as HospitalSurgeryClocks
	if clocks != null:
		clocks.pass_time(1, 47 * 60)
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.remark("Counted backward from ten. Got to seven.")


## Waits, and says whether the player stayed.
func _pause(player: Player, seconds: float) -> bool:
	await get_tree().create_timer(seconds, false).timeout
	return is_inside_tree() and is_instance_valid(player) and player.global_position.distance_to(global_position) < 4.5


func _show() -> void:
	for i: int in 3:
		create_tween().tween_property(_knobs[i], "rotation:z", -flows[i] * 4.0, 0.25)


func _process(delta: float) -> void:
	var total := flows[0] + flows[1] + flows[2]
	var near := HospitalSurgery.distance(self) < 9.0
	if near and total > 0.0 and not _bubbles.playing:
		_bubbles.play()
	elif (not near or total <= 0.0) and _bubbles.playing:
		_bubbles.stop()
	if not near:
		return
	_time += delta
	for i: int in 3:
		var high := 1.115 + flows[i] * 0.29 + (sin(_time * 7.0 + i * 2.0) * 0.004 + sin(_time * 11.3 + i) * 0.003 if flows[i] > 0.0 else 0.0)
		_bobbins[i].position.y = lerpf(_bobbins[i].position.y, high, 1.0 - exp(-6.0 * delta))
		_bobbins[i].rotation.y += flows[i] * delta * 9.0
	for i: int in _drops.size():
		_drops[i].visible = total > 0.0
		var up := fmod(_time * (0.5 + total * 0.4) + i * 0.21, 1.0)
		_drops[i].position = Vector3(0.27 + sin(_time * 3.0 + i * 2.4) * 0.02, 0.945 + up * 0.09, 0.12 + cos(_time * 2.3 + i) * 0.018)
	var breath := (0.5 - cos(_time * TAU / 4.6) * 0.5) * minf(total, 1.0)
	_bag.scale.z = 0.72 + breath * 0.4
	_bag.scale.y = 0.94 + breath * 0.07
	_needle.rotation.z = lerpf(1.9, -1.9, clampf(total / 2.7 + breath * 0.06, 0.0, 1.0))
