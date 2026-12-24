class_name LullAlleyDoor
extends Prop
## The back door of another club. It stays shut, and lets a little music out. Lean on it to hear
## more. Knock, and the band stops, the slot opens, and somebody thinks better of it.

const SLOT := Vector3(0, 1.58, 0.1)
const REPLIES: Dictionary[String, Array] = {
	"canary": ["(The slot opens. A smell of onions and varnish. It shuts.)", "(The piano waits, one finger held up.)", "(Somebody laughs, and says it is only the alley.)"],
	"perdita": ["(Warm air, and a great many flowers. The slot shuts.)", "(The maracas go on alone for a bar, embarrassed.)", "(A chair is moved so that nobody has to get up.)"],
	"stair": ["(Six stairs go down. The light is on the seventh.)", "(The guitar finishes its sentence first.)", "(A match is struck, a long way below. The slot shuts.)"],
}

@export var title := "CLUB"
@export var tune := "canary"
@export var tint := "#ffe08a"
@export_enum("canary", "perdita", "stair") var knock := "canary"

var knocks := 0

var _music: AudioStreamPlayer3D
var _station: PropStation
var _slide: Node3D
var _light: MeshInstance3D
var _busy := false
var _duck := 0.0
var _close := 0.0


func _ready() -> void:
	var board := rounded(Vector3(1.15, 0.26, 0.03), 0.008, Vector3(0, 2.95, 0.03), "#15131a r0.5")
	board.visibility_range_end = 0.0
	var paint := Color(tint)
	words(title, 0.15, Vector3(0, 2.955, 0.048), Color(paint.r * 1.25, paint.g * 1.25, paint.b * 1.25), "deco")
	box(Vector3(0.24, 0.075, 0.006), SLOT + Vector3(0, 0, -0.002), "#0a0908 r0.9")
	_light = box(Vector3(0.21, 0.05, 0.004), SLOT + Vector3(0, 0, 0.003), tint + " g1.6")
	_light.visible = false
	_slide = pivot(SLOT + Vector3(0, 0, 0.008))
	rounded(Vector3(0.24, 0.075, 0.006), 0.002, Vector3.ZERO, "#8a6a3a r0.4 m0.8", _slide)
	for y: float in [-0.046, 0.046]:
		rounded(Vector3(0.5, 0.014, 0.012), 0.003, SLOT + Vector3(0.0, y, 0.004), "#8a6a3a r0.4 m0.8")
	_music = loop("loop_jazz_alley_door_" + tune, Vector3(0, 1.2, 0.0), -13.0, 13.0)
	_music.attenuation_filter_cutoff_hz = 20500.0
	_station = station("Listen at the door", "[Space]  Knock      [Esc]  Step back", Vector3(0.96, 2.0, 0.14), Vector3(0, 1.1, 0.1), Vector3(0.22, 1.6, 0.5), Vector3(-0.35, 1.52, 0.1))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			rap())
	var near := Timer.new()
	near.wait_time = 0.5
	near.autostart = true
	near.timeout.connect(_look)
	add_child(near)


## The band only plays for somebody.
func _look() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	var here := player != null and player.global_position.distance_to(global_position) < 13.5
	if here and not _music.playing:
		_music.play(randf() * 8.0)
	elif not here:
		_music.stop()


func _process(delta: float) -> void:
	_close = move_toward(_close, 1.0 if _station.in_use() else 0.0, delta * 1.6)
	_music.volume_db = -13.0 + 12.0 * _close - _duck


func rap() -> void:
	if _busy:
		return
	_busy = true
	knocks += 1
	sound("jazz_alley_knock", Vector3(0, 1.4, 0.1), -2.0)
	fact("jazz_alley_knock:" + tune)
	var talk := create_tween()
	talk.tween_interval(0.7)
	talk.tween_property(self, ^"_duck", 50.0, 0.12)
	talk.tween_interval(1.3)
	talk.tween_callback(func() -> void:
		sound("jazz_alley_slot", SLOT, -5.0)
		_light.visible = true)
	talk.tween_property(_slide, ^"position:x", 0.23, 0.16)
	talk.tween_callback(func() -> void:
		var lines: Array = REPLIES[knock]
		Captions.say(self, lines[(knocks - 1) % lines.size()], 3.5))
	talk.tween_interval(2.6)
	talk.tween_callback(func() -> void: sound("jazz_alley_slot", SLOT, -5.0, 0.9))
	talk.tween_property(_slide, ^"position:x", 0.0, 0.12)
	talk.tween_callback(func() -> void: _light.visible = false)
	talk.tween_interval(0.8)
	talk.tween_property(self, ^"_duck", 0.0, 0.25)
	talk.tween_callback(func() -> void: _busy = false)
