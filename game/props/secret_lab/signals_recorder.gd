class_name LabSignalsRecorder
extends Prop
## The tape recorder beside the receiver. Seven seconds of what is heard go onto a reel,
## which comes off to be carried to the computer.

var _net: LabSignals
var _reels: Array[Node3D] = []
var _fresh: Node3D
var _take: Interactable
var _record: Interactable
var _lens: MeshInstance3D
var _button: MeshInstance3D
var _rewind: MeshInstance3D
var _count: Label3D
var _run: AudioStreamPlayer3D
var _turns := 0.0
var _speed := 0.0
var _taken := "" # The newest tape, once somebody has taken it off


func _ready() -> void:
	remember()
	var upright := LabSignalsKit.plane(self, LabSignalsKit.UPRIGHT)
	var slope := LabSignalsKit.plane(self, LabSignalsKit.SLOPE)
	part(LabSignalsKit.panel("recorder_upright"), Vector3.ZERO, upright)
	part(LabSignalsKit.panel("recorder_slope"), Vector3.ZERO, slope)
	for x: float in [-0.19, 0.19]:
		var hub := pivot(Vector3(x, 0.03, 0.022), upright)
		hub.rotation.x = PI / 2.0
		var spin := pivot(Vector3.ZERO, hub)
		_reels.append(spin)
		LabSignalsKit.reel(self, spin, 0.142, "#a81f6b r0.5" if x > 0.0 else "#e6dfc9 r0.9")
	_fresh = pivot(Vector3.ZERO, _reels[1])
	for child: Node in _reels[1].get_children():
		if child != _fresh:
			child.reparent(_fresh, false)
	LabSignalsKit.empty_reel(self, _reels[1], 0.142)
	for x: float in [-0.075, 0.0, 0.075]: # The heads and guides, with the tape past them.
		cylinder(0.016 if x != 0.0 else 0.022, 0.03, Vector3(x, -0.155, 0.015), "#b9bcbd r0.2 m0.9", upright).rotation.x = PI / 2.0
	tube([Vector3(-0.3, -0.03, 0.02), Vector3(-0.16, -0.16, 0.02), Vector3(-0.075, -0.173, 0.02), Vector3(0.075, -0.173, 0.02), Vector3(0.16, -0.16, 0.02), Vector3(0.3, -0.03, 0.02)], 0.0025, "#3a2620 r0.35", upright)
	_button = LabSignalsKit.button(self, Vector3(-0.2, 0.055, 0.002), 0.024, "#a81f6b r0.35", slope)
	_rewind = LabSignalsKit.button(self, Vector3(0, 0.055, 0.002), 0.02, "#8d8b80 r0.4", slope)
	_lens = ball(0.015, Vector3(0.2, 0.055, 0.004), LabSignalsKit.DARK, slope)
	_count = LabSignalsKit.digits(self, "", 0.03, Vector3(0, 0.115, 0.004), slope)
	_count.modulate = Color("2b2822")
	_run = loop("loop_lab_signals_tape", Vector3(0, 1.4, -0.2), -10.0, 9.0)
	_record = handle("Tape what is heard", Vector3(0.12, 0.12, 0.1), Vector3(-0.2, 0.06, 0.04), func(_player: Player) -> void:
		if _net.start_tape():
			LabSignalsKit.push(_button)
			sound("lab_signals_button", Vector3(-0.2, 1, 0), -4.0), slope)
	_record.name = "Record"
	var rewind := handle("Rewind", Vector3(0.1, 0.1, 0.1), Vector3(0, 0.06, 0.04), func(_player: Player) -> void:
		LabSignalsKit.push(_rewind)
		sound("lab_signals_button", Vector3(0, 1, 0), -6.0)
		_speed = -26.0
		set_process(true), slope)
	rewind.name = "Rewind"
	_take = handle("Take the reel", Vector3(0.34, 0.34, 0.1), Vector3(0.19, 0.03, 0.04), _take_reel, upright)
	_take.name = "Take"
	set_process(false)
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_net = LabSignals.of(self)
	if _net == null:
		return
	_net.changed.connect(_on_changed)
	_net.answered.connect(func(_id: String, _pattern: String) -> void:
		_taken = ""
		_speed = 12.0
		set_process(true)
		_show())
	_show()


func _on_changed(what: StringName) -> void:
	if what == &"taping" and _net.taping > 0.0:
		_taken = _net.newest
		_show()
		set_process(true)
	elif what == &"tapes":
		if _net.taping <= 0.0:
			_taken = ""
		_show()


func _show() -> void:
	var ready_now := not _net.newest.is_empty() and _taken != _net.newest and _net.taping <= 0.0
	_take.enabled = ready_now
	_take.collision_layer = Interactable.LAYER if ready_now else 0
	_take.prompt = "Take the reel: %s" % _net.label_of(_net.newest).to_lower()
	_fresh.visible = ready_now or _net.taping > 0.0
	LabSignalsKit.paint(_lens, "#ffb347 g2" if ready_now else LabSignalsKit.DARK)


func _take_reel(player: Player) -> void:
	_taken = _net.newest
	sound("lab_signals_reel_off", Vector3(0.19, 1.4, -0.2), -4.0)
	Hands.of(player).take(LabSignalsReel.held(_net, _net.newest, self))
	Captions.say(self, "Load this reel on drive 1.", 2.5)
	_show()


func _process(delta: float) -> void:
	var goal := 9.0 if _net.taping > 0.0 else 0.0
	_speed = move_toward(_speed, goal, delta * (14.0 if goal > 0.0 else 11.0))
	_turns -= _speed * delta
	for reel: Node3D in _reels:
		reel.rotation.y = _turns
	if _net.taping > 0.0:
		_fresh.visible = true
		LabSignalsKit.paint(_lens, "#ff4a3a g2")
		_count.text = "%04d" % int((LabSignals.TAPING - _net.taping) * 30.0)
	var turning := absf(_speed) > 0.05
	if _run.playing != turning:
		_run.playing = turning
	if turning:
		_run.pitch_scale = clampf(absf(_speed) / 9.0, 0.3, 2.2)
	elif _net.taping <= 0.0:
		set_process(false)


func capture() -> Variant:
	return _taken


func restore(state: Variant) -> void:
	_taken = String(state)
	if _net != null:
		_show()
