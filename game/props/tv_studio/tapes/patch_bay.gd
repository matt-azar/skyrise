extends Prop
## Four monitors and the patch bay under them. Each monitor has a cord, and the
## jack its other end is in decides what it shows.

const JACKS: Array[Array] = [["CARD", "card"], ["CAM 1", "cam1"], ["CAM 2", "cam2"], ["CAM 3", "cam3"], ["CAM 4", "cam4"], ["CAM 5", "cam5"], ["CAM 6", "cam6"],
		["WEATHER", "weather"], ["TAPE", "vtr"], ["SAT", "dish"], ["AIR", "program"], ["", "snow"]]
const CORDS: Array[String] = ["#c9652a r0.5", "#c79a3a r0.5", "#2f6f73 r0.5", "#d9cfb8 r0.5"]
const STEP := 0.145
const HIGH := 1.02
const LOW := 0.86
const FRONT := 0.31

var patched: Array[int] = [10, 8, 9, 7]
var cord := 0

var _screens: Array[TvScreen] = []
var _cords: Array[MeshInstance3D] = []
var _plugs: Array[Node3D] = []
var _tags: Array[Label3D] = []
var _station: PropStation


func _ready() -> void:
	remember()
	TvNet.of(self).add_picture(&"snow", "Empty channel", SnowPicture.new())
	for i: int in 4:
		var at := Vector3(-0.45 + (i % 2) * 0.9, 1.9 - (i / 2) * 0.53, FRONT + 0.006)
		var screen := TvScreen.make(&"card", Vector2(0.72, 0.405))
		screen.position = at
		add_child(screen)
		_screens.append(screen)
		_tags.append(words("", 0.026, at + Vector3(0, -0.25, 0.004), Color("#f3ead3"), "typed"))
	for i: int in JACKS.size():
		var x := _jack_x(i)
		_hole(Vector3(x, HIGH, FRONT))
		words(JACKS[i][0], 0.025, Vector3(x, HIGH + 0.042, FRONT + 0.004), Color("#14213d"), "sign")
	for i: int in 4:
		var x := -0.45 + i * 0.3
		_hole(Vector3(x, LOW, FRONT))
		words("MONITOR %d" % (i + 1), 0.022, Vector3(x, LOW - 0.04, FRONT + 0.004), Color("#14213d"), "sign")
		_plug(Vector3(x, LOW, FRONT), CORDS[i])
		_plugs.append(_plug(Vector3.ZERO, CORDS[i]))
		_cords.append(part(null, Vector3.ZERO))
	_station = station("Patch the monitors", "[W] [S]  Pick a cord      [A] [D]  Move its plug      [Esc]  Step away",
			Vector3(1.8, 0.36, 0.1), Vector3(0, 0.95, FRONT + 0.05), Vector3(0, 1.42, FRONT + 1.12), Vector3(0, 1.4, FRONT))
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(_show)
	_station.began.connect(_show)
	_show()


func capture() -> Variant:
	return patched


func restore(state: Variant) -> void:
	for i: int in 4:
		patched[i] = clampi(int((state as Array)[i]), 0, JACKS.size() - 1)
	_show()


func shown(monitor: int) -> StringName:
	return _screens[monitor].source


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"left"):
		patched[cord] = posmod(patched[cord] + (1 if event.is_action_pressed(&"right") else -1), JACKS.size())
		sound("tv_plug", _plugs[cord].position, -6.0, randf_range(0.95, 1.05))
		if String(JACKS[patched[cord]][0]).is_empty():
			Captions.say(self, "A jack with no label. It has been used a lot.")
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		cord = posmod(cord + (1 if event.is_action_pressed(&"back") else -1), 4)
		sound("click", _plugs[cord].position, -14.0)
	else:
		return
	_show()


func _show() -> void:
	var net := TvNet.of(self)
	for i: int in 4:
		var jack: Array = JACKS[patched[i]]
		_screens[i].source = StringName(jack[1])
		_tags[i].text = "%d   %s" % [i + 1, jack[0] if not String(jack[0]).is_empty() else "- - -"]
		if _station.in_use() and i == cord:
			_tags[i].text = "> " + _tags[i].text + " <"
			if jack[0] != "" and not net.has(StringName(jack[1])):
				_tags[i].text += "  (no signal)"
		# Two cords can share a jack: the later one plugs in on top.
		var stack := 0
		for j: int in i:
			stack += 1 if patched[j] == patched[i] else 0
		var top := Vector3(_jack_x(patched[i]), HIGH, FRONT + stack * 0.024)
		_plugs[i].position = top
		var foot := Vector3(-0.45 + i * 0.3, LOW, FRONT)
		var path := PackedVector3Array()
		for step: int in 17:
			var t := step / 16.0
			var hang := sin(PI * t)
			path.append(foot.lerp(top, t) + Vector3(0, -0.12 * hang * (1.0 - t * 0.4), 0.06 + 0.055 * hang + 0.008 * i))
		_cords[i].mesh = Shapes.tube(path, 0.0065, Blocks.material(CORDS[i]), 7)


func _jack_x(i: int) -> float:
	return (i - (JACKS.size() - 1) / 2.0) * STEP


func _hole(at: Vector3) -> void:
	cylinder(0.014, 0.006, at, "#b08a45 r0.3 m1").rotation.x = PI / 2.0
	cylinder(0.007, 0.007, at + Vector3(0, 0, 0.001), "#0f1013 r0.8").rotation.x = PI / 2.0


func _plug(at: Vector3, color: String) -> Node3D:
	var plug := pivot(at)
	cylinder(0.011, 0.05, Vector3(0, 0, 0.032), color, plug).rotation.x = PI / 2.0
	return plug
