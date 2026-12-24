class_name LullBackSpeaker
extends LullBackProp
## The speaker on the band room wall. It brings in whatever the stage is playing, so
## nobody misses their entrance. The knob goes from off to too loud.

const NEAR := 16.0
const LEVELS: Array[float] = [-80.0, -22.0, -14.0, -7.0]
const NAMES: Array[String] = ["The speaker is off.", "Low.", "Medium.", "Loud."]

var setting := 2
var playing_tune := ""

var _stage := false # The band is playing.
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
	var check_ := Timer.new()
	check_.wait_time = 1.0
	check_.autostart = true
	check_.timeout.connect(_match)
	add_child(check_)
	if band.playing:
		_on_started(band.tune)


func _on_started(_tune: String) -> void:
	_stage = true
	_match()


func _on_ended(_tune: String) -> void:
	_stage = false
	_match()


## Brings in the stage, in time with it, while somebody is near enough to hear.
func _match() -> void:
	var band := LullBand.of(self)
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var near := player != null and player.global_position.distance_to(global_position) < NEAR
	if not _stage or setting == 0 or not near or band == null or not band.playing or band.clock <= 0.0:
		if _record != null:
			_record.stop()
		return
	if _record == null:
		_record = LullRecord.new()
		_record.position = Vector3(0, 0.2, 0.15)
		add_child(_record)
	if not _record.playing or playing_tune != band.tune or absf(_record.clock - band.clock) > 0.15:
		playing_tune = band.tune
		_record.setup(band.tune, band.takes(band.tune), true)
		_record.set_volume(LEVELS[setting] + 4.0)
		_record.play(band.clock)


func _show() -> void:
	_knob.rotation.z = deg_to_rad(130.0 - setting * 85.0)
	_use.prompt = "Turn the speaker %s" % ["on", "up", "all the way up", "off"][setting]
	if setting == 0:
		_hiss.stop()
	elif not _hiss.playing:
		_hiss.play()
	_hiss.volume_db = LEVELS[setting] - 10.0
	if _record != null:
		_record.set_volume(LEVELS[setting] + 4.0)
	_match()


func capture() -> Variant:
	return setting


func restore(state: Variant) -> void:
	setting = clampi(int(state), 0, LEVELS.size() - 1)
	_show()
