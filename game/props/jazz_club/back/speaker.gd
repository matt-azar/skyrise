class_name LullBackSpeaker
extends LullBackProp
## The speaker on the band room wall. It brings in whatever the stage is playing, so
## nobody misses their entrance. The knob goes from off to too loud.

const LEVELS: Array[float] = [-80.0, -22.0, -14.0, -7.0]
const NAMES: Array[String] = ["Off.", "Low: enough to know where they are in the tune.", "Up: you can hear who’s flat.", "All the way. The cloth on the front jumps."]

var setting := 2

var _hiss: AudioStreamPlayer3D
var _record: LullRecord
var _knob: Node3D
var _cloth: Node3D
var _use: Interactable


func _ready() -> void:
	remember()
	_hiss = loop("loop_jazz_back_hiss", Vector3(0, 0.2, 0.1), -30.0, 7.0)
	_knob = pivot(Vector3(0.12, 0.055, 0.142))
	var dial := cylinder(0.02, 0.022, Vector3(0, 0, 0.006), "#1a1512 r0.3", _knob)
	dial.rotation.x = PI / 2.0
	box(Vector3(0.003, 0.014, 0.003), Vector3(0, 0.011, 0.018), "#e6dabd r0.6", _knob)
	_cloth = pivot(Vector3(0, 0.2, 0.135))
	_use = handle("", Vector3(0.4, 0.42, 0.2), Vector3(0, 0.18, 0.08), func(_player: Player) -> void:
		setting = (setting + 1) % LEVELS.size()
		sound("jazz_back_box", Vector3(0.12, 0.05, 0.14), -6.0)
		say(NAMES[setting])
		_show())
	var band := LullBand.of(self)
	if band == null:
		FloorManager.when_complete(_listen)
	else:
		_listen()
	_show()


func _listen() -> void:
	var band := LullBand.of(self)
	if band == null or band.started.is_connected(_on_started):
		return
	band.started.connect(_on_started)
	band.ended.connect(_on_ended)
	if band.playing:
		_on_started(band.tune)


func _on_started(tune: String) -> void:
	if _record == null:
		_record = LullRecord.new()
		_record.position = Vector3(0, 0.2, 0.15)
		add_child(_record)
	var band := LullBand.of(self)
	_record.setup(tune, band.takes(tune), true)
	_record.clock = band.clock
	if setting > 0:
		_record.play()
		_record.clock = band.clock
	_show()


func _on_ended(_tune: String) -> void:
	if _record != null:
		_record.stop()


func _show() -> void:
	_knob.rotation.z = deg_to_rad(130.0 - setting * 85.0)
	_use.prompt = "Turn the speaker %s" % ["on", "up", "all the way up", "off"][setting]
	if setting == 0:
		_hiss.stop()
	elif not _hiss.playing:
		_hiss.play()
	_hiss.volume_db = LEVELS[setting] - 10.0
	if _record == null:
		return
	for each: Node in _record.find_children("*", "AudioStreamPlayer3D", true, false):
		(each as AudioStreamPlayer3D).volume_db = LEVELS[setting] + 4.0
	var band := LullBand.of(self)
	if setting == 0:
		_record.stop()
	elif band != null and band.playing and absf(_record.clock - band.clock) > 0.5:
		_on_started(band.tune)


func capture() -> Variant:
	return setting


func restore(state: Variant) -> void:
	setting = clampi(int(state), 0, LEVELS.size() - 1)
	_show()
