extends Prop
## A wall telephone with a crank. It reaches the dispatcher, from anywhere.

const ASK: Array[String] = ["Where is the car?", "Send the car here.", "When does the last car leave?", "Who am I speaking to?"]

@export_enum("dispatcher", "tower", "larkspur", "harbor", "tallow") var place := "larkspur"

var _station: PropStation
var _cone: Node3D
var _crank: Node3D
var _line: AudioStreamPlayer3D
var _asked := 0
var _open := false


func _ready() -> void:
	_cone = pivot(Vector3(-0.15, 0.08, 0.06))
	lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.016, 0.1), Vector2(0.034, 0.16), Vector2(0.034, 0.17), Vector2(0, 0.17)], Vector3(0, -0.12, 0), "#14110f r0.3", _cone)
	_crank = pivot(Vector3(0.13, 0.02, 0.06))
	box(Vector3(0.02, 0.012, 0.012), Vector3(0.01, 0, 0), "brass", _crank)
	box(Vector3(0.012, 0.09, 0.012), Vector3(0.02, 0.04, 0), "brass", _crank)
	cylinder(0.01, 0.04, Vector3(0.04, 0.08, 0), "#1a1512 r0.4", _crank).rotation.z = PI / 2.0
	_line = loop("loop_subway_line", Vector3(0, 0, 0.2), -20.0, 5.0)
	_station = station("Use the telephone", "[1] to [4]  Speak     [Esc]  Hang up", Vector3(0.4, 0.6, 0.24), Vector3(0, 0, 0.1), Vector3(0, 0.1, 0.62), Vector3(0, 0.02, 0.05))
	_station.began.connect(_ring_up)
	_station.finished.connect(_hang_up)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var answer := Captions.picked(event)
		if _open and answer >= 0 and answer < ASK.size():
			_say(answer))


func _ring_up() -> void:
	_open = false
	sound("subway_receiver", Vector3.ZERO, -8.0)
	create_tween().tween_property(_cone, ^"position", Vector3(-0.17, 0.2, 0.26), 0.3)
	await get_tree().create_timer(0.45).timeout
	if not _station.in_use():
		return
	sound("subway_crank", Vector3.ZERO, -8.0)
	create_tween().tween_property(_crank, ^"rotation:x", _crank.rotation.x - TAU * 3.0, 1.0)
	await get_tree().create_timer(1.3).timeout
	if not _station.in_use():
		return
	_line.play()
	Captions.say(self, "Dispatcher." if place != "dispatcher" else "Dispatcher. You are at my desk.", 4.0)
	_open = true
	Captions.offer(self, ASK)


func _hang_up() -> void:
	_open = false
	_line.stop()
	sound("subway_receiver", Vector3.ZERO, -10.0, 0.9)
	create_tween().tween_property(_cone, ^"position", Vector3(-0.15, 0.08, 0.06), 0.3)
	Captions.hush(self)


func _say(question: int) -> void:
	_asked += 1
	fact("subway_telephone")
	match question:
		0:
			Captions.say(self, _whereabouts(), 5.0)
		1:
			_send()
		2:
			Captions.say(self, ["It has not left yet.", "It is waiting for one more.", "You would have heard it."][_asked % 3], 5.0)
		3:
			Captions.say(self, ["The dispatcher. There has only ever been the one.", "You telephoned me.", "I can see your lamp on the board."][_asked % 3], 5.0)


func _whereabouts() -> String:
	var train := SubwayTrain.current
	if train == null or not Basement.of(self).power():
		return "I have no lamps on my board."
	var here := SubwayLine.stop_at(train.s)
	if train.is_moving():
		return "Moving. I have it %s." % ("eastbound" if train.way > 0.0 else "westbound")
	if here != &"":
		return "Standing at %s, doors open, nobody aboard." % SubwayLine.NAMES[here] if not _is_aboard(train) else "Standing at %s, with you in it." % SubwayLine.NAMES[here]
	return "Between stations. That is all I can tell you."


func _is_aboard(train: SubwayTrain) -> bool:
	return train.holds((get_tree().get_first_node_in_group(&"player") as Node3D).global_position)


func _send() -> void:
	var train := SubwayTrain.current
	if train == null or not Basement.of(self).power():
		Captions.say(self, "There is no current. I can send you nothing.", 5.0)
		return
	var stop: StringName = {"harbor": SubwayLine.FAR, "tallow": SubwayLine.GHOST}.get(place, SubwayLine.HOME)
	if train.call_to(stop):
		Captions.say(self, "To Tallow Street? Nobody has asked for that in years. Very well." if stop == SubwayLine.GHOST else "Sending it now. Stand back from the edge.", 5.0)
	else:
		Captions.say(self, "It is there already. Look behind you.", 5.0)
