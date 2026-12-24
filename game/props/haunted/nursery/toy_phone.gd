class_name HauntedToyPhone
extends HauntedNursery
## A wooden toy telephone with no wire. Somebody answers.

const LINES := 5

var calls := 0

var _receiver: Node3D
var _voice: Voice
var _busy := false
var _hidden := {}
var _rings := 0


func _ready() -> void:
	remember()
	rounded(Vector3(0.13, 0.2, 0.05), 0.01, Vector3(0, 0.1, 0), "#7a2622 r0.5")
	rounded(Vector3(0.16, 0.016, 0.1), 0.006, Vector3(0, 0.008, 0.015), "haunted_wood")
	for side: float in [-1.0, 1.0]:
		part(HauntedShapes.sphere(Vector3(0.036, 0.036, 0.02), Blocks.material("haunted_brass"), 14), Vector3(side * 0.026, 0.165, 0.026))
	lathe([Vector2(0, 0), Vector2(0.008, 0), Vector2(0.01, 0.02), Vector2(0.024, 0.04), Vector2(0.02, 0.04), Vector2(0, 0.024)], Vector3(0, 0.095, 0.022), "#1c1512 r0.35").rotation.x = PI / 2.0
	_receiver = pivot(Vector3(-0.078, 0.12, 0.01))
	part(loft([Vector3(0, 0.055, 0), Vector3(0, 0.04, 0), Vector3(0, 0.0, 0), Vector3(0, -0.05, 0)], [Vector2(0.018, 0.018), Vector2(0.011, 0.011), Vector2(0.008, 0.008), Vector2(0.011, 0.011)], Blocks.material("#1c1512 r0.35"), 12), Vector3.ZERO, _receiver)
	tube([Vector3(-0.078, 0.07, 0.01), Vector3(-0.1, 0.012, 0.05), Vector3(-0.04, 0.006, 0.09), Vector3(0.0, 0.02, 0.05)], 0.003, "#8a7a5c r1")
	_voice = Voice.add_to(self, Vector3(0, 0.2, 0.1), -4.0)
	_voice.pitch_scale = 1.18
	handle("Pick up the telephone", Vector3(0.24, 0.24, 0.16), Vector3(0, 0.11, 0.01), func(_by: Player) -> void: answer())
	FloorManager.when_complete(_listen)


func more() -> Variant:
	return calls


func restore_more(saved: Variant) -> void:
	calls = int(saved)


func _listen() -> void:
	var there := house()
	if there == null:
		return
	there.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"pip_hides":
			_hidden = about
			_ring_later()
		elif what == &"pip_found":
			_hidden = {})


## If you are slow, it rings, and she gives a hint.
func _ring_later() -> void:
	if not await pause(35.0):
		return
	_rings = 2
	while _rings > 0 and not _hidden.is_empty() and not _busy:
		_rings -= 1
		sound(N + "ting", Vector3(0, 0.16, 0), -14.0)
		if not await pause(2.6):
			return


func answer() -> void:
	if _busy:
		return
	_busy = true
	_rings = 0
	sound("hotel_receiver_up", Vector3.ZERO, -14.0, 1.4)
	create_tween().tween_property(_receiver, ^"position", Vector3(-0.06, 0.24, 0.12), 0.35).set_trans(Tween.TRANS_SINE)
	create_tween().tween_property(_receiver, ^"rotation:x", 0.7, 0.35)
	if not await pause(1.1):
		return
	var there := house()
	if not _hidden.is_empty():
		_voice.speak("haunted_nursery/phone_in_" + String(_hidden.get("room", "nursery")))
	elif there != null and there.is_rested("pip"):
		_voice.speak("haunted_nursery/phone_after")
	else:
		_voice.speak("haunted_nursery/phone_%d" % (1 + calls % LINES))
		calls += 1
	await _voice.said
	if not is_instance_valid(self) or not is_inside_tree() or not await pause(0.4):
		return
	sound("hotel_receiver_down", Vector3.ZERO, -14.0, 1.4)
	create_tween().tween_property(_receiver, ^"position", Vector3(-0.078, 0.12, 0.01), 0.3)
	create_tween().tween_property(_receiver, ^"rotation:x", 0.0, 0.3)
	_busy = false
