class_name LabSignalsDrive
extends Prop
## A tape drive of the computer: two reels behind glass and two loops of tape hanging in
## their vacuum columns. Drive 1 takes the reels that come from the receiver.

const TOP := 1.42
const GROUP := &"lab_signals_drive"

@export var number := 1

var _net: LabSignals
var _reels: Array[Node3D] = []
var _loops: Array[Node3D] = []
var _lamps: Array[MeshInstance3D] = []
var _load: Interactable
var _spin := 0.0
var _speed := 0.0
var _left := 0.0
var _run: AudioStreamPlayer3D
var _label: Label3D
var _prompted := ""
var _look := 0.0


func _ready() -> void:
	add_to_group(GROUP)
	part(LabSignalsKit.panel("drive"), Vector3(0, 1.735, 0.3535))
	words(str(number), 0.05, Vector3(-0.045, 1.735, 0.356), Color("8f1f5c"), "sign")
	for i: int in 3:
		_lamps.append(ball(0.0075, Vector3(0.03 + i * 0.1, 1.718, 0.354), LabSignalsKit.DARK))
	for x: float in [-0.165, 0.165]:
		var hub := pivot(Vector3(x, TOP, 0.3))
		hub.rotation.x = PI / 2.0
		var spin := pivot(Vector3.ZERO, hub)
		LabSignalsKit.reel(self, spin, 0.145, "#e6dfc9 r0.9" if x < 0.0 else "#b7a27c r0.45")
		_reels.append(spin)
		var dip := pivot(Vector3(x * 1.15, 0.9, 0.31))
		tube([Vector3(-0.055, 0.32, 0), Vector3(-0.055, 0.03, 0), Vector3(-0.04, -0.015, 0), Vector3(0, -0.032, 0), Vector3(0.04, -0.015, 0), Vector3(0.055, 0.03, 0), Vector3(0.055, 0.32, 0)], 0.003, "#3a2620 r0.3", dip)
		_loops.append(dip)
	_label = words("", 0.02, Vector3(-0.165, 1.24, 0.352), Color("e6dfc9"), "typed")
	_run = loop("loop_lab_signals_drive", Vector3(0, 1.3, 0.2), -13.0, 9.0)
	_load = handle("Spin the reels", Vector3(0.66, 0.6, 0.12), Vector3(0, TOP, 0.36), _use)
	_load.name = "Load"
	set_process(false)
	FloorManager.when_complete(_connect)


func _connect() -> void:
	_net = LabSignals.of(self)
	if _net == null:
		return
	_net.changed.connect(func(what: StringName) -> void:
		if what == &"loaded":
			_show())
	_show()
	set_process(true)


## Runs the tape for some seconds.
func run(seconds: float) -> void:
	_left = maxf(_left, seconds)


func _show() -> void:
	var full := number != 1 or not _net.loaded.is_empty()
	_reels[0].visible = full
	_label.text = "" if number != 1 or _net.loaded.is_empty() else _net.label_of(_net.loaded)
	LabSignalsKit.paint(_lamps[0], "#7dffa0 g1.6" if full else LabSignalsKit.DARK)


func _use(player: Player) -> void:
	var key := LabSignalsReel.carried(self)
	if number == 1 and not key.is_empty():
		var old := _net.loaded
		Hands.of(player).discard()
		_net.load_tape(key)
		sound("lab_signals_reel_on", Vector3(0, TOP, 0.3), -2.0)
		run(5.0)
		if not old.is_empty() and old != key and _net.tapes.has(old):
			Hands.of(player).take(LabSignalsReel.held(_net, old, self))
		Captions.say(self, "The computer reads it. Look at the picture tube.", 3.5)
	elif number == 1 and not _net.loaded.is_empty():
		var off := _net.loaded
		_net.load_tape("")
		sound("lab_signals_reel_off", Vector3(0, TOP, 0.3), -2.0)
		Hands.of(player).take(LabSignalsReel.held(_net, off, self))
	elif number == 1:
		Captions.say(self, "It wants a reel. The receiver makes them.", 3.0)
	else:
		sound("lab_signals_button", Vector3(0.1, 1.7, 0.35), -5.0)
		run(3.5)


func _process(delta: float) -> void:
	if _left <= 0.0 and absf(_speed) < 0.02 and not _net.is_near():
		return
	_look -= delta
	if _look <= 0.0:
		_look = 0.25
		_offer()
	_left -= delta
	# Tape drives start and stop in jerks.
	var goal := 0.0
	if _left > 0.0:
		goal = 13.0 * signf(sin(_left * 2.3 + number)) if fmod(_left * 1.7 + number * 0.3, 1.0) < 0.72 else 0.0
	_speed = move_toward(_speed, goal, delta * 80.0)
	_spin -= _speed * delta
	for reel: Node3D in _reels:
		reel.rotation.y = _spin
	for i: int in 2:
		_loops[i].position.y = lerpf(_loops[i].position.y, 0.9 + _speed * (0.007 if i == 0 else -0.007), 1.0 - exp(-9.0 * delta))
	var turning := _left > 0.0
	if _run.playing != turning:
		_run.playing = turning
		LabSignalsKit.paint(_lamps[1], "#ffb347 g2" if turning else LabSignalsKit.DARK)


func _offer() -> void:
	var wanted := "Spin the reels"
	if number == 1:
		var key := LabSignalsReel.carried(self)
		wanted = "Load the reel" if not key.is_empty() else "Take the reel off" if not _net.loaded.is_empty() else "Drive 1: empty"
	if wanted != _prompted:
		_prompted = wanted
		_load.prompt = wanted
