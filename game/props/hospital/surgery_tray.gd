class_name HospitalSurgeryTray
extends Prop
## Dr. Amsel's teaching record. She asks for instruments by name in time with a foxtrot,
## and the right one is handed over by laying it in the cradle. The record winds up
## faster, and after a while the name cards turn over. The front is +z.

const IDS: Array[String] = ["retractor", "towel_clip", "needle_holder", "mallet", "forceps", "scissors", "mirror", "spoon"]
const ASKS := 14
const CARDS_UNTIL := 5
const HINT := "Mouse, or 1 to 8: choose     Click: hand it over     [Esc]  Step back"
const BEAT := 0.625 ## Seconds, at the record's own speed.
const CRADLE := Vector3(0.24, 1.19, -0.2)
const PLATTER := Vector3(-0.58, 0.985, 0.0)

var best := 0
var asked := 0
var right := 0
var wanted := "" ## The instrument she waits for.
var is_playing := false

var _tools: Array[Node3D] = []
var _cards: Array[Node3D] = []
var _station: PropStation
var _ring: Node3D
var _music: AudioStreamPlayer3D
var _voice: Voice
var _record: Node3D
var _arm: Node3D
var _lights: Array[MeshInstance3D] = []
var _score: Label3D
var _hand := Vector2.ZERO
var _left := 0.0
var _long := 1.0
var _pause := 0.0
var _order: Array[String] = []
var _music_on := false
var _missed := "" # The one she wanted, shown until she asks again.


func _ready() -> void:
	for i: int in IDS.size():
		var spot := pivot(_place(i))
		var tool := HospitalSurgeryTools.make(IDS[i])
		tool.rotation.y = PI / 2 - 0.12
		spot.add_child(tool)
		_tools.append(spot)
		var card := pivot(_place(i) + Vector3(0.062, 0.0, 0.085))
		card.rotation.x = -0.5
		box(Vector3(0.115, 0.026, 0.002), Vector3.ZERO, HospitalSurgery.PAPER, card)
		words(HospitalSurgeryTools.title(IDS[i]), 0.0125, Vector3(0, 0, 0.0018), HospitalSurgery.INK, "typed", card)
		_cards.append(card)
	_ring = pivot(Vector3.ZERO)
	var hoop := pivot(Vector3.ZERO, _ring)
	hoop.rotation.x = PI / 2
	HospitalSurgery.bar(hoop, HospitalSurgery.hoop(0.062, 32), 0.0032, "#ffd98a r0.3 g1.4", 8)
	_ring.hide()
	_record = pivot(PLATTER)
	HospitalSurgery.add(_record, Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.127, 0.0), Vector2(0.127, 0.003), Vector2(0.05, 0.003), Vector2(0, 0.0032)]), Blocks.material("#151414 r0.25"), 40))
	for i: int in 4:
		HospitalSurgery.add(_record, Shapes.lathe(PackedVector2Array([Vector2(0.06 + i * 0.018, 0.003), Vector2(0.061 + i * 0.018, 0.0036), Vector2(0.062 + i * 0.018, 0.003)]), Blocks.material("#2a2826 r0.2"), 40))
	HospitalSurgery.add(_record, Blocks.cylinder_mesh(Vector3(0.088, 0.001, 0.088), HospitalSurgery.COBALT), Vector3(0, 0.0036, 0))
	HospitalSurgery.add(_record, Blocks.box_mesh(Vector3(0.05, 0.001, 0.006), HospitalSurgery.PAPER), Vector3(0, 0.0045, 0.018))
	HospitalSurgery.add(_record, Blocks.cylinder_mesh(Vector3(0.006, 0.012, 0.006), HospitalSurgery.STEEL), Vector3(0, 0.008, 0))
	HospitalSurgery.weld(_record)
	_arm = pivot(Vector3(-0.42, 1.015, -0.13))
	HospitalSurgery.bar(_arm, [Vector3.ZERO, Vector3(0, 0.012, 0.05), Vector3(0, 0.006, 0.19)], 0.006, HospitalSurgery.ENAMEL)
	HospitalSurgery.add(_arm, Blocks.rounded_mesh(Vector3(0.02, 0.014, 0.04), 0.004, HospitalSurgery.ENAMEL), Vector3(0, 0.0, 0.205))
	HospitalSurgery.add(_arm, Blocks.cylinder_mesh(Vector3(0.036, 0.05, 0.036), HospitalSurgery.STEEL), Vector3(0, -0.012, 0))
	HospitalSurgery.weld(_arm)
	for i: int in 8: # How long she will wait
		_lights.append(part(null, Vector3(-0.035 + i * 0.078, 1.345, -0.194)))
	_score = words("", 0.034, Vector3(0.24, 1.7, -0.1955), HospitalSurgery.INK, "typed")
	_music = loop("loop_hospital_surgery_record", PLATTER, -8.0, 16.0)
	_voice = Voice.add_to(self, Vector3(0.24, 1.52, -0.15), 2.0)
	_station = station("Hand Dr. Amsel the instruments", HINT, Vector3(0.96, 0.14, 0.42), Vector3(0.25, 0.99, 0.05), Vector3(0.24, 1.72, 0.66), Vector3(0.24, 1.09, -0.02))
	_station.field_of_view = 58.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_event)
	handle("Play the teaching record", Vector3(0.34, 0.14, 0.36), PLATTER + Vector3(0, 0.03, 0), func(_player: Player) -> void: _spin(not _music_on))
	HospitalSurgery.small_print(self)
	remember()
	_show()


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = int(state)
	_show()


