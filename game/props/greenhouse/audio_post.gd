extends Prop
## A stop on the audio guide. Holding the earpiece plays its line.

const STOPS := 8

## Which stop this is, from 1 to 8.
@export_range(1, 8) var stop := 1

var _voice: Voice
var _piece: Node3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	stop = clampi(stop, 1, STOPS)
	var face := pivot(Vector3(0, 1.12, 0.0))
	face.rotation.x = deg_to_rad(-28)
	words("%d" % stop, 0.1, Vector3(0, 0.014, 0.0512), Ironwork.GREEN, "serif_bold", face).shaded = true
	words("LISTEN", 0.02, Vector3(0, -0.046, 0.0512), Ironwork.GREEN, "serif", face).shaded = true
	_piece = pivot(Vector3(0.125, 1.08, 0.02))
	_piece.rotation = Vector3(0.1, 0, 0)
	var horn: Array[Array] = [
		[Ironwork.spun([Vector2(0.0, 0.06), Vector2(0.012, 0.062), Vector2(0.014, 0.04), Vector2(0.012, 0.0), Vector2(0.016, -0.05), Vector2(0.036, -0.085), Vector2(0.04, -0.09), Vector2(0.034, -0.088), Vector2(0.0, -0.06)], Ironwork.BRASS), Vector3.ZERO],
		[Ironwork.rod(Vector3(0, -0.03, 0), Vector3(0, 0.03, 0), 0.0165, "#4a3120 r0.5", 12), Vector3.ZERO]]
	part(Ironwork.join(horn, "earpiece"), Vector3.ZERO, _piece)
	tube([Vector3(0.09, 1.09, -0.02), Vector3(0.125, 1.09, 0.0)], 0.007, Ironwork.BRASS)
	tube([Vector3(0.125, 1.14, 0.03), Vector3(0.15, 1.1, -0.03), Vector3(0.14, 0.9, -0.05), Vector3(0.09, 0.78, -0.03), Vector3(0.02, 0.8, 0)], 0.004, "#4a3120 r0.8")
	_voice = Voice.add_to(self, Vector3(0, 1.3, 0.1), 2.0)
	_voice.earshot = 4.0
	_voice.max_distance = 7.0
	_voice.unit_size = 1.6
	_voice.said.connect(func(_id: String) -> void: _hang_up())
	_handle = handle("Listen", Vector3(0.36, 0.36, 0.3), Vector3(0.03, 1.12, 0.05), func(_player: Player) -> void:
		if _voice.is_speaking():
			_voice.quiet()
			_hang_up()
		else:
			_listen())


func is_playing() -> bool:
	return _voice.is_speaking()


func _listen() -> void:
	# Only one stop talks at a time.
	for other: Node in get_tree().get_nodes_in_group(&"greenhouse_audio_posts"):
		if other != self and other.call(&"is_playing"):
			other.call(&"_stop_talking")
	add_to_group(&"greenhouse_audio_posts")
	sound("click", _piece.position, -8.0, 1.2)
	_voice.speak("greenhouse/stop_%d" % stop)
	_handle.prompt = "Stop listening"
	_move(0.12)
	fact("greenhouse_stop:%d" % stop)


func _stop_talking() -> void:
	_voice.quiet()
	_hang_up()


func _hang_up() -> void:
	_handle.prompt = "Listen"
	_move(0.0)


func _move(lift: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_piece, "position", Vector3(0.125, 1.08 + lift, 0.02 + lift * 0.8), 0.4)
	_tween.tween_property(_piece, "rotation:x", 0.1 - lift * 5.0, 0.4)
