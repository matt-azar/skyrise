extends Prop
## The sign over the studio that tells an audience what to do. ON AIR follows the
## station's wiring. The other two follow the floor manager's buttons.

const SIGNS := &"tv_cue_signs"
const PANELS: Array[Array] = [["STAND BY", "#c79a3a"], ["ON AIR", "#e0301c"], ["APPLAUSE", "#e07a2c"]]
const WIDE := 0.98

var _panels: Array[MeshInstance3D] = []
var _words: Array[Label3D] = []
var _net: TvNet


func _ready() -> void:
	add_to_group(SIGNS)
	for i: int in PANELS.size():
		var x := (i - 1) * (WIDE + 0.06)
		_panels.append(box(Vector3(WIDE, 0.36, 0.02), Vector3(x, 0, 0.06), "#2a2420 r0.3"))
		_words.append(words(PANELS[i][0], 0.2, Vector3(x, 0, 0.072), Color("#5a5046"), "bold"))
	_net = TvNet.of(self)
	_net.on_air_changed.connect(func(live: bool) -> void: _light(1, live))
	_light(1, _net.on_air)


## Lights a panel for some seconds. 0 is stand by and 2 is applause.
func cue(which: int, seconds: float) -> void:
	_light(which, true)
	if which == 2:
		sound("tv_applause", Vector3(0, -0.5, 1.0), 2.0)
	for blink: int in 3:
		await get_tree().create_timer(0.35, false).timeout
		_light(which, blink % 2 == 1)
	_light(which, true)
	await get_tree().create_timer(seconds, false).timeout
	_light(which, false)


func _light(which: int, now: bool) -> void:
	_panels[which].mesh = Blocks.box_mesh(Vector3(WIDE, 0.36, 0.02), String(PANELS[which][1]) + " r0.4 g0.7" if now else "#2a2420 r0.3")
	_words[which].modulate = Color("#14100c") if now else Color("#5a5046")