## Lays an instrument in the cradle, right or wrong.
func hand_over(id: String) -> void:
	if wanted.is_empty():
		return
	var spot := _tools[IDS.find(id)]
	var home := _place(IDS.find(id))
	var tween := create_tween()
	tween.tween_property(spot, "position", CRADLE, 0.16).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(0.35)
	tween.tween_property(spot, "position", home, 0.3).set_trans(Tween.TRANS_SINE)
	if id == wanted:
		right += 1
		sound("clink", CRADLE, -8.0, randf_range(0.95, 1.1))
		if right % 3 == 1:
			_speak("thank_%d" % (1 + randi() % 2))
			_next(1.1)
		else:
			_next(0.5)
	else:
		sound("clink", CRADLE, -10.0, 0.6)
		_speak("not_quite")
		_point_out(wanted)
		_next(2.7)
	_show()


## Lifts the instrument she asked for and turns its card back up.
func _point_out(id: String) -> void:
	_missed = id
	var spot := _tools[IDS.find(id)]
	var home := _place(IDS.find(id))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(spot, "position", home + Vector3(0, 0.045, 0), 0.2)
	tween.tween_interval(1.3)
	tween.tween_property(spot, "position", home, 0.25)
	_show()


func _place(i: int) -> Vector3:
	return Vector3(-0.12 + (i % 4) * 0.235, 0.953, -0.1 + (i / 4) * 0.21)


func _begin() -> void:
	_station.say_hint(HINT)
	asked = 0
	right = 0
	wanted = ""
	_missed = ""
	is_playing = true
	_hand = Vector2(0.24, 0.05)
	_order.clear()
	for round_of: int in 2:
		var some := IDS.duplicate()
		some.erase("spoon")
		some.shuffle()
		if not _order.is_empty() and some[0] == _order[-1]:
			some.reverse()
		_order.append_array(some)
	_order[ASKS - 3] = "spoon"
	_ring.show()
	_spin(true)
	_music.pitch_scale = 0.88
	_speak("tray_intro")
	_pause = 5.6
	_show()


func _end() -> void:
	is_playing = false
	wanted = ""
	_ring.hide()
	_spin(false)
	if _voice.is_speaking():
		_voice.quiet()
	_show()


func _spin(now: bool) -> void:
	_music_on = now
	create_tween().tween_property(_arm, "rotation:y", -0.62 if now else 0.0, 0.5)
	if now:
		if not _music.playing:
			_music.play()
	else:
		_music.stop()
		_music.pitch_scale = 1.0


