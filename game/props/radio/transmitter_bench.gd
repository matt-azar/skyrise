extends Prop
## The repair bench: a rack of spare tubes, and a tester that says how each one
## is feeling.

const PLACES := 5
const RACK := Vector3(-0.62, 0.95, -0.14)
const TESTER := Vector3(0.28, 0.93, -0.1)

var _spares: Array = ["good", "weak", "weak", "good", "odd"]
var _stands: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _needle: Node3D
var _lamp: StandardMaterial3D
var _test: Interactable
var _tested: Node3D
var _testing := false


func _ready() -> void:
	remember()
	for i: int in PLACES:
		var at := RACK + Vector3((i - 2) * 0.095, 0, 0)
		_stands.append(pivot(at))
		_handles.append(handle("", Vector3(0.088, 0.2, 0.12), at + Vector3(0, 0.09, 0), _on_place.bind(i)))
	_show_spares()
	BackRoomArt.add(self, Vector2i(400, 260), Vector2(0.2, 0.13), TESTER + Vector3(0.09, 0.16, 0.128), _paint_scale, 0.35)
	_needle = pivot(TESTER + Vector3(0.09, 0.11, 0.132))
	box(Vector3(0.003, 0.085, 0.002), Vector3(0, 0.042, 0), "#a02018 r0.4", _needle)
	_needle.rotation.z = 0.9
	_lamp = Blocks.paint("#5a2010 r0.3").duplicate() as StandardMaterial3D
	var bulb := ball(0.011, TESTER + Vector3(-0.1, 0.13, 0.125), "#5a2010 r0.3")
	(bulb.mesh as ArrayMesh).surface_set_material(0, _lamp)
	_tested = pivot(TESTER + Vector3(-0.1, 0.235, 0.0))
	_test = handle("Tube tester", Vector3(0.44, 0.44, 0.34), TESTER + Vector3(0, 0.2, 0.0), _on_test)


func capture() -> Variant:
	return _spares


func restore(state: Variant) -> void:
	_spares = (state as Array).duplicate()
	_show_spares()


func _show_spares() -> void:
	for i: int in PLACES:
		for old: Node in _stands[i].get_children():
			old.queue_free()
		if not String(_spares[i]).is_empty():
			_stands[i].add_child(RadioTube.shell(_spares[i]))


func _on_place(player: Player, place: int) -> void:
	var hands := Hands.of(player)
	var held := hands.item as RadioTube
	if not String(_spares[place]).is_empty():
		var tube := RadioTube.new(_spares[place])
		if held != null: # Trade one for the other.
			_spares[place] = held.health()
			hands.discard()
		else:
			_spares[place] = ""
		hands.take(tube)
	elif held != null:
		_spares[place] = held.health()
		hands.discard()
	else:
		return
	_show_spares()
	sound("radio_tube_seat", _stands[place].position, -12.0, 1.3)


func _on_test(player: Player) -> void:
	var held := Hands.of(player).item as RadioTube
	if _testing:
		return
	if held == null:
		Captions.say(self, "Hold a tube and bring it here. It prefers to be asked nicely.")
		return
	_testing = true
	var health := held.health()
	sound("radio_tube_seat", _test.position, -8.0)
	_tested.add_child(RadioTube.shell(health))
	held.hide()
	_lamp.emission_enabled = true
	_lamp.emission = Color("ff7a30")
	_lamp.emission_energy_multiplier = 2.5
	var goal: float = {"good": -0.62, "weak": 0.25, "odd": -1.25, "dead": 0.9}[health]
	var swing := create_tween()
	swing.tween_property(_needle, "rotation:z", goal, 1.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	swing.tween_callback(func() -> void: Captions.say(self, {
		"good": "Good. Better than good. Somebody has been keeping it warm.",
		"weak": "Weak. It would try, and then it would stop trying.",
		"odd": "Off the scale. The label says it was made next year.",
		"dead": "Nothing at all.",
	}[health]))
	swing.tween_interval(1.4)
	swing.tween_property(_needle, "rotation:z", 0.9, 0.5)
	await swing.finished
	_lamp.emission_enabled = false
	for old: Node in _tested.get_children():
		old.queue_free()
	if is_instance_valid(held):
		held.show()
	_testing = false


func _process(_delta: float) -> void:
	var held := Hands.carried(self) as RadioTube
	_test.prompt = "Test the tube" if held != null else "Tube tester"
	for i: int in PLACES:
		var there := not String(_spares[i]).is_empty()
		_handles[i].enabled = there or held != null
		_handles[i].prompt = ("Swap tubes" if held != null else "Take a spare tube") if there else "Put the tube back"


func _paint_scale(canvas: Control) -> void:
	canvas.draw_rect(Rect2(0, 0, 400, 260), Color("efe2bd"))
	var hub := Vector2(200, 230)
	for part: Array in [[0.9, 0.45, "a83224"], [0.45, -0.15, "d09a3a"], [-0.15, -0.9, "3f7a4a"]]:
		canvas.draw_arc(hub, 160, -PI / 2.0 - part[0], -PI / 2.0 - part[1], 20, Color(String(part[2])), 26)
	BackRoomArt.write(canvas, "BAD", hub + Vector2(-118, -70), 26, Color("3a2a20"), "bold")
	BackRoomArt.write(canvas, "?", hub + Vector2(-18, -112), 30, Color("3a2a20"), "bold")
	BackRoomArt.write(canvas, "GOOD", hub + Vector2(98, -88), 26, Color("3a2a20"), "bold")
	BackRoomArt.write(canvas, "TUBE TESTER", hub + Vector2(0, -28), 24, Color("8a3a20"), "round")
