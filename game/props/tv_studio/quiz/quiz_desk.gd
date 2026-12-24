extends Prop
## The floor manager's desk: the applause, the laughs, the organ, the lights and
## the fog.

const KEYS: Array[Array] = [
	["APPLAUSE", "Cue the applause", "applause", 0], ["LAUGH", "Cue the laugh", "laugh", 0], ["OOH", "Cue the ooh", "ooh", 0], ["AWW", "Cue the aww", "aww", 0],
	["SUSPENSE", "Organ: suspense", "tv_quiz_sting_suspense", 1], ["WINNER", "Organ: winner", "tv_quiz_sting_fanfare", 1], ["PITY", "Horn: pity", "tv_quiz_sting_sad", 1], ["CURTAINS", "Organ: curtains", "tv_quiz_sting_doors", 1], ["GOODNIGHT", "Organ: goodnight", "tv_quiz_sting_goodnight", 1],
]
const LIGHTS: Array[String] = ["Steady", "Chase", "Ripple", "Sparkle"]

var lights := 1

var _knob: Node3D
var _organ: AudioStreamPlayer3D


func _ready() -> void:
	QuizSet.join(self, &"quiz_desk")
	remember()
	var top := pivot(Vector3(0, 0.962, 0.06))
	top.rotation.x = 0.28
	var count := [0, 0]
	for key: Array in KEYS:
		var row: int = key[3]
		var x: float = -0.88 + count[row] * 0.2 if row == 0 else 0.02 + count[row] * 0.2
		count[row] += 1
		var tint := "#ff3a24 g0.9" if row == 0 and count[0] == 1 else "#ffae3c g0.7" if row == 0 else "#e2d8c2 r0.3"
		var cap := rounded(Vector3(0.12, 0.04, 0.12), 0.012, Vector3(x, 0.03, 0.0), tint, top)
		var tag := words(key[0], 0.024, Vector3(x, 0.013, 0.095), QuizSet.CREAM, "sign", top)
		tag.rotation.x = -PI / 2.0
		handle(key[1], Vector3(0.16, 0.12, 0.2), Vector3(x, 0.05, 0.02), func(_player: Player) -> void:
			_tap(cap)
			if row == 0:
				QuizSet.tell(self, &"quiz_crowd", key[2])
			else:
				_play_organ(key[2]), top)
	_knob = pivot(Vector3(-0.78, 0.035, -0.2), top)
	cylinder(0.045, 0.04, Vector3.ZERO, "#121316 r0.4", _knob)
	box(Vector3(0.008, 0.006, 0.04), Vector3(0, 0.022, -0.022), "#e2d8c2 r0.3", _knob)
	words("LIGHTS", 0.024, Vector3(-0.78, 0.013, -0.12), QuizSet.CREAM, "sign", top).rotation.x = -PI / 2.0
	handle("Change the lights", Vector3(0.16, 0.12, 0.16), Vector3(-0.78, 0.05, -0.2), func(_player: Player) -> void:
		lights = (lights + 1) % LIGHTS.size()
		_set_lights()
		sound("click", Vector3(0, 1, 0), -8.0)
		Captions.say(self, "Lights: %s." % LIGHTS[lights].to_lower(), 1.4), top)
	var fog := rounded(Vector3(0.1, 0.04, 0.1), 0.012, Vector3(-0.5, 0.03, -0.2), "#4cff7a g0.6", top)
	words("FOG", 0.024, Vector3(-0.5, 0.013, -0.12), QuizSet.CREAM, "sign", top).rotation.x = -PI / 2.0
	handle("Run the fog", Vector3(0.14, 0.12, 0.16), Vector3(-0.5, 0.05, -0.2), func(_player: Player) -> void:
		_tap(fog)
		QuizSet.tell(self, &"quiz_fog"), top)
	Blocks.light_from_probes(self)
	_set_lights()


func capture() -> Variant:
	return lights


func restore(state: Variant) -> void:
	lights = clampi(int(state), 0, LIGHTS.size() - 1)
	_set_lights()


func quiz_idle() -> void:
	_set_lights()


func _set_lights() -> void:
	_knob.rotation.y = -0.9 * lights + 1.3
	QuizSet.set_lights(lights as QuizSet.Lights)


func _tap(cap: Node3D) -> void:
	sound("button", Vector3(0, 1, 0), -10.0)
	var press := create_tween()
	press.tween_property(cap, "position:y", 0.018, 0.05)
	press.tween_property(cap, "position:y", 0.03, 0.15)


## The organist has only two hands, so a new tune stops the last.
func _play_organ(tune: String) -> void:
	if _organ == null:
		_organ = loop(tune, Vector3(0, 2.5, -2.0), -4.0, 40.0)
	_organ.stream = Sounds.stream(tune)
	_organ.play()
