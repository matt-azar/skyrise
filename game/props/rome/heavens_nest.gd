extends Prop
## A nest on the brace. It is never seen to be anything but a nest, but it can be heard. It
## stops for thunder, and starts again when it thinks it is alone.

var _sound: AudioStreamPlayer3D
var _quiet := 0.0


func _ready() -> void:
	_sound = loop("loop_rome_heavens_nest", Vector3.ZERO, -8.0, 11.0)
	handle("Listen", Vector3(0.5, 0.45, 0.5), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		Captions.say(self, "They have stopped. They are listening too." if _quiet <= 0.0 else "Nothing. A small, crowded nothing.", 3.0)
		_quiet = 9.0)
	var rome := Rome.of(self)
	if rome != null:
		rome.lightning.connect(func(_strength: float) -> void: _quiet = 12.0)


func _process(delta: float) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	var sings := _quiet <= 0.0 and RomeHeavensKit.is_near(self, 16.0)
	if sings != _sound.playing:
		_sound.playing = sings