func _process(delta: float) -> void:
	if _music_on:
		_record.rotation.y -= delta * 8.2 * _music.pitch_scale
		if not is_playing and HospitalSurgery.distance(self) > 14.0:
			_spin(false)
	if not is_playing:
		return
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		_reach(stick * delta * 0.5)
	if wanted.is_empty():
		_pause -= delta
		if _pause <= 0.0:
			_ask()
		return
	_left -= delta
	_glow()
	if _left <= 0.0:
		_speak("late")
		_point_out(wanted)
		_next(2.3)


func _ask() -> void:
	if asked >= ASKS:
		_finish()
		return
	_missed = ""
	wanted = _order[asked]
	asked += 1
	_music.pitch_scale = lerpf(0.88, 1.34, float(asked - 1) / (ASKS - 1))
	_speak("ask_" + wanted)
	_long = BEAT * (8.0 if asked < 5 else 6.0 if asked < 10 else 5.0) / _music.pitch_scale + 0.6
	_left = _long
	_show()


func _next(after: float) -> void:
	wanted = ""
	_pause = after
	if asked == 9:
		_speak("faster")
		_pause = 1.9
	_glow()


func _finish() -> void:
	is_playing = false
	best = maxi(best, right)
	_speak("tray_perfect" if right == ASKS else "tray_good" if right >= ASKS * 0.6 else "tray_fair")
	_station.say_hint("%d of %d in time. Best: %d     [Space]  Again     [Esc]  Step back" % [right, ASKS, best])
	var hospital := Hospital.of(self)
	if hospital != null and right >= ASKS * 0.6:
		hospital.remark("Instrument drill: %d of %d." % [right, ASKS])
	_show()
	await get_tree().create_timer(5.0, false).timeout
	if is_inside_tree() and _station.in_use() and not is_playing:
		_station.leave()


func _on_event(event: InputEvent) -> void:
	if not is_playing:
		if event.is_action_pressed(&"fire") and not event.is_echo():
			_begin()
		return
	var motion := event as InputEventMouseMotion
	var click := event as InputEventMouseButton
	var number := Captions.picked(event)
	if motion != null:
		_reach(motion.relative * 0.00075)
	elif number >= 0 and number < IDS.size():
		_hand = Vector2(_place(number).x, _place(number).z)
		_reach(Vector2.ZERO)
		hand_over(IDS[number])
	elif event.is_action_pressed(&"fire") or (click != null and click.pressed and click.button_index == MOUSE_BUTTON_LEFT):
		hand_over(IDS[_nearest()])


func _reach(by: Vector2) -> void:
	_hand = (_hand + by).clamp(Vector2(-0.2, -0.17), Vector2(0.66, 0.2))
	_ring.position = _place(_nearest()) + Vector3(0, 0.012, 0)


func _nearest() -> int:
	var best_of := 0
	for i: int in IDS.size():
		var at := _place(i)
		if _hand.distance_to(Vector2(at.x, at.z)) < _hand.distance_to(Vector2(_place(best_of).x, _place(best_of).z)):
			best_of = i
	return best_of


func _speak(id: String) -> void:
	_voice.speak(HospitalSurgery.VOICE + id)


func _glow() -> void:
	var share := _left / _long if not wanted.is_empty() else 0.0
	for i: int in _lights.size():
		var paint := "#ffd98a r0.3 g2" if i < ceili(share * _lights.size()) else "#6a604c r0.3"
		if _lights[i].get_meta(&"paint", "") != paint:
			_lights[i].set_meta(&"paint", paint)
			_lights[i].mesh = Shapes.sphere(Vector3(0.022, 0.022, 0.012), Blocks.material(paint), 14)


func _show() -> void:
	_reach(Vector2.ZERO)
	_glow()
	for i: int in _cards.size():
		_cards[i].visible = not is_playing or asked <= CARDS_UNTIL or IDS[i] == _missed
	_score.text = "%d OF %d" % [right, ASKS] if is_playing or asked >= ASKS else "BEST  %d OF %d" % [best, ASKS] if best > 0 else "FOR TEACHING"
