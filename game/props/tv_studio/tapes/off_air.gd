extends Prop
## An ordinary set with rabbit ears, to see what the city sees. No carrier, no picture.

const CHANNELS: Array[Array] = [[45, "program", ""], [2, "snow", ""], [9, "snow", "Nothing. They must be off tonight too."], [28, "snow", ""], [61, "vtr", "Channel 61 is running our tape. A little ahead of us."]]

var channel := 0

var _screen: TvScreen
var _knob: Node3D
var _hiss: AudioStreamPlayer3D
var _label: Label3D
var _wait := 0.0


func _ready() -> void:
	remember()
	_screen = TvScreen.make(&"program", Vector2(0.56, 0.42))
	_screen.position = Vector3(-0.09, 1.02, 0.262)
	add_child(_screen)
	_knob = pivot(Vector3(0.29, 1.14, 0.265))
	cylinder(0.04, 0.03, Vector3.ZERO, "chrome", _knob).rotation.x = PI / 2.0
	box(Vector3(0.008, 0.05, 0.02), Vector3(0, 0.01, 0.02), "#0f1013 r0.4", _knob)
	_label = words("45", 0.05, Vector3(0.29, 1.225, 0.268), Color("#ffb060"), "round")
	handle("Change the channel", Vector3(0.75, 0.55, 0.12), Vector3(0, 1.02, 0.27), func(_player: Player) -> void:
		channel = (channel + 1) % CHANNELS.size()
		sound("tv_clunk", _knob.position, -8.0, 1.3)
		if not String(CHANNELS[channel][2]).is_empty():
			Captions.say(self, CHANNELS[channel][2])
		_show())
	_hiss = loop("loop_tv_snow", Vector3(0, 0.9, 0.2), -26.0, 6.0)
	_show()


func capture() -> Variant:
	return channel


func restore(state: Variant) -> void:
	channel = clampi(int(state), 0, CHANNELS.size() - 1)
	_show()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_show()


func _show() -> void:
	var source := StringName(CHANNELS[channel][1])
	if channel == 0 and not TvTransmitter.has_carrier(self):
		source = &"snow"
	if _screen.source != source:
		_screen.source = source
	_knob.rotation.z = -channel * TAU / CHANNELS.size()
	_label.text = str(CHANNELS[channel][0])
	var noisy := source == &"snow"
	if noisy != _hiss.playing and is_inside_tree():
		if noisy:
			_hiss.play()
		else:
			_hiss.stop()
